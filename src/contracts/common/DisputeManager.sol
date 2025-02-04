// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {EnumerableSet} from '@openzeppelin/contracts/utils/structs/EnumerableSet.sol';

import {FixedPointMathLib} from 'solmate/src/utils/FixedPointMathLib.sol';

import {IDisputeManager, IEBOStorage} from 'interfaces/common/IDisputeManager.sol';

import {BondManager} from 'contracts/common/BondManager.sol';

/**
 * @title DisputeManager contract
 * @notice Contains the reusable logic for the disputing functionality
 */
abstract contract DisputeManager is BondManager, IDisputeManager {
  using EnumerableSet for EnumerableSet.AddressSet;

  /**
   * @notice Resolves a dispute
   * @param _createdAt The creation time of the proposal
   * @param _parameters The parameters of the dispute
   * @param _proposer The proposer of the proposal
   * @param _disputer The disputer of the proposal
   * @param _pledgesForDispute The number of pledges for the dispute
   * @param _pledgesAgainstDispute The number of pledges against the dispute
   * @param _disputeStatus The final status of the dispute
   * @param _proposalId The proposal ID
   * @dev The possible statuses of a dispute are: NoResolution, DisputerWon, and DisputerLost.
   * This function can also be called by the arbitrator from a external function to resolve the dispute.
   * When invoked by the arbitrator, the function should be called with the final status of the dispute.
   */
  function _disputeResolved(
    uint256 _createdAt,
    IEBOStorage.Parameters memory _parameters,
    address _proposer,
    address _disputer,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    ProposalStatus _disputeStatus,
    uint256 _proposalId
  ) internal {
    uint256 _pledgesLength = _pledgesForDispute + _pledgesAgainstDispute;
    bool _disputerWon;

    // If the dispute is resolved after the thawing period, set the status to NoResolution
    if (block.timestamp > _createdAt + _parameters.minThawingPeriod) {
      _disputeStatus = ProposalStatus.NoResolution;
    }

    _disputerWon = _disputeStatus == ProposalStatus.DisputerWon;

    if (_disputeStatus == ProposalStatus.NoResolution) {
      escalationResults[_proposalId] =
        EscalationResult({rewardPerPledge: _parameters.pledgeBondSize, pledgeBondSize: _parameters.pledgeBondSize});

      _release({_bonder: _disputer, _proposalId: _proposalId, _amount: _parameters.proposalBond});

      emit DisputeSettled(_proposalId, _parameters.pledgeBondSize, _pledgesLength);
    } else {
      address _payer = _disputerWon ? _proposer : _disputer;
      address _receiver = _disputerWon ? _disputer : _proposer;

      // Pay the winner (proposer/disputer) and the pledgers, the bond escalation status changes to DisputerWon/DisputerLost
      // Decrease the payer bondedForProposal
      bondedForProposal[_payer][_proposalId] -= _parameters.proposalBond;

      // Decrease the payer totalBonded
      _unbond({_bonder: _payer, _amount: _parameters.proposalBond});

      // Slash a payer to pay the receiver
      horizonStaking.slash(_payer, _parameters.proposalBond, _parameters.proposalBond, _receiver);

      if (_pledgesLength > 0) {
        uint256 _winningPledges = _disputerWon ? _pledgesForDispute : _pledgesAgainstDispute;
        uint256 _losingPledges = _disputerWon ? _pledgesAgainstDispute : _pledgesForDispute;

        uint256 _rewardPerPledge = _parameters.pledgeBondSize
          + FixedPointMathLib.mulDivDown(_losingPledges, _parameters.pledgeBondSize, _winningPledges);

        escalationResults[_proposalId] =
          EscalationResult({rewardPerPledge: _rewardPerPledge, pledgeBondSize: _parameters.pledgeBondSize});

        // Slash the users of the losing side
        _slash({_proposalId: _proposalId, _pledgeBondSize: _parameters.pledgeBondSize, _disputerWon: _disputerWon});

        // Release the pledges of the winning side
        _releasePledges({
          _proposalId: _proposalId,
          _pledgeBondSize: _parameters.pledgeBondSize,
          _disputerWon: _disputerWon
        });

        emit DisputeSettled(_proposalId, _rewardPerPledge, _winningPledges);
      }
    }
    // If the disputer won release the bond to the disputer
    // If the disputer lost or there was no resolution, release the bond to the proposer
    if (_disputerWon) {
      _release({_bonder: _disputer, _proposalId: _proposalId, _amount: _parameters.proposalBond});
    } else {
      _release({_bonder: _proposer, _proposalId: _proposalId, _amount: _parameters.proposalBond});
    }

    // Update the dispute status
    proposals[_proposalId].status = _disputeStatus;

    emit DisputeResolved(_proposalId, _disputeStatus);
  }

  /**
   * @notice Slash the users of the losing dispute side
   * @param _proposalId The dispute id
   * @param _pledgeBondSize The bond size of the pledges
   * @param _disputerWon True if the disputer won
   * @return _totalSlashedAmount The total amount slashed
   */
  function _slash(
    uint256 _proposalId,
    uint256 _pledgeBondSize,
    bool _disputerWon
  ) internal returns (uint256 _totalSlashedAmount) {
    EnumerableSet.AddressSet storage _users =
      _disputerWon ? _disputePledgersAgainst[_proposalId] : _disputePledgersFor[_proposalId];

    address _user;
    uint256 _numberOfPledges;
    uint256 _slashAmount;

    for (uint256 _i; _i < _users.length(); ++_i) {
      _user = _users.at(0);

      // Check if the user is actually slashable
      // If Won, it slashes the `against pledges`, if Lost, it slashes the `for pledges`
      _numberOfPledges =
        _disputerWon ? pledgesAgainstDispute[_proposalId][_user] : pledgesForDispute[_proposalId][_user];

      _slashAmount = _pledgeBondSize * _numberOfPledges;
      // Slash the user
      horizonStaking.slash(_user, _slashAmount, _slashAmount, address(this));

      _unbond({_bonder: _user, _amount: _slashAmount});

      _totalSlashedAmount += _slashAmount;

      // Remove the user from the list of users
      _users.remove(_user);
    }

    disputeBalances[_proposalId] += _totalSlashedAmount;
  }

  /**
   * @notice Releases the pledges of the winning side
   * @param _proposalId The proposal ID
   * @param _pledgeBondSize The bond size of the pledges
   * @param _disputerWon True if the disputer won
   */
  function _releasePledges(uint256 _proposalId, uint256 _pledgeBondSize, bool _disputerWon) internal {
    EnumerableSet.AddressSet storage _users =
      _disputerWon ? _disputePledgersFor[_proposalId] : _disputePledgersAgainst[_proposalId];

    address _user;
    for (uint256 _i; _i < _users.length(); ++_i) {
      _user = _users.at(0);

      uint256 _numberOfPledges =
        _disputerWon ? pledgesAgainstDispute[_proposalId][_user] : pledgesForDispute[_proposalId][_user];

      _unbond({_bonder: _user, _amount: _pledgeBondSize * _numberOfPledges});
    }
  }

  /**
   * @notice Check if the dispute can be escalated and set the status to Escalated
   * @dev This function is called when a pledge is made for or against a dispute or when the dispute is going to be settled
   * @param _proposalId The ID of the proposal
   * @param _pledgesForDisputeAmount The amount of pledges for the dispute
   * @param _pledgesAgainstDisputeAmount The amount of pledges against the dispute
   * @param _disputeCreatedAt The creation time of the dispute
   * @param _maxNumberOfEscalations The maximum number of escalations
   * @param _escalationDeadline The escalation deadline
   * @return _escalated True if the dispute is escalated
   */
  function _checkEscalateDispute(
    uint256 _proposalId,
    uint256 _pledgesForDisputeAmount,
    uint256 _pledgesAgainstDisputeAmount,
    uint256 _disputeCreatedAt,
    uint256 _maxNumberOfEscalations,
    uint256 _escalationDeadline
  ) internal returns (bool _escalated) {
    if (
      (_pledgesForDisputeAmount == _maxNumberOfEscalations && _pledgesAgainstDisputeAmount == _maxNumberOfEscalations)
        || (
          _pledgesForDisputeAmount == _pledgesAgainstDisputeAmount
            && block.timestamp >= _disputeCreatedAt + _escalationDeadline
        )
    ) {
      proposals[_proposalId].status = ProposalStatus.Escalated;
      _escalated = true;

      emit DisputeEscalated(_proposalId);
    }
  }

  /**
   * @notice Returns true if the dispute window has passed for a proposal
   * @param _proposalCreatedAt The creation time of the proposal
   * @param _disputeWindow The dispute window
   * @return _passed true if the dispute window has passed
   */
  function _disputeWindowHasPassed(
    uint256 _proposalCreatedAt,
    uint256 _disputeWindow
  ) internal view returns (bool _passed) {
    return block.timestamp >= _proposalCreatedAt + _disputeWindow;
  }

  /**
   * Returns true if the escalation deadline has passed for a dispute
   * @param _disputeCreatedAt The creation time of the dispute
   * @param _escalationDeadline The escalation deadline
   * @param _tyingBuffer The tying buffer
   * @return _passed true if the escalation deadline has passed
   */
  function _escalationDeadlineHasPassed(
    uint256 _disputeCreatedAt,
    uint256 _escalationDeadline,
    uint256 _tyingBuffer
  ) internal view returns (bool _passed) {
    return block.timestamp >= _disputeCreatedAt + _escalationDeadline + _tyingBuffer;
  }
}
