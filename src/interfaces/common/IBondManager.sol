// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';

/**
 * @title IBondManager
 * @notice Interface for the BondManager abstract contract
 */
interface IBondManager is IEBOStorage {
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
