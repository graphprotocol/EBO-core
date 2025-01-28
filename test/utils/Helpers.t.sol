// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from 'forge-std/Test.sol';

/**
 * @title Helpers
 * @notice Contains helper functions for tests
 */
contract Helpers is Test {
  /// EOAs
  address public arbitrator;
  address public council;
  address public pendingCouncil;
  address public horizonStaking;
  address public grt;
  address public epochManager;

  /**
   * @notice Sets up the contract state
   */
  function setUp() public virtual {
    arbitrator = makeAddr('arbitrator');
    council = makeAddr('council');
    pendingCouncil = makeAddr('pendingCouncil');
    horizonStaking = makeAddr('horizonStaking');
    grt = makeAddr('grt');
    epochManager = makeAddr('epochManager');
  }

  /**
   * @notice Ensures that a fuzzed address can be used for deployment and calls
   *
   * @param _address The address to check
   */
  function _assumeFuzzable(address _address) internal pure {
    assumeNotForgeAddress(_address);
    assumeNotZeroAddress(_address);
    assumeNotPrecompile(_address);
  }

  /**
   * @notice Sets up a mock and expects a call to it
   *
   * @param _receiver The address to have a mock on
   * @param _calldata The calldata to mock and expect
   * @param _returned The data to return from the mocked call
   */
  function _mockAndExpect(address _receiver, bytes memory _calldata, bytes memory _returned) internal {
    vm.mockCall(_receiver, _calldata, _returned);
    vm.expectCall(_receiver, _calldata);
  }

  /**
   * @notice Creates a mock contract, labels it and erases the bytecode
   *
   * @param _name The label to use for the mock contract
   * @return _contract The address of the mock contract
   */
  function _mockContract(string memory _name) internal returns (address _contract) {
    _contract = makeAddr(_name);
    vm.etch(_contract, hex'69');
  }

  /**
   * @notice Sets an expectation for an event to be emitted
   *
   * @param _contract The contract to expect the event on
   */
  function _expectEmit(address _contract) internal {
    vm.expectEmit(true, true, true, true, _contract);
  }
}
