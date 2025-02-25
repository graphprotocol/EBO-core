// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IERC20, SafeERC20} from '@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol';

import {EnumerableSet} from '@openzeppelin/contracts/utils/structs/EnumerableSet.sol';

import {AccessManager} from 'contracts/common/AccessManager.sol';

import {DisputeManager} from 'contracts/common/DisputeManager.sol';

import {IEBODisputeEscalation} from 'interfaces/modules/IEBODisputeEscalation.sol';

/**
 * @title EBODisputeEscalation module abstract contract
 * @notice Contains the logic for the dispute escalation functionality
 */
abstract contract EBODisputeEscalation is DisputeManager, AccessManager, IEBODisputeEscalation {
  using SafeERC20 for IERC20;
  using EnumerableSet for EnumerableSet.AddressSet;

  /// @inheritdoc IEBODisputeEscalation
  function claimEscalationReward(uint256 _proposalId, address _pledger) external {
    ProposalStatus _proposalStatus = proposals[_proposalId].status;

    if (_proposalStatus != ProposalStatus.DisputerLost && _proposalStatus != ProposalStatus.DisputerWon) {
      revert EBODisputeEscalation_ClaimEscalationReward_DisputeHasNoResolution();
    }

    if (pledgerClaimed[_proposalId][_pledger]) revert EBODisputeEscalation_ClaimEscalationReward_AlreadyClaimed();

    uint256 _rewardAmount = _proposalStatus == ProposalStatus.DisputerWon
      ? pledgesForDispute[_proposalId][_pledger] * disputes[_proposalId].rewardPerWinningPledge
      : pledgesAgainstDispute[_proposalId][_pledger] * disputes[_proposalId].rewardPerWinningPledge;

    if (_rewardAmount == 0) {
      revert EBODisputeEscalation_ClaimEscalationReward_NoRewardToClaim();
    }

    pledgerClaimed[_proposalId][_pledger] = true;

    // Send the bonder the amount they won by participating in the dispute
    grt.safeTransfer(_pledger, _rewardAmount);

    emit EscalationRewardClaimed(_proposalId, _pledger, _rewardAmount);
  }

  /// @inheritdoc IEBODisputeEscalation
  function pledgeForDispute(uint256 _proposalId, address _serviceProvider) external onlyOperator(_serviceProvider) {
    uint256 _pledgeAmount = _pledge({_pledger: _serviceProvider, _proposalId: _proposalId, _forDispute: true});
    emit PledgedForDispute(_proposalId, _serviceProvider, _pledgeAmount);
  }

  /// @inheritdoc IEBODisputeEscalation
  function pledgeAgainstDispute(uint256 _proposalId, address _serviceProvider) external onlyOperator(_serviceProvider) {
    uint256 _pledgeAmount = _pledge({_pledger: _serviceProvider, _proposalId: _proposalId, _forDispute: false});
    emit PledgedAgainstDispute(_proposalId, _serviceProvider, _pledgeAmount);
  }

  /// @inheritdoc IEBODisputeEscalation
  function settleDispute(uint256 _proposalId) external {
    Proposal storage _proposal = proposals[_proposalId];
    Parameters storage _parameters = parametersSnapshots[_proposal.parametersSnapshotId];
    Dispute storage _dispute = disputes[_proposalId];
    uint256 _totalPledgesForDispute = _dispute.totalPledgesForDispute;
    uint256 _totalPledgesAgainstDispute = _dispute.totalPledgesAgainstDispute;
    ProposalStatus _resolutionStatus;

    if (_proposal.status != ProposalStatus.Disputed) {
      revert EBODisputeEscalation_SettleDispute_ProposalNotDisputed();
    }

    if (
      !_pledgeWindowHasPassed({
        _disputeCreatedAt: _dispute.createdAt,
        _lastPledgeTimestamp: _dispute.lastPledgeTimestamp,
        _pledgeWindow: _parameters.pledgeWindow,
        _pledgeRefreshWindow: _parameters.pledgeRefreshWindow
      })
    ) {
      revert EBODisputeEscalation_SettleDispute_EscalationNotOver();
    }

    if (_totalPledgesForDispute == 0 && _totalPledgesAgainstDispute == 0) {
      _resolutionStatus = ProposalStatus.NoResolution;
    } else {
      _resolutionStatus =
        _totalPledgesForDispute > _totalPledgesAgainstDispute ? ProposalStatus.DisputerWon : ProposalStatus.DisputerLost;
    }

    _resolveDispute(
      ResolveDisputeParams({
        proposalId: _proposalId,
        proposalCreatedAt: _proposal.createdAt,
        minThawingPeriod: _parameters.minThawingPeriod,
        proposalBondSize: _parameters.proposalBondSize,
        pledgeBondSize: _parameters.pledgeBondSize,
        proposer: _proposal.proposer,
        disputer: _dispute.disputer,
        totalPledgesForDispute: _totalPledgesForDispute,
        totalPledgesAgainstDispute: _totalPledgesAgainstDispute,
        resolutionStatus: _resolutionStatus
      })
    );
  }

  /// @inheritdoc IEBODisputeEscalation
  function pledgersForDispute(uint256 _proposalId) external view returns (address[] memory _pledgersForDispute) {
    _pledgersForDispute = _disputePledgersFor[_proposalId].values();
  }

  /// @inheritdoc IEBODisputeEscalation
  function pledgersAgainstDispute(uint256 _proposalId) external view returns (address[] memory _pledgersAgainstDispute) {
    _pledgersAgainstDispute = _disputePledgersAgainst[_proposalId].values();
  }

  /**
   * @notice Pledges `for` or `against` a dispute
   * @param _pledger The address of the pledger
   * @param  _proposalId The ID of the proposal
   * @param _forDispute True if the pledge is `for` the dispute, false if it is `against` the dispute
   * @return _pledgeAmount The amount of GRT tokens pledged
   */
  function _pledge(address _pledger, uint256 _proposalId, bool _forDispute) private returns (uint256 _pledgeAmount) {
    Proposal storage _proposal = proposals[_proposalId];
    if (_proposal.status != ProposalStatus.Disputed) revert EBODisputeEscalation_Pledge_ProposalNotDisputed();

    Dispute storage _dispute = disputes[_proposalId];
    Parameters storage _parameters = parametersSnapshots[_proposal.parametersSnapshotId];

    if (
      _pledgeWindowHasPassed({
        _disputeCreatedAt: _dispute.createdAt,
        _lastPledgeTimestamp: _dispute.lastPledgeTimestamp,
        _pledgeWindow: _parameters.pledgeWindow,
        _pledgeRefreshWindow: _parameters.pledgeRefreshWindow
      })
    ) {
      revert EBODisputeEscalation_Pledge_EscalationOver();
    }

    _dispute.lastPledgeTimestamp = block.timestamp;

    (uint256 _sidePledges, uint256 _oppositePledges) = _forDispute
      ? (_dispute.totalPledgesForDispute, _dispute.totalPledgesAgainstDispute)
      : (_dispute.totalPledgesAgainstDispute, _dispute.totalPledgesForDispute);

    if (_sidePledges > _oppositePledges) {
      revert EBODisputeEscalation_Pledge_CannotPledgeIfWinning();
    }

    uint256 _pledgesRequired = (_oppositePledges > 0 && _sidePledges + 2 <= _parameters.maxNumberOfPledges) ? 2 : 1;
    _pledgeAmount = _parameters.pledgeBondSize * _pledgesRequired;

    _bond({_bonder: _pledger, _amount: _pledgeAmount});

    if (_forDispute) {
      _disputePledgersFor[_proposalId].add(_pledger);
      _dispute.totalPledgesForDispute += _pledgesRequired;
      pledgesForDispute[_proposalId][_pledger] += _pledgesRequired;
    } else {
      _disputePledgersAgainst[_proposalId].add(_pledger);
      _dispute.totalPledgesAgainstDispute += _pledgesRequired;
      pledgesAgainstDispute[_proposalId][_pledger] += _pledgesRequired;
    }

    if (
      _oppositePledges == _parameters.maxNumberOfPledges
        && (_sidePledges + _pledgesRequired) == _parameters.maxNumberOfPledges
    ) {
      _proposal.status = ProposalStatus.Escalated;
      emit DisputeEscalated(_proposalId);
    }
  }
}
