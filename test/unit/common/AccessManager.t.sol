// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {AccessManager, IAccessManager} from 'contracts/common/AccessManager.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

import {Helpers} from 'test/utils/Helpers.t.sol';
import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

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

/**
 * @title AccessManager Unit tests
 */
contract AccessManager_Unit_BaseTest is Helpers {
  /// Contracts
  AccessManagerForTest accessManager;

  /// EOAs
  address public arbitrator;
  address public council;
  address public pendingCouncil;
  address public horizonStaking;

  function setUp() public {
    accessManager = new AccessManagerForTest();

    arbitrator = makeAddr('arbitrator');
    council = makeAddr('council');
    pendingCouncil = makeAddr('pendingCouncil');
    horizonStaking = makeAddr('horizonStaking');

    accessManager.setAllStorageForTest(IHorizonStaking(horizonStaking), arbitrator, council, pendingCouncil);
  }
}

contract AccessManager_Unit_OnlyOperatorTest is AccessManager_Unit_BaseTest {
  /**
   * @notice Tests that onlyOperator reverts if the caller is not authorized and the service provider is not the sender
   * @param _serviceProvider The service provider address
   * @param _badCaller The address of the caller
   */
  function test_onlyOperatorRevertsIfNotAuthorized(address _serviceProvider, address _badCaller) public {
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
  function test_serviceProviderIsSender(address _serviceProvider) public {
    vm.prank(_serviceProvider);
    accessManager.onlyOperatorForTest(_serviceProvider);
  }

  /**
   * @notice Tests that onlyOperator does not revert if the operator is authorized
   * @param _serviceProvider The service provider address
   * @param _operator The operator address
   */
  function test_operatorIsAuthorized(address _serviceProvider, address _operator) public {
    vm.assume(_serviceProvider != _operator);

    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.isAuthorized.selector, _serviceProvider, address(accessManager), _operator),
      abi.encode(true)
    );

    vm.prank(_operator);
    accessManager.onlyOperatorForTest(_serviceProvider);
  }
}

contract AccessManager_Unit_OnlyArbitratorTest is AccessManager_Unit_BaseTest {
  /**
   * @notice Tests that onlyArbitrator reverts if the caller is not the arbitrator
   * @param _badCaller The address of the caller
   */
  function test_onlyArbitratorRevertsIfNotArbitrator(address _badCaller) public {
    vm.assume(arbitrator != _badCaller);

    vm.prank(_badCaller);
    vm.expectRevert(IAccessManager.AccessManager_OnlyArbitrator.selector);
    accessManager.onlyArbitratorForTest();
  }

  /**
   * @notice Tests that onlyArbitrator does not revert if the caller is the arbitrator
   */
  function test_arbitratorIsSender() public {
    vm.prank(arbitrator);
    accessManager.onlyArbitratorForTest();
  }
}

contract AccessManager_Unit_OnlyCouncilTest is AccessManager_Unit_BaseTest {
  /**
   * @notice Tests that onlyCouncil reverts if the caller is not the council
   * @param _badCaller The address of the caller
   */
  function test_onlyCouncilRevertsIfNotCouncil(address _badCaller) public {
    vm.assume(council != _badCaller);

    vm.prank(_badCaller);
    vm.expectRevert(IAccessManager.AccessManager_OnlyCouncil.selector);
    accessManager.onlyCouncilForTest();
  }

  /**
   * @notice Tests that onlyCouncil does not revert if the caller is the council
   */
  function test_councilIsSender() public {
    vm.prank(council);
    accessManager.onlyCouncilForTest();
  }
}

contract AccessManager_Unit_OnlyPendingCouncilTest is AccessManager_Unit_BaseTest {
  /**
   * @notice Tests that onlyPendingCouncil reverts if the caller is not the pending council
   *   @param _badCaller The address of the caller
   */
  function test_onlyPendingCouncilRevertsIfNotPendingCouncil(address _badCaller) public {
    vm.assume(pendingCouncil != _badCaller);

    vm.prank(_badCaller);
    vm.expectRevert(IAccessManager.AccessManager_OnlyPendingCouncil.selector);
    accessManager.onlyPendingCouncilForTest();
  }

  /**
   * @notice Tests that onlyPendingCouncil does not revert if the caller is the pending council
   */
  function test_pendingCouncilIsSender() public {
    vm.prank(pendingCouncil);
    accessManager.onlyPendingCouncilForTest();
  }
}
