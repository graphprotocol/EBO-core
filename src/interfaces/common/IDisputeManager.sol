// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

/**
 * @title IDisputerManager
 * @notice Interface for the disputer manager abstract contract
 */
interface IDisputeManager {
  /*///////////////////////////////////////////////////////////////
                              EVENTS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Emitted when a bond escalation is settled
   * @param _proposalId The proposal ID
   * @param _amountPerPledge The amount per pledge
   * @param _winningPledgersLength The length of the winning pledgers
   */
  event BondEscalationSettled(uint256 indexed _proposalId, uint256 _amountPerPledge, uint256 _winningPledgersLength);

  /*///////////////////////////////////////////////////////////////
                              ERRORS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Thrown when a dispute has already been resolved
   */
  error DisputeManager_AlreadyResolved();

  /**
   * @notice Thrown when there are insufficient funds to settle the dispute
   */
  error DisputeManager_InsufficientFunds();
}
