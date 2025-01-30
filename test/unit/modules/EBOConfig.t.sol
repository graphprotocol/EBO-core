// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EBOConfig, IEBOStorage, IERC20, IEpochManager, IHorizonStaking} from 'contracts/modules/EBOConfig.sol';

import {IAccessManager} from 'interfaces/common/IAccessManager.sol';

import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

import {Helpers} from 'test/utils/Helpers.t.sol';

contract EBOConfigTest is Helpers {
  /// Contracts
  EBOConfigForTest public eboConfig;

  /// Events
  event ArbitratorSet(address indexed _arbitrator);
  event PendingCouncilSet(address indexed _pendingCouncil);
  event CouncilConfirmed(address indexed _council);
  event GRTSet(IERC20 indexed _grt);
  event HorizonStakingSet(IHorizonStaking indexed _horizonStaking);
  event EpochManagerSet(IEpochManager indexed _epochManager);
  event DisputeParametersSet(IEBOStorage.DisputeParameters _disputeParameters);
  event ProposalBondSet(uint256 _proposalBond);
  event StartEpochSet(uint256 _startEpoch);
  event MinThawingPeriodSet(uint64 _minThawingPeriod);
  event MaxUsersToCheckSet(uint128 _maxUsersToCheck);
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
   * @param _newDisputeParameters The new dispute parameters
   */
  function test_SetDisputeParametersRevertWhen_CallerIsNotArbitrator(
    IEBOStorage.DisputeParameters calldata _newDisputeParameters
  ) external {
    vm.expectRevert(IAccessManager.AccessManager_OnlyArbitrator.selector);
    eboConfig.setDisputeParameters(_newDisputeParameters);
  }

  /**
   * @notice Tests that the dispute parameters can be set
   * @param _newDisputeParameters The new dispute parameters
   */
  function test_SetDisputeParametersWhenCalledSetDisputeParameters(
    IEBOStorage.DisputeParameters calldata _newDisputeParameters
  ) external {
    vm.expectEmit();
    emit DisputeParametersSet(_newDisputeParameters);

    vm.prank(arbitrator);
    eboConfig.setDisputeParameters(_newDisputeParameters);

    (
      uint256 _disputePledgeBondSize,
      uint256 _disputeEscalationWindow,
      uint256 _disputeTyingBuffer,
      uint256 _disputeMaxNumberOfEscalations,
      uint256 _disputeEscalationDeadline,
      uint256 _disputeDisputeWindow
    ) = eboConfig.disputeParameters();

    assertEq(_disputePledgeBondSize, _newDisputeParameters.pledgeBondSize);
    assertEq(_disputeEscalationWindow, _newDisputeParameters.escalationWindow);
    assertEq(_disputeTyingBuffer, _newDisputeParameters.tyingBuffer);
    assertEq(_disputeMaxNumberOfEscalations, _newDisputeParameters.maxNumberOfEscalations);
    assertEq(_disputeEscalationDeadline, _newDisputeParameters.escalationDeadline);
    assertEq(_disputeDisputeWindow, _newDisputeParameters.disputeWindow);
  }

  /**
   * @notice Tests revert when caller is not arbitrator
   */
  function test_SetProposalBondRevertWhen_CallerIsNotArbitrator(uint256 _newProposalBond) external {
    vm.expectRevert(IAccessManager.AccessManager_OnlyArbitrator.selector);
    eboConfig.setProposalBond(_newProposalBond);
  }

  /**
   * @notice Tests that the proposal bond can be set
   * @param _newProposalBond The new proposal bond
   */
  function test_SetProposalBondWhenCalledSetProposalBond(uint256 _newProposalBond) external {
    vm.expectEmit();
    emit ProposalBondSet(_newProposalBond);

    vm.prank(arbitrator);
    eboConfig.setProposalBond(_newProposalBond);

    assertEq(eboConfig.proposalBond(), _newProposalBond);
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
  function test_SetMinThawingPeriodRevertWhen_CallerIsNotArbitrator(uint64 _newMinThawingPeriod) external {
    vm.expectRevert(IAccessManager.AccessManager_OnlyArbitrator.selector);
    eboConfig.setMinThawingPeriod(_newMinThawingPeriod);
  }

  /**
   * @notice Tests that the min thawing period can be set
   * @param _newMinThawingPeriod The new min thawing period
   */
  function test_SetMinThawingPeriodWhenCalledSetMinThawingPeriod(uint64 _newMinThawingPeriod) external {
    vm.expectEmit();
    emit MinThawingPeriodSet(_newMinThawingPeriod);

    vm.prank(arbitrator);
    eboConfig.setMinThawingPeriod(_newMinThawingPeriod);

    assertEq(eboConfig.minThawingPeriod(), _newMinThawingPeriod);
  }

  /**
   * @notice Tests revert when caller is not arbitrator
   */
  function test_SetMaxUsersToCheckRevertWhen_CallerIsNotArbitrator(uint128 _newMaxUsersToCheck) external {
    vm.expectRevert(IAccessManager.AccessManager_OnlyArbitrator.selector);
    eboConfig.setMaxUsersToCheck(_newMaxUsersToCheck);
  }

  /**
   * @notice Tests that the max users to check can be set
   * @param _newMaxUsersToCheck The new max users to check
   */
  function test_SetMaxUsersToCheckWhenCalledSetMaxUsersToCheck(uint128 _newMaxUsersToCheck) external {
    vm.expectEmit();
    emit MaxUsersToCheckSet(_newMaxUsersToCheck);

    vm.prank(arbitrator);
    eboConfig.setMaxUsersToCheck(_newMaxUsersToCheck);

    assertEq(eboConfig.maxUsersToCheck(), _newMaxUsersToCheck);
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

    eboConfig.setChainIdsForTest(_chainIds);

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
}

contract EBOConfigForTest is EBOConfig, StorageHelper {}
