// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

contract MockEpochManager {
  uint256 public currentEpoch;

  constructor(uint256 _startEpoch) {
    currentEpoch = _startEpoch;
  }

  function setEpoch(uint256 _epoch) external {
    currentEpoch = _epoch;
  }
}
