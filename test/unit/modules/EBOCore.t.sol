// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EnumerableSet} from '@openzeppelin/contracts/utils/structs/EnumerableSet.sol';

import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

import {EBOCore, IEBOCore} from 'contracts/modules/EBOCore.sol';

import {IAccessManager} from 'interfaces/common/IAccessManager.sol';
import {IEBOStorage, IEpochManager, IHorizonStaking} from 'interfaces/common/IEBOStorage.sol';

import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

import {Helpers} from 'test/utils/Helpers.t.sol';

/**
 * @title EBOCore Unit tests
 */
contract EBOCoreTest is Helpers {
  using EnumerableSet for EnumerableSet.AddressSet;

  /// Contracts
  EBOCoreForTest public eboCore;

  /// EOAs
  address public caller;

  /// Events
  event ProposalCreated(
    uint256 indexed _proposalId,
    uint256 indexed _epoch,
    string indexed _chainId,
    uint256 _blockNumber,
    address _serviceProvider
  );
  event ProposalDisputed(uint256 indexed _proposalId);
  event DisputeEscalated(uint256 indexed _proposalId);
  event ProposalFinalized(uint256 indexed _proposalId);

  function setUp() public override {
    super.setUp();
    caller = makeAddr('caller');

    eboCore = new EBOCoreForTest();

    eboCore.setEpochManagerForTest(IEpochManager(epochManager));
    eboCore.setHorizonStakingForTest(IHorizonStaking(horizonStaking));
    eboCore.setArbitratorForTest(arbitrator);
  }

  /**
   * @notice Revert when the caller is not a valid operator
   */
  function test_ProposeRevertWhen_CallerIsNotValidOperator() external {
    _mockAndExpect(horizonStaking, abi.encodeWithSelector(IHorizonStaking.isAuthorized.selector), abi.encode(false));
    vm.expectRevert(abi.encodeWithSelector(IAccessManager.AccessManager_OnlyOperator.selector));
    eboCore.propose(0, '', 0, caller);
  }

  /**
   * @notice Revert when the epoch is greater than the current epoch
   * @param _epoch The epoch of the proposal
   */
  function test_ProposeRevertWhen_EpochIsGreaterThanTheCurrent(uint256 _epoch) external {
    _epoch = bound(_epoch, 1, type(uint128).max);

    _mockAndExpect(epochManager, abi.encodeWithSelector(IEpochManager.currentEpoch.selector), abi.encode(0));

    vm.prank(caller);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_InvalidEpoch.selector));
    eboCore.propose(_epoch, '', 0, caller);
  }

  /**
   * @notice Revert when the epoch is lower than the start epoch
   * @param _epoch The epoch of the proposal
   * @param _startEpoch The start epoch to compare against
   */
  function test_ProposeRevertWhen_EpochIsLowerThanTheStartEpoch(uint256 _epoch, uint256 _startEpoch) external {
    _epoch = bound(_epoch, 1, type(uint64).max);
    _startEpoch = bound(_startEpoch, _epoch + 1, type(uint128).max);

    _mockAndExpect(epochManager, abi.encodeWithSelector(IEpochManager.currentEpoch.selector), abi.encode(_epoch));

    eboCore.setStartEpochForTest(_startEpoch);

    vm.prank(caller);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_InvalidEpoch.selector));
    eboCore.propose(_epoch, '', 0, caller);
  }

  /**
   * @notice Revert when the chain is not added
   * @param _epoch The epoch of the proposal
   */
  function test_ProposeRevertWhen_ChainIsNotAdded(uint256 _epoch) external {
    _mockAndExpect(epochManager, abi.encodeWithSelector(IEpochManager.currentEpoch.selector), abi.encode(_epoch));

    vm.prank(caller);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_ChainNotAdded.selector));
    eboCore.propose(_epoch, '', 0, caller);
  }

  /**
   * @notice Revert when the proposal is active
   * @param _epoch The epoch of the proposal
   * @param _chainId The chain of the proposal
   */
  function test_ProposeRevertWhen_ProposalIsActive(uint256 _epoch, string memory _chainId) external {
    _epoch = bound(_epoch, 1, type(uint64).max);

    _mockAndExpect(epochManager, abi.encodeWithSelector(IEpochManager.currentEpoch.selector), abi.encode(_epoch));

    eboCore.setActiveProposalForTest(_epoch, keccak256(abi.encodePacked(_chainId)), 1);
    eboCore.setChainIdsAllowedForTest(_chainId);

    vm.prank(caller);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_ProposalAlreadyActive.selector));
    eboCore.propose(_epoch, _chainId, 0, caller);
  }

  /**
   * @notice When called, it should create and store the proposal
   * @param _epoch The epoch of the proposal
   * @param _chainId The chain of the proposal
   * @param _blockNumber The block number of the proposed chain ID
   * @param _proposalBond The bond of the proposal
   */
  function test_ProposeWhenCalledCreateNewProposal(
    uint256 _epoch,
    string memory _chainId,
    uint256 _blockNumber,
    uint256 _proposalBond
  ) external {
    _epoch = bound(_epoch, 1, type(uint64).max);
    _blockNumber = bound(_blockNumber, 1, type(uint256).max);
    _proposalBond = bound(_proposalBond, 1, type(uint256).max);

    _mockAndExpect(epochManager, abi.encodeWithSelector(IEpochManager.currentEpoch.selector), abi.encode(_epoch));

    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, caller, address(eboCore)),
      abi.encode(IHorizonStaking.Provision(_proposalBond, 0, 0, eboCore.MAX_VERIFIER_CUT(), 0, 0, 0, 0))
    );

    uint256 _proposalId = 1;

    eboCore.setChainIdsAllowedForTest(_chainId);
    eboCore.setProposalBondForTest(_proposalBond);

    vm.expectEmit();
    emit ProposalCreated(_proposalId, _epoch, _chainId, _blockNumber, caller);

    vm.prank(caller);
    eboCore.propose(_epoch, _chainId, _blockNumber, caller);

    (
      uint256 _proposalEpoch,
      string memory _proposalChainId,
      uint256 _proposalBlockNumber,
      address _proposalProposer,
      uint256 _proposalCreatedAt,
      uint256 _proposalProposalBond,
      IEBOStorage.DisputeParameters memory _proposalDisputeParameters,
      IEBOStorage.ProposalStatus _status
    ) = eboCore.proposals(_proposalId);

    assertEq(eboCore.activeProposal(_epoch, keccak256(abi.encodePacked(_chainId))), _proposalId);
    assertEq(_proposalEpoch, _epoch);
    assertEq(_proposalChainId, _chainId);
    assertEq(_proposalBlockNumber, _blockNumber);
    assertEq(_proposalProposer, caller);
    assertEq(_proposalCreatedAt, block.timestamp);
    assertEq(_proposalProposalBond, _proposalBond);
    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.Active));
    assertEq(_proposalDisputeParameters.disputeWindow, 0);
    assertEq(_proposalDisputeParameters.pledgeBondSize, 0);
    assertEq(_proposalDisputeParameters.escalationWindow, 0);
    assertEq(_proposalDisputeParameters.tyingBuffer, 0);
    assertEq(_proposalDisputeParameters.maxNumberOfEscalations, 0);
    assertEq(_proposalDisputeParameters.escalationDeadline, 0);
    assertEq(_proposalDisputeParameters.disputeWindow, 0);
  }

  /**
   * @notice Revert when the caller is not a valid operator
   */
  function test_DisputeRevertWhen_CallerIsNotValidOperator() external {
    _mockAndExpect(horizonStaking, abi.encodeWithSelector(IHorizonStaking.isAuthorized.selector), abi.encode(false));
    vm.expectRevert(abi.encodeWithSelector(IAccessManager.AccessManager_OnlyOperator.selector));
    eboCore.dispute(0, caller);
  }

  /**
   * @notice Revert when the proposal is not active
   * @param _proposalId The id of the proposal
   */
  function test_DisputeRevertWhen_ProposalIsNotActive(uint256 _proposalId) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);

    vm.prank(caller);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_ProposalNotActive.selector));
    eboCore.dispute(_proposalId, caller);
  }

  /**
   * @notice Revert when the proposal is already disputed
   * @param _proposalId The id of the proposal
   */
  function test_DisputeRevertWhen_ProposalIsAlreadyDisputed(uint256 _proposalId) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);

    eboCore.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      caller,
      block.timestamp,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.Active
    );
    eboCore.setDisputeForTest(_proposalId, caller, block.timestamp);

    vm.prank(caller);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_ProposalAlreadyDisputed.selector));
    eboCore.dispute(_proposalId, caller);
  }

  /**
   * @notice Revert when the dispute window is over
   * @param _proposalId The id of the proposal
   */
  function test_DisputeRevertWhen_DisputeWindowIsOver(uint256 _proposalId) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);

    eboCore.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      caller,
      block.timestamp,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.Active
    );

    vm.prank(caller);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_DisputeWindowOver.selector));
    eboCore.dispute(_proposalId, caller);
  }

  /**
   * @notice When called, it should emit ProposalDisputed and create and store the dispute
   * @param _proposalId The id of the proposal
   * @param _disputeWindow The dispute window
   * @param _proposalBond The bond of the proposal
   */
  function test_DisputeWhenCalledDisputeAProposal(
    uint256 _proposalId,
    uint256 _disputeWindow,
    uint256 _proposalBond
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _disputeWindow = bound(_disputeWindow, block.timestamp + 1, type(uint128).max);
    _proposalBond = bound(_proposalBond, 1, type(uint128).max);

    eboCore.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      caller,
      block.timestamp,
      _proposalBond,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, _disputeWindow),
      IEBOStorage.ProposalStatus.Active
    );

    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, caller, address(eboCore)),
      abi.encode(IHorizonStaking.Provision(_proposalBond, 0, 0, eboCore.MAX_VERIFIER_CUT(), 0, 0, 0, 0))
    );

    vm.expectEmit();
    emit ProposalDisputed(_proposalId);

    vm.prank(caller);
    eboCore.dispute(_proposalId, caller);

    (,,,,,,, IEBOStorage.ProposalStatus _proposalStatus) = eboCore.proposals(_proposalId);

    assertEq(eboCore.totalBonded(caller), _proposalBond);
    assertEq(uint8(_proposalStatus), uint8(IEBOStorage.ProposalStatus.Disputed));

    (address _disputeDisputer, uint256 _disputeCreatedAt) = eboCore.disputes(_proposalId);
    assertEq(_disputeDisputer, caller);
    assertEq(_disputeCreatedAt, block.timestamp);

    assertEq(eboCore.activeProposal(0, keccak256(abi.encodePacked(''))), 0);
  }

  /**
   * @notice Revert when the proposal is not disputed
   * @param _proposalId The id of the proposal
   */
  function test_EscalateRevertWhen_ProposalIsNotDisputed(uint256 _proposalId) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);

    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_ProposalNotDisputed.selector));
    eboCore.escalate(_proposalId);
  }

  /**
   * @notice Revert when the proposal cannot be escalated
   * @param _proposalId The id of the proposal
   * @param _escalationDeadline The escalation deadline
   * @param _maxNumberOfEscalations The maximum number of escalations
   */
  function test_EscalateRevertWhen_ProposalCannotBeEscalated(
    uint256 _proposalId,
    uint256 _escalationDeadline,
    uint256 _maxNumberOfEscalations
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _escalationDeadline = bound(_escalationDeadline, block.timestamp + 1, type(uint128).max);
    _maxNumberOfEscalations = bound(_maxNumberOfEscalations, 1, type(uint128).max);

    eboCore.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      caller,
      block.timestamp,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, _maxNumberOfEscalations, _escalationDeadline, 0),
      IEBOStorage.ProposalStatus.Disputed
    );

    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_ProposalCannotBeEscalated.selector));
    eboCore.escalate(_proposalId);
  }

  /**
   * @notice When called, it should emit DisputeEscalated
   * @param _proposalId The id of the proposal
   * @param _escalationDeadline The escalation deadline
   * @param _maxNumberOfEscalations The maximum number of escalations
   */
  function test_EscalateWhenPledgersForAndAgainstAreInATieAndReachTheEscalationDeadline(
    uint256 _proposalId,
    uint256 _escalationDeadline,
    uint256 _maxNumberOfEscalations
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _escalationDeadline = bound(_escalationDeadline, block.timestamp + 1, type(uint128).max);
    _maxNumberOfEscalations = bound(_maxNumberOfEscalations, 1, type(uint128).max);

    eboCore.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      caller,
      block.timestamp,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, _maxNumberOfEscalations, _escalationDeadline, 0),
      IEBOStorage.ProposalStatus.Disputed
    );

    vm.warp(_escalationDeadline);

    vm.expectEmit();
    emit DisputeEscalated(_proposalId);

    eboCore.escalate(_proposalId);
  }

  /**
   * @notice Revert when the caller is not arbitrator
   * @param _proposalId The id of the proposal
   */
  function test_ResolveRevertWhen_CallerIsNotArbitrator(uint256 _proposalId) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);

    vm.expectRevert(abi.encodeWithSelector(IAccessManager.AccessManager_OnlyArbitrator.selector));
    eboCore.resolve(_proposalId, IEBOStorage.ProposalStatus(0));
  }

  /**
   * @notice Revert when the proposal is not escalated
   * @param _proposalId The id of the proposal
   * @param _status The status to resolve the proposal
   */
  function test_ResolveRevertWhen_ProposalIsNotEscalated(uint256 _proposalId, uint8 _status) external {
    _status = uint8(bound(_status, 0, 2));
    _proposalId = bound(_proposalId, 1, type(uint256).max);

    vm.prank(arbitrator);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_ProposalNotEscalated.selector));
    eboCore.resolve(_proposalId, IEBOStorage.ProposalStatus(_status));
  }

  /**
   * @notice Revert when the status is not a valid status
   * @param _proposalId The id of the proposal
   * @param _prevStatus The previous status
   * @param _nextStatus The next status
   */
  function test_ResolveRevertWhen_TheStatusIsNotValid(
    uint256 _proposalId,
    uint8 _prevStatus,
    uint8 _nextStatus
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _prevStatus = 3;
    _nextStatus = uint8(bound(_nextStatus, 0, 2));

    eboCore.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      caller,
      block.timestamp,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus(_prevStatus)
    );

    vm.prank(arbitrator);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_ProposalCannotBeResolved.selector));
    eboCore.resolve(_proposalId, IEBOStorage.ProposalStatus(_nextStatus));
  }

  /**
   * @notice When called, it should resolve the dispute
   * @param _proposalId The id of the proposal
   * @param _prevStatus The previous status
   */
  function test_ResolveWhenCalled(uint256 _proposalId, uint8 _prevStatus) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _prevStatus = 3;

    eboCore.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      caller,
      block.timestamp,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus(_prevStatus)
    );

    vm.prank(arbitrator);
    eboCore.resolve(_proposalId, IEBOStorage.ProposalStatus.NoResolution);
  }

  /**
   * @notice Revert when the proposal is not active
   * @param _proposalId The id of the proposal
   */
  function test_FinalizeRevertWhen_ProposalIsNotActive(uint256 _proposalId) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);

    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_ProposalNotActive.selector));
    eboCore.finalize(_proposalId);
  }

  /**
   * @notice Revert when the dispute window is not over
   * @param _proposalId The id of the proposal
   * @param _disputeWindow The dispute window
   */
  function test_FinalizeRevertWhen_DisputeWindowIsNotOver(uint256 _proposalId, uint256 _disputeWindow) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _disputeWindow = bound(_disputeWindow, block.timestamp + 1, type(uint128).max);

    eboCore.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      caller,
      block.timestamp,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, _disputeWindow),
      IEBOStorage.ProposalStatus.Active
    );

    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_DisputeWindowNotOver.selector));
    eboCore.finalize(_proposalId);
  }

  /**
   * @notice When called, it should emit ProposalFinalized and release the proposer bond
   * @param _proposalId The id of the proposal
   * @param _proposalBond The bond of the proposal
   */
  function test_FinalizeWhenCalledFinalizeAProposal(uint256 _proposalId, uint256 _proposalBond) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _proposalBond = bound(_proposalBond, 1, type(uint128).max);

    eboCore.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      caller,
      block.timestamp,
      _proposalBond,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.Active
    );
    eboCore.setTotalBondedForTest(caller, _proposalBond);
    eboCore.setBondedForProposalForTest(caller, _proposalId, _proposalBond);

    vm.warp(block.timestamp + 1);

    vm.expectEmit();
    emit ProposalFinalized(_proposalId);

    vm.prank(caller);
    eboCore.finalize(_proposalId);

    (,,,,,,, IEBOStorage.ProposalStatus _proposalStatus) = eboCore.proposals(_proposalId);

    assertEq(eboCore.totalBonded(caller), 0);
    assertEq(eboCore.bondedForProposal(caller, _proposalId), 0);
    assertEq(uint8(_proposalStatus), uint8(IEBOStorage.ProposalStatus.Finalized));
  }

  /**
   * @notice Revert when the caller is not arbitrator
   * @param _proposalId The id of the proposal
   */
  function test_ForceDataAvailabilityRevertWhen_CallerIsNotArbitrator(uint256 _proposalId) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);

    vm.expectRevert(abi.encodeWithSelector(IAccessManager.AccessManager_OnlyArbitrator.selector));
    eboCore.forceDataAvailability(_proposalId, 0, '', 0);
  }

  /**
   * @notice Revert when the chain is not added
   * @param _proposalId The id of the proposal
   * @param _chainId The chain ID
   */
  function test_ForceDataAvailabilityRevertWhen_ChainIsNotAdded(uint256 _proposalId, string memory _chainId) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);

    vm.prank(arbitrator);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_ChainNotAdded.selector));
    eboCore.forceDataAvailability(_proposalId, 0, _chainId, 0);
  }

  /**
   * @notice When called, it should emit ProposalFinalized and update proposal data
   * @param _proposalId The id of the proposal
   * @param _oldEpoch The old epoch of the proposal
   * @param _chainId The chain ID of the proposal
   * @param _oldBlockNumber The old block number of the proposed chain ID
   * @param _newEpoch The new epoch of the proposal
   * @param _newBlockNumber The new block number of the proposed chain ID
   */
  function test_ForceDataAvailabilityWhenCalledForceData(
    uint256 _proposalId,
    uint256 _oldEpoch,
    string memory _chainId,
    uint256 _oldBlockNumber,
    uint256 _newEpoch,
    uint256 _newBlockNumber
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _oldEpoch = bound(_oldEpoch, 0, type(uint256).max);
    _oldBlockNumber = bound(_oldBlockNumber, 0, type(uint256).max);
    _newEpoch = bound(_newEpoch, 0, type(uint256).max);
    _newBlockNumber = bound(_newBlockNumber, 0, type(uint256).max);

    eboCore.setProposalForTest(
      _proposalId,
      _oldEpoch,
      _chainId,
      _oldBlockNumber,
      caller,
      block.timestamp,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.Finalized
    );

    eboCore.setChainIdsAllowedForTest(_chainId);

    vm.expectEmit();
    emit ProposalFinalized(_proposalId);

    vm.prank(arbitrator);
    eboCore.forceDataAvailability(_proposalId, _newEpoch, _chainId, _newBlockNumber);

    (
      uint256 _afterEpoch,
      string memory _afterChainId,
      uint256 _afterBlockNumber,
      ,
      ,
      ,
      ,
      IEBOStorage.ProposalStatus _afterStatus
    ) = eboCore.proposals(_proposalId);

    assertEq(_afterEpoch, _newEpoch);
    assertEq(_afterChainId, _chainId);
    assertEq(_afterBlockNumber, _newBlockNumber);
    assertEq(uint8(_afterStatus), uint8(IEBOStorage.ProposalStatus.Finalized));
    assertEq(eboCore.activeProposal(_newEpoch, keccak256(abi.encodePacked(_chainId))), _proposalId);
  }
}

contract EBOCoreForTest is EBOCore, StorageHelper {}
