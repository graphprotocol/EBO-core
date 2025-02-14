// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IAccessManager} from '../common/IAccessManager.sol';
import {IDisputeManager} from '../common/IDisputeManager.sol';
import {IEBOStorage} from '../common/IEBOStorage.sol';

/**
 * @title IEBOCore
 * @notice Interface for the EBOCore module
 */
interface IEBOCore is IDisputeManager, IAccessManager {
  /*///////////////////////////////////////////////////////////////
                              EVENTS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Emitted when a proposal is created
   * @param _proposalId The ID of the proposal
   * @param _epoch The epoch of the proposal
   * @param _chainId The chain ID of the proposal
   * @param _blockNumber The block number of the proposed chain ID
   * @param _serviceProvider The address of the service provider
   */
  event ProposalCreated(
    uint256 indexed _proposalId,
    uint256 indexed _epoch,
    string indexed _chainId,
    uint256 _blockNumber,
    address _serviceProvider
  );

  /**
   * @notice Emitted when a proposal is disputed
   * @param _proposalId The ID of the proposal
   */
  event ProposalDisputed(uint256 indexed _proposalId);

  /**
   * @notice Emitted when a proposal is finalized
   * @param _proposalId The ID of the proposal
   * @param _epoch The epoch of the proposal
   * @param _chainId The chain ID of the proposal
   * @param _blockNumber The block number of the proposal
   */
  event ProposalFinalized(
    uint256 indexed _proposalId, uint256 indexed _epoch, string indexed _chainId, uint256 _blockNumber
  );

  /**
   * @notice Emitted when a proposal is amended
   * @param _proposalId The ID of the proposal
   * @param _epoch The epoch of the proposal
   * @param _chainId The chain ID of the proposal
   * @param _blockNumber The block number of the proposal
   */
  event ProposalAmended(
    uint256 indexed _proposalId, uint256 indexed _epoch, string indexed _chainId, uint256 _blockNumber
  );

  /*///////////////////////////////////////////////////////////////
                              EVENTS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Thrown when proposing and the epoch is invalid
   */
  error EBOCore_Propose_InvalidEpoch();

  /**
   * @notice Thrown when the chain is not added
   */
  error EBOCore_ChainNotAdded();

  /**
   * @notice Thrown when proposing and the proposal is already active
   */
  error EBOCore_Propose_ProposalAlreadyActive();

  /**
   * @notice Thrown when disputing and the proposal is already disputed
   */
  error EBOCore_Dispute_ProposalAlreadyDisputed();

  /**
   * @notice Thrown when disputing and the dispute window is over
   */
  error EBOCore_Dispute_DisputeWindowOver();

  /**
   * @notice Thrown when the proposal is not active
   */
  error EBOCore_ProposalNotActive();

  /**
   * @notice Thrown when amending the epoch block and the proposal is not finalized
   */
  error EBOCore_AmendEpochBlock_ProposalNotFinalized();

  /**
   * @notice Thrown when finalizing and the dispute window is not over
   */
  error EBOCore_Finalize_DisputeWindowNotOver();

  /**
   * @notice Thrown when escalating and the proposal is not disputed
   */
  error EBOCore_Escalate_ProposalNotDisputed();

  /**
   * @notice Thrown when the proposal is not escalated
   */
  error EBOCore_Resolve_ProposalNotEscalated();

  /**
   * @notice Thrown when calling resolve with an invalid status
   */
  error EBOCore_Resolve_InvalidStatus();

  /*///////////////////////////////////////////////////////////////
                              FUNCTIONS
  //////////////////////////////////////////////////////////////*/
  /**
   * @notice Creates a new proposal
   * @param _epoch The epoch of the proposal
   * @param _chainId The chain ID of the proposal
   * @param _blockNumber The block number of the proposed chain ID
   * @param _serviceProvider The address of the service provider
   */
  function propose(uint256 _epoch, string calldata _chainId, uint256 _blockNumber, address _serviceProvider) external;

  /**
   * @notice Disputes a proposal
   * @param _proposalId The ID of the proposal
   * @param _serviceProvider The address of the service provider
   */
  function dispute(uint256 _proposalId, address _serviceProvider) external;

  /**
   * @notice Resolves a dispute
   * @dev Only the arbitrator can resolve a dispute
   * @param _proposalId The ID of the proposal
   * @param _status The status of the dispute
   */
  function resolve(uint256 _proposalId, IEBOStorage.ProposalStatus _status) external;

  /**
   * @notice Finalizes a proposal
   * @param _proposalId The ID of the proposal
   */
  function finalize(uint256 _proposalId) external;

  /**
   * @notice Amends the epoch block of a proposal
   * @dev Only the arbitrator can force data availability in case there was a mistake in the system
   * @param _proposalId The ID of the proposal
   * @param _blockNumber The amending block number for the proposal
   */
  function amendEpochBlock(uint256 _proposalId, uint256 _blockNumber) external;
}
