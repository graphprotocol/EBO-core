// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IBondManager} from 'interfaces/common/IBondManager.sol';
import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';

/**
 * @title IDisputeManager
 * @notice Interface for the DisputeManager abstract contract
 */
interface IDisputeManager is IBondManager {
  /*///////////////////////////////////////////////////////////////
                              STRUCTS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Read only parameters for resolving a dispute
   * @param proposalId The proposal ID
   * @param createdAt The creation time of the proposal
   * @param minThawingPeriod The minimum thawing period
   * @param proposalBondSize The bond size of the proposal
   * @param pledgeBondSize The bond size of the pledge
   * @param pledgesForDispute The number of pledges for the dispute
   * @param pledgesAgainstDispute The number of pledges against the dispute
   * @param proposer The proposer of the proposal
   * @param disputer The disputer of the proposal
   * @param disputeStatus The status of the dispute to be set
   */
  struct ResolveDisputeParams {
    uint256 proposalId;
    uint256 createdAt;
    uint256 minThawingPeriod;
    uint256 proposalBondSize;
    uint256 pledgeBondSize;
    uint256 pledgesForDispute;
    uint256 pledgesAgainstDispute;
    address proposer;
    address disputer;
    IEBOStorage.ProposalStatus disputeStatus;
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
}
