// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

/**
 * @title IEpochManager
 * @notice Interface for the EpochManager contract
 */
interface IEpochManager {
  /**
   * @notice Returns the current epoch
   * @return _currentEpoch The current epoch
   */
  function currentEpoch() external view returns (uint256 _currentEpoch);
}
