// SPDX-License-Identifier: GPL-3.0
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
    if (_epoch > epochManager.currentEpoch() || startEpoch > _epoch) revert EBOCore_InvalidEpoch();

    bytes32 _encodedChainId = keccak256(abi.encodePacked(_chainId));
    if (!chainIdsAllowed[_encodedChainId]) revert EBOCore_ChainNotAdded();

    if (activeProposal[_epoch][_encodedChainId] != 0) {
      revert EBOCore_ProposalAlreadyActive();
    }

    uint256 _proposalId = ++proposalId;

    _bond(_serviceProvider, _proposalId, parametersSnapshots[eboParametersNonce].proposalBond);

    activeProposal[_epoch][_encodedChainId] = _proposalId;

    Proposal memory _proposal = Proposal({
      epoch: _epoch,
      chainId: _chainId,
      blockNumber: _blockNumber,
      proposer: _serviceProvider,
      createdAt: block.timestamp,
      nonce: eboParametersNonce,
      status: IEBOStorage.ProposalStatus.Active
    });

    proposals[_proposalId] = _proposal;

    emit ProposalCreated(_proposalId, _epoch, _chainId, _blockNumber, _serviceProvider);
  }

  /// @inheritdoc IEBOCore
  function dispute(uint256 _proposalId, address _serviceProvider) external onlyOperator(_serviceProvider) {
    Proposal storage _proposal = proposals[_proposalId];
    if (_proposal.status != IEBOStorage.ProposalStatus.Active) revert EBOCore_ProposalNotActive();

    if (disputes[_proposalId].disputer != address(0)) revert EBOCore_ProposalAlreadyDisputed();

    IEBOStorage.Parameters memory _parameters = parametersSnapshots[_proposal.nonce];

    if (_disputeWindowHasPassed(_proposal.createdAt, _parameters.disputeWindow)) {
      revert EBOCore_DisputeWindowOver();
    }

    _bond({_bonder: _serviceProvider, _proposalId: _proposalId, _amount: _parameters.proposalBond});

    disputes[_proposalId] = Dispute({disputer: _serviceProvider, createdAt: block.timestamp});
    _proposal.status = IEBOStorage.ProposalStatus.Disputed;

    activeProposal[_proposal.epoch][keccak256(abi.encodePacked(_proposal.chainId))] = 0;

    emit ProposalDisputed(_proposalId);
  }

  /// @inheritdoc IEBOCore
  function escalate(uint256 _proposalId) external {
    Proposal storage _proposal = proposals[_proposalId];
    if (_proposal.status != IEBOStorage.ProposalStatus.Disputed) revert EBOCore_ProposalNotDisputed();

    Escalation memory _escalation = escalations[_proposalId];
    IEBOStorage.Parameters memory _parameters = parametersSnapshots[_proposal.nonce];

    if (
      !_checkEscalateDispute({
        _proposalId: _proposalId,
        _pledgesForDisputeAmount: _escalation.amountOfPledgesForDispute,
        _pledgesAgainstDisputeAmount: _escalation.amountOfPledgesAgainstDispute,
        _disputeCreatedAt: disputes[_proposalId].createdAt,
        _maxNumberOfEscalations: _parameters.maxNumberOfEscalations,
        _escalationDeadline: _parameters.escalationDeadline
      })
    ) revert EBOCore_ProposalCannotBeEscalated();
  }

  /// @inheritdoc IEBOCore
  function resolve(uint256 _proposalId, IEBOStorage.ProposalStatus _status) external onlyArbitrator {
    Proposal storage _proposal = proposals[_proposalId];
    if (_proposal.status != IEBOStorage.ProposalStatus.Escalated) revert EBOCore_ProposalNotEscalated();

    if (
      _status != IEBOStorage.ProposalStatus.DisputerWon && _status != IEBOStorage.ProposalStatus.DisputerLost
        && _status != IEBOStorage.ProposalStatus.NoResolution
    ) revert EBOCore_ProposalCannotBeResolved();

    Parameters memory _parameters = parametersSnapshots[_proposal.nonce];
    Escalation memory _escalation = escalations[_proposalId];

    _disputeResolved({
      _proposalId: _proposalId,
      _createdAt: _proposal.createdAt,
      _parameters: _parameters,
      _proposer: _proposal.proposer,
      _disputer: disputes[_proposalId].disputer,
      _pledgesForDispute: _escalation.amountOfPledgesForDispute,
      _pledgesAgainstDispute: _escalation.amountOfPledgesAgainstDispute,
      _disputeStatus: _status
    });
  }

  /// @inheritdoc IEBOCore
  function finalize(uint256 _proposalId) external {
    Proposal storage _proposal = proposals[_proposalId];
    if (_proposal.status != IEBOStorage.ProposalStatus.Active) revert EBOCore_ProposalNotActive();

    IEBOStorage.Parameters memory _parameters = parametersSnapshots[_proposal.nonce];

    if (!_disputeWindowHasPassed(_proposal.createdAt, _parameters.disputeWindow)) {
      revert EBOCore_DisputeWindowNotOver();
    }

    _release({_bonder: _proposal.proposer, _proposalId: _proposalId, _amount: _parameters.proposalBond});

    _proposal.status = IEBOStorage.ProposalStatus.Finalized;

    emit ProposalFinalized(_proposalId);
  }

  /// @inheritdoc IEBOCore
  function forceDataAvailability(
    uint256 _proposalId,
    uint256 _epoch,
    string calldata _chainId,
    uint256 _blockNumber
  ) external onlyArbitrator {
    bytes32 _encodedChainId = keccak256(abi.encodePacked(_chainId));
    if (!chainIdsAllowed[_encodedChainId]) revert EBOCore_ChainNotAdded();

    Proposal memory _proposal = proposals[_proposalId];

    _proposal.epoch = _epoch;
    _proposal.chainId = _chainId;
    _proposal.blockNumber = _blockNumber;
    _proposal.status = IEBOStorage.ProposalStatus.Finalized;

    proposals[_proposalId] = _proposal;
    activeProposal[_epoch][_encodedChainId] = _proposalId;

    emit ProposalFinalized(_proposalId);
  }
}
