// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {DisputeManager, IDisputeManager} from 'contracts/common/DisputeManager.sol';
import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

import {Helpers} from 'test/utils/Helpers.t.sol';
import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

/**
 * @title DisputeManager Unit tests
 */
contract DisputeManagerUnit is Helpers {
  /// Contracts
  DisputeManagerForTest public disputeManager;

  /// EOAs
  address public pledgerFor;
  address public pledgerAgainst;
  address public proposer;
  address public disputer;

  /// Events
  event DisputeResolved(uint256 indexed _proposalId, IEBOStorage.ProposalStatus _proposalStatus);

  /// Variables
  IEBOStorage.ProposalStatus internal _status;

  function setUp() public override {
    pledgerFor = makeAddr('pledgerFor');
    pledgerAgainst = makeAddr('pledgerAgainst');
    proposer = makeAddr('proposer');
    disputer = makeAddr('disputer');

    disputeManager = new DisputeManagerForTest();

    disputeManager.setHorizonStakingForTest(IHorizonStaking(horizonStaking));
  }

  /**
   * @notice Tests that _resolveDispute refunds the disputer proposer and pledgers if the dispute is resolved after the thawing period
   * @param _proposalId The proposal ID
   * @param _pledgesForDispute The amount of pledges for the dispute
   * @param _pledgesAgainstDispute The amount of pledges against the dispute
   * @param _pledgeBondSize The pledges bond size
   * @param _proposalBondSize The proposal bond size
   */
  function test_ResolveDisputeWhenExceedThawingPeriod(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    uint256 _pledgeBondSize,
    uint256 _proposalBondSize,
    uint256 _createdAt,
    uint256 _minThawingPeriod
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint128).max);
    _proposalBondSize = bound(_proposalBondSize, 1, type(uint128).max);
    _pledgesForDispute = bound(_pledgesForDispute, 1, 2);
    _pledgesAgainstDispute = bound(_pledgesAgainstDispute, 1, 2);
    _createdAt = bound(_createdAt, 1, type(uint32).max);
    _minThawingPeriod = bound(_minThawingPeriod, 1, type(uint32).max);
    IEBOStorage.Parameters memory _parameters =
      IEBOStorage.Parameters(_proposalBondSize, _minThawingPeriod, _pledgeBondSize, 0, 0, 0, 0, 0);

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setProposalForTest(
      _proposalId, 0, '', 0, proposer, _createdAt, 0, IEBOStorage.ProposalStatus.Disputed
    );
    disputeManager.setUsersBondSizeForTest(disputer, _proposalBondSize);
    disputeManager.setUsersBondSizeForTest(proposer, _proposalBondSize);

    disputeManager.setDisputeForTest(_proposalId, disputer, 0, 0);
    disputeManager.setEscalationForTest(_proposalId, _pledgesForDispute, _pledgesAgainstDispute);

    // It should emit DisputeResolved
    vm.expectEmit();
    emit DisputeResolved(_proposalId, IEBOStorage.ProposalStatus.NoResolution);

    vm.warp(block.timestamp + _createdAt + _minThawingPeriod + 1);

    disputeManager.disputeResolved(
      _proposalId,
      _createdAt,
      _parameters,
      proposer,
      disputer,
      _pledgesForDispute,
      _pledgesAgainstDispute,
      IEBOStorage.ProposalStatus.DisputerWon
    );

    _checkAsserts(_proposalId, IEBOStorage.ProposalStatus.NoResolution);
  }

  /**
   * @notice Tests that _resolveDispute refunds the disputer if the dispute status is NoResolution
   * @param _proposalId The proposal ID
   * @param _pledgesForDispute The amount of pledges for the dispute
   * @param _pledgesAgainstDispute The amount of pledges against the dispute
   * @param _pledgeBondSize The pledges bond size
   * @param _proposalBondSize The proposal bond size
   */
  function test_ResolveDisputeWhenNoResolution(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    uint256 _pledgeBondSize,
    uint256 _proposalBondSize
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint128).max);
    _proposalBondSize = bound(_proposalBondSize, 1, type(uint128).max);
    _pledgesForDispute = bound(_pledgesForDispute, 1, 2);
    _pledgesAgainstDispute = bound(_pledgesAgainstDispute, 1, 2);

    IEBOStorage.Parameters memory _parameters =
      IEBOStorage.Parameters(_proposalBondSize, 0, _pledgeBondSize, 0, 0, 0, 0, 0);

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setProposalForTest(_proposalId, 0, '', 0, proposer, 0, 0, IEBOStorage.ProposalStatus.NoResolution);
    disputeManager.setUsersBondSizeForTest(disputer, _proposalBondSize);
    disputeManager.setUsersBondSizeForTest(proposer, _proposalBondSize);

    disputeManager.setDisputeForTest(_proposalId, disputer, 0, 0);
    disputeManager.setEscalationForTest(_proposalId, _pledgesForDispute, _pledgesAgainstDispute);

    // It should emit DisputeResolved
    vm.expectEmit();
    emit DisputeResolved(_proposalId, IEBOStorage.ProposalStatus.NoResolution);

    disputeManager.disputeResolved(
      _proposalId,
      block.timestamp,
      _parameters,
      proposer,
      disputer,
      _pledgesForDispute,
      _pledgesAgainstDispute,
      IEBOStorage.ProposalStatus.NoResolution
    );

    _checkAsserts(_proposalId, IEBOStorage.ProposalStatus.NoResolution);
  }

  /**
   * @notice Tests that _resolveDispute pays the winner and the pledgers if the dispute status is DisputerWon
   * @dev   In this case is the regular escalation process who decides the winner
   * @param _proposalId The proposal ID
   * @param _pledgeBondSize The pledges bond size
   * @param _proposalBondSize The proposal bond size
   * @param _pledgerFor The pledger for
   * @param _pledgerAgainst The pledger against
   */
  function test_ResolveDisputeWhenDisputerWon(
    uint256 _proposalId,
    uint256 _pledgeBondSize,
    uint256 _proposalBondSize,
    address _pledgerFor,
    address _pledgerAgainst
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint128).max);
    _proposalBondSize = bound(_proposalBondSize, 1, type(uint128).max);
    vm.assume(_pledgerFor != _pledgerAgainst);

    uint256 _pledgesForDispute = 2;
    uint256 _pledgesAgainstDispute = 1;

    IEBOStorage.Parameters memory _parameters =
      IEBOStorage.Parameters(_proposalBondSize, 0, _pledgeBondSize, 0, 0, 0, 0, 0);

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setUsersBondSizeForTest(disputer, _proposalBondSize);
    disputeManager.setUsersBondSizeForTest(proposer, _proposalBondSize);
    disputeManager.setUsersBondSizeForTest(pledgerAgainst, _pledgeBondSize);
    disputeManager.setUsersBondSizeForTest(pledgerFor, _pledgeBondSize * 2);
    disputeManager.setDisputeForTest(_proposalId, disputer, 0, 0);
    disputeManager.setEscalationForTest(_proposalId, _pledgesForDispute, _pledgesAgainstDispute);
    disputeManager.setPledgesAgainstDisputeForTest(_proposalId, pledgerAgainst, _pledgesAgainstDispute);
    disputeManager.setPledgesForDisputeForTest(_proposalId, pledgerFor, _pledgesForDispute);
    disputeManager.setDisputePledgersForForTest(_proposalId, pledgerFor);
    disputeManager.setDisputePledgersAgainstForTest(_proposalId, pledgerAgainst);

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(
        IHorizonStaking.slash.selector, pledgerAgainst, _pledgeBondSize, _pledgeBondSize, address(disputeManager)
      ),
      abi.encode(true)
    );

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.slash.selector, proposer, _proposalBondSize, _proposalBondSize, disputer),
      abi.encode(true)
    );

    // It should emit DisputeResolved
    vm.expectEmit();
    emit DisputeResolved(_proposalId, IEBOStorage.ProposalStatus.DisputerWon);

    disputeManager.disputeResolved(
      _proposalId,
      block.timestamp,
      _parameters,
      proposer,
      disputer,
      _pledgesForDispute,
      _pledgesAgainstDispute,
      IEBOStorage.ProposalStatus.DisputerWon
    );

    _checkAsserts(_proposalId, IEBOStorage.ProposalStatus.DisputerWon);
  }

  /**
   * @notice Tests that _resolveDispute pays the winner and the pledgers if the dispute status is DisputerLost
   * @dev   In this case is the regular escalation process who decides the winner
   * @param _proposalId The proposal ID
   * @param _pledgeBondSize The pledges bond size
   * @param _proposalBondSize The proposal bond size
   * @param _pledgerFor The pledger for
   * @param _pledgerAgainst The pledger against
   */
  function test_ResolveDisputeWhenDisputerLost(
    uint256 _proposalId,
    uint256 _pledgeBondSize,
    uint256 _proposalBondSize,
    address _pledgerFor,
    address _pledgerAgainst
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint128).max);
    _proposalBondSize = bound(_proposalBondSize, 1, type(uint128).max);
    vm.assume(_pledgerFor != _pledgerAgainst);

    uint256 _pledgesForDispute = 1;
    uint256 _pledgesAgainstDispute = 2;

    IEBOStorage.Parameters memory _parameters =
      IEBOStorage.Parameters(_proposalBondSize, 0, _pledgeBondSize, 0, 0, 0, 0, 0);

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setUsersBondSizeForTest(proposer, _proposalBondSize);
    disputeManager.setUsersBondSizeForTest(disputer, _proposalBondSize);
    disputeManager.setUsersBondSizeForTest(pledgerFor, _pledgeBondSize * _pledgesForDispute);
    disputeManager.setUsersBondSizeForTest(pledgerAgainst, _pledgeBondSize * _pledgesAgainstDispute);
    disputeManager.setDisputeForTest(_proposalId, disputer, 0, 0);
    disputeManager.setEscalationForTest(_proposalId, _pledgesForDispute, _pledgesAgainstDispute);
    disputeManager.setPledgesAgainstDisputeForTest(_proposalId, pledgerAgainst, _pledgesAgainstDispute);
    disputeManager.setPledgesForDisputeForTest(_proposalId, pledgerFor, _pledgesForDispute);
    disputeManager.setDisputePledgersForForTest(_proposalId, pledgerFor);
    disputeManager.setDisputePledgersAgainstForTest(_proposalId, pledgerAgainst);

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(
        IHorizonStaking.slash.selector, pledgerFor, _pledgeBondSize, _pledgeBondSize, address(disputeManager)
      ),
      abi.encode(true)
    );

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.slash.selector, disputer, _proposalBondSize, _proposalBondSize, proposer),
      abi.encode(true)
    );

    // It should emit DisputeResolved
    vm.expectEmit();
    emit DisputeResolved(_proposalId, IEBOStorage.ProposalStatus.DisputerLost);

    disputeManager.disputeResolved(
      _proposalId,
      block.timestamp,
      _parameters,
      proposer,
      disputer,
      _pledgesForDispute,
      _pledgesAgainstDispute,
      IEBOStorage.ProposalStatus.DisputerLost
    );

    _checkAsserts(_proposalId, IEBOStorage.ProposalStatus.DisputerLost);
  }

  /**
   * @notice Tests that _disputeWindowHasPassed returns true when the dispute window has passed
   * @param _proposalCreatedAt The creation time of the proposal
   * @param _disputeWindow The dispute window
   */
  function test_DisputeWindowHasPassedWhenDisputeWindowHasPassed(
    uint256 _proposalCreatedAt,
    uint256 _disputeWindow
  ) external {
    _proposalCreatedAt = bound(_proposalCreatedAt, 1, type(uint32).max);
    _disputeWindow = bound(_disputeWindow, 1, type(uint32).max);

    vm.warp(block.timestamp + _disputeWindow + _proposalCreatedAt + 1);

    assertEq(disputeManager.disputeWindowHasPassed(_proposalCreatedAt, _disputeWindow), true);
  }

  /**
   * @notice Tests that _disputeWindowHasPassed returns false when the dispute window has not passed
   * @param _proposalCreatedAt The creation time of the proposal
   * @param _disputeWindow The dispute window
   */
  function test_DisputeWindowHasPassedWhenDisputerWindowHasNotPassed(
    uint256 _proposalCreatedAt,
    uint256 _disputeWindow
  ) external view {
    _proposalCreatedAt = bound(_proposalCreatedAt, 1, type(uint32).max);
    _disputeWindow = bound(_disputeWindow, 1, type(uint32).max);

    assertEq(disputeManager.disputeWindowHasPassed(_proposalCreatedAt, _disputeWindow), false);
  }

  /**
   * @notice Tests that _escalationTimeHasPassed returns true when the escalation time has passed
   */
  function test_EscalationTimeHasPassedWhenEscalationTimeHasPassed() external {
    IEBOStorage.Parameters memory _parameters = IEBOStorage.Parameters(0, 0, 0, 0, 0, 0, 0, 0);
    IEBOStorage.Dispute memory _dispute = IEBOStorage.Dispute(address(0), 0, 0, 0, 0);

    vm.warp(block.timestamp + 1);

    assertEq(disputeManager.escalationTimeHasPassed(_dispute, _parameters), true);
  }

  function test_EscalationTimeHasPassedWhenEscalationTimeHasNotPassed(uint256 _disputeCreatedAt) external view {
    _disputeCreatedAt = bound(_disputeCreatedAt, block.timestamp + 1, type(uint32).max);

    IEBOStorage.Parameters memory _parameters = IEBOStorage.Parameters(0, 0, 0, 0, 0, 0, 0, 0);
    IEBOStorage.Dispute memory _dispute = IEBOStorage.Dispute(address(0), _disputeCreatedAt, 0, 0, 0);

    assertEq(disputeManager.escalationTimeHasPassed(_dispute, _parameters), false);
  }

  /**
   * @notice Helper function to check the asserts
   * @param _proposalId The proposal ID
   * @param _expectedStatus The expected status
   */
  function _checkAsserts(uint256 _proposalId, IEBOStorage.ProposalStatus _expectedStatus) internal view {
    (,,,,,, IEBOStorage.ProposalStatus _proposalStatus) = disputeManager.proposals(_proposalId);

    assertEq(uint8(_proposalStatus), uint8(_expectedStatus));

    assertEq(disputeManager.usersBondSize(disputer), 0);

    assertEq(disputeManager.usersBondSize(proposer), 0);
  }
}

contract DisputeManagerForTest is DisputeManager, StorageHelper {
  function disputeResolved(
    uint256 _proposalId,
    uint256 _createdAt,
    IEBOStorage.Parameters memory _parameters,
    address _proposer,
    address _disputer,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    IEBOStorage.ProposalStatus _disputeStatus
  ) external {
    _resolveDispute(
      ResolveDisputeParams({
        createdAt: _createdAt,
        parameters: _parameters,
        proposer: _proposer,
        disputer: _disputer,
        pledgesForDispute: _pledgesForDispute,
        pledgesAgainstDispute: _pledgesAgainstDispute,
        disputeStatus: _disputeStatus,
        proposalId: _proposalId
      })
    );
  }

  function disputeWindowHasPassed(
    uint256 _proposalCreatedAt,
    uint256 _disputeWindow
  ) external view returns (bool _passed) {
    return _disputeWindowHasPassed(_proposalCreatedAt, _disputeWindow);
  }

  function escalationTimeHasPassed(
    IEBOStorage.Dispute memory _dispute,
    IEBOStorage.Parameters memory _parameters
  ) external view returns (bool _passed) {
    return _escalationTimeHasPassed(_dispute, _parameters);
  }
}
