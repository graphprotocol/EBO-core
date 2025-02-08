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
contract DisputeManagerTest is Helpers {
  /// Contracts
  DisputeManagerForTest public disputeManager;

  /// EOAs
  address public pledgerFor;
  address public pledgerAgainst;
  address public proposer;
  address public disputer;

  /// Events
  event DisputeSettled(uint256 indexed _proposalId, uint256 _rewardPerPledge, uint256 _winningPledgersLength);
  event DisputeResolved(uint256 indexed _proposalId, IEBOStorage.ProposalStatus _proposalStatus);
  event DisputeEscalated(uint256 indexed _proposalId);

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
   * @notice Tests that _disputeResolved refunds the disputer proposer and pledgers if the dispute is resolved after the thawing period
   * @param _proposalId The proposal ID
   * @param _pledgesForDispute The amount of pledges for the dispute
   * @param _pledgesAgainstDispute The amount of pledges against the dispute
   * @param _pledgeBondSize The pledges bond size
   * @param _proposalBond The proposal bond
   */
  function test_ResolveDisputeWhenExceedThawingPeriod(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    uint256 _pledgeBondSize,
    uint256 _proposalBond,
    uint256 _createdAt,
    uint256 _minThawingPeriod
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint128).max);
    _proposalBond = bound(_proposalBond, 1, type(uint128).max);
    _pledgesForDispute = bound(_pledgesForDispute, 1, 2);
    _pledgesAgainstDispute = bound(_pledgesAgainstDispute, 1, 2);
    _createdAt = bound(_createdAt, 1, type(uint32).max);
    _minThawingPeriod = bound(_minThawingPeriod, 1, type(uint32).max);
    IEBOStorage.Parameters memory _parameters =
      IEBOStorage.Parameters(_proposalBond, _minThawingPeriod, _pledgeBondSize, 0, 0, 0, 0, 0);

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setProposalForTest(
      _proposalId, 0, '', 0, proposer, _createdAt, 0, IEBOStorage.ProposalStatus.Disputed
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

    _checkAsserts(_proposalId, IEBOStorage.ProposalStatus.NoResolution, _pledgeBondSize, _pledgeBondSize);
  }

  /**
   * @notice Tests that _disputeResolved refunds the disputer if the dispute status is NoResolution
   * @param _proposalId The proposal ID
   * @param _pledgesForDispute The amount of pledges for the dispute
   * @param _pledgesAgainstDispute The amount of pledges against the dispute
   * @param _pledgeBondSize The pledges bond size
   * @param _proposalBond The proposal bond
   */
  function test_ResolveDisputeWhenNoResolution(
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

    IEBOStorage.Parameters memory _parameters = IEBOStorage.Parameters(_proposalBond, 0, _pledgeBondSize, 0, 0, 0, 0, 0);

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setProposalForTest(_proposalId, 0, '', 0, proposer, 0, 0, IEBOStorage.ProposalStatus.NoResolution);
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

    _checkAsserts(_proposalId, IEBOStorage.ProposalStatus.NoResolution, _pledgeBondSize, _pledgeBondSize);
  }

  /**
   * @notice Tests that _disputeResolved pays the winner and the pledgers if the dispute status is DisputerWon
   * @dev   In this case is the regular escalation process who decides the winner
   * @param _proposalId The proposal ID
   * @param _pledgesForDispute The amount of pledges for the dispute
   * @param _pledgesAgainstDispute The amount of pledges against the dispute
   * @param _pledgeBondSize The pledges bond size
   * @param _proposalBond The proposal bond
   * @param _pledgerFor The pledger for
   * @param _pledgerAgainst The pledger against
   */
  function test_ResolveDisputeWhenDisputerWon(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    uint256 _pledgeBondSize,
    uint256 _proposalBond,
    address _pledgerFor,
    address _pledgerAgainst
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint128).max);
    _proposalBond = bound(_proposalBond, 1, type(uint128).max);
    _pledgesForDispute = bound(_pledgesForDispute, 2, 2);
    _pledgesAgainstDispute = bound(_pledgesAgainstDispute, 1, 1);
    vm.assume(_pledgerFor != _pledgerAgainst);

    uint256 _rewardPerPledge = _pledgeBondSize + (_pledgesAgainstDispute * _pledgeBondSize / _pledgesForDispute);

    IEBOStorage.Parameters memory _parameters = IEBOStorage.Parameters(_proposalBond, 0, _pledgeBondSize, 0, 0, 0, 0, 0);

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setPledgesForTest(_proposalId, (_pledgesForDispute + _pledgesAgainstDispute) * _pledgeBondSize);
    disputeManager.setTotalBondedForTest(disputer, _proposalBond);
    disputeManager.setTotalBondedForTest(proposer, _proposalBond);
    disputeManager.setTotalBondedForTest(pledgerAgainst, _pledgeBondSize);
    disputeManager.setTotalBondedForTest(pledgerFor, _pledgeBondSize * 2);
    disputeManager.setBondedForProposalForTest(disputer, _proposalId, _proposalBond);
    disputeManager.setBondedForProposalForTest(proposer, _proposalId, _proposalBond);
    disputeManager.setDisputeForTest(_proposalId, disputer, 0);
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
      abi.encodeWithSelector(IHorizonStaking.slash.selector, proposer, _proposalBond, _proposalBond, disputer),
      abi.encode(true)
    );

    // It should emit DisputeSettled
    vm.expectEmit();
    emit DisputeSettled(_proposalId, _rewardPerPledge, _pledgesForDispute);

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

    _checkAsserts(_proposalId, IEBOStorage.ProposalStatus.DisputerWon, _rewardPerPledge, _pledgeBondSize);
  }

  /**
   * @notice Tests that _disputeResolved pays the winner and the pledgers if the dispute status is DisputerLost
   * @dev   In this case is the regular escalation process who decides the winner
   * @param _proposalId The proposal ID
   * @param _pledgesForDispute The amount of pledges for the dispute
   * @param _pledgesAgainstDispute The amount of pledges against the dispute
   * @param _pledgeBondSize The pledges bond size
   * @param _proposalBond The proposal bond
   * @param _pledgerFor The pledger for
   * @param _pledgerAgainst The pledger against
   */
  function test_ResolveDisputeWhenDisputerLost(
    uint256 _proposalId,
    uint256 _pledgesForDispute,
    uint256 _pledgesAgainstDispute,
    uint256 _pledgeBondSize,
    uint256 _proposalBond,
    address _pledgerFor,
    address _pledgerAgainst
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint128).max);
    _proposalBond = bound(_proposalBond, 1, type(uint128).max);
    _pledgesForDispute = bound(_pledgesForDispute, 1, 1);
    _pledgesAgainstDispute = bound(_pledgesAgainstDispute, 2, 2);
    vm.assume(_pledgerFor != _pledgerAgainst);

    uint256 _rewardPerPledge = _pledgeBondSize + (_pledgesForDispute * _pledgeBondSize / _pledgesAgainstDispute);

    IEBOStorage.Parameters memory _parameters = IEBOStorage.Parameters(_proposalBond, 0, _pledgeBondSize, 0, 0, 0, 0, 0);

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setPledgesForTest(_proposalId, (_pledgesForDispute + _pledgesAgainstDispute) * _pledgeBondSize);
    disputeManager.setTotalBondedForTest(proposer, _proposalBond);
    disputeManager.setTotalBondedForTest(disputer, _proposalBond);
    disputeManager.setTotalBondedForTest(pledgerFor, _pledgeBondSize * _pledgesForDispute);
    disputeManager.setTotalBondedForTest(pledgerAgainst, _pledgeBondSize * _pledgesAgainstDispute);
    disputeManager.setBondedForProposalForTest(disputer, _proposalId, _proposalBond);
    disputeManager.setBondedForProposalForTest(proposer, _proposalId, _proposalBond);
    disputeManager.setDisputeForTest(_proposalId, disputer, 0);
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
      abi.encodeWithSelector(IHorizonStaking.slash.selector, disputer, _proposalBond, _proposalBond, proposer),
      abi.encode(true)
    );

    // It should emit DisputeSettled
    vm.expectEmit();
    emit DisputeSettled(_proposalId, _rewardPerPledge, _pledgesAgainstDispute);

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

    _checkAsserts(_proposalId, IEBOStorage.ProposalStatus.DisputerLost, _rewardPerPledge, _pledgeBondSize);
  }

  /**
   * @notice Tests that checkEscalateDispute emits the DisputeEscalated event when the pledgers for and against reach the max
   * @param _proposalId The proposal ID
   * @param _amountPledgersForDispute The amount of pledges for the dispute
   * @param _amountPledgersAgainstDispute The amount of pledges against the dispute
   */
  function test_CheckEscalateDisputeWhenPledgersForAndAgainstReachTheMax(
    uint256 _proposalId,
    uint256 _amountPledgersForDispute,
    uint256 _amountPledgersAgainstDispute
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _amountPledgersForDispute = bound(_amountPledgersForDispute, 3, 4);
    _amountPledgersAgainstDispute = _amountPledgersForDispute;

    vm.expectEmit();
    emit DisputeEscalated(_proposalId);

    disputeManager.checkEscalateDispute(
      _proposalId, _amountPledgersForDispute, _amountPledgersAgainstDispute, 0, _amountPledgersForDispute, 0
    );

    (,,,,,, IEBOStorage.ProposalStatus _proposalStatus) = disputeManager.proposals(_proposalId);

    assertEq(uint8(_proposalStatus), uint8(IEBOStorage.ProposalStatus.Escalated));
  }

  /**
   * @notice Tests that checkEscalateDispute emits the DisputeEscalated event when the pledgers for and against are in a tie and reach the escalation deadline
   * @param _proposalId The proposal ID
   * @param _amountPledgersForDispute The amount of pledges for the dispute
   * @param _amountPledgersAgainstDispute The amount of pledges against the dispute
   */
  function test_CheckEscalateDisputeWhenPledgersForAndAgainstAreInATieAndReachTheEscalationDeadline(
    uint256 _proposalId,
    uint256 _amountPledgersForDispute,
    uint256 _amountPledgersAgainstDispute
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _amountPledgersForDispute = bound(_amountPledgersForDispute, 3, 4);
    _amountPledgersAgainstDispute = _amountPledgersForDispute;

    uint256 _disputeCreatedAt = block.timestamp - 1;

    vm.expectEmit();
    emit DisputeEscalated(_proposalId);

    disputeManager.checkEscalateDispute(
      _proposalId, _amountPledgersForDispute, _amountPledgersAgainstDispute, _disputeCreatedAt, 0, 0
    );

    (,,,,,, IEBOStorage.ProposalStatus _proposalStatus) = disputeManager.proposals(_proposalId);
    assertEq(uint8(_proposalStatus), uint8(IEBOStorage.ProposalStatus.Escalated));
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
  ) internal view {
    (,,,,,, IEBOStorage.ProposalStatus _proposalStatus) = disputeManager.proposals(_proposalId);
    (uint256 _resultAmountPerPledge, uint256 _resultBondSize) = disputeManager.escalationResults(_proposalId);

    assertEq(uint8(_proposalStatus), uint8(_expectedStatus));
    assertEq(_resultAmountPerPledge, _expectedAmountPerPledge);
    assertEq(_resultBondSize, _expectedBondSize);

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

    assertEq(disputeManager.getDisputePledgersForLengthForTest(_proposalId), 0);
    assertEq(disputeManager.getDisputePledgersAgainstLengthForTest(_proposalId), 0);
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
    _disputeResolved(
      _createdAt,
      _parameters,
      _proposer,
      _disputer,
      _pledgesForDispute,
      _pledgesAgainstDispute,
      _disputeStatus,
      _proposalId
    );
  }

  function checkEscalateDispute(
    uint256 _proposalId,
    uint256 _amountPledgersForDispute,
    uint256 _amountPledgersAgainstDispute,
    uint256 _disputeCreatedAt,
    uint256 _maxNumberOfEscalations,
    uint256 _escalationDeadline
  ) external {
    _checkEscalateDispute(
      _proposalId,
      _amountPledgersForDispute,
      _amountPledgersAgainstDispute,
      _disputeCreatedAt,
      _maxNumberOfEscalations,
      _escalationDeadline
    );
  }
}
