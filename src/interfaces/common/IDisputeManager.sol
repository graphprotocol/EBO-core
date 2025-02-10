// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';

/**
 * @title IDisputerManager
 * @notice Interface for the disputer manager abstract contract
 */
interface IDisputeManager {
  /*///////////////////////////////////////////////////////////////
                              STRUCTS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Read only parameters for resolving a dispute
   * @param createdAt The creation time of the proposal
   * @param parameters The parameters of the proposal and the dispute
   * @param proposer The proposer of the proposal
   * @param disputer The disputer of the proposal
   * @param pledgesForDispute The number of pledges for the dispute
   * @param pledgesAgainstDispute The number of pledges against the dispute
   * @param disputeStatus The status of the dispute to be set
   * @param proposalId The proposal ID
   */
  struct ResolveDisputeParams {
    uint256 createdAt;
    IEBOStorage.Parameters parameters;
    address proposer;
    address disputer;
    uint256 pledgesForDispute;
    uint256 pledgesAgainstDispute;
    IEBOStorage.ProposalStatus disputeStatus;
    uint256 proposalId;
  }

  /*///////////////////////////////////////////////////////////////
                              EVENTS
  //////////////////////////////////////////////////////////////*/
  /**
   * @notice Emitted when a dispute is resolved
   * @param _proposalId The proposal ID
   * @param _status The proposal status
   */
  event DisputeResolved(uint256 indexed _proposalId, IEBOStorage.ProposalStatus _status);

  /**
   * @notice Emitted when a dispute is escalated
   * @param _proposalId The proposal ID
   */
  event DisputeEscalated(uint256 indexed _proposalId);

  /*///////////////////////////////////////////////////////////////
                              ERRORS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Thrown when a dispute has already been resolved
   */
  error DisputeManager_AlreadyResolved();

  /**
   * @notice Thrown when the dispute should be escalated
   */
  error DisputeManager_ShouldBeEscalated();
}
