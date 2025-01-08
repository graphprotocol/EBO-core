// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

/**
 * @title IAccessManager
 * @notice Interface for the Access Manager abstract contract
 */
interface IAccessManager {
  /*///////////////////////////////////////////////////////////////
                              ERRORS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Thrown when the caller is not an operator
   */
  error AccessManager_OnlyOperator();

  /**
   * @notice Thrown when the caller is not the arbitrator
   */
  error AccessManager_OnlyArbitrator();

  /**
   * @notice Thrown when the caller is not The Graph's Council
   */
  error AccessManager_OnlyCouncil();

  /**
   * @notice Thrown when the caller is not the pending The Graph's Council
   */
  error AccessManager_OnlyPendingCouncil();
}
