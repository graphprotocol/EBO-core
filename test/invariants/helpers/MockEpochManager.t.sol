// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

contract MockEpochManager {
  function currentEpoch() external view returns (uint256) {
    return block.timestamp;
  }
}
