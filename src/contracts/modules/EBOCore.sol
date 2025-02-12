// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EnumerableSet} from '@openzeppelin/contracts/utils/structs/EnumerableSet.sol';

import {IEBOCore, IEBOStorage} from 'interfaces/modules/IEBOCore.sol';

import {AccessManager} from 'contracts/common/AccessManager.sol';
import {DisputeManager} from 'contracts/common/DisputeManager.sol';

/**
 * @title EBOCore contract module
 * @notice Contains the core logic for EBO
 */
contract EBOCore is AccessManager, DisputeManager, IEBOCore {
  using EnumerableSet for EnumerableSet.Bytes32Set;

  /// @inheritdoc IEBOCore
  function propose(
    uint256 _epoch,
    string calldata _chainId,
    uint256 _blockNumber,
    address _serviceProvider
  ) external onlyOperator(_serviceProvider) {
    if (_epoch > epochManager.currentEpoch() || startEpoch > _epoch) revert EBOCore_Propose_InvalidEpoch();

    if (!chainIdsAllowed[_chainId]) revert EBOCore_ChainNotAdded();

    if (activeProposal[_epoch][_chainId] != 0) {
      revert EBOCore_Propose_ProposalAlreadyActive();
    }

    uint256 _proposalId = ++proposalId;

    _bond({_bonder: _serviceProvider, _amount: parametersSnapshots[parametersSnapshotId].proposalBondSize});

    activeProposal[_epoch][_chainId] = _proposalId;

    Proposal memory _proposal = Proposal({
      epoch: _epoch,
      chainId: _chainId,
      blockNumber: _blockNumber,
      proposer: _serviceProvider,
      createdAt: block.timestamp,
      parametersSnapshotId: parametersSnapshotId,
      status: IEBOStorage.ProposalStatus.Active
    });

    proposals[_proposalId] = _proposal;

    emit ProposalCreated(_proposalId, _epoch, _chainId, _blockNumber, _serviceProvider);
  }

  /// @inheritdoc IEBOCore
  function dispute(uint256 _proposalId, address _serviceProvider) external onlyOperator(_serviceProvider) {
    Proposal storage _proposal = proposals[_proposalId];
    if (_proposal.status != IEBOStorage.ProposalStatus.Active) revert EBOCore_ProposalNotActive();

    if (disputes[_proposalId].disputer != address(0)) revert EBOCore_Dispute_ProposalAlreadyDisputed();

    IEBOStorage.Parameters memory _parameters = parametersSnapshots[_proposal.parametersSnapshotId];

    if (_disputeWindowHasPassed(_proposal.createdAt, _parameters.disputeWindow)) {
      revert EBOCore_Dispute_DisputeWindowOver();
    }

    _bond({_bonder: _serviceProvider, _amount: _parameters.proposalBondSize});

    disputes[_proposalId] = Dispute({
      disputer: _serviceProvider,
      createdAt: block.timestamp,
      lastPledgeTimestamp: 0,
      numberOfPledgesForDispute: 0,
      numberOfPledgesAgainstDispute: 0
    });
    _proposal.status = IEBOStorage.ProposalStatus.Disputed;

    activeProposal[_proposal.epoch][_proposal.chainId] = 0;

    emit ProposalDisputed(_proposalId);
  }

  /// @inheritdoc IEBOCore
  function resolve(uint256 _proposalId, IEBOStorage.ProposalStatus _status) external onlyArbitrator {
    Proposal storage _proposal = proposals[_proposalId];
    if (_proposal.status != IEBOStorage.ProposalStatus.Escalated) revert EBOCore_Resolve_ProposalNotEscalated();

    if (
      _status != IEBOStorage.ProposalStatus.DisputerWon && _status != IEBOStorage.ProposalStatus.DisputerLost
        && _status != IEBOStorage.ProposalStatus.NoResolution
    ) revert EBOCore_Resolve_InvalidStatus();

    Parameters memory _parameters = parametersSnapshots[_proposal.parametersSnapshotId];
    Dispute memory _dispute = disputes[_proposalId];

    _resolveDispute(
      ResolveDisputeParams({
        proposalId: _proposalId,
        createdAt: _proposal.createdAt,
        parameters: _parameters,
        proposer: _proposal.proposer,
        disputer: _dispute.disputer,
        pledgesForDispute: _dispute.numberOfPledgesForDispute,
        pledgesAgainstDispute: _dispute.numberOfPledgesAgainstDispute,
        disputeStatus: _status
      })
    );
  }

  /// @inheritdoc IEBOCore
  function finalize(uint256 _proposalId) external {
    Proposal storage _proposal = proposals[_proposalId];
    if (_proposal.status != IEBOStorage.ProposalStatus.Active) revert EBOCore_ProposalNotActive();

    IEBOStorage.Parameters memory _parameters = parametersSnapshots[_proposal.parametersSnapshotId];

    if (!_disputeWindowHasPassed(_proposal.createdAt, _parameters.disputeWindow)) {
      revert EBOCore_Finalize_DisputeWindowNotOver();
    }

    _unbond({_bonder: _proposal.proposer, _amount: _parameters.proposalBondSize});

    _proposal.status = IEBOStorage.ProposalStatus.Finalized;

    emit ProposalFinalized(_proposalId);
  }

  /// @inheritdoc IEBOCore
  function amendEpochBlock(uint256 _proposalId, uint256 _blockNumber) external onlyArbitrator {
    Proposal storage _proposal = proposals[_proposalId];
    if (_proposal.status != IEBOStorage.ProposalStatus.Finalized) revert EBOCore_AmendEpochBlock_ProposalNotFinalized();

    _proposal.blockNumber = _blockNumber;

    emit ProposalAmended(_proposalId, _blockNumber);
  }
}
