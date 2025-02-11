// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {FixedPointMathLib} from 'solmate/src/utils/FixedPointMathLib.sol';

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

  /// @inheritdoc IEBODisputeEscalation
  function claimEscalationReward(uint256 _proposalId, address _pledger) external {
    Proposal memory _proposal = proposals[_proposalId];
    ProposalStatus _status = _proposal.status;

    if (_status != ProposalStatus.DisputerLost && _status != ProposalStatus.DisputerWon) {
      revert EBODisputeEscalation_ClaimEscalationReward_DisputeHasNoResolution();
    }

    if (pledgerClaimed[_proposalId][_pledger]) revert EBODisputeEscalation_ClaimEscalationReward_AlreadyClaimed();

    pledgerClaimed[_proposalId][_pledger] = true;

    Parameters memory _parameters = parametersSnapshots[_proposal.nonce];

    uint256 _rewardAmount;

    if (_status == ProposalStatus.DisputerWon) {
      uint256 _rewardPerPledge = FixedPointMathLib.mulDivDown(
        pledgesAgainstDispute[_proposalId][_pledger],
        _parameters.pledgeBondSize,
        pledgesForDispute[_proposalId][_pledger]
      );
      _rewardAmount = _rewardPerPledge * pledgesForDispute[_proposalId][_pledger];
    } else {
      uint256 _rewardPerPledge = FixedPointMathLib.mulDivDown(
        pledgesForDispute[_proposalId][_pledger],
        _parameters.pledgeBondSize,
        pledgesAgainstDispute[_proposalId][_pledger]
      );
      _rewardAmount = _rewardPerPledge * pledgesAgainstDispute[_proposalId][_pledger];
    }

    if (_rewardAmount == 0) {
      revert EBODisputeEscalation_ClaimEscalationReward_NoRewardToClaim();
    }

    // Send the user the amount they won by participating in the dispute
    grt.safeTransfer(_pledger, _rewardAmount);

    emit EscalationRewardClaimed(_proposalId, _pledger, _rewardAmount);
  }

  /// @inheritdoc IEBODisputeEscalation
  function pledgeForDispute(uint256 _proposalId, address _serviceProvider) external onlyOperator(_serviceProvider) {
    uint256 _amount = _pledge({_pledger: _serviceProvider, _proposalId: _proposalId, _forDispute: true});
    emit PledgedForDispute(_proposalId, _serviceProvider, _amount);
  }

  /// @inheritdoc IEBODisputeEscalation
  function pledgeAgainstDispute(uint256 _proposalId, address _serviceProvider) external onlyOperator(_serviceProvider) {
    uint256 _amount = _pledge({_pledger: _serviceProvider, _proposalId: _proposalId, _forDispute: false});
    emit PledgedAgainstDispute(_proposalId, _serviceProvider, _amount);
  }

  /// @inheritdoc IEBODisputeEscalation
  function settleDispute(uint256 _proposalId) external {
    Proposal memory _proposal = proposals[_proposalId];
    Parameters memory _parameters = parametersSnapshots[_proposal.nonce];
    Dispute memory _dispute = disputes[_proposalId];
    Escalation memory _escalation = escalations[_proposalId];
    uint256 _pledgesForDispute = _escalation.amountOfPledgesForDispute;
    uint256 _pledgesAgainstDispute = _escalation.amountOfPledgesAgainstDispute;
    ProposalStatus _status;

    if (_proposal.status != ProposalStatus.Disputed) {
      revert EBODisputeEscalation_SettleDispute_ProposalNotDisputed();
    }
    if (!_escalationTimeHasPassed(_dispute, _parameters)) {
      revert EBODisputeEscalation_SettleDispute_EscalationNotOver();
    }
    if (_pledgesForDispute == 0 && _pledgesAgainstDispute == 0) {
      _status = ProposalStatus.NoResolution;
    } else {
      _status = _pledgesForDispute > _pledgesAgainstDispute ? ProposalStatus.DisputerWon : ProposalStatus.DisputerLost;
    }

    _resolveDispute(
      ResolveDisputeParams({
        proposalId: _proposalId,
        createdAt: _proposal.createdAt,
        parameters: _parameters,
        proposer: _proposal.proposer,
        disputer: _dispute.disputer,
        pledgesForDispute: _pledgesForDispute,
        pledgesAgainstDispute: _pledgesAgainstDispute,
        disputeStatus: _status
      })
    );
  }

  /**
   * @notice Pledge for or against a dispute
   * @dev The amount of pledges for and against are maintained as a difference except for the first pledge
   * @param _pledger The address of the pledger
   * @param  _proposalId The ID of the proposal
   * @param _forDispute Whether the pledge is for or against the dispute
   * @return _amount The amount pledged.
   */
  function _pledge(address _pledger, uint256 _proposalId, bool _forDispute) internal returns (uint256 _amount) {
    Proposal memory _proposal = proposals[_proposalId];
    if (_proposal.status != ProposalStatus.Disputed) revert EBODisputeEscalation_Pledge_ProposalNotDisputed();

    Escalation storage _escalation = escalations[_proposalId];
    Dispute storage _dispute = disputes[_proposalId];
    Parameters memory _parameters = parametersSnapshots[_proposal.nonce];

    if (_escalationTimeHasPassed(_dispute, _parameters)) {
      revert EBODisputeEscalation_Pledge_EscalationOver();
    }

    _dispute.lastPledgeTimestamp = block.timestamp;

    // Get current amounts
    uint256 _currentPledgesNumber =
      _forDispute ? _escalation.amountOfPledgesForDispute : _escalation.amountOfPledgesAgainstDispute;

    uint256 _pledgesRequired;

    // Update amounts
    if (_forDispute) {
      if (_escalation.amountOfPledgesForDispute > _escalation.amountOfPledgesAgainstDispute) {
        revert EBODisputeEscalation_Pledge_CannotPledgeForUntilAgainstSurpasses();
      }

      _pledgesRequired =
        _parameters.pledgeCallMargin + _escalation.amountOfPledgesAgainstDispute - _escalation.amountOfPledgesForDispute;

      _pledgesRequired = _currentPledgesNumber + _pledgesRequired > _parameters.maxNumberOfEscalations
        ? _parameters.maxNumberOfEscalations - _currentPledgesNumber
        : _pledgesRequired;

      _disputePledgersFor[_proposalId].add(_pledger);
      _escalation.amountOfPledgesForDispute += _pledgesRequired;
      pledgesForDispute[_proposalId][_pledger] += _pledgesRequired;
    } else {
      if (_escalation.amountOfPledgesAgainstDispute > _escalation.amountOfPledgesForDispute) {
        revert EBODisputeEscalation_Pledge_CannotPledgeAgainstUntilForSurpasses();
      }

      _pledgesRequired =
        _parameters.pledgeCallMargin + _escalation.amountOfPledgesForDispute - _escalation.amountOfPledgesAgainstDispute;

      _pledgesRequired = _currentPledgesNumber + _pledgesRequired > _parameters.maxNumberOfEscalations
        ? _parameters.maxNumberOfEscalations - _currentPledgesNumber
        : _pledgesRequired;

      _disputePledgersAgainst[_proposalId].add(_pledger);
      _escalation.amountOfPledgesAgainstDispute += _pledgesRequired;
      pledgesAgainstDispute[_proposalId][_pledger] += _pledgesRequired;
    }

    // Calculate and process amount
    _amount = _parameters.pledgeBondSize * _pledgesRequired;
    _horizonBond({_bonder: _pledger, _amount: _amount});

    // Check if the dispute should be escalated
    if (
      _escalation.amountOfPledgesForDispute == _parameters.maxNumberOfEscalations
        && _escalation.amountOfPledgesAgainstDispute == _parameters.maxNumberOfEscalations
    ) {
      proposals[_proposalId].status = ProposalStatus.Escalated;

      emit DisputeEscalated(_proposalId);
    }
  }
}
