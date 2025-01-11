// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IERC20, SafeERC20} from '@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol';
import {EnumerableSet} from '@openzeppelin/contracts/utils/structs/EnumerableSet.sol';
import {AccessManager} from 'contracts/common/AccessManager.sol';
import {DisputeManager} from 'contracts/common/DisputeManager.sol';
import {IEBODisputeEscalation} from 'interfaces/modules/IEBODisputeEscalation.sol';

/**
 * @title EBODisputeEscalation contract module
 * @notice Contains the logic for the dispute escalation functionality
 */
contract EBODisputeEscalation is DisputeManager, AccessManager, IEBODisputeEscalation {
  using SafeERC20 for IERC20;
  using EnumerableSet for EnumerableSet.AddressSet;

  function slash(uint256 _proposalId, uint256 _usersToSlash, uint256 _maxUsersToSlash) external {
    EscalationResult memory _result = escalationResults[_proposalId];

    if (_result.proposalId == 0) revert EBODisputeEscalation_NoEscalationResult();

    Proposal memory _proposal = proposals[_proposalId];

    _slash(_proposalId, _usersToSlash, _maxUsersToSlash, _result, _proposal.status);
  }

  function claimEscalationReward(uint256 _proposalId, address _pledger) external {
    EscalationResult memory _result = escalationResults[_proposalId];
    if (_result.proposalId == 0) revert EBODisputeEscalation_NoEscalationResult();
    Proposal memory _proposal = proposals[_proposalId];
    if (pledgerClaimed[_proposalId][_pledger]) revert EBODisputeEscalation_AlreadyClaimed();

    Status _status = _proposal.status;
    uint256 _amountPerPledge = _result.amountPerPledge;
    uint256 _numberOfPledges;
    uint256 _pledgeAmount;
    uint256 _claimAmount;
    uint256 _rewardAmount;

    if (_status == Status.NoResolution) {
      _numberOfPledges = pledgesForDispute[_proposalId][_pledger] + pledgesAgainstDispute[_proposalId][_pledger];

      // If no resolution, pledge amount and claim amount are the same
      _pledgeAmount = _result.bondSize * _numberOfPledges;
      _claimAmount = _amountPerPledge * _numberOfPledges;
    } else {
      _numberOfPledges = _status == Status.DisputerWon
        ? pledgesForDispute[_proposalId][_pledger]
        : pledgesAgainstDispute[_proposalId][_pledger];

      _pledgeAmount = _result.bondSize * _numberOfPledges;
      _claimAmount = _amountPerPledge * _numberOfPledges;
      _rewardAmount = _claimAmount - _pledgeAmount;

      _rewardAmount = _claimAmount - _pledgeAmount;

      // Check the balance in the contract
      // If not enough balance, slash some users to get enough balance
      while (disputeBalances[_proposalId] < _rewardAmount) {
        _slash(_proposalId, MAX_USERS_TO_SLASH, maxUsersToCheck, _result, _status);
      }

      unchecked {
        disputeBalances[_proposalId] -= _rewardAmount;
      }
      // Send the user the amount they won by participating in the dispute
      GRT.safeTransfer(_pledger, _rewardAmount);
    }

    pledgerClaimed[_proposalId][_pledger] = true;

    pledges[_proposalId] -= _claimAmount;

    // Release the winning pledges to the user
    _unbond(_pledger, _pledgeAmount);

    if (pledges[_proposalId] == 0) {
      delete _disputePledgers[_proposalId];
    }

    emit EscalationRewardClaimed({
      _proposalId: _proposalId,
      _pledger: _pledger,
      _reward: _rewardAmount,
      _released: _pledgeAmount
    });
  }

  ////////////////////////////////////////////////////////////////////
  //                Bond Escalation Exclusive Functions
  ////////////////////////////////////////////////////////////////////

  function pledgeForDispute(uint256 _proposalId, address _serviceProvider) external onlyOperator(_serviceProvider) {
    uint256 _amount = _pledge(_serviceProvider, _proposalId, true);
    emit PledgedForDispute(_proposalId, _serviceProvider, _amount);
  }

  function pledgeAgainstDispute(uint256 _proposalId, address _serviceProvider) external onlyOperator(_serviceProvider) {
    uint256 _amount = _pledge(_serviceProvider, _proposalId, false);
    emit PledgedAgainstDispute(_proposalId, _serviceProvider, _amount);
  }

  function settleBondEscalation(uint256 _proposalId) external {
    Proposal storage _proposal = proposals[_proposalId];
    Dispute memory _dispute = disputes[_proposalId];
    DisputeParameters memory _disputeParameters = _proposal.disputeParameters;
    BondEscalation storage _escalation = escalations[_proposalId];

    uint256 _disputeCreatedAt = _dispute.createdAt;
    if (
      block.timestamp < _disputeCreatedAt + _disputeParameters.bondEscalationDeadline + _disputeParameters.tyingBuffer
    ) {
      revert EBODisputeManager_BondEscalationNotOver();
    }

    if (_proposal.status != Status.Active) {
      revert EBODisputeManager_BondEscalationCantBeSettled();
    }

    uint256 _pledgesForDispute = _escalation.amountOfPledgesForDispute;
    uint256 _pledgesAgainstDispute = _escalation.amountOfPledgesAgainstDispute;

    if (_pledgesForDispute == _pledgesAgainstDispute) {
      revert EBODisputeManager_ShouldBeEscalated();
    }

    bool _disputersWon = _pledgesForDispute > _pledgesAgainstDispute;
    _proposal.status = _disputersWon ? Status.DisputerWon : Status.DisputerLost;

    _disputeResolved(_proposalId);

    emit BondEscalationStatusUpdated(_proposalId, _proposal.status);
  }

  function getEscalationResult(uint256 _proposalId) external view returns (EscalationResult memory _escalationResult) {
    _escalationResult = escalationResults[_proposalId];
  }

  /**
   * @notice Pledge for or against a dispute.
   * @param _pledger The address of the pledger.
   * @param  _proposalId The ID of the proposal
   * @param _forDispute Whether the pledge is for or against the dispute
   * @return _amount The amount pledged.
   */
  function _pledge(address _pledger, uint256 _proposalId, bool _forDispute) internal returns (uint256 _amount) {
    BondEscalation memory _escalation = escalations[_proposalId];

    Proposal memory _proposal = proposals[_proposalId];
    Dispute memory _dispute = disputes[_proposalId];
    DisputeParameters memory _disputeParameters = _proposal.disputeParameters;
    _amount = _proposal.disputeParameters.bondSize;

    uint256 _disputeCreatedAt = _dispute.createdAt;
    if (
      block.timestamp >= _disputeCreatedAt + _disputeParameters.bondEscalationDeadline + _disputeParameters.tyingBuffer
    ) {
      revert EBODisputeManager_BondEscalationOver();
    }

    pledges[_proposalId] += _amount;

    _disputePledgers[_proposalId].add(_pledger);

    _horizonBond(_pledger, _amount);

    uint256 _numPledgersForDispute = _escalation.amountOfPledgesForDispute;
    uint256 _numPledgersAgainstDispute = _escalation.amountOfPledgesAgainstDispute;

    if (_forDispute) {
      if (_numPledgersForDispute == _disputeParameters.maxNumberOfEscalations) {
        // TODO: Can we automatically escalate when the max number is reached?
        revert EBODisputeManager_MaxNumberOfEscalationsReached();
      }
      if (_numPledgersForDispute > _numPledgersAgainstDispute) revert EBODisputeManager_CanOnlySurpassByOnePledge();

      escalations[_proposalId].amountOfPledgesForDispute += 1;
      pledgesForDispute[_proposalId][_pledger] += 1;
    } else {
      if (_numPledgersAgainstDispute == _disputeParameters.maxNumberOfEscalations) {
        revert EBODisputeManager_MaxNumberOfEscalationsReached();
      }
      if (_numPledgersAgainstDispute > _numPledgersForDispute) revert EBODisputeManager_CanOnlySurpassByOnePledge();

      escalations[_proposalId].amountOfPledgesAgainstDispute += 1;
      pledgesAgainstDispute[_proposalId][_pledger] += 1;
    }

    if (
      block.timestamp >= _disputeCreatedAt + _disputeParameters.bondEscalationDeadline
        && _numPledgersForDispute == _numPledgersAgainstDispute
    ) {
      revert EBODisputeManager_CannotBreakTieDuringTyingBuffer();
    }
  }

  /**
   * @notice Slash the users that have pledged for a dispute.
   * @param _proposalId The dispute id.
   * @param _usersToSlash The number of users to slash.
   * @param _maxUsersToCheck The maximum number of users to check.
   * @param _result The escalation result.
   * @param _status The dispute status.
   */
  function _slash(
    uint256 _proposalId,
    uint256 _usersToSlash,
    uint256 _maxUsersToCheck,
    EscalationResult memory _result,
    Status _status
  ) internal returns (uint256 _slashedAmount) {
    EnumerableSet.AddressSet storage _users = _disputePledgers[_proposalId];

    uint256 _slashedUsers;
    address _user;
    uint256 _slashAmount;

    uint256 _length = _users.length();

    _maxUsersToCheck = _maxUsersToCheck > _length ? _length : _maxUsersToCheck;

    for (uint256 _i; _i < _maxUsersToCheck && _slashedUsers < _usersToSlash; ++_i) {
      _user = _users.at(0);

      // Check if the user is actually slashable
      _slashAmount = _calculateSlashAmount(_user, _result, _status);
      if (_slashAmount > 0) {
        // Slash the user
        horizonStaking.slash(_user, _slashAmount, _slashAmount, address(this));

        _unbond(_user, _slashAmount);

        _slashedAmount += _slashAmount;

        ++_slashedUsers;
      }

      // Remove the user from the list of users
      _users.remove(_user);
    }

    disputeBalances[_proposalId] += _slashedAmount;
  }

  /**
   * @notice Calculate the amount to slash for a user.
   * @param _pledger The address of the user.
   * @param _result The escalation result.
   * @param _status The dispute status.
   */
  function _calculateSlashAmount(
    address _pledger,
    EscalationResult memory _result,
    Status _status
  ) internal view returns (uint256 _slashAmount) {
    uint256 _proposalId = _result.proposalId;

    uint256 _numberOfPledges;

    // If Won slash the against pledges, if Lost slash the for pledges
    if (_status != Status.NoResolution) {
      _numberOfPledges = _status == Status.DisputerWon
        ? pledgesAgainstDispute[_proposalId][_pledger]
        : pledgesForDispute[_proposalId][_pledger];
    }

    _slashAmount = _result.bondSize * _numberOfPledges;
  }
}
