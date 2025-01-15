// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {AccessManager, IAccessManager} from 'contracts/common/AccessManager.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';
import {Helpers} from 'test/utils/Helpers.t.sol';
import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

/**
 * @title AccessManager Unit tests
 */
contract AccessManagerTest is Helpers {
  /// Contracts
  AccessManagerForTest public accessManager;

  function setUp() public override {
    accessManager = new AccessManagerForTest();

    // Set up the contract storage
    accessManager.setAllStorageForTest(IHorizonStaking(horizonStaking), arbitrator, council, pendingCouncil);
  }

  /**
   * @notice Tests that onlyOperator reverts if the caller is not authorized and the service provider is not the sender
   * @param _serviceProvider The service provider address
   * @param _badCaller The address of the caller
   */
  function test_OnlyOperatorRevertWhen_IsNotAuthorized(address _serviceProvider, address _badCaller) external {
    vm.assume(_serviceProvider != _badCaller);

    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(
        IHorizonStaking.isAuthorized.selector, _serviceProvider, address(accessManager), _badCaller
      ),
      abi.encode(false)
    );

    vm.prank(_badCaller);
    vm.expectRevert(IAccessManager.AccessManager_OnlyOperator.selector);
    accessManager.onlyOperatorForTest(_serviceProvider);
  }

  /**
   * @notice Tests that onlyOperator does not revert if the service provider is the sender
   * @param _serviceProvider The service provider address
   */
  function test_OnlyOperatorWhenServiceProviderIsAuthorized(address _serviceProvider) external {
    vm.prank(_serviceProvider);
    assertEq(accessManager.onlyOperatorForTest(_serviceProvider), true);
  }

  /**
   * @notice Tests that onlyOperator does not revert if the operator is authorized
   * @param _serviceProvider The service provider address
   * @param _operator The operator address
   */
  function test_OnlyOperatorWhenServiceProviderIsSender(address _serviceProvider, address _operator) external {
    vm.assume(_serviceProvider != _operator);

    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.isAuthorized.selector, _serviceProvider, address(accessManager), _operator),
      abi.encode(true)
    );

    vm.prank(_operator);
    assertEq(accessManager.onlyOperatorForTest(_serviceProvider), true);
  }

  /**
   * @notice Tests that onlyArbitrator reverts if the caller is not the arbitrator
   * @param _badCaller The address of the caller
   */
  function test_OnlyArbitratorRevertWhen_CallerIsNotArbitrator(address _badCaller) external {
    vm.assume(arbitrator != _badCaller);

    vm.prank(_badCaller);
    vm.expectRevert(IAccessManager.AccessManager_OnlyArbitrator.selector);
    accessManager.onlyArbitratorForTest();
  }

  /**
   * @notice Tests that onlyArbitrator does not revert if the caller is the arbitrator
   */
  function test_OnlyArbitratorWhenCallerIsArbitrator() external {
    vm.prank(arbitrator);
    assertEq(accessManager.onlyArbitratorForTest(), true);
  }

  /**
   * @notice Tests that onlyCouncil reverts if the caller is not the council
   * @param _badCaller The address of the caller
   */
  function test_OnlyCouncilRevertWhen_CallerIsNotCouncil(address _badCaller) external {
    vm.assume(council != _badCaller);

    vm.prank(_badCaller);
    vm.expectRevert(IAccessManager.AccessManager_OnlyCouncil.selector);
    accessManager.onlyCouncilForTest();
  }

  /**
   * @notice Tests that onlyPendingCouncil does not revert if the caller is the pending council
   */
  function test_OnlyCouncilWhenCallerIsCouncil() external {
    vm.prank(council);
    assertEq(accessManager.onlyCouncilForTest(), true);
  }

  /**
   * @notice Tests that onlyPendingCouncil reverts if the caller is not the pending council
   * @param _badCaller The address of the caller
   */
  function test_OnlyPendingCouncilRevertWhen_CallerIsNotPendingCouncil(address _badCaller) external {
    vm.assume(pendingCouncil != _badCaller);

    vm.prank(_badCaller);
    vm.expectRevert(IAccessManager.AccessManager_OnlyPendingCouncil.selector);
    accessManager.onlyPendingCouncilForTest();
  }

  /**
   * @notice Tests that onlyPendingCouncil does not revert if the caller is the pending council
   */
  function test_OnlyPendingCouncilWhenCallerIsPendingCounci() external {
    vm.prank(pendingCouncil);
    assertEq(accessManager.onlyPendingCouncilForTest(), true);
  }
}

contract AccessManagerForTest is AccessManager, StorageHelper {
  function onlyOperatorForTest(address _serviceProvider)
    external
    view
    onlyOperator(_serviceProvider)
    returns (bool _valid)
  {
    _valid = true;
  }

  function onlyArbitratorForTest() external view onlyArbitrator returns (bool _valid) {
    _valid = true;
  }

  function onlyCouncilForTest() external view onlyCouncil returns (bool _valid) {
    _valid = true;
  }

  function onlyPendingCouncilForTest() external view onlyPendingCouncil returns (bool _valid) {
    _valid = true;
  }
}
