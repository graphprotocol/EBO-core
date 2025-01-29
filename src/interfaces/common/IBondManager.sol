// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

/**
 * @title IBondManager
 * @notice Interface for the Bond Manager abstract contract
 */
interface IBondManager {
  /*///////////////////////////////////////////////////////////////
                              EVENTS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Emitted when a user bonds tokens for a proposal
   * @param _proposalId The ID of the proposal
   * @param _bonder The address of the user
   * @param _amount The amount of tokens bonded
   */
  event Bonded(uint256 indexed _proposalId, address indexed _bonder, uint256 _amount);

  /**
   * @notice Emitted when a user bond is released
   * @param _proposalId The ID of the proposal
   * @param _bonder The address of the user
   * @param _amount The amount of tokens unbonded
   */
  event Released(uint256 indexed _proposalId, address indexed _bonder, uint256 _amount);

  /**
   * @notice Emitted when a user pays a receiver the penalization
   * @param _proposalId The ID of the proposal
   * @param _receiver The address of the receiver
   * @param _payer The address of the payer
   * @param _amount The amount of tokens paid
   */
  event Paid(uint256 indexed _proposalId, address indexed _receiver, address indexed _payer, uint256 _amount);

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
