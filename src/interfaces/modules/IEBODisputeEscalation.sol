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
   * @notice Emitted when a dispute is claimed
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

  event BondEscalationStatusUpdated(uint256 indexed _proposalId, IEBOStorage.Status _status);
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
   * @notice Error when the bond escalation is not over
   */
  error EBODisputeManager_BondEscalationNotOver();

  /**
   * @notice Error when the bond escalation can't be settled
   */
  error EBODisputeManager_BondEscalationCantBeSettled();

  /**
   * @notice Error when the dispute is not escalated
   */
  error EBODisputeManager_ShouldBeEscalated();

  /**
   * @notice Error when the bond escalation is over
   */
  error EBODisputeManager_BondEscalationOver();

  /**
   * @notice Error when the max number of escalations is reached
   */
  error EBODisputeManager_MaxNumberOfEscalationsReached();

  /**
   * @notice Error when try to surpass by more than one pledge
   */
  error EBODisputeManager_CanOnlySurpassByOnePledge();

  /**
   * @notice Error when try to break a tie during the tying buffer
   */
  error EBODisputeManager_CannotBreakTieDuringTyingBuffer();
}
