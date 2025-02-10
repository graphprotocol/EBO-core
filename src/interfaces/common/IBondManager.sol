// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

/**
 * @title IBondManager
 * @notice Interface for the Bond Manager abstract contract
 */
interface IBondManager {
  /*///////////////////////////////////////////////////////////////
                              ERRORS
  //////////////////////////////////////////////////////////////*/
  /**
   * @notice Thrown when the bonder has insufficient bonded tokens
   */
  error BondManager_InsufficientBondedTokens();

  /**
   * @notice Thrown when the max verifier cut is invalid
   */
  error BondManager_InvalidMaxVerifierCut();

  /**
   * @notice Thrown when the bonder has an invalid thawing period
   */
  error BondManager_InvalidThawingPeriod();

  /**
   * @notice Thrown when the bonder has insufficient tokens
   */
  error BondManager_InsufficientTokens();
}
