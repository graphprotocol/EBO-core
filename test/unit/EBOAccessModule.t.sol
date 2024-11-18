// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import '../utils/Helpers.sol';
import {
  EBOAccessModule,
  IAccessModule,
  IArbitrable,
  IEBOAccessModule,
  IHorizonAccountingExtension,
  IHorizonStaking,
  IOracle
} from 'contracts/EBOAccessModule.sol';

contract EBOAccessModuleForTest is EBOAccessModule {
  constructor(
    IOracle _oracle,
    IArbitrable _arbitrable,
    IHorizonAccountingExtension _horizonAccountingExtension
  ) EBOAccessModule(_oracle, _arbitrable, _horizonAccountingExtension) {}

  function setHorizonAccountingExtensionForTest(IHorizonAccountingExtension _horizonAccountingExtension) external {
    horizonAccountingExtension = _horizonAccountingExtension;
    horizonStaking = _horizonAccountingExtension.HORIZON_STAKING();
  }
}

contract EBOAccessModule_Unit_BaseTest is Helpers {
  // Contracts
  EBOAccessModuleForTest public eboAccessModule;
  IOracle public oracle;
  IArbitrable public arbitrable;
  IHorizonAccountingExtension public horizonAccountingExtension;
  IHorizonStaking internal horizonStaking = IHorizonStaking(makeAddr('horizonStaking'));

  function setUp() public {
    oracle = IOracle(makeAddr('oracle'));
    arbitrable = IArbitrable(makeAddr('arbitrable'));
    horizonAccountingExtension = IHorizonAccountingExtension(makeAddr('horizonAccountingExtension'));

    _mockHorizonStakingCall(horizonAccountingExtension, horizonStaking);

    eboAccessModule = new EBOAccessModuleForTest(oracle, arbitrable, horizonAccountingExtension);
  }

  function _mockHorizonStakingCall(
    IHorizonAccountingExtension _horizonAccountingExtension,
    IHorizonStaking _horizonStaking
  ) internal {
    vm.mockCall(
      address(_horizonAccountingExtension),
      abi.encodeCall(IHorizonAccountingExtension.HORIZON_STAKING, ()),
      abi.encode(address(_horizonStaking))
    );
  }
}

contract EBOAccessModule_Unit_Constructor is EBOAccessModule_Unit_BaseTest {
  struct ConstructorParams {
    IOracle oracle;
    IArbitrable arbitrable;
    IHorizonAccountingExtension horizonAccountingExtension;
  }

  function test_setOracle(ConstructorParams calldata _params) public {
    _assumeFuzzable(address(_params.horizonAccountingExtension));
    _mockHorizonStakingCall(_params.horizonAccountingExtension, horizonStaking);

    eboAccessModule = new EBOAccessModuleForTest(_params.oracle, _params.arbitrable, _params.horizonAccountingExtension);

    assertEq(address(eboAccessModule.ORACLE()), address(_params.oracle));
  }

  function test_setArbitrable(ConstructorParams calldata _params) public {
    _assumeFuzzable(address(_params.horizonAccountingExtension));
    _mockHorizonStakingCall(_params.horizonAccountingExtension, horizonStaking);

    eboAccessModule = new EBOAccessModuleForTest(_params.oracle, _params.arbitrable, _params.horizonAccountingExtension);

    assertEq(address(eboAccessModule.ARBITRABLE()), address(_params.arbitrable));
  }

  function test_setHorizonAccountingExtension(ConstructorParams calldata _params) public {
    _assumeFuzzable(address(_params.horizonAccountingExtension));
    _mockHorizonStakingCall(_params.horizonAccountingExtension, horizonStaking);

    vm.expectEmit();
    emit IEBOAccessModule.HorizonAccountingExtensionSet(_params.horizonAccountingExtension);

    eboAccessModule = new EBOAccessModuleForTest(_params.oracle, _params.arbitrable, _params.horizonAccountingExtension);

    assertEq(address(eboAccessModule.horizonAccountingExtension()), address(_params.horizonAccountingExtension));
  }
}

contract EBOAccessModule_Unit_ModuleName is EBOAccessModule_Unit_BaseTest {
  function test_returnModuleName() public view {
    assertEq(eboAccessModule.moduleName(), 'EBOAccessModule');
  }
}

contract EBOAccessModule_Unit_DecodeAccessControlParameters is EBOAccessModule_Unit_BaseTest {
  function test_decodeAccessControlParameters(IAccessModule.AccessControlParameters calldata _params) public view {
    bytes memory _data = abi.encode(_params);

    IAccessModule.AccessControlParameters memory _decodedParams = eboAccessModule.decodeAccessControlParameters(_data);

    assertEq(_decodedParams.accessControl.user, _params.accessControl.user);
    assertEq(address(_decodedParams.sender), address(_params.sender));
    assertEq(_decodedParams.typehash, _params.typehash);
  }
}

contract EBOAccessModule_Unit_HasAccess is EBOAccessModule_Unit_BaseTest {
  function test_hasAccess(IAccessModule.AccessControlParameters calldata _params) public {
    bytes memory _data = abi.encode(_params);

    vm.mockCall(
      address(horizonStaking),
      abi.encodeWithSelector(
        IHorizonStaking.isAuthorized.selector,
        _params.accessControl.user,
        address(horizonAccountingExtension),
        _params.sender
      ),
      abi.encode(true)
    );

    eboAccessModule.hasAccess(_data);
  }
}

contract EBOAccessModule_Unit_SetHorizonAccountingExtension is EBOAccessModule_Unit_BaseTest {
  function test_setHorizonAccountingExtension(IHorizonAccountingExtension _horizonAccountingExtension) public {
    _assumeFuzzable(address(_horizonAccountingExtension));
    _mockHorizonStakingCall(_horizonAccountingExtension, horizonStaking);
    vm.mockCall(
      address(arbitrable), abi.encodeWithSelector(arbitrable.validateArbitrator.selector, msg.sender), abi.encode(true)
    );

    vm.expectEmit();
    emit IEBOAccessModule.HorizonAccountingExtensionSet(_horizonAccountingExtension);

    eboAccessModule.setHorizonAccountingExtension(_horizonAccountingExtension);

    assertEq(address(eboAccessModule.horizonAccountingExtension()), address(_horizonAccountingExtension));
  }
}
