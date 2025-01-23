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
contract DisputeManagerTestResolveDispute is Helpers {
  /// Contracts
  DisputeManagerForTest public disputeManager;

  /// EOAs
  address public pledgerFor;
  address public pledgerAgainst;
  address public proposer;
  address public disputer;

  /// Events
  event DisputeSettled(uint256 indexed _proposalId, uint256 _amountPerPledge, uint256 _winningPledgersLength);
  event ProposalStatusUpdated(uint256 indexed _proposalId, IEBOStorage.ProposalStatus _status);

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
   * @notice Tests that _disputeResolved reverts if the dispute has already been resolved
   * @param _proposalId The proposal ID
   */
  function test_RevertWhen_ProposalIdIsAlreadyResolved(uint256 _proposalId) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    disputeManager.setEscalationResultsForTest(_proposalId, 0, 0);

    vm.expectRevert(abi.encodeWithSelector(IDisputeManager.DisputeManager_AlreadyResolved.selector));
    disputeManager.disputeResolved(_proposalId, IEBOStorage.ProposalStatus.None);
  }

  /**
   * @notice Tests that _disputeResolved reverts if the escalation is not over
   * @param _proposalId The proposal ID
   * @param _escalationDeadline The escalation deadline
   */
  function test_RevertWhen_EscalationIsNotOver(uint256 _proposalId, uint256 _escalationDeadline) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _escalationDeadline = bound(_escalationDeadline, block.timestamp + 1, type(uint256).max);

    disputeManager.setDisputeParametersForTest(0, 0, 0, 0, _escalationDeadline, 0);

    disputeManager.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      proposer,
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, _escalationDeadline, 0),
      IEBOStorage.ProposalStatus.Active
    );
    disputeManager.setDisputeForTest(_proposalId, disputer, 0);

    vm.expectRevert(abi.encodeWithSelector(IDisputeManager.DisputeManager_EscalationNotOver.selector));
    disputeManager.disputeResolved(_proposalId, IEBOStorage.ProposalStatus.None);
  }

  /**
   * @notice Tests that _disputeResolved reverts if the proposal status is not Active
   * @param _proposalId The proposal ID
   */
  function test_RevertWhen_ProposalStatusIsNotActive(uint256 _proposalId) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);

    disputeManager.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      proposer,
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.None
    );
    disputeManager.setDisputeForTest(_proposalId, disputer, 0);

    vm.expectRevert(abi.encodeWithSelector(IDisputeManager.DisputeManager_EscalationCantBeSettled.selector));
    disputeManager.disputeResolved(_proposalId, IEBOStorage.ProposalStatus.None);
  }

  /**
   * @notice Tests that _disputeResolved reverts if the dispute should be escalated
   * @param _proposalId The proposal ID
   * @param _pledgesForDispute The amount of pledges for the dispute
   * @param _pledgesAgainstDispute The amount of pledges against the dispute
   */
  function test_RevertWhen_DisputeShouldBeEscalated(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgesForDispute = bound(_pledgesForDispute, 1, 100);
    _pledgesAgainstDispute = _pledgesForDispute;

    disputeManager.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      proposer,
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.Active
    );
    disputeManager.setDisputeForTest(_proposalId, disputer, 0);
    disputeManager.setEscalationForTest(_proposalId, _pledgesForDispute, _pledgesAgainstDispute);

    vm.expectRevert(abi.encodeWithSelector(IDisputeManager.DisputeManager_ShouldBeEscalated.selector));
    disputeManager.disputeResolved(_proposalId, IEBOStorage.ProposalStatus.None);
  }

  /**
   * @notice Tests that _disputeResolved pays the winner and the pledgers if the dispute status is DisputerWon
   * @dev   In this case is the regular escalation process who decides the winner
   * @param _proposalId The proposal ID
   * @param _pledgesForDispute The amount of pledges for the dispute
   * @param _pledgesAgainstDispute The amount of pledges against the dispute
   * @param _pledgeBondSize The pledges bond size
   * @param _proposalBond The proposal bond
   */
  function test_WhenDisputerWonPayDisputerAndPledgersFor(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    uint256 _pledgeBondSize,
    uint256 _proposalBond
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint128).max);
    _proposalBond = bound(_proposalBond, 1, type(uint128).max);
    _pledgesForDispute = bound(_pledgesForDispute, 3, 4);
    _pledgesAgainstDispute = bound(_pledgesAgainstDispute, 1, 2);

    uint256 _amountPerPledge = _pledgeBondSize + (_pledgesAgainstDispute * _pledgeBondSize / _pledgesForDispute);

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      proposer,
      0,
      _proposalBond,
      IEBOStorage.DisputeParameters(_pledgeBondSize, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.Active
    );
    disputeManager.setPledgesForTest(_proposalId, (_pledgesForDispute + _pledgesAgainstDispute) * _pledgeBondSize);
    disputeManager.setTotalBondedForTest(disputer, _proposalBond);
    disputeManager.setTotalBondedForTest(proposer, _proposalBond);
    disputeManager.setBondedForProposalForTest(disputer, _proposalId, _proposalBond);
    disputeManager.setBondedForProposalForTest(proposer, _proposalId, _proposalBond);
    disputeManager.setDisputeForTest(_proposalId, disputer, 0);
    disputeManager.setEscalationForTest(_proposalId, _pledgesForDispute, _pledgesAgainstDispute);

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.slash.selector, proposer, _proposalBond, _proposalBond, disputer),
      abi.encode(true)
    );

    // It should emit DisputeSettled
    vm.expectEmit();
    emit DisputeSettled(_proposalId, _amountPerPledge, _pledgesForDispute);

    // It should emit ProposalStatusUpdated
    vm.expectEmit();
    emit ProposalStatusUpdated(_proposalId, IEBOStorage.ProposalStatus.DisputerWon);

    disputeManager.disputeResolved(_proposalId, IEBOStorage.ProposalStatus.None);

    _checkAsserts(_proposalId, IEBOStorage.ProposalStatus.DisputerWon, _amountPerPledge, _pledgeBondSize);
  }

  /**
   * @notice Tests that _disputeResolved pays the winner and the pledgers if the dispute status is DisputerLost
   * @dev   In this case is the regular escalation process who decides the winner
   * @param _proposalId The proposal ID
   * @param _pledgesForDispute The amount of pledges for the dispute
   * @param _pledgesAgainstDispute The amount of pledges against the dispute
   * @param _pledgeBondSize The pledges bond size
   * @param _proposalBond The proposal bond
   */
  function test_WhenDisputerLostPayProposerAndPledgersAgainst(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    uint256 _pledgeBondSize,
    uint256 _proposalBond
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint128).max);
    _proposalBond = bound(_proposalBond, 1, type(uint128).max);
    _pledgesForDispute = bound(_pledgesForDispute, 1, 2);
    _pledgesAgainstDispute = bound(_pledgesAgainstDispute, 3, 4);

    uint256 _amountPerPledge = _pledgeBondSize + (_pledgesForDispute * _pledgeBondSize / _pledgesAgainstDispute);

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      proposer,
      0,
      _proposalBond,
      IEBOStorage.DisputeParameters(_pledgeBondSize, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.Active
    );
    disputeManager.setPledgesForTest(_proposalId, (_pledgesForDispute + _pledgesAgainstDispute) * _pledgeBondSize);
    disputeManager.setTotalBondedForTest(proposer, _proposalBond);
    disputeManager.setTotalBondedForTest(disputer, _proposalBond);
    disputeManager.setBondedForProposalForTest(disputer, _proposalId, _proposalBond);
    disputeManager.setBondedForProposalForTest(proposer, _proposalId, _proposalBond);
    disputeManager.setDisputeForTest(_proposalId, disputer, 0);
    disputeManager.setEscalationForTest(_proposalId, _pledgesForDispute, _pledgesAgainstDispute);

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.slash.selector, disputer, _proposalBond, _proposalBond, proposer),
      abi.encode(true)
    );

    // It should emit DisputeSettled
    vm.expectEmit();
    emit DisputeSettled(_proposalId, _amountPerPledge, _pledgesAgainstDispute);

    // It should emit ProposalStatusUpdated
    vm.expectEmit();
    emit ProposalStatusUpdated(_proposalId, IEBOStorage.ProposalStatus.DisputerLost);

    disputeManager.disputeResolved(_proposalId, IEBOStorage.ProposalStatus.None);

    _checkAsserts(_proposalId, IEBOStorage.ProposalStatus.DisputerLost, _amountPerPledge, _pledgeBondSize);
  }

  /**
   * @notice Tests that _disputeResolved refunds the disputer if the dispute status is NoResolution
   * @param _proposalId The proposal ID
   * @param _pledgesForDispute The amount of pledges for the dispute
   * @param _pledgesAgainstDispute The amount of pledges against the dispute
   * @param _pledgeBondSize The pledges bond size
   * @param _proposalBond The proposal bond
   */
  function test_WhenArbitratorNoResolutionRefundDisputerProposerAndPledgers(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    uint256 _pledgeBondSize,
    uint256 _proposalBond
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint128).max);
    _proposalBond = bound(_proposalBond, 1, type(uint128).max);
    _pledgesForDispute = bound(_pledgesForDispute, 1, 2);
    _pledgesAgainstDispute = bound(_pledgesAgainstDispute, 1, 2);

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      proposer,
      0,
      _proposalBond,
      IEBOStorage.DisputeParameters(_pledgeBondSize, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.NoResolution
    );
    disputeManager.setPledgesForTest(_proposalId, (_pledgesForDispute + _pledgesAgainstDispute) * _pledgeBondSize);
    disputeManager.setTotalBondedForTest(disputer, _proposalBond);
    disputeManager.setTotalBondedForTest(proposer, _proposalBond);
    disputeManager.setBondedForProposalForTest(disputer, _proposalId, _proposalBond);
    disputeManager.setBondedForProposalForTest(proposer, _proposalId, _proposalBond);

    disputeManager.setDisputeForTest(_proposalId, disputer, 0);
    disputeManager.setEscalationForTest(_proposalId, _pledgesForDispute, _pledgesAgainstDispute);

    // It should emit DisputeSettled
    vm.expectEmit();
    emit DisputeSettled(_proposalId, _pledgeBondSize, _pledgesForDispute + _pledgesAgainstDispute);

    // It should emit ProposalStatusUpdated
    vm.expectEmit();
    emit ProposalStatusUpdated(_proposalId, IEBOStorage.ProposalStatus.NoResolution);

    disputeManager.disputeResolved(_proposalId, IEBOStorage.ProposalStatus.NoResolution);

    _checkAsserts(_proposalId, IEBOStorage.ProposalStatus.NoResolution, _pledgeBondSize, _pledgeBondSize);
  }

  /**
   * @notice Tests that _disputeResolved pays the winner and the pledgers if the dispute status is DisputerWon
   * @dev   In this case is the arbitrator who decides the winner
   * @param _proposalId The proposal ID
   * @param _pledgesForDispute The amount of pledges for the dispute
   * @param _pledgesAgainstDispute The amount of pledges against the dispute
   * @param _pledgeBondSize The pledges bond size
   * @param _proposalBond The proposal bond
   */
  function test_WhenArbitratorDisputerWonPayDisputerAndPledgersFor(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    uint256 _pledgeBondSize,
    uint256 _proposalBond
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint128).max);
    _proposalBond = bound(_proposalBond, 1, type(uint128).max);
    _pledgesForDispute = bound(_pledgesForDispute, 3, 4);
    _pledgesAgainstDispute = bound(_pledgesAgainstDispute, 1, 2);

    uint256 _amountPerPledge = _pledgeBondSize + (_pledgesAgainstDispute * _pledgeBondSize / _pledgesForDispute);

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      proposer,
      0,
      _proposalBond,
      IEBOStorage.DisputeParameters(_pledgeBondSize, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.DisputerWon
    );
    disputeManager.setPledgesForTest(_proposalId, (_pledgesForDispute + _pledgesAgainstDispute) * _pledgeBondSize);
    disputeManager.setTotalBondedForTest(disputer, _proposalBond);
    disputeManager.setTotalBondedForTest(proposer, _proposalBond);
    disputeManager.setBondedForProposalForTest(disputer, _proposalId, _proposalBond);
    disputeManager.setBondedForProposalForTest(proposer, _proposalId, _proposalBond);
    disputeManager.setDisputeForTest(_proposalId, disputer, 0);
    disputeManager.setEscalationForTest(_proposalId, _pledgesForDispute, _pledgesAgainstDispute);

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.slash.selector, proposer, _proposalBond, _proposalBond, disputer),
      abi.encode(true)
    );

    // It should emit DisputeSettled
    vm.expectEmit();
    emit DisputeSettled(_proposalId, _amountPerPledge, _pledgesForDispute);

    // It should emit ProposalStatusUpdated
    vm.expectEmit();
    emit ProposalStatusUpdated(_proposalId, IEBOStorage.ProposalStatus.DisputerWon);

    disputeManager.disputeResolved(_proposalId, IEBOStorage.ProposalStatus.DisputerWon);

    _checkAsserts(_proposalId, IEBOStorage.ProposalStatus.DisputerWon, _amountPerPledge, _pledgeBondSize);
  }

  /**
   * @notice Tests that _disputeResolved pays the winner and the pledgers if the dispute status is DisputerLost
   * @dev   In this case is the arbitrator who decides the winner
   * @param _proposalId The proposal ID
   * @param _pledgesForDispute The amount of pledges for the dispute
   * @param _pledgesAgainstDispute The amount of pledges against the dispute
   * @param _pledgeBondSize The pledges bond size
   * @param _proposalBond The proposal bond
   */
  function test_WhenArbitratorDisputerLostPayProposerAndPledgersAgainst(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    uint256 _pledgeBondSize,
    uint256 _proposalBond
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint128).max);
    _proposalBond = bound(_proposalBond, 1, type(uint128).max);
    _pledgesForDispute = bound(_pledgesForDispute, 1, 2);
    _pledgesAgainstDispute = bound(_pledgesAgainstDispute, 3, 4);

    uint256 _amountPerPledge = _pledgeBondSize + (_pledgesForDispute * _pledgeBondSize / _pledgesAgainstDispute);

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      proposer,
      0,
      _proposalBond,
      IEBOStorage.DisputeParameters(_pledgeBondSize, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.DisputerLost
    );
    disputeManager.setPledgesForTest(_proposalId, (_pledgesForDispute + _pledgesAgainstDispute) * _pledgeBondSize);
    disputeManager.setTotalBondedForTest(proposer, _proposalBond);
    disputeManager.setTotalBondedForTest(disputer, _proposalBond);
    disputeManager.setBondedForProposalForTest(disputer, _proposalId, _proposalBond);
    disputeManager.setBondedForProposalForTest(proposer, _proposalId, _proposalBond);
    disputeManager.setDisputeForTest(_proposalId, disputer, 0);
    disputeManager.setEscalationForTest(_proposalId, _pledgesForDispute, _pledgesAgainstDispute);

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.slash.selector, disputer, _proposalBond, _proposalBond, proposer),
      abi.encode(true)
    );

    // It should emit DisputeSettled
    vm.expectEmit();
    emit DisputeSettled(_proposalId, _amountPerPledge, _pledgesAgainstDispute);

    // It should emit ProposalStatusUpdated
    vm.expectEmit();
    emit ProposalStatusUpdated(_proposalId, IEBOStorage.ProposalStatus.DisputerLost);

    disputeManager.disputeResolved(_proposalId, IEBOStorage.ProposalStatus.DisputerLost);

    _checkAsserts(_proposalId, IEBOStorage.ProposalStatus.DisputerLost, _amountPerPledge, _pledgeBondSize);
  }

  /**
   * @notice Helper function to check the asserts
   * @param _proposalId The proposal ID
   * @param _expectedStatus The expected status
   * @param _expectedAmountPerPledge The expected amount per pledge
   * @param _expectedBondSize The expected bond size
   */
  function _checkAsserts(
    uint256 _proposalId,
    IEBOStorage.ProposalStatus _expectedStatus,
    uint256 _expectedAmountPerPledge,
    uint256 _expectedBondSize
  ) internal {
    (,,,,,,, _status) = disputeManager.proposals(_proposalId);
    (uint256 _resultAmountPerPledge, uint256 _resultBondSize, bool _resultResolved) =
      disputeManager.escalationResults(_proposalId);

    assertEq(uint8(_status), uint8(_expectedStatus));
    assertEq(_resultAmountPerPledge, _expectedAmountPerPledge);
    assertEq(_resultBondSize, _expectedBondSize);
    assertEq(_resultResolved, true);

    uint256 _amount;
    uint256 _totalBonded;

    _totalBonded = disputeManager.totalBonded(disputer);
    _amount = disputeManager.bondedForProposal(disputer, _proposalId);
    assertEq(_totalBonded, 0);
    assertEq(_amount, 0);

    _totalBonded = disputeManager.totalBonded(proposer);
    _amount = disputeManager.bondedForProposal(proposer, _proposalId);
    assertEq(_totalBonded, 0);
    assertEq(_amount, 0);
  }
}

contract DisputeManagerForTest is DisputeManager, StorageHelper {
  function disputeResolved(uint256 _proposalId, IEBOStorage.ProposalStatus _status) external {
    _disputeResolved(_proposalId, _status);
  }
}
