// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {DisputeManager, IDisputeManager} from 'contracts/common/DisputeManager.sol';
import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

import {Helpers} from 'test/utils/Helpers.t.sol';
import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

contract DisputeManagerForTest is DisputeManager, StorageHelper {
  function disputeResolved(uint256 _proposalId) external {
    _disputeResolved(_proposalId);
  }
}

/**
 * @title DisputeManager Unit tests
 */
contract DisputeManager_Unit_BaseTest is Helpers {
  /// Contracts
  DisputeManagerForTest public disputeManager;

  /// EOAs
  address public pledgerFor;
  address public pledgerAgainst;
  address public proposer;
  address public disputer;

  /// Events
  event BondEscalationSettled(uint256 indexed _proposalId, uint256 _amountPerPledge, uint256 _winningPledgersLength);

  function setUp() public override {
    pledgerFor = makeAddr('pledgerFor');
    pledgerAgainst = makeAddr('pledgerAgainst');
    proposer = makeAddr('proposer');
    disputer = makeAddr('disputer');

    disputeManager = new DisputeManagerForTest();

    disputeManager.setHorizonStakingForTest(IHorizonStaking(horizonStaking));
  }
}

contract DisputeManager_Unit_DisputeResolved is DisputeManager_Unit_BaseTest {
  IEBOStorage.ProposalStatus internal _status;

  /**
   * @notice Tests that _disputeResolved reverts if the dispute has already been resolved
   * @param _proposalId The proposal ID
   */
  function test_revertIfAlreadyResolved(uint256 _proposalId) public {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    disputeManager.setEscalationResultsForTest(_proposalId, 0, 0);

    vm.expectRevert(abi.encodeWithSelector(IDisputeManager.DisputeManager_AlreadyResolved.selector));
    disputeManager.disputeResolved(_proposalId);
  }

  /**
   * @notice Tests that _disputeResolved reverts if the dispute status is NoResolution and not enough funds
   * @param _proposalId The proposal ID
   * @param _bondSize The bond size
   */
  function test_revertIfInsufficientFundsNoResolution(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    uint256 _bondSize
  ) public {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _bondSize = bound(_bondSize, 1, type(uint128).max);
    _pledgesForDispute = bound(_pledgesForDispute, 1, 2);
    _pledgesAgainstDispute = bound(_pledgesAgainstDispute, 1, 2);

    disputeManager.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      proposer,
      0,
      0,
      IEBOStorage.DisputeParameters(_bondSize, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.NoResolution
    );

    disputeManager.setBondEscalationForTest(_proposalId, _pledgesForDispute, _pledgesAgainstDispute);

    vm.expectRevert(abi.encodeWithSelector(IDisputeManager.DisputeManager_InsufficientFunds.selector));
    disputeManager.disputeResolved(_proposalId);
  }

  /**
   * @notice Tests that _disputeResolved reverts if the dispute status is DisputerWon and not enough funds
   * @param _proposalId The proposal ID
   * @param _bondSize The bond size
   */
  function test_revertIfInsufficientFundsResolution(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    uint256 _bondSize
  ) public {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _bondSize = bound(_bondSize, 1, type(uint128).max);
    _pledgesForDispute = bound(_pledgesForDispute, 1, 2);
    _pledgesAgainstDispute = bound(_pledgesAgainstDispute, 1, 2);

    disputeManager.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      proposer,
      0,
      0,
      IEBOStorage.DisputeParameters(_bondSize, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.DisputerWon
    );

    disputeManager.setBondEscalationForTest(_proposalId, _pledgesForDispute, _pledgesAgainstDispute);

    vm.expectRevert(abi.encodeWithSelector(IDisputeManager.DisputeManager_InsufficientFunds.selector));
    disputeManager.disputeResolved(_proposalId);
  }

  /**
   * @notice Tests that _disputeResolved refunds the disputer if the dispute status is NoResolution
   * @param _proposalId The proposal ID
   * @param _bondSize The bond size
   */
  function test_refundDisputerAndPledgersIfNoResolution(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    uint256 _bondSize
  ) public {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _bondSize = bound(_bondSize, 1, type(uint128).max);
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
      0,
      IEBOStorage.DisputeParameters(_bondSize, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.NoResolution
    );
    disputeManager.setPledgesForTest(_proposalId, (_pledgesForDispute + _pledgesAgainstDispute) * _bondSize);
    disputeManager.setTotalBondedForTest(disputer, _bondSize);
    disputeManager.setBondedForProposalForTest(disputer, _proposalId, _bondSize);
    disputeManager.setDisputeForTest(_proposalId, disputer, 0);
    disputeManager.setBondEscalationForTest(_proposalId, _pledgesForDispute, _pledgesAgainstDispute);

    vm.expectEmit();
    emit BondEscalationSettled(_proposalId, _bondSize, (_pledgesForDispute + _pledgesAgainstDispute));

    disputeManager.disputeResolved(_proposalId);

    (,,,,,,, _status) = disputeManager.proposals(_proposalId);
    (uint256 _resultAmountPerPledge, uint256 _resultBondSize, bool _resultResolved) =
      disputeManager.escalationResults(_proposalId);

    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.Escalated));
    assertEq(_resultAmountPerPledge, _bondSize);
    assertEq(_resultBondSize, _bondSize);
    assertEq(_resultResolved, true);
  }

  /**
   * @notice Tests that _disputeResolved pays the winner and the pledgers if the dispute status is DisputerWon
   * @param _proposalId The proposal ID
   * @param _pledgesForDispute The amount of pledges for the dispute
   * @param _pledgesAgainstDispute The amount of pledges against the dispute
   * @param _bondSize The bond size
   */
  function test_payWinnerAndPledgersIfDisputerWon(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    uint256 _bondSize
  ) public {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _bondSize = bound(_bondSize, 1, type(uint128).max);
    _pledgesForDispute = bound(_pledgesForDispute, 3, 4);
    _pledgesAgainstDispute = bound(_pledgesAgainstDispute, 1, 2);

    uint256 _amountPerPledge = _bondSize + (_pledgesAgainstDispute * _bondSize / _pledgesForDispute);

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      proposer,
      0,
      0,
      IEBOStorage.DisputeParameters(_bondSize, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.DisputerWon
    );
    disputeManager.setPledgesForTest(_proposalId, (_pledgesForDispute + _pledgesAgainstDispute) * _bondSize);
    disputeManager.setTotalBondedForTest(disputer, _bondSize);
    disputeManager.setTotalBondedForTest(proposer, _bondSize);
    disputeManager.setBondedForProposalForTest(disputer, _proposalId, _bondSize);
    disputeManager.setBondedForProposalForTest(proposer, _proposalId, _bondSize);
    disputeManager.setDisputeForTest(_proposalId, disputer, 0);
    disputeManager.setBondEscalationForTest(_proposalId, _pledgesForDispute, _pledgesAgainstDispute);

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.slash.selector, proposer, _bondSize, _bondSize, disputer),
      abi.encode(true)
    );

    vm.expectEmit();
    emit BondEscalationSettled(_proposalId, _amountPerPledge, _pledgesForDispute);

    disputeManager.disputeResolved(_proposalId);

    (,,,,,,, _status) = disputeManager.proposals(_proposalId);
    (uint256 _resultAmountPerPledge, uint256 _resultBondSize, bool _resultResolved) =
      disputeManager.escalationResults(_proposalId);

    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.DisputerWon));
    assertEq(_resultAmountPerPledge, _amountPerPledge);
    assertEq(_resultBondSize, _bondSize);
    assertEq(_resultResolved, true);
  }

  /**
   * @notice Tests that _disputeResolved pays the winner and the pledgers if the dispute status is DisputerLost
   * @param _proposalId The proposal ID
   * @param _pledgesForDispute The amount of pledges for the dispute
   * @param _pledgesAgainstDispute The amount of pledges against the dispute
   * @param _bondSize The bond size
   */
  function test_payWinnerAndPledgersIfDisputerLost(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    uint256 _bondSize
  ) public {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _bondSize = bound(_bondSize, 1, type(uint128).max);
    _pledgesForDispute = bound(_pledgesForDispute, 1, 2);
    _pledgesAgainstDispute = bound(_pledgesAgainstDispute, 3, 4);

    uint256 _amountPerPledge = _bondSize + (_pledgesForDispute * _bondSize / _pledgesAgainstDispute);

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      proposer,
      0,
      0,
      IEBOStorage.DisputeParameters(_bondSize, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.DisputerLost
    );
    disputeManager.setPledgesForTest(_proposalId, (_pledgesForDispute + _pledgesAgainstDispute) * _bondSize);
    disputeManager.setTotalBondedForTest(proposer, _bondSize);
    disputeManager.setTotalBondedForTest(disputer, _bondSize);
    disputeManager.setBondedForProposalForTest(disputer, _proposalId, _bondSize);
    disputeManager.setBondedForProposalForTest(proposer, _proposalId, _bondSize);
    disputeManager.setDisputeForTest(_proposalId, disputer, 0);
    disputeManager.setBondEscalationForTest(_proposalId, _pledgesForDispute, _pledgesAgainstDispute);

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.slash.selector, disputer, _bondSize, _bondSize, proposer),
      abi.encode(true)
    );

    vm.expectEmit();
    emit BondEscalationSettled(_proposalId, _amountPerPledge, _pledgesAgainstDispute);

    disputeManager.disputeResolved(_proposalId);

    (,,,,,,, _status) = disputeManager.proposals(_proposalId);
    (uint256 _resultAmountPerPledge, uint256 _resultBondSize, bool _resultResolved) =
      disputeManager.escalationResults(_proposalId);

    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.DisputerLost));
    assertEq(_resultAmountPerPledge, _amountPerPledge);
    assertEq(_resultBondSize, _bondSize);
    assertEq(_resultResolved, true);
  }
}
