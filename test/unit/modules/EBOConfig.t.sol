// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EBOConfig, IEBOConfig, IERC20, IEpochManager, IHorizonStaking} from 'contracts/modules/EBOConfig.sol';

import {IAccessManager} from 'interfaces/common/IAccessManager.sol';
import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';
import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

import {Helpers} from 'test/utils/Helpers.t.sol';

contract EBOConfigUnit is Helpers {
  /// Contracts

  EBOConfigForTest public eboConfig;

  /// Variables
  mapping(bytes32 _encodedChainId => bool _allowed) internal _chainIdsAllowedForTest;

  function setUp() public override {
    super.setUp();
    eboConfig = new EBOConfigForTest();

    eboConfig.setCouncilForTest(council);
    eboConfig.setArbitratorForTest(arbitrator);
    eboConfig.setPendingCouncilForTest(pendingCouncil);
    eboConfig.setGRTForTest(IERC20(grt));
    eboConfig.setHorizonStakingForTest(IHorizonStaking(horizonStaking));
    eboConfig.setEpochManagerForTest(IEpochManager(epochManager));
  }

  function test_SetArbitratorRevertWhen_TheCallerIsNotTheCouncil() external {
    // When the caller is not the council
    vm.prank(notProtocolActor);

    // It should revert
    vm.expectRevert(IAccessManager.AccessManager_OnlyCouncil_NotCouncil.selector);
    eboConfig.setArbitrator(arbitrator);
  }

  modifier givenTheCallerIsTheCouncil() {
    vm.startPrank(council);
    _;
  }

  function test_SetArbitratorRevertWhen_TheAddressIsAlreadySet() external givenTheCallerIsTheCouncil {
    // When the address is already set

    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_SetArbitrator_AddressAlreadySet.selector);
    eboConfig.setArbitrator(arbitrator);
  }

  function test_SetArbitratorWhenTheAddressIsNotSet(address _newArbitrator) external givenTheCallerIsTheCouncil {
    // When the address is not set
    vm.assume(_newArbitrator != arbitrator);

    // It should emit the ArbitratorSet event
    vm.expectEmit();
    emit IEBOConfig.ArbitratorSet(_newArbitrator);

    eboConfig.setArbitrator(_newArbitrator);

    // It should set the arbitrator
    assertEq(eboConfig.arbitrator(), _newArbitrator);
  }

  function test_SetPendingCouncilRevertWhen_TheCallerIsNotTheCouncil() external {
    // When the caller is not the council
    vm.prank(notProtocolActor);

    // It should revert
    vm.expectRevert(IAccessManager.AccessManager_OnlyCouncil_NotCouncil.selector);
    eboConfig.setPendingCouncil(pendingCouncil);
  }

  function test_SetPendingCouncilRevertWhen_TheAddressIsAlreadySet() external givenTheCallerIsTheCouncil {
    // When the address is already set

    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_SetPendingCouncil_AddressAlreadySet.selector);
    eboConfig.setPendingCouncil(pendingCouncil);
  }

  function test_SetPendingCouncilWhenTheAddressIsNotSet(address _newPendingCouncil) external givenTheCallerIsTheCouncil {
    // When the address is not set
    vm.assume(_newPendingCouncil != pendingCouncil);

    // It should emit the PendingCouncilSet event
    vm.expectEmit();
    emit IEBOConfig.PendingCouncilSet(_newPendingCouncil);

    eboConfig.setPendingCouncil(_newPendingCouncil);

    // It should set the pending council
    assertEq(eboConfig.pendingCouncil(), _newPendingCouncil);
  }

  function test_ConfirmCouncilRevertWhen_TheCallerIsNotThePendingCouncil() external {
    // When the caller is not the pending council
    vm.prank(notProtocolActor);

    // It should revert
    vm.expectRevert(IAccessManager.AccessManager_OnlyPendingCouncil_NotPendingCouncil.selector);
    eboConfig.confirmCouncil();
  }

  modifier givenTheCallerIsThePendingCouncil() {
    vm.startPrank(pendingCouncil);
    _;
  }

  function test_ConfirmCouncilWhenCalled() external givenTheCallerIsThePendingCouncil {
    // It should emit the CouncilConfirmed event
    vm.expectEmit();
    emit IEBOConfig.CouncilConfirmed(pendingCouncil);

    eboConfig.confirmCouncil();

    // It should set the council
    assertEq(eboConfig.council(), pendingCouncil);

    // It should set the pending council to the zero address
    assertEq(eboConfig.pendingCouncil(), address(0));
  }

  function test_SetGRTRevertWhen_TheCallerIsNotTheCouncil(IERC20 _newGRT) external {
    // When the caller is not the council
    vm.prank(notProtocolActor);

    // It should revert
    vm.expectRevert(IAccessManager.AccessManager_OnlyCouncil_NotCouncil.selector);
    eboConfig.setGRT(_newGRT);
  }

  function test_SetGRTRevertWhen_TheAddressIsAlreadySet() external givenTheCallerIsTheCouncil {
    // When the address is already set

    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_SetGRT_AddressAlreadySet.selector);
    eboConfig.setGRT(IERC20(grt));
  }

  function test_SetGRTWhenTheAddressIsNotSet(IERC20 _newGRT) external givenTheCallerIsTheCouncil {
    // When the address is not set
    vm.assume(address(_newGRT) != address(eboConfig.grt()));

    // It should emit the GRTSet event
    vm.expectEmit();
    emit IEBOConfig.GRTSet(_newGRT);

    eboConfig.setGRT(_newGRT);

    // It should set the GRT contract
    assertEq(address(eboConfig.grt()), address(_newGRT));
  }

  function test_SetHorizonStakingRevertWhen_TheCallerIsNotTheCouncil(IHorizonStaking _newHorizonStaking) external {
    // When the caller is not the council
    vm.prank(notProtocolActor);

    // It should revert
    vm.expectRevert(IAccessManager.AccessManager_OnlyCouncil_NotCouncil.selector);
    eboConfig.setHorizonStaking(_newHorizonStaking);
  }

  function test_SetHorizonStakingRevertWhen_TheAddressIsAlreadySet() external givenTheCallerIsTheCouncil {
    // When the address is already set

    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_SetHorizonStaking_AddressAlreadySet.selector);
    eboConfig.setHorizonStaking(IHorizonStaking(horizonStaking));
  }

  function test_SetHorizonStakingWhenTheAddressIsNotSet(IHorizonStaking _newHorizonStaking)
    external
    givenTheCallerIsTheCouncil
  {
    // When the address is not set
    vm.assume(address(_newHorizonStaking) != address(eboConfig.horizonStaking()));

    // It should emit the HorizonStakingSet event
    vm.expectEmit();
    emit IEBOConfig.HorizonStakingSet(_newHorizonStaking);

    eboConfig.setHorizonStaking(_newHorizonStaking);

    // It should set the HorizonStaking contract
    assertEq(address(eboConfig.horizonStaking()), address(_newHorizonStaking));
  }

  function test_SetEpochManagerRevertWhen_TheCallerIsNotTheCouncil(IEpochManager _newEpochManager) external {
    // When the caller is not the council
    vm.prank(notProtocolActor);

    // It should revert
    vm.expectRevert(IAccessManager.AccessManager_OnlyCouncil_NotCouncil.selector);
    eboConfig.setEpochManager(_newEpochManager);
  }

  function test_SetEpochManagerRevertWhen_TheAddressIsAlreadySet() external givenTheCallerIsTheCouncil {
    // When the address is already set

    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_SetEpochManager_AddressAlreadySet.selector);
    eboConfig.setEpochManager(IEpochManager(epochManager));
  }

  function test_SetEpochManagerWhenTheAddressIsNotSet(IEpochManager _newEpochManager)
    external
    givenTheCallerIsTheCouncil
  {
    // When the address is not set
    vm.assume(address(_newEpochManager) != address(eboConfig.epochManager()));

    // It should emit the EpochManagerSet event
    vm.expectEmit();
    emit IEBOConfig.EpochManagerSet(_newEpochManager);

    eboConfig.setEpochManager(_newEpochManager);

    // It should set the EpochManager contract
    assertEq(address(eboConfig.epochManager()), address(_newEpochManager));
  }

  function test_SetParametersRevertWhen_TheCallerIsNotTheCouncil() external {
    // When the caller is not the council
    vm.prank(notProtocolActor);

    // It should revert
    vm.expectRevert(IAccessManager.AccessManager_OnlyCouncil_NotCouncil.selector);

    eboConfig.setParameters({
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 0,
        minThawingPeriod: 0,
        pledgeBondSize: 0,
        pledgeWindow: 0,
        pledgeRefreshWindow: 0,
        pledgesMargin: 0,
        maxNumberOfPledges: 0,
        disputeWindow: 0
      }),
      _arbitratorResolutionWindow: 0
    });
  }

  function test_SetParametersRevertWhen_TheProposalBondSizeIsZero() external givenTheCallerIsTheCouncil {
    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_CheckParameters_ParametersCannotBeZero.selector);

    // When the proposal bond size is zero
    eboConfig.setParameters(
      IEBOStorage.Parameters({
        proposalBondSize: 0,
        minThawingPeriod: 1,
        pledgeBondSize: 1,
        pledgeWindow: 1,
        pledgeRefreshWindow: 1,
        pledgesMargin: 1,
        maxNumberOfPledges: 1,
        disputeWindow: 1
      }),
      1
    );
  }

  function test_SetParametersRevertWhen_TheMinThawingPeriodIsZero() external givenTheCallerIsTheCouncil {
    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_CheckParameters_ParametersCannotBeZero.selector);

    // When the min thawing period is zero
    eboConfig.setParameters({
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 1,
        minThawingPeriod: 0,
        pledgeBondSize: 1,
        pledgeWindow: 1,
        pledgeRefreshWindow: 1,
        pledgesMargin: 1,
        maxNumberOfPledges: 1,
        disputeWindow: 1
      }),
      _arbitratorResolutionWindow: 1
    });
  }

  function test_SetParametersRevertWhen_ThePledgeBondSizeIsZero() external givenTheCallerIsTheCouncil {
    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_CheckParameters_ParametersCannotBeZero.selector);

    // When the pledge bond size is zero
    eboConfig.setParameters({
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 1,
        minThawingPeriod: 1,
        pledgeBondSize: 0,
        pledgeWindow: 1,
        pledgeRefreshWindow: 1,
        pledgesMargin: 1,
        maxNumberOfPledges: 1,
        disputeWindow: 1
      }),
      _arbitratorResolutionWindow: 1
    });
  }

  function test_SetParametersRevertWhen_ThePledgesMarginIsZero() external givenTheCallerIsTheCouncil {
    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_CheckParameters_ParametersCannotBeZero.selector);

    // When the pledges margin is zero
    eboConfig.setParameters({
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 1,
        minThawingPeriod: 1,
        pledgeBondSize: 1,
        pledgeWindow: 1,
        pledgeRefreshWindow: 1,
        pledgesMargin: 0,
        maxNumberOfPledges: 1,
        disputeWindow: 1
      }),
      _arbitratorResolutionWindow: 1
    });
  }

  function test_SetParametersRevertWhen_ThePledgeRefreshWindowIsZero() external givenTheCallerIsTheCouncil {
    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_CheckParameters_ParametersCannotBeZero.selector);

    // When the pledge refresh window is zero
    eboConfig.setParameters({
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 1,
        minThawingPeriod: 1,
        pledgeBondSize: 1,
        pledgeWindow: 1,
        pledgeRefreshWindow: 0,
        pledgesMargin: 1,
        maxNumberOfPledges: 1,
        disputeWindow: 1
      }),
      _arbitratorResolutionWindow: 1
    });
  }

  function test_SetParametersRevertWhen_TheDisputeWindowIsZero() external givenTheCallerIsTheCouncil {
    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_CheckParameters_ParametersCannotBeZero.selector);

    // When the dispute window is zero
    eboConfig.setParameters({
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 1,
        minThawingPeriod: 1,
        pledgeBondSize: 1,
        pledgeWindow: 1,
        pledgeRefreshWindow: 1,
        pledgesMargin: 1,
        maxNumberOfPledges: 1,
        disputeWindow: 0
      }),
      _arbitratorResolutionWindow: 1
    });
  }

  function test_SetParametersRevertWhen_TheArbitratorResolutionWindowIsZero() external givenTheCallerIsTheCouncil {
    // It should revert

    // When the arbitrator resolution window is zero
    vm.expectRevert(IEBOConfig.EBOConfig_CheckParameters_ParametersCannotBeZero.selector);
    eboConfig.setParameters({
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 1,
        minThawingPeriod: 1,
        pledgeBondSize: 1,
        pledgeWindow: 1,
        pledgeRefreshWindow: 1,
        pledgesMargin: 1,
        maxNumberOfPledges: 1,
        disputeWindow: 1
      }),
      _arbitratorResolutionWindow: 0
    });
  }

  function test_SetParametersRevertWhen_ThePledgesMarginIsGreaterThanMaxNumberOfPledges(
    uint256 _pledgesMargin,
    uint256 _maxNumberOfPledges
  ) external givenTheCallerIsTheCouncil {
    _maxNumberOfPledges = bound(_maxNumberOfPledges, 1, type(uint32).max);
    _pledgesMargin = bound(_pledgesMargin, _maxNumberOfPledges + 1, type(uint64).max);

    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_CheckParameters_PledgeMarginExceedsMaxNumberOfPledges.selector);
    eboConfig.setParameters({
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 1,
        minThawingPeriod: 1,
        pledgeBondSize: 1,
        pledgeWindow: 1,
        pledgeRefreshWindow: 1,
        pledgesMargin: _pledgesMargin,
        maxNumberOfPledges: _maxNumberOfPledges,
        disputeWindow: 1
      }),
      _arbitratorResolutionWindow: 1
    });
  }

  function test_SetParametersRevertWhen_ThePledgeRefreshWindowIsGreaterThanPledgeWindow(
    uint256 _pledgeRefreshWindow,
    uint256 _pledgeWindow
  ) external givenTheCallerIsTheCouncil {
    _pledgeWindow = bound(_pledgeWindow, 1, type(uint32).max);
    _pledgeRefreshWindow = bound(_pledgeRefreshWindow, _pledgeWindow + 1, type(uint64).max);

    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_CheckParameters_PledgeRefreshWindowExceedsPledgeWindow.selector);
    eboConfig.setParameters({
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 1,
        minThawingPeriod: 1,
        pledgeBondSize: 1,
        pledgeWindow: _pledgeWindow,
        pledgeRefreshWindow: _pledgeRefreshWindow,
        pledgesMargin: 1,
        maxNumberOfPledges: 1,
        disputeWindow: 1
      }),
      _arbitratorResolutionWindow: 1
    });
  }

  function test_SetParametersRevertWhen_TheMinThawingPeriodIsTooShort(
    IEBOStorage.Parameters memory _parameters,
    uint256 _arbitratorResolutionWindow
  ) external givenTheCallerIsTheCouncil {
    _parameters.disputeWindow = bound(_parameters.disputeWindow, 1, type(uint32).max);
    _parameters.pledgeRefreshWindow = bound(_parameters.pledgeRefreshWindow, 1, type(uint32).max);
    _parameters.pledgeWindow = bound(_parameters.pledgeWindow, _parameters.pledgeRefreshWindow + 1, type(uint64).max);
    _parameters.pledgesMargin = bound(_parameters.pledgesMargin, 1, type(uint32).max);
    _parameters.maxNumberOfPledges =
      bound(_parameters.maxNumberOfPledges, _parameters.pledgesMargin + 1, type(uint64).max);
    _arbitratorResolutionWindow = bound(_arbitratorResolutionWindow, 1, type(uint32).max);

    uint256 _maxCumulativePledgeRefreshWindow = _getMaxCumulativePledgeRefreshWindow(
      _parameters.maxNumberOfPledges, _parameters.pledgesMargin, _parameters.pledgeRefreshWindow
    );

    uint256 _minThawingPeriod = _parameters.pledgeWindow + _parameters.disputeWindow + _maxCumulativePledgeRefreshWindow
      + _arbitratorResolutionWindow - 1;

    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_CheckParameters_MinThawingPeriodTooShort.selector);
    eboConfig.setParameters({
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 1,
        minThawingPeriod: _minThawingPeriod,
        pledgeBondSize: 1,
        pledgeWindow: _parameters.pledgeWindow,
        pledgeRefreshWindow: _parameters.pledgeRefreshWindow,
        pledgesMargin: _parameters.pledgesMargin,
        maxNumberOfPledges: _parameters.maxNumberOfPledges,
        disputeWindow: _parameters.disputeWindow
      }),
      _arbitratorResolutionWindow: _arbitratorResolutionWindow
    });
  }

  function test_SetParametersWhenAllThePreconditionsAreMet(
    IEBOStorage.Parameters memory _parameters,
    uint256 _arbitratorResolutionWindow
  ) external givenTheCallerIsTheCouncil {
    _parameters.proposalBondSize = bound(_parameters.proposalBondSize, 1, type(uint256).max);
    _parameters.pledgeBondSize = bound(_parameters.pledgeBondSize, 1, type(uint256).max);
    _parameters.pledgeRefreshWindow = bound(_parameters.pledgeRefreshWindow, 1, type(uint32).max);
    _parameters.pledgeWindow = bound(_parameters.pledgeWindow, _parameters.pledgeRefreshWindow + 1, type(uint64).max);
    _parameters.pledgesMargin = bound(_parameters.pledgesMargin, 1, type(uint32).max);
    _parameters.maxNumberOfPledges =
      bound(_parameters.maxNumberOfPledges, _parameters.pledgesMargin + 1, type(uint64).max);
    _parameters.disputeWindow = bound(_parameters.disputeWindow, 1, type(uint32).max);
    _arbitratorResolutionWindow = bound(_arbitratorResolutionWindow, 1, type(uint32).max);

    uint256 _maxCumulativePledgeRefreshWindow = _getMaxCumulativePledgeRefreshWindow(
      _parameters.maxNumberOfPledges, _parameters.pledgesMargin, _parameters.pledgeRefreshWindow
    );

    _parameters.minThawingPeriod = bound(
      _parameters.minThawingPeriod,
      _parameters.pledgeWindow + _parameters.disputeWindow + _maxCumulativePledgeRefreshWindow
        + _arbitratorResolutionWindow,
      type(uint128).max
    );

    uint256 _expectedSnapshotId = eboConfig.parametersSnapshotId() + 1;

    // It should emit the ParametersSet event
    vm.expectEmit();
    emit IEBOConfig.ParametersSet(_parameters, _expectedSnapshotId, _arbitratorResolutionWindow);

    eboConfig.setParameters({_parameters: _parameters, _arbitratorResolutionWindow: _arbitratorResolutionWindow});

    IEBOStorage.Parameters memory _queriedParameters;

    (
      _queriedParameters.proposalBondSize,
      _queriedParameters.minThawingPeriod,
      _queriedParameters.pledgeBondSize,
      _queriedParameters.pledgeWindow,
      _queriedParameters.pledgeRefreshWindow,
      _queriedParameters.pledgesMargin,
      _queriedParameters.maxNumberOfPledges,
      _queriedParameters.disputeWindow
    ) = eboConfig.parametersSnapshots(_expectedSnapshotId);

    // It should set the dispute parameters and increment snapshotId
    assertEq(eboConfig.parametersSnapshotId(), _expectedSnapshotId);
    assertEq(_queriedParameters.proposalBondSize, _parameters.proposalBondSize);
    assertEq(_queriedParameters.minThawingPeriod, _parameters.minThawingPeriod);
    assertEq(_queriedParameters.pledgeBondSize, _parameters.pledgeBondSize);
    assertEq(_queriedParameters.pledgeWindow, _parameters.pledgeWindow);
    assertEq(_queriedParameters.pledgeRefreshWindow, _parameters.pledgeRefreshWindow);
    assertEq(_queriedParameters.pledgesMargin, _parameters.pledgesMargin);
    assertEq(_queriedParameters.maxNumberOfPledges, _parameters.maxNumberOfPledges);
    assertEq(_queriedParameters.disputeWindow, _parameters.disputeWindow);
  }

  function test_AddChainIdsRevertWhen_TheCallerIsNotTheCouncil() external {
    // When the caller is not the council
    vm.prank(notProtocolActor);

    // It should revert
    vm.expectRevert(IAccessManager.AccessManager_OnlyCouncil_NotCouncil.selector);
    eboConfig.addChainIds(new string[](0));
  }

  function test_AddChainIdsRevertWhen_TheChainIdIsAlreadyAdded(string memory _chainId)
    external
    givenTheCallerIsTheCouncil
  {
    // When the chain id is already added
    string[] memory _chainIds = new string[](1);
    _chainIds[0] = _chainId;

    eboConfig.addChainIds(_chainIds);

    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_AddChainIds_ChainIdAlreadyAdded.selector);
    eboConfig.addChainIds(_chainIds);
  }

  function test_AddChainIdsWhenTheChainIdIsNotAdded(string memory _chainId) external givenTheCallerIsTheCouncil {
    // When the chain id is not added
    string[] memory _chainIds = new string[](1);
    _chainIds[0] = _chainId;

    // It should emit the ChainIdAdded event
    vm.expectEmit();
    emit IEBOConfig.ChainIdAdded(_chainId);

    eboConfig.addChainIds(_chainIds);

    // It should set the chain id as allowed
    assertEq(eboConfig.chainIdsAllowed(_chainId), true);
  }

  function test_RemoveChainIdsRevertWhen_TheCallerIsNotTheCouncil() external {
    // When the caller is not the council
    vm.prank(notProtocolActor);

    // It should revert
    vm.expectRevert(IAccessManager.AccessManager_OnlyCouncil_NotCouncil.selector);
    eboConfig.removeChainIds(new string[](0));
  }

  function test_RemoveChainIdsRevertWhen_TheChainIdIsNotAdded(string memory _chainId)
    external
    givenTheCallerIsTheCouncil
  {
    // When the chain id is not added
    string[] memory _chainIds = new string[](1);
    _chainIds[0] = _chainId;

    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_RemoveChainIds_ChainIdNotAdded.selector);
    eboConfig.removeChainIds(_chainIds);
  }

  function test_RemoveChainIdsWhenTheChainIdIsAdded(string memory _chainId) external givenTheCallerIsTheCouncil {
    // When the chain id is added
    string[] memory _chainIds = new string[](1);
    _chainIds[0] = _chainId;

    eboConfig.addChainIds(_chainIds);

    // It should emit the ChainIdRemoved event
    vm.expectEmit();
    emit IEBOConfig.ChainIdRemoved(_chainId);

    eboConfig.removeChainIds(_chainIds);

    // It should set the chain id as not allowed
    assertEq(eboConfig.chainIdsAllowed(_chainId), false);
  }

  /**
   * @notice Returns the ceiling of the division of two numbers
   * @param _a The dividend
   * @param _b The divisor
   * @return _result The ceiling of the division
   */
  function _ceilDiv(uint256 _a, uint256 _b) internal pure returns (uint256 _result) {
    _result = (_a + _b - 1) / _b;
  }

  /**
   * @notice Returns the maximum cumulative pledge refresh window
   * @param _maxNumberOfPledges The maximum number of pledges
   * @param _pledgesMargin The pledges margin
   * @param _pledgeRefreshWindow The pledge refresh window
   * @return _maxCumulativePledgeRefreshWindow The maximum cumulative pledge refresh window
   */
  function _getMaxCumulativePledgeRefreshWindow(
    uint256 _maxNumberOfPledges,
    uint256 _pledgesMargin,
    uint256 _pledgeRefreshWindow
  ) internal pure returns (uint256 _maxCumulativePledgeRefreshWindow) {
    uint256 _maxPledgeRefreshes = _ceilDiv(_maxNumberOfPledges, _pledgesMargin);
    _maxCumulativePledgeRefreshWindow = _maxPledgeRefreshes * _pledgeRefreshWindow;
  }
}

contract EBOConfigForTest is EBOConfig, StorageHelper {}
