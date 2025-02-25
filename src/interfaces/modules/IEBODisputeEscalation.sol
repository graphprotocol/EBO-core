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
   * @notice Emitted when an escalation reward is claimed by a pledger
   * @param _proposalId The ID of the proposal
   * @param _pledger The address of the pledger
   * @param _rewardAmount The amount of GRT tokens claimed
   */
  event EscalationRewardClaimed(uint256 indexed _proposalId, address indexed _pledger, uint256 _rewardAmount);

  /**
   * @notice Emitted when a pledger bonds for a dispute
   * @param _proposalId The ID of the proposal
   * @param _pledger The address of the pledger
   * @param _pledgeAmount The amount of GRT tokens pledged
   */
  event PledgedForDispute(uint256 indexed _proposalId, address indexed _pledger, uint256 _pledgeAmount);

  /**
   * @notice Emitted when a pledger bonds against a dispute
   * @param _proposalId The ID of the proposal
   * @param _pledger The address of the pledger
   * @param _pledgeAmount The amount of GRT tokens pledged
   */
  event PledgedAgainstDispute(uint256 indexed _proposalId, address indexed _pledger, uint256 _pledgeAmount);

  /**
   * @notice Emitted when a dispute is escalated
   * @param _proposalId The ID of the proposal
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
   * @notice Thrown when pledging and the pledging side has more pledges than the opposite side
   */
  error EBODisputeEscalation_Pledge_CannotPledgeIfWinning();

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
   * @notice Claims the escalation reward
   * @param _proposalId The ID of the proposal
   * @param _pledger The address of the pledger
   */
  function claimEscalationReward(uint256 _proposalId, address _pledger) external;

  /**
   * @notice Pledges in favor of a dispute
   * @param _proposalId The ID of the proposal
   * @param _serviceProvider The address of the service provider
   */
  function pledgeForDispute(uint256 _proposalId, address _serviceProvider) external;

  /**
   * @notice Pledges against a dispute
   * @param _proposalId The ID of the proposal
   * @param _serviceProvider The address of the service provider
   */
  function pledgeAgainstDispute(uint256 _proposalId, address _serviceProvider) external;

  /**
   * @notice Settles the dispute
   * @dev This function penalizes losing bonders
   * @param _proposalId The ID of the proposal
   */
  function settleDispute(uint256 _proposalId) external;

  /**
   * @notice Returns the pledgers in favor of a given dispute
   * @param _proposalId The ID of the proposal
   * @return _pledgersForDispute The addresses of the pledgers in favor of the dispute
   */
  function pledgersForDispute(uint256 _proposalId) external view returns (address[] memory _pledgersForDispute);

  /**
   * @notice Returns the pledgers against a given dispute
   * @param _proposalId The ID of the proposal
   * @return _pledgersAgainstDispute The addresses of the pledgers against the dispute
   */
  function pledgersAgainstDispute(uint256 _proposalId) external view returns (address[] memory _pledgersAgainstDispute);
}
