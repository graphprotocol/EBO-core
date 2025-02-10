// SPDX-License-Identifier: GPL-3.0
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
      revert EBODisputeEscalation_ProposalNotDisputed();
    }
    if (!_escalationDeadlineHasPassed(_dispute.createdAt, _parameters.escalationDeadline, _parameters.tyingBuffer)) {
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
   * @notice Pledge for or against a dispute.
   * @param _pledger The address of the pledger.
   * @param  _proposalId The ID of the proposal
   * @param _forDispute Whether the pledge is for or against the dispute
   * @return _amount The amount pledged.
   */
  function _pledge(address _pledger, uint256 _proposalId, bool _forDispute) internal returns (uint256 _amount) {
    Proposal memory _proposal = proposals[_proposalId];

    if (_proposal.status != ProposalStatus.Disputed) revert EBODisputeEscalation_ProposalNotDisputed();

    Escalation storage _escalation = escalations[_proposalId];
    Dispute memory _dispute = disputes[_proposalId];
    Parameters memory _parameters = parametersSnapshots[_proposal.nonce];

    _amount = _parameters.pledgeBondSize;

    uint256 _disputeCreatedAt = _dispute.createdAt;

    if (
      _escalationDeadlineHasPassed({
        _disputeCreatedAt: _disputeCreatedAt,
        _escalationDeadline: _parameters.escalationDeadline,
        _tyingBuffer: _parameters.tyingBuffer
      })
    ) {
      revert EBODisputeEscalation_Pledge_EscalationOver();
    }

    uint256 _pledgesForDisputeAmount = _escalation.amountOfPledgesForDispute;
    uint256 _pledgesAgainstDisputeAmount = _escalation.amountOfPledgesAgainstDispute;

    if (
      _pledgesForDisputeAmount == _pledgesAgainstDisputeAmount
        && block.timestamp >= _disputeCreatedAt + _parameters.escalationDeadline
    ) {
      revert EBODisputeEscalation_CannotBreakTieDuringTyingBuffer();
    }

    _horizonBond({_bonder: _pledger, _amount: _amount});

    if (_forDispute) {
      if (_pledgesForDisputeAmount == _parameters.maxNumberOfEscalations) {
        revert EBODisputeEscalation_Pledge_MaxNumberOfEscalationsReached();
      }
      if (_pledgesForDisputeAmount > _pledgesAgainstDisputeAmount) {
        revert EBODisputeEscalation_CanOnlySurpassByOnePledge();
      }

      _disputePledgersFor[_proposalId].add(_pledger);
      _escalation.amountOfPledgesForDispute += 1;
      pledgesForDispute[_proposalId][_pledger] += 1;
    } else {
      if (_pledgesAgainstDisputeAmount == _parameters.maxNumberOfEscalations) {
        revert EBODisputeEscalation_Pledge_MaxNumberOfEscalationsReached();
      }
      if (_pledgesAgainstDisputeAmount > _pledgesForDisputeAmount) {
        revert EBODisputeEscalation_CanOnlySurpassByOnePledge();
      }

      _disputePledgersAgainst[_proposalId].add(_pledger);
      _escalation.amountOfPledgesAgainstDispute += 1;
      pledgesAgainstDispute[_proposalId][_pledger] += 1;
    }

    // Check if the dispute should be escalated
    _checkEscalateDispute({
      _proposalId: _proposalId,
      _pledgesForDisputeAmount: _escalation.amountOfPledgesForDispute,
      _pledgesAgainstDisputeAmount: _escalation.amountOfPledgesAgainstDispute,
      _disputeCreatedAt: _dispute.createdAt,
      _maxNumberOfEscalations: _parameters.maxNumberOfEscalations,
      _escalationDeadline: _parameters.escalationDeadline
    });
  }
}
