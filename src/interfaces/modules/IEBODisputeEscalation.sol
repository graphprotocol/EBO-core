// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';

/**
 * @title EBODisputeEscalation
 * @notice Module allowing to escalate disputes
 */
interface IEBODisputeEscalation {
  /*///////////////////////////////////////////////////////////////
                              EVENTS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Emitted when a dispute has no resolution and a pledger claims the bond
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _released The amount released
   */
  event EscalationNoResolutionClaimed(uint256 indexed _proposalId, address indexed _pledger, uint256 _released);

  /**
   * @notice Emitted when a dispute is claimed by a pledger
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _reward The reward
   * @param _released The amount released
   */
  event EscalationRewardClaimed(
    uint256 indexed _proposalId, address indexed _pledger, uint256 _reward, uint256 _released
  );

  /**
   * @notice Emitted when a user pledges for a dispute
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _amount The amount
   */
  event PledgedForDispute(uint256 indexed _proposalId, address indexed _pledger, uint256 _amount);

  /**
   * @notice Emitted when a user pledges against a dispute
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _amount The amount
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
   * @notice Thrown when no escalation result is not found
   */
  error EBODisputeEscalation_NoEscalationResult();

  /**
   * @notice Thrown when the reward is already claimed
   */
  error EBODisputeEscalation_AlreadyClaimed();

  /**
   * @notice Thrown when the dispute has no resolution
   */
  error EBODisputeEscalation_DisputeHasNoResolution();

  /**
   * @notice Thrown when the dispute has resolution
   */
  error EBODisputeEscalation_DisputeHasResolution();

  /**
   * @notice Thrown when the bond escalation is not over
   */
  error EBODisputeEscalation_BondEscalationNotOver();

  /**
   * @notice Thrown when the bond escalation can't be settled
   */
  error EBODisputeEscalation_BondEscalationCantBeSettled();

  /**
   * @notice Thrown when the dispute is not escalated
   */
  error EBODisputeEscalation_ShouldBeEscalated();

  /**
   * @notice Thrown when the escalation is over
   */
  error EBODisputeEscalation_EscalationOver();

  /**
   * @notice Thrown when the max number of escalations is reached
   */
  error EBODisputeEscalation_MaxNumberOfEscalationsReached();

  /**
   * @notice Thrown when attempting to surpass by more than one pledge
   */
  error EBODisputeEscalation_CanOnlySurpassByOnePledge();

  /**
   * @notice Thrown when try to break a tie during the tying buffer
   */
  error EBODisputeEscalation_CannotBreakTieDuringTyingBuffer();

  /**
   * @notice Thrown when the proposal is not disputed
   */
  error EBODisputeEscalation_ProposalIsNotDisputed();

  /*///////////////////////////////////////////////////////////////
                              FUNCTIONS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Slash the users that have pledged for a dispute
   * @param _proposalId The proposal ID
   * @param _usersToSlash The number of users to slash
   * @param _maxUsersToSlash The maximum number of users to slash
   */
  function slash(uint256 _proposalId, uint256 _usersToSlash, uint256 _maxUsersToSlash) external;

  /**
   * @notice Claim the escalation no resolution
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function claimEscalationNoResolution(uint256 _proposalId, address _pledger) external;

  /**
   * @notice Claim the escalation reward
   * @dev This function penalizes users who have pledged for the incorrect side
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function claimEscalationReward(uint256 _proposalId, address _pledger) external;

  /**
   * @notice Pledge for a dispute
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
   * @notice Settle the escalation
   * @param _proposalId The proposal ID
   */
  function settleEscalation(uint256 _proposalId) external;

  /**
   * @notice Get the escalation result
   * @param _proposalId The proposal ID
   * @return _result The result
   */
  function getEscalationResult(uint256 _proposalId) external view returns (IEBOStorage.EscalationResult memory _result);
}
