// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {
  EBOConfig, IEBOConfig, IEBOStorage, IERC20, IEpochManager, IHorizonStaking
} from 'contracts/modules/EBOConfig.sol';

import {IAccessManager} from 'interfaces/common/IAccessManager.sol';

import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

import {Helpers} from 'test/utils/Helpers.t.sol';

contract EBOConfigUnit is Helpers {
  /// Contracts
  EBOConfigForTest public eboConfig;

  /// Events
  event ArbitratorSet(address indexed _arbitrator);
  event PendingCouncilSet(address indexed _pendingCouncil);
  event CouncilConfirmed(address indexed _council);
  event GRTSet(IERC20 indexed _grt);
  event HorizonStakingSet(IHorizonStaking indexed _horizonStaking);
  event EpochManagerSet(IEpochManager indexed _epochManager);
  event ParametersSet(
    IEBOStorage.Parameters _parameters, uint256 indexed _parametersSnapshotId, uint256 _arbitratorResolutionWindow
  );
  event StartEpochSet(uint256 _startEpoch);
  event ChainIdAdded(string indexed _chainId);
  event ChainIdRemoved(string indexed _chainId);

  /// Variables
  mapping(bytes32 _encodedChainId => bool _allowed) internal _chainIdsAllowedForTest;

  function setUp() public override {
    super.setUp();
    eboConfig = new EBOConfigForTest();

    eboConfig.setCouncilForTest(council);
    eboConfig.setArbitratorForTest(arbitrator);
    eboConfig.setPendingCouncilForTest(pendingCouncil);
  }

  /**
   * @notice Tests revert when caller is not council
   */
  function test_SetArbitratorRevertWhen_CallerIsNotCouncil() external {
    vm.expectRevert(IAccessManager.AccessManager_OnlyCouncil.selector);
    eboConfig.setArbitrator(arbitrator);
  }

  /**
   * @notice Tests that the arbitrator can be set
   */
  function test_SetArbitratorWhenCalledSetArbitrator(address _newArbitrator) external {
    vm.assume(_newArbitrator != arbitrator);

    vm.expectEmit();
    emit ArbitratorSet(_newArbitrator);

    vm.prank(council);
    eboConfig.setArbitrator(_newArbitrator);

    assertEq(eboConfig.arbitrator(), _newArbitrator);
  }

  /**
   * @notice Tests revert when caller is not council
   */
  function test_SetPendingCouncilRevertWhen_CallerIsNotCouncil() external {
    vm.expectRevert(IAccessManager.AccessManager_OnlyCouncil.selector);
    eboConfig.setPendingCouncil(pendingCouncil);
  }

  /**
   * @notice Tests that the pending council can be set
   * @param _newPendingCouncil The new pending council
   */
  function test_SetPendingCouncilWhenCalledSetPendingCouncil(address _newPendingCouncil) external {
    vm.assume(_newPendingCouncil != pendingCouncil);

    vm.expectEmit();
    emit PendingCouncilSet(_newPendingCouncil);

    vm.prank(council);
    eboConfig.setPendingCouncil(_newPendingCouncil);

    assertEq(eboConfig.pendingCouncil(), _newPendingCouncil);
  }

  /**
   * @notice Tests revert when caller is not pending council
   */
  function test_ConfirmCouncilRevertWhen_CallerIsNotPendingCouncil() external {
    vm.expectRevert(IAccessManager.AccessManager_OnlyPendingCouncil.selector);
    eboConfig.confirmCouncil();
  }

  /**
   * @notice Tests that the council can be confirmed
   */
  function test_ConfirmCouncilWhenCalledConfirmCouncil() external {
    vm.expectEmit();
    emit CouncilConfirmed(pendingCouncil);

    vm.prank(pendingCouncil);
    eboConfig.confirmCouncil();

    assertEq(eboConfig.council(), pendingCouncil);
    assertNotEq(eboConfig.pendingCouncil(), pendingCouncil);
  }

  /**
   * @notice Tests revert when caller is not arbitrator
   * @param _newGRT The new GRT
   */
  function test_SetGRTRevertWhen_CallerIsNotArbitrator(IERC20 _newGRT) external {
    vm.expectRevert(IAccessManager.AccessManager_OnlyArbitrator.selector);
    eboConfig.setGRT(_newGRT);
  }

  /**
   * @notice Tests that the GRT can be set
   * @param _newGRT The new GRT
   */
  function test_SetGRTWhenCalledSetGRT(IERC20 _newGRT) external {
    vm.expectEmit();
    emit GRTSet(_newGRT);

    vm.prank(arbitrator);
    eboConfig.setGRT(_newGRT);

    assertEq(address(eboConfig.grt()), address(_newGRT));
  }

  /**
   * @notice Tests revert when caller is not arbitrator
   * @param _newHorizonStaking The new horizon staking
   */
  function test_SetHorizonStakingRevertWhen_CallerIsNotArbitrator(IHorizonStaking _newHorizonStaking) external {
    vm.expectRevert(IAccessManager.AccessManager_OnlyArbitrator.selector);
    eboConfig.setHorizonStaking(_newHorizonStaking);
  }

  /**
   * @notice Tests that the horizon staking can be set
   * @param _newHorizonStaking The new horizon staking
   */
  function test_SetHorizonStakingWhenCalledSetHorizonStaking(IHorizonStaking _newHorizonStaking) external {
    vm.expectEmit();
    emit HorizonStakingSet(_newHorizonStaking);

    vm.prank(arbitrator);
    eboConfig.setHorizonStaking(_newHorizonStaking);

    assertEq(address(eboConfig.horizonStaking()), address(_newHorizonStaking));
  }

  /**
   * @notice Tests revert when caller is not arbitrator
   * @param _newEpochManager The new epoch manager
   */
  function test_SetEpochManagerRevertWhen_CallerIsNotArbitrator(IEpochManager _newEpochManager) external {
    vm.expectRevert(IAccessManager.AccessManager_OnlyArbitrator.selector);
    eboConfig.setEpochManager(_newEpochManager);
  }

  /**
   * @notice Tests that the epoch manager can be set
   * @param _newEpochManager The new epoch manager
   */
  function test_SetEpochManagerWhenCalledSetEpochManager(IEpochManager _newEpochManager) external {
    vm.expectEmit();
    emit EpochManagerSet(_newEpochManager);

    vm.prank(arbitrator);
    eboConfig.setEpochManager(_newEpochManager);

    assertEq(address(eboConfig.epochManager()), address(_newEpochManager));
  }

  /**
   * @notice Tests revert when caller is not arbitrator
   */
  function test_SetParametersRevertWhen_CallerIsNotArbitrator() external {
    vm.expectRevert(IAccessManager.AccessManager_OnlyArbitrator.selector);
    eboConfig.setParameters(IEBOStorage.Parameters(0, 0, 0, 0, 0, 0, 0, 0), 0);
  }

  /**
   * @notice Tests revert when proposal bond size is zero
   */
  function test_SetParametersRevertWhen_ProposalBondSizeIsZero() external {
    vm.expectRevert(IEBOConfig.EBOConfig_SetParameters_ParametersCannotBeZero.selector);
    vm.prank(arbitrator);
    eboConfig.setParameters(IEBOStorage.Parameters(0, 1, 1, 1, 1, 1, 1, 1), 1);
  }

  /**
   * @notice Tests revert when min thawing period is zero
   */
  function test_SetParametersRevertWhen_MinThawingPeriodIsZero() external {
    vm.expectRevert(IEBOConfig.EBOConfig_SetParameters_ParametersCannotBeZero.selector);
    vm.prank(arbitrator);
    eboConfig.setParameters(IEBOStorage.Parameters(1, 0, 1, 1, 1, 1, 1, 1), 1);
  }

  /**
   * @notice Tests revert when pledge bond size is zero
   */
  function test_SetParametersRevertWhen_PledgeBondSizeIsZero() external {
    vm.expectRevert(IEBOConfig.EBOConfig_SetParameters_ParametersCannotBeZero.selector);
    vm.prank(arbitrator);
    eboConfig.setParameters(IEBOStorage.Parameters(1, 1, 0, 1, 1, 1, 1, 1), 1);
  }

  /**
   * @notice Tests revert when pledge refresh window is zero
   */
  function test_SetParametersRevertWhen_PledgeRefreshWindowIsZero() external {
    vm.expectRevert(IEBOConfig.EBOConfig_SetParameters_ParametersCannotBeZero.selector);
    vm.prank(arbitrator);
    eboConfig.setParameters(IEBOStorage.Parameters(1, 1, 1, 1, 0, 1, 1, 1), 1);
  }

  /**
   * @notice Tests revert when pledge call margin is zero
   */
  function test_SetParametersRevertWhen_PledgesMarginIsZero() external {
    vm.expectRevert(IEBOConfig.EBOConfig_SetParameters_ParametersCannotBeZero.selector);
    vm.prank(arbitrator);
    eboConfig.setParameters(IEBOStorage.Parameters(1, 1, 1, 1, 1, 0, 1, 1), 1);
  }

  /**
   * @notice Tests revert when dispute window is zero
   */
  function test_SetParametersRevertWhen_DisputeWindowIsZero() external {
    vm.expectRevert(IEBOConfig.EBOConfig_SetParameters_ParametersCannotBeZero.selector);
    vm.prank(arbitrator);
    eboConfig.setParameters(IEBOStorage.Parameters(1, 1, 1, 1, 1, 1, 1, 0), 1);
  }

  /**
   * @notice Tests revert when arbitrator resolution window is zero
   */
  function test_SetParametersRevertWhen_ArbitratorResolutionWindowIsZero() external {
    vm.expectRevert(IEBOConfig.EBOConfig_SetParameters_ParametersCannotBeZero.selector);
    vm.prank(arbitrator);
    eboConfig.setParameters(IEBOStorage.Parameters(1, 1, 1, 1, 1, 1, 1, 1), 0);
  }

  /**
   * @notice Tests revert when pledge margin is greater than max number of escalations
   */
  function test_SetParametersRevertWhen_PledgeMarginIsGreaterThanMaxNumberOfPledges(
    uint256 _pledgesMargin,
    uint256 _maxNumberOfPledges
  ) external {
    _maxNumberOfPledges = bound(_maxNumberOfPledges, 1, type(uint32).max);
    _pledgesMargin = bound(_pledgesMargin, _maxNumberOfPledges + 1, type(uint64).max);

    vm.expectRevert(IEBOConfig.EBOConfig_SetParameters_PledgeMarginExceedsMaxPledges.selector);
    vm.prank(arbitrator);
    eboConfig.setParameters(IEBOStorage.Parameters(1, 1, 1, 1, 1, _pledgesMargin, _maxNumberOfPledges, 1), 1);
  }

  /**
   * @notice Tests revert when pledge refresh window is greater than escalation window
   */
  function test_SetParametersRevertWhen_PledgeRefreshWindowIsGreaterThanPledgeWindow(
    uint256 _pledgeRefreshWindow,
    uint256 _pledgeWindow
  ) external {
    _pledgeWindow = bound(_pledgeWindow, 1, type(uint32).max);
    _pledgeRefreshWindow = bound(_pledgeRefreshWindow, _pledgeWindow + 1, type(uint64).max);

    vm.expectRevert(IEBOConfig.EBOConfig_SetParameters_PledgeRefreshWindowExceedsPledgeWindow.selector);
    vm.prank(arbitrator);
    eboConfig.setParameters(IEBOStorage.Parameters(1, 1, 1, _pledgeWindow, _pledgeRefreshWindow, 1, 1, 1), 1);
  }

  /**
   * @notice Tests revert when min thawing period is too short
   * @param _disputeWindow The dispute window
   * @param _pledgeRefreshWindow The pledge refresh window
   * @param _maxNumberOfPledges The max number of escalations
   * @param _pledgesMargin The pledge call margin
   * @param _pledgeWindow The pledge window
   * @param _arbitratorResolutionWindow The arbitrator resolution window
   */
  function test_SetParametersRevertWhen_MinThawingPeriodIsTooShort(
    uint256 _disputeWindow,
    uint256 _pledgeRefreshWindow,
    uint256 _maxNumberOfPledges,
    uint256 _pledgesMargin,
    uint256 _pledgeWindow,
    uint256 _arbitratorResolutionWindow
  ) external {
    _disputeWindow = bound(_disputeWindow, 1, type(uint32).max);
    _pledgeRefreshWindow = bound(_pledgeRefreshWindow, 1, type(uint32).max);
    _pledgeWindow = bound(_pledgeWindow, _pledgeRefreshWindow + 1, type(uint64).max);
    _pledgesMargin = bound(_pledgesMargin, 1, type(uint32).max);
    _maxNumberOfPledges = bound(_maxNumberOfPledges, _pledgesMargin + 1, type(uint64).max);
    _arbitratorResolutionWindow = bound(_arbitratorResolutionWindow, 1, type(uint32).max);

    uint256 _maxPledgeCalls = 1 + _ceilDiv(_maxNumberOfPledges, _pledgesMargin);
    uint256 _maxExtensionWindow = _maxPledgeCalls * _pledgeRefreshWindow;

    uint256 _minThawingPeriod = _pledgeWindow + _disputeWindow + _maxExtensionWindow + _arbitratorResolutionWindow - 1;

    vm.expectRevert(IEBOConfig.EBOConfig_SetParameters_MinThawingPeriodTooShort.selector);
    vm.prank(arbitrator);
    eboConfig.setParameters(
      IEBOStorage.Parameters(
        1,
        _minThawingPeriod,
        1,
        _pledgeWindow,
        _pledgeRefreshWindow,
        _pledgesMargin,
        _maxNumberOfPledges,
        _disputeWindow
      ),
      _arbitratorResolutionWindow
    );
  }

  /**
   * @notice Tests that the parameters can be set
   * @param _newProposalBond The new proposal bond
   * @param _newMinThawingPeriod The new min thawing period
   * @param _newPledgeBondSize The new pledge bond size
   * @param _newPledgeWindow The new pledge window
   * @param _newPledgeRefreshWindow The new pledge refresh window
   * @param _newPledgesMargin The new pledges margin
   * @param _newMaxNumberOfPledges The new max number of pledges
   * @param _newDisputeWindow The new dispute window
   */
  function test_SetParametersWhenCalledSetParameters(
    uint256 _newProposalBond,
    uint256 _newMinThawingPeriod,
    uint256 _newPledgeBondSize,
    uint256 _newPledgeWindow,
    uint256 _newPledgeRefreshWindow,
    uint256 _newPledgesMargin,
    uint256 _newMaxNumberOfPledges,
    uint256 _newDisputeWindow,
    uint256 _newArbitratorResolutionWindow
  ) external {
    _newProposalBond = bound(_newProposalBond, 1, type(uint256).max);
    _newPledgeBondSize = bound(_newPledgeBondSize, 1, type(uint256).max);
    _newPledgeRefreshWindow = bound(_newPledgeRefreshWindow, 1, type(uint32).max);
    _newPledgeWindow = bound(_newPledgeWindow, _newPledgeRefreshWindow + 1, type(uint64).max);
    _newPledgesMargin = bound(_newPledgesMargin, 1, type(uint32).max);
    _newMaxNumberOfPledges = bound(_newMaxNumberOfPledges, _newPledgesMargin + 1, type(uint64).max);
    _newDisputeWindow = bound(_newDisputeWindow, 1, type(uint32).max);
    _newArbitratorResolutionWindow = bound(_newArbitratorResolutionWindow, 1, type(uint32).max);

    uint256 _maxPledgeCalls = 1 + _ceilDiv(_newMaxNumberOfPledges, _newPledgesMargin);
    uint256 _maxExtensionWindow = _maxPledgeCalls * _newPledgeRefreshWindow;

    _newMinThawingPeriod = bound(
      _newMinThawingPeriod,
      _newPledgeWindow + _newDisputeWindow + _maxExtensionWindow + _newArbitratorResolutionWindow,
      type(uint128).max
    );

    IEBOStorage.Parameters memory _newParameters = IEBOStorage.Parameters(
      _newProposalBond,
      _newMinThawingPeriod,
      _newPledgeBondSize,
      _newPledgeWindow,
      _newPledgeRefreshWindow,
      _newPledgesMargin,
      _newMaxNumberOfPledges,
      _newDisputeWindow
    );

    uint256 _expectedSnapshotId = eboConfig.parametersSnapshotId() + 1;

    vm.expectEmit();
    emit ParametersSet(_newParameters, _expectedSnapshotId, _newArbitratorResolutionWindow);

    vm.prank(arbitrator);
    eboConfig.setParameters(_newParameters, _newArbitratorResolutionWindow);

    assertEq(eboConfig.parametersSnapshotId(), _expectedSnapshotId);
  }

  /**
   * @notice Tests revert when caller is not arbitrator
   */
  function test_SetStartEpochRevertWhen_CallerIsNotArbitrator(uint256 _newStartEpoch) external {
    vm.expectRevert(IAccessManager.AccessManager_OnlyArbitrator.selector);
    eboConfig.setStartEpoch(_newStartEpoch);
  }

  /**
   * @notice Tests revert when start epoch is set backward
   * @param _oldStartEpoch The old start epoch
   * @param _newStartEpoch The new start epoch
   */
  function test_SetStartEpochRevertWhen_StartEpochIsSetBackward(
    uint256 _oldStartEpoch,
    uint256 _newStartEpoch
  ) external {
    _oldStartEpoch = bound(_oldStartEpoch, 1, type(uint32).max);
    _newStartEpoch = bound(_newStartEpoch, 0, _oldStartEpoch - 1);

    eboConfig.setStartEpochForTest(_oldStartEpoch);

    vm.expectRevert(IEBOConfig.EBOConfig_SetStartEpoch_CannotBeSetBackwards.selector);

    vm.prank(arbitrator);
    eboConfig.setStartEpoch(_newStartEpoch);
  }

  /**
   * @notice Tests that the start epoch can be set
   * @param _newStartEpoch The new start epoch
   */
  function test_SetStartEpochWhenCalledSetStartEpoch(uint256 _newStartEpoch) external {
    _newStartEpoch = bound(_newStartEpoch, 1, type(uint32).max);
    vm.expectEmit();
    emit StartEpochSet(_newStartEpoch);

    vm.prank(arbitrator);
    eboConfig.setStartEpoch(_newStartEpoch);

    assertEq(eboConfig.startEpoch(), _newStartEpoch);
  }

  /**
   * @notice Tests revert when caller is not arbitrator
   */
  function test_AddChainIdsRevertWhen_CallerIsNotArbitrator() external {
    vm.expectRevert(IAccessManager.AccessManager_OnlyArbitrator.selector);
    eboConfig.addChainIds(new string[](0));
  }

  /**
   * @notice Tests that the chain IDs can be added
   * @param _chainIds The chain IDs
   */
  function test_AddChainIdsWhenCalledAddChainIds(string[] memory _chainIds) external {
    vm.assume(_chainIds.length > 0 && _chainIds.length <= 30);
    bytes32 _encodedChainId;
    for (uint256 _i; _i < _chainIds.length; _i++) {
      _encodedChainId = keccak256(abi.encode(_chainIds[_i]));
      if (_chainIdsAllowedForTest[_encodedChainId] == false) {
        vm.expectEmit();
        emit ChainIdAdded(_chainIds[_i]);

        _chainIdsAllowedForTest[_encodedChainId] = true;
      }
    }

    vm.prank(arbitrator);
    eboConfig.addChainIds(_chainIds);
  }

  /**
   * @notice Tests revert when caller is not arbitrator
   */
  function test_RemoveChainIdsRevertWhen_CallerIsNotArbitrator() external {
    vm.expectRevert(IAccessManager.AccessManager_OnlyArbitrator.selector);
    eboConfig.removeChainIds(new string[](0));
  }

  /**
   * @notice Tests that the chain IDs can be removed
   * @param _chainIds The chain IDs
   */
  function test_RemoveChainIdsWhenCalledRemoveChainIds(string[] memory _chainIds) external {
    vm.assume(_chainIds.length > 0 && _chainIds.length <= 30);

    eboConfig.setChainIdsAllowedForTest(_chainIds);

    bytes32 _encodedChainId;
    for (uint256 _i; _i < _chainIds.length; _i++) {
      _encodedChainId = keccak256(abi.encode(_chainIds[_i]));

      if (!_chainIdsAllowedForTest[_encodedChainId]) {
        _chainIdsAllowedForTest[_encodedChainId] = true;
        vm.expectEmit();
        emit ChainIdRemoved(_chainIds[_i]);
      }
    }

    vm.prank(arbitrator);
    eboConfig.removeChainIds(_chainIds);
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
}

contract EBOConfigForTest is EBOConfig, StorageHelper {}
