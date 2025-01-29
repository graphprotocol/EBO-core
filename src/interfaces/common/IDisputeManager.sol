// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';

/**
 * @title IDisputerManager
 * @notice Interface for the disputer manager abstract contract
 */
interface IDisputeManager {
  /*///////////////////////////////////////////////////////////////
                              EVENTS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Emitted when a dispute is settled
   * @param _proposalId The proposal ID
   * @param _rewardPerPledge The reward per pledge
   * @param _winningPledgersLength The length of the winning pledgers
   */
  event DisputeSettled(uint256 indexed _proposalId, uint256 _rewardPerPledge, uint256 _winningPledgersLength);

  /**
   * @notice Emitted when a proposal is resolved
   * @param _proposalId The proposal ID
   * @param _status The proposal status
   */
  event ProposalResolved(uint256 indexed _proposalId, IEBOStorage.ProposalStatus _status);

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
   * @notice Thrown when the escalation period is not over
   */
  error DisputeManager_EscalationNotOver();

  /**
   * @notice Thrown when the proposal is not disputed
   */
  error DisputeManager_ProposalNotDisputed();

  /**
   * @notice Thrown when the dispute should be escalated
   */
  error DisputeManager_ShouldBeEscalated();
}
