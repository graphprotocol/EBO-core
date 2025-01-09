// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

/**
 * @title IHorizonStaking
 * @notice Interface for the HorizonStaking contract
 */
interface IHorizonStaking {
  /**
   * @notice Check if an operator is authorized for the caller on a specific verifier / data service.
   * @param serviceProvider The service provider on behalf of whom they're claiming to act
   * @param verifier The verifier / data service on which they're claiming to act
   * @param operator The address to check for auth
   * @return Whether the operator is authorized or not
   */
  function isAuthorized(address serviceProvider, address verifier, address operator) external view returns (bool);
}
