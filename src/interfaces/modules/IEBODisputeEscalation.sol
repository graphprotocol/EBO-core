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
   * @notice Error when no escalation result is not found
   */
  error EBODisputeEscalation_NoEscalationResult();

  /**
   * @notice Error when the dispute is already claimed
   */
  error EBODisputeEscalation_AlreadyClaimed();

  /**
   * @notice Error when the dispute has no resolution
   */
  error EBODisputeEscalation_DisputeHasNoResolution();

  /**
   * @notice Error when the dispute has resolution
   */
  error EBODisputeEscalation_DisputeHasResolution();

  /**
   * @notice Error when the bond escalation is not over
   */
  error EBODisputeEscalation_BondEscalationNotOver();

  /**
   * @notice Error when the bond escalation can't be settled
   */
  error EBODisputeEscalation_BondEscalationCantBeSettled();

  /**
   * @notice Error when the dispute is not escalated
   */
  error EBODisputeEscalation_ShouldBeEscalated();

  /**
   * @notice Error when the escalation is over
   */
  error EBODisputeEscalation_EscalationOver();

  /**
   * @notice Error when the max number of escalations is reached
   */
  error EBODisputeEscalation_MaxNumberOfEscalationsReached();

  /**
   * @notice Error when try to surpass by more than one pledge
   */
  error EBODisputeEscalation_CanOnlySurpassByOnePledge();

  /**
   * @notice Error when try to break a tie during the tying buffer
   */
  error EBODisputeEscalation_CannotBreakTieDuringTyingBuffer();

  /**
   * @notice Error when the proposal is not disputed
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
   * @dev    This function is going to slash the users that have pledged for the not correct side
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
