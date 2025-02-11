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
  event ParametersSnapshotSet(IEBOStorage.Parameters _parameters, uint256 _eboParametersNonce);
  event StartEpochSet(uint256 _startEpoch);
  event MinThawingPeriodSet(uint64 _minThawingPeriod);
  event ChainIdAdded(string indexed _chainId);
  event ChainIdRemoved(string indexed _chainId);
  event ModuleSet(bytes32 _moduleTypeHash, address _module);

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
    eboConfig.setParametersSnapshot(IEBOStorage.Parameters(0, 0, 0, 0, 0, 0, 0, 0, 0));
  }

  /**
   * @notice Tests that the parameters can be set
   * @param _newProposalBond The new proposal bond
   * @param _newMinThawingPeriod The new min thawing period
   * @param _newPledgeBondSize The new pledge bond size
   * @param _newEscalationWindow The new escalation window
   * @param _newPledgeRefreshWindow The new pledge refresh window
   * @param _newPledgeCallMargin The new pledge call margin
   * @param _newMaxNumberOfEscalations The new max number of escalations
   * @param _newEscalationDeadline The new escalation deadline
   * @param _newDisputeWindow The new dispute window
   */
  function test_SetParametersWhenCalledSetParameters(
    uint256 _newProposalBond,
    uint256 _newMinThawingPeriod,
    uint256 _newPledgeBondSize,
    uint256 _newEscalationWindow,
    uint256 _newPledgeRefreshWindow,
    uint256 _newPledgeCallMargin,
    uint256 _newMaxNumberOfEscalations,
    uint256 _newEscalationDeadline,
    uint256 _newDisputeWindow
  ) external {
    _newProposalBond = bound(_newProposalBond, 0, type(uint256).max);
    _newMinThawingPeriod = bound(_newMinThawingPeriod, 0, type(uint256).max);
    _newPledgeBondSize = bound(_newPledgeBondSize, 0, type(uint256).max);
    _newEscalationWindow = bound(_newEscalationWindow, 0, type(uint256).max);
    _newPledgeRefreshWindow = bound(_newPledgeRefreshWindow, 0, type(uint256).max);
    _newMaxNumberOfEscalations = bound(_newMaxNumberOfEscalations, 0, type(uint256).max);
    _newEscalationDeadline = bound(_newEscalationDeadline, 0, type(uint256).max);
    _newDisputeWindow = bound(_newDisputeWindow, 0, type(uint256).max);
    _newPledgeCallMargin = bound(_newPledgeCallMargin, 0, type(uint256).max);
    IEBOStorage.Parameters memory _newParameters = IEBOStorage.Parameters(
      _newProposalBond,
      _newMinThawingPeriod,
      _newPledgeBondSize,
      _newEscalationWindow,
      _newPledgeRefreshWindow,
      _newPledgeCallMargin,
      _newMaxNumberOfEscalations,
      _newEscalationDeadline,
      _newDisputeWindow
    );

    uint256 _expectedNonce = eboConfig.eboParametersNonce() + 1;

    vm.expectEmit();
    emit ParametersSnapshotSet(_newParameters, _expectedNonce);

    vm.prank(arbitrator);
    eboConfig.setParametersSnapshot(_newParameters);

    assertEq(eboConfig.eboParametersNonce(), _expectedNonce);
  }

  /**
   * @notice Tests revert when caller is not arbitrator
   */
  function test_SetStartEpochRevertWhen_CallerIsNotArbitrator(uint256 _newStartEpoch) external {
    vm.expectRevert(IAccessManager.AccessManager_OnlyArbitrator.selector);
    eboConfig.setStartEpoch(_newStartEpoch);
  }

  /**
   * @notice Tests that the start epoch can be set
   * @param _newStartEpoch The new start epoch
   */
  function test_SetStartEpochWhenCalledSetStartEpoch(uint256 _newStartEpoch) external {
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

  /// Set Module Function

  /**
   * @notice Tests revert when caller is not arbitrator
   * @param _moduleTypeHash The type hash of the module
   * @param _module The address of the module
   * @param _caller The caller
   */
  function test_SetModuleRevertWhen_CallerIsNotArbitrator(
    bytes32 _moduleTypeHash,
    address _module,
    address _caller
  ) external {
    _caller = _boundNotEq(_caller, arbitrator);
    // It should revert
    vm.expectRevert(IAccessManager.AccessManager_OnlyArbitrator.selector);

    vm.prank(_caller);
    eboConfig.setModule(_moduleTypeHash, _module);
  }

  /**
   * @notice Tests revert when the module is already set
   * @param _moduleTypeHash The type hash of the module
   * @param _module The address of the module
   */
  function test_SetModuleRevertWhen_ModuleIsAlreadySet(bytes32 _moduleTypeHash, address _module) external {
    _module = _excludingAddressZero(_module);
    vm.prank(arbitrator);
    eboConfig.setModule(_moduleTypeHash, _module);

    // It should revert
    vm.expectRevert(IEBOConfig.EBOConfig_SetModule_AlreadySet.selector);

    vm.prank(arbitrator);
    eboConfig.setModule(_moduleTypeHash, _module);
  }

  /**
   * @notice Tests that the module can be set by the arbitrator
   * @param _moduleTypeHash The type hash of the module
   * @param _module The address of the module
   */
  function test_SetModuleWhenCalledSetModule(bytes32 _moduleTypeHash, address _module) external {
    _module = _excludingAddressZero(_module);
    // It should emit ModuleSet
    vm.expectEmit();
    emit ModuleSet(_moduleTypeHash, _module);

    vm.prank(arbitrator);
    eboConfig.setModule(_moduleTypeHash, _module);

    // It should set the module
    assertEq(eboConfig.modules(_moduleTypeHash), _module);
  }
}

contract EBOConfigForTest is EBOConfig, StorageHelper {}
