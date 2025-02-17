// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

import {EBOCore, IEBOCore} from 'contracts/modules/EBOCore.sol';

import {IAccessManager} from 'interfaces/common/IAccessManager.sol';
import {IEBOStorage, IEpochManager, IHorizonStaking} from 'interfaces/common/IEBOStorage.sol';

import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

import {Helpers} from 'test/utils/Helpers.t.sol';

/**
 * @title EBOCore Unit tests
 */
contract EBOCoreUnit is Helpers {
  /// Contracts
  EBOCoreForTest public eboCore;

  /// EOAs
  address public caller;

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
    eboCore.propose({_epoch: 0, _chainId: '', _blockNumber: 0, _serviceProvider: caller});
  }

  /**
   * @notice Revert when the epoch is greater than the current epoch
   * @param _epoch The epoch of the proposal
   */
  function test_ProposeRevertWhen_EpochIsGreaterThanTheCurrent(uint256 _epoch) external {
    _epoch = bound(_epoch, 1, type(uint128).max);

    _mockAndExpect(epochManager, abi.encodeWithSelector(IEpochManager.currentEpoch.selector), abi.encode(0));

    vm.prank(caller);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_Propose_InvalidEpoch.selector));
    eboCore.propose({_epoch: _epoch, _chainId: '', _blockNumber: 0, _serviceProvider: caller});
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
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_Propose_InvalidEpoch.selector));
    eboCore.propose({_epoch: _epoch, _chainId: '', _blockNumber: 0, _serviceProvider: caller});
  }

  /**
   * @notice Revert when the chain is not added
   * @param _epoch The epoch of the proposal
   */
  function test_ProposeRevertWhen_ChainIsNotAdded(uint256 _epoch) external {
    _mockAndExpect(epochManager, abi.encodeWithSelector(IEpochManager.currentEpoch.selector), abi.encode(_epoch));

    vm.prank(caller);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_ChainNotAdded.selector));
    eboCore.propose({_epoch: _epoch, _chainId: '', _blockNumber: 0, _serviceProvider: caller});
  }

  /**
   * @notice Revert when the proposal is active
   * @param _epoch The epoch of the proposal
   * @param _chainId The chain of the proposal
   */
  function test_ProposeRevertWhen_ProposalIsActive(uint256 _epoch, string memory _chainId) external {
    _epoch = bound(_epoch, 1, type(uint64).max);

    _mockAndExpect(epochManager, abi.encodeWithSelector(IEpochManager.currentEpoch.selector), abi.encode(_epoch));

    eboCore.setActiveProposalForTest({_epoch: _epoch, _chainId: _chainId, _proposalId: 1});
    eboCore.setChainIdsAllowedForTest(_chainId);

    vm.prank(caller);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_Propose_ProposalAlreadyActive.selector));
    eboCore.propose({_epoch: _epoch, _chainId: _chainId, _blockNumber: 0, _serviceProvider: caller});
  }

  /**
   * @notice When called, it should create and store the proposal
   * @param _epoch The epoch of the proposal
   * @param _chainId The chain of the proposal
   * @param _blockNumber The block number of the proposed chain ID
   * @param _proposalBondSize The proposal bond size
   * @param _minThawingPeriod The min thawing period
   */
  function test_ProposeWhenCalledCreateNewProposal(
    uint256 _epoch,
    string memory _chainId,
    uint256 _blockNumber,
    uint256 _proposalBondSize,
    uint256 _minThawingPeriod
  ) external {
    _epoch = bound(_epoch, 1, type(uint64).max);
    _blockNumber = bound(_blockNumber, 1, type(uint256).max);
    _proposalBondSize = bound(_proposalBondSize, 1, type(uint256).max);
    _minThawingPeriod = bound(_minThawingPeriod, 1, type(uint64).max);

    _mockAndExpect(epochManager, abi.encodeWithSelector(IEpochManager.currentEpoch.selector), abi.encode(_epoch));

    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, caller, address(eboCore)),
      abi.encode(
        IHorizonStaking.Provision({
          tokens: _proposalBondSize,
          tokensThawing: 0,
          sharesThawing: 0,
          maxVerifierCut: eboCore.MAX_VERIFIER_CUT(),
          thawingPeriod: uint64(_minThawingPeriod),
          createdAt: 0,
          maxVerifierCutPending: 0,
          thawingPeriodPending: 0
        })
      )
    );

    uint256 _proposalId = 1;

    eboCore.setChainIdsAllowedForTest(_chainId);
    eboCore.setParametersForTest({
      _snapshotId: 0,
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: _proposalBondSize,
        minThawingPeriod: _minThawingPeriod,
        pledgeBondSize: 0,
        pledgeWindow: 0,
        pledgeRefreshWindow: 0,
        pledgesMargin: 0,
        maxNumberOfPledges: 0,
        disputeWindow: 0
      })
    });

    vm.expectEmit();
    emit IEBOCore.ProposalCreated(_proposalId, _epoch, _chainId, _blockNumber, caller);

    vm.prank(caller);
    eboCore.propose(_epoch, _chainId, _blockNumber, caller);

    (
      uint256 _proposalEpoch,
      string memory _proposalChainId,
      uint256 _proposalBlockNumber,
      address _proposalProposer,
      uint256 _proposalCreatedAt,
      uint256 _parametersSnapshotId,
      IEBOStorage.ProposalStatus _status
    ) = eboCore.proposals(_proposalId);

    /// Variables to avoid stack too deep
    uint256 _epochStackTooDeep = _epoch;
    string memory _chainIdStackTooDeep = _chainId;
    uint256 _blockNumberStackTooDeep = _blockNumber;
    uint256 _proposalBondSizeStackTooDeep = _proposalBondSize;
    uint256 _minThawingPeriodStackTooDeep = _minThawingPeriod;
    uint256 _proposalIdStackTooDeep = _proposalId;

    (uint256 _proposalProposalBond, uint256 _proposalMinThawingPeriod,,,,,,) =
      eboCore.parametersSnapshots(_parametersSnapshotId);

    assertEq(eboCore.activeProposal(_epochStackTooDeep, _chainIdStackTooDeep), _proposalIdStackTooDeep);
    assertEq(_proposalEpoch, _epochStackTooDeep);
    assertEq(_proposalChainId, _chainIdStackTooDeep);
    assertEq(_proposalBlockNumber, _blockNumberStackTooDeep);
    assertEq(_proposalProposer, caller);
    assertEq(_proposalCreatedAt, block.timestamp);
    assertEq(_proposalProposalBond, _proposalBondSizeStackTooDeep);
    assertEq(_proposalMinThawingPeriod, _minThawingPeriodStackTooDeep);
    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.Active));
  }

  /**
   * @notice Revert when the caller is not a valid operator
   */
  function test_DisputeRevertWhen_CallerIsNotValidOperator() external {
    _mockAndExpect(horizonStaking, abi.encodeWithSelector(IHorizonStaking.isAuthorized.selector), abi.encode(false));
    vm.expectRevert(abi.encodeWithSelector(IAccessManager.AccessManager_OnlyOperator.selector));
    eboCore.dispute({_proposalId: 0, _serviceProvider: caller});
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

    eboCore.setProposalForTest({
      _proposalId: _proposalId,
      _epoch: 0,
      _chainId: '',
      _blockNumber: 0,
      _proposer: caller,
      _createdAt: block.timestamp,
      _snapshotId: 0,
      _status: IEBOStorage.ProposalStatus.Active
    });
    eboCore.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: caller,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    vm.prank(caller);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_Dispute_ProposalAlreadyDisputed.selector));
    eboCore.dispute(_proposalId, caller);
  }

  /**
   * @notice Revert when the dispute window is over
   * @param _proposalId The id of the proposal
   */
  function test_DisputeRevertWhen_DisputeWindowIsOver(uint256 _proposalId) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);

    eboCore.setProposalForTest({
      _proposalId: _proposalId,
      _epoch: 0,
      _chainId: '',
      _blockNumber: 0,
      _proposer: caller,
      _createdAt: block.timestamp,
      _snapshotId: 0,
      _status: IEBOStorage.ProposalStatus.Active
    });

    vm.prank(caller);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_Dispute_DisputeWindowOver.selector));
    eboCore.dispute(_proposalId, caller);
  }

  /**
   * @notice When called, it should emit ProposalDisputed and create and store the dispute
   * @param _proposalId The id of the proposal
   * @param _disputeWindow The dispute window
   * @param _proposalBondSize The proposal bond size
   */
  function test_DisputeWhenCalledDisputeAProposal(
    uint256 _proposalId,
    uint256 _disputeWindow,
    uint256 _proposalBondSize
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _disputeWindow = bound(_disputeWindow, block.timestamp + 1, type(uint128).max);
    _proposalBondSize = bound(_proposalBondSize, 1, type(uint128).max);

    eboCore.setParametersForTest({
      _snapshotId: 0,
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: _proposalBondSize,
        minThawingPeriod: 0,
        pledgeBondSize: 0,
        pledgeWindow: 0,
        pledgeRefreshWindow: 0,
        pledgesMargin: 0,
        maxNumberOfPledges: 0,
        disputeWindow: _disputeWindow
      })
    });

    eboCore.setProposalForTest({
      _proposalId: _proposalId,
      _epoch: 0,
      _chainId: '',
      _blockNumber: 0,
      _proposer: caller,
      _createdAt: block.timestamp,
      _snapshotId: 0,
      _status: IEBOStorage.ProposalStatus.Active
    });

    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, caller, address(eboCore)),
      abi.encode(
        IHorizonStaking.Provision({
          tokens: _proposalBondSize,
          tokensThawing: 0,
          sharesThawing: 0,
          maxVerifierCut: eboCore.MAX_VERIFIER_CUT(),
          thawingPeriod: 0,
          createdAt: 0,
          maxVerifierCutPending: 0,
          thawingPeriodPending: 0
        })
      )
    );

    vm.expectEmit();
    emit IEBOCore.ProposalDisputed(_proposalId);

    vm.prank(caller);
    eboCore.dispute(_proposalId, caller);

    (,,,,,, IEBOStorage.ProposalStatus _proposalStatus) = eboCore.proposals(_proposalId);

    assertEq(eboCore.bonds(caller), _proposalBondSize);
    assertEq(uint8(_proposalStatus), uint8(IEBOStorage.ProposalStatus.Disputed));

    (
      address _disputeDisputer,
      uint256 _disputeCreatedAt,
      uint256 _disputeLastPledgeTimestamp,
      uint256 _disputeNumberOfPledgesForDispute,
      uint256 _disputeNumberOfPledgesAgainstDispute,
      uint256 _disputeRewardPerWinningPledge
    ) = eboCore.disputes(_proposalId);
    assertEq(_disputeDisputer, caller);
    assertEq(_disputeCreatedAt, block.timestamp);
    assertEq(_disputeLastPledgeTimestamp, 0);
    assertEq(_disputeNumberOfPledgesForDispute, 0);
    assertEq(_disputeNumberOfPledgesAgainstDispute, 0);
    assertEq(_disputeRewardPerWinningPledge, 0);

    assertEq(eboCore.activeProposal({_epoch: 0, _chainId: ''}), 0);
  }

  /**
   * @notice Revert when the caller is not arbitrator
   * @param _proposalId The id of the proposal
   */
  function test_ResolveRevertWhen_CallerIsNotArbitrator(uint256 _proposalId) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);

    vm.expectRevert(abi.encodeWithSelector(IAccessManager.AccessManager_OnlyArbitrator.selector));
    eboCore.resolve(_proposalId, IEBOStorage.ProposalStatus.None);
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
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_Resolve_ProposalNotEscalated.selector));
    eboCore.resolve(_proposalId, IEBOStorage.ProposalStatus(_status));
  }

  /**
   * @notice Revert when the status is not a valid status
   * @param _proposalId The id of the proposal
   * @param _nextStatus The next status
   */
  function test_ResolveRevertWhen_TheStatusIsNotValid(uint256 _proposalId, uint8 _nextStatus) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _nextStatus = uint8(bound(_nextStatus, 0, 2));

    eboCore.setProposalForTest({
      _proposalId: _proposalId,
      _epoch: 0,
      _chainId: '',
      _blockNumber: 0,
      _proposer: caller,
      _createdAt: block.timestamp,
      _snapshotId: 0,
      _status: IEBOStorage.ProposalStatus.Escalated
    });

    vm.prank(arbitrator);
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_Resolve_InvalidStatus.selector));
    eboCore.resolve(_proposalId, IEBOStorage.ProposalStatus(_nextStatus));
  }

  /**
   * @notice When called, it should resolve the dispute
   * @param _proposalId The id of the proposal
   */
  function test_ResolveWhenCalled(uint256 _proposalId) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);

    eboCore.setProposalForTest({
      _proposalId: _proposalId,
      _epoch: 0,
      _chainId: '',
      _blockNumber: 0,
      _proposer: caller,
      _createdAt: block.timestamp,
      _snapshotId: 0,
      _status: IEBOStorage.ProposalStatus.Escalated
    });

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

    eboCore.setParametersForTest({
      _snapshotId: 0,
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 0,
        minThawingPeriod: 0,
        pledgeBondSize: 0,
        pledgeWindow: 0,
        pledgeRefreshWindow: 0,
        pledgesMargin: 0,
        maxNumberOfPledges: 0,
        disputeWindow: _disputeWindow
      })
    });

    eboCore.setProposalForTest({
      _proposalId: _proposalId,
      _epoch: 0,
      _chainId: '',
      _blockNumber: 0,
      _proposer: caller,
      _createdAt: block.timestamp,
      _snapshotId: 0,
      _status: IEBOStorage.ProposalStatus.Active
    });

    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_Finalize_DisputeWindowNotOver.selector));
    eboCore.finalize(_proposalId);
  }

  /**
   * @notice When called, it should emit ProposalFinalized and release the proposer bond
   * @param _proposalId The id of the proposal
   * @param _proposalBondSize The proposal bond size
   */
  function test_FinalizeWhenCalledFinalizeAProposal(
    uint256 _proposalId,
    uint256 _epoch,
    string memory _chainId,
    uint256 _blockNumber,
    uint256 _proposalBondSize
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _epoch = bound(_epoch, 1, type(uint64).max);
    _blockNumber = bound(_blockNumber, 1, type(uint256).max);
    _proposalBondSize = bound(_proposalBondSize, 1, type(uint128).max);

    eboCore.setParametersForTest({
      _snapshotId: 0,
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: _proposalBondSize,
        minThawingPeriod: 0,
        pledgeBondSize: 0,
        pledgeWindow: 0,
        pledgeRefreshWindow: 0,
        pledgesMargin: 0,
        maxNumberOfPledges: 0,
        disputeWindow: 0
      })
    });
    eboCore.setProposalForTest({
      _proposalId: _proposalId,
      _epoch: _epoch,
      _chainId: _chainId,
      _blockNumber: _blockNumber,
      _proposer: caller,
      _createdAt: block.timestamp,
      _snapshotId: 0,
      _status: IEBOStorage.ProposalStatus.Active
    });
    eboCore.setBondsForTest(caller, _proposalBondSize);

    vm.warp(block.timestamp + 1);

    vm.expectEmit();
    emit IEBOCore.ProposalFinalized(_proposalId, _epoch, _chainId, _blockNumber);

    vm.prank(caller);
    eboCore.finalize(_proposalId);

    (,,,,,, IEBOStorage.ProposalStatus _proposalStatus) = eboCore.proposals(_proposalId);

    assertEq(eboCore.bonds(caller), 0);
    assertEq(uint8(_proposalStatus), uint8(IEBOStorage.ProposalStatus.Finalized));
  }

  /**
   * @notice Revert when the caller is not arbitrator
   * @param _proposalId The ID of the proposal
   * @param _blockNumber The amending block number for the proposal
   */
  function test_AmendEpochBlockRevertWhen_CallerIsNotArbitrator(uint256 _proposalId, uint256 _blockNumber) external {
    // It should revert
    vm.expectRevert(abi.encodeWithSelector(IAccessManager.AccessManager_OnlyArbitrator.selector));
    eboCore.amendEpochBlock(_proposalId, _blockNumber);
  }

  modifier givenCallerIsArbitrator() {
    vm.startPrank(arbitrator);
    _;
  }

  /**
   * @notice Revert when the proposal is not finalized
   * @param _proposalId The ID of the proposal
   * @param _blockNumber The amending block number for the proposal
   */
  function test_AmendEpochBlockRevertWhen_ProposalIsNotFinalized(
    uint256 _proposalId,
    uint256 _blockNumber
  ) external givenCallerIsArbitrator {
    // It should revert
    vm.expectRevert(abi.encodeWithSelector(IEBOCore.EBOCore_AmendEpochBlock_ProposalNotFinalized.selector));
    eboCore.amendEpochBlock(_proposalId, _blockNumber);
  }

  /**
   * @notice When called, it should emit ProposalAmended and update proposal data
   * @param _proposalId The ID of the proposal
   * @param _epoch The epoch of the proposal
   * @param _chainId The chain ID of the proposal
   * @param _oldBlockNumber The block number of the proposal
   * @param _newBlockNumber The amending block number for the proposal
   */
  function test_AmendEpochBlockWhenProposalIsFinalized(
    uint256 _proposalId,
    uint256 _epoch,
    string memory _chainId,
    uint256 _oldBlockNumber,
    uint256 _newBlockNumber
  ) external givenCallerIsArbitrator {
    eboCore.setProposalForTest({
      _proposalId: _proposalId,
      _epoch: _epoch,
      _chainId: _chainId,
      _blockNumber: _oldBlockNumber,
      _proposer: caller,
      _createdAt: block.timestamp,
      _snapshotId: 0,
      _status: IEBOStorage.ProposalStatus.Finalized
    });

    // It should emit ProposalAmended
    vm.expectEmit();
    emit IEBOCore.ProposalAmended(_proposalId, _epoch, _chainId, _newBlockNumber);

    eboCore.amendEpochBlock(_proposalId, _newBlockNumber);

    IEBOStorage.Proposal memory _proposal;
    (
      _proposal.epoch,
      _proposal.chainId,
      _proposal.blockNumber,
      _proposal.proposer,
      _proposal.createdAt,
      _proposal.parametersSnapshotId,
      _proposal.status
    ) = eboCore.proposals(_proposalId);

    // It should update the block number of the proposal
    assertEq(_proposal.epoch, _epoch);
    assertEq(_proposal.chainId, _chainId);
    assertEq(_proposal.blockNumber, _newBlockNumber);
    assertEq(_proposal.proposer, caller);
    assertEq(_proposal.createdAt, block.timestamp);
    assertEq(_proposal.parametersSnapshotId, 0);
    assertEq(uint8(_proposal.status), uint8(IEBOStorage.ProposalStatus.Finalized));
  }
}

contract EBOCoreForTest is EBOCore, StorageHelper {}
