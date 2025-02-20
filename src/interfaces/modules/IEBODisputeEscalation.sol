// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IAccessManager} from 'interfaces/common/IAccessManager.sol';
import {IDisputeManager} from 'interfaces/common/IDisputeManager.sol';

/**
 * @title IEBODisputeEscalation
 * @notice Interface for the EBODisputeEscalation module
 */
interface IEBODisputeEscalation is IDisputeManager, IAccessManager {
  /*///////////////////////////////////////////////////////////////
                              EVENTS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Emitted when a dispute is claimed by a pledger
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _reward The reward
   */
  event EscalationRewardClaimed(uint256 indexed _proposalId, address indexed _pledger, uint256 _reward);

  /**
   * @notice Emitted when a bonder pledges for a dispute
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _amount The amount of GRT tokens bonded
   */
  event PledgedForDispute(uint256 indexed _proposalId, address indexed _pledger, uint256 _amount);

  /**
   * @notice Emitted when a bonder pledges against a dispute
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _amount The amount of GRT tokens bonded
   */
  event PledgedAgainstDispute(uint256 indexed _proposalId, address indexed _pledger, uint256 _amount);

  /**
   * @notice Emitted when a dispute is escalated
   * @param _proposalId The proposal ID
   */
  event DisputeEscalated(uint256 indexed _proposalId);

  /*///////////////////////////////////////////////////////////////
                              ERRORS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Thrown when claiming the escalation reward and the reward is already claimed
   */
  error EBODisputeEscalation_ClaimEscalationReward_AlreadyClaimed();

  /**
   * @notice Thrown when claiming the escalation reward and the dispute has no resolution
   */
  error EBODisputeEscalation_ClaimEscalationReward_DisputeHasNoResolution();

  /**
   * @notice Thrown when pledging and the escalation is over
   */
  error EBODisputeEscalation_Pledge_EscalationOver();

  /**
   * @notice Thrown when pledging and the proposal is not disputed
   */
  error EBODisputeEscalation_Pledge_ProposalNotDisputed();

  /**
   * @notice Thrown when pledging for before the against pledges number surpasses the for pledges
   */
  error EBODisputeEscalation_Pledge_CannotPledgeForUntilAgainstSurpasses();

  /**
   * @notice Thrown when pledging against before the for pledges number surpasses the against pledges
   */
  error EBODisputeEscalation_Pledge_CannotPledgeAgainstUntilForSurpasses();

  /**
   * @notice Thrown when settling the dispute and the escalation period is not over
   */
  error EBODisputeEscalation_SettleDispute_EscalationNotOver();

  /**
   * @notice Thrown when settling the dispute and the proposal is not disputed
   */
  error EBODisputeEscalation_SettleDispute_ProposalNotDisputed();

  /**
   * @notice Thrown when claiming the escalation reward and there is no reward to claim for the pledger
   */
  error EBODisputeEscalation_ClaimEscalationReward_NoRewardToClaim();

  /*///////////////////////////////////////////////////////////////
                              FUNCTIONS
  //////////////////////////////////////////////////////////////*/
  /**
   * @notice Claim the escalation reward
   * @dev This function penalizes pledgers who have pledged for the losing side
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function claimEscalationReward(uint256 _proposalId, address _pledger) external;

  /**
   * @notice Pledge in favor of a dispute
   * @param _proposalId The proposal ID
   * @param _serviceProvider The service provider
   */
  function pledgeForDispute(uint256 _proposalId, address _serviceProvider) external;

  /**
   * @notice Pledge against a dispute
   * @param _proposalId The proposal ID
   * @param _serviceProvider The service provider
   */
  function pledgeAgainstDispute(uint256 _proposalId, address _serviceProvider) external;

  /**
   * @notice Settle the dispute
   * @param _proposalId The proposal ID
   */
  function settleDispute(uint256 _proposalId) external;

  /**
   * @notice Get the pledgers for a dispute
   * @param _proposalId The proposal ID
   * @return _pledgers The pledgers
   */
  function pledgersForDispute(uint256 _proposalId) external view returns (address[] memory _pledgers);

  /**
   * @notice Get the pledgers against a dispute
   * @param _proposalId The proposal ID
   * @return _pledgers The pledgers
   */
  function pledgersAgainstDispute(uint256 _proposalId) external view returns (address[] memory _pledgers);
}
