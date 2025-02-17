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

  function test_ResolveDisputeWhenTheThawingPeriodHasPassed(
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

    IEBOStorage.Parameters memory _parameters = IEBOStorage.Parameters({
      proposalBondSize: _proposalBondSize,
      minThawingPeriod: _minThawingPeriod,
      pledgeBondSize: _pledgeBondSize,
      pledgeWindow: 0,
      pledgeRefreshWindow: 0,
      pledgesMargin: 0,
      maxNumberOfPledges: 0,
      disputeWindow: 0
    });

    disputeManager.setParametersForTest({_snapshotId: 0, _parameters: _parameters});

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setProposalForTest({
      _proposalId: _proposalId,
      _epoch: 0,
      _chainId: '',
      _blockNumber: 0,
      _proposer: proposer,
      _createdAt: _createdAt,
      _snapshotId: 0,
      _status: IEBOStorage.ProposalStatus.Disputed
    });
    disputeManager.setBondsForTest(disputer, _proposalBondSize);
    disputeManager.setBondsForTest(proposer, _proposalBondSize);
    disputeManager.setPledgesForDisputeForTest(_proposalId, pledgerFor, _pledgesForDispute);
    disputeManager.setPledgesAgainstDisputeForTest(_proposalId, pledgerAgainst, _pledgesAgainstDispute);
    disputeManager.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: 0,
      _lastPledgeTimestamp: 0
    });
    disputeManager.setEscalationForTest({
      _proposalId: _proposalId,
      _numberOfPledgesForDispute: _pledgesForDispute,
      _numberOfPledgesAgainstDispute: _pledgesAgainstDispute,
      _rewardPerWinningPledge: 0
    });

    // It should emit DisputeResolved
    vm.expectEmit();
    emit IDisputeManager.DisputeResolved(_proposalId, IEBOStorage.ProposalStatus.NoResolution);

    // When the thawing period has passed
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

    // It should unbond the disputer, proposer and pledgers
    _checkAsserts({
      _proposalId: _proposalId,
      _expectedStatus: IEBOStorage.ProposalStatus.NoResolution,
      _expectedRewardPerWinningPledge: 0
    });
  }

  function test_ResolveDisputeWhenTheProposalStatusIsNoResolution(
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

    IEBOStorage.Parameters memory _parameters = IEBOStorage.Parameters({
      proposalBondSize: _proposalBondSize,
      minThawingPeriod: 0,
      pledgeBondSize: _pledgeBondSize,
      pledgeWindow: 0,
      pledgeRefreshWindow: 0,
      pledgesMargin: 0,
      maxNumberOfPledges: 0,
      disputeWindow: 0
    });

    disputeManager.setParametersForTest({_snapshotId: 0, _parameters: _parameters});

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setProposalForTest({
      _proposalId: _proposalId,
      _epoch: 0,
      _chainId: '',
      _blockNumber: 0,
      _proposer: proposer,
      _createdAt: 0,
      _snapshotId: 0,
      _status: IEBOStorage.ProposalStatus.NoResolution
    });
    disputeManager.setBondsForTest(disputer, _proposalBondSize);
    disputeManager.setBondsForTest(proposer, _proposalBondSize);
    disputeManager.setPledgesForDisputeForTest(_proposalId, pledgerFor, _pledgesForDispute);
    disputeManager.setPledgesAgainstDisputeForTest(_proposalId, pledgerAgainst, _pledgesAgainstDispute);
    disputeManager.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: 0,
      _lastPledgeTimestamp: 0
    });
    disputeManager.setEscalationForTest({
      _proposalId: _proposalId,
      _numberOfPledgesForDispute: _pledgesForDispute,
      _numberOfPledgesAgainstDispute: _pledgesAgainstDispute,
      _rewardPerWinningPledge: 0
    });

    // It should emit DisputeResolved event
    vm.expectEmit();
    emit IDisputeManager.DisputeResolved(_proposalId, IEBOStorage.ProposalStatus.NoResolution);

    // When the proposal status is NoResolution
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

    // It should unbond the disputer, proposer and pledgers
    _checkAsserts({
      _proposalId: _proposalId,
      _expectedStatus: IEBOStorage.ProposalStatus.NoResolution,
      _expectedRewardPerWinningPledge: 0
    });
  }

  function test_ResolveDisputeWhenTheProposalStatusIsDisputerWon(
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
    uint256 _rewardPerWinningPledge = _pledgeBondSize * _pledgesAgainstDispute / _pledgesForDispute;

    IEBOStorage.Parameters memory _parameters = IEBOStorage.Parameters({
      proposalBondSize: _proposalBondSize,
      minThawingPeriod: 0,
      pledgeBondSize: _pledgeBondSize,
      pledgeWindow: 0,
      pledgeRefreshWindow: 0,
      pledgesMargin: 0,
      maxNumberOfPledges: 0,
      disputeWindow: 0
    });

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setBondsForTest(disputer, _proposalBondSize);
    disputeManager.setBondsForTest(proposer, _proposalBondSize);
    disputeManager.setBondsForTest(pledgerAgainst, _pledgeBondSize);
    disputeManager.setBondsForTest(pledgerFor, _pledgeBondSize * 2);
    disputeManager.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: 0,
      _lastPledgeTimestamp: 0
    });
    disputeManager.setEscalationForTest({
      _proposalId: _proposalId,
      _numberOfPledgesForDispute: _pledgesForDispute,
      _numberOfPledgesAgainstDispute: _pledgesAgainstDispute,
      _rewardPerWinningPledge: 0
    });
    disputeManager.setPledgesAgainstDisputeForTest(_proposalId, pledgerAgainst, _pledgesAgainstDispute);
    disputeManager.setPledgesForDisputeForTest(_proposalId, pledgerFor, _pledgesForDispute);
    disputeManager.setDisputePledgersForForTest(_proposalId, pledgerFor);
    disputeManager.setDisputePledgersAgainstForTest(_proposalId, pledgerAgainst);

    // It should slash the pledgers `against` the dispute
    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(
        IHorizonStaking.slash.selector, pledgerAgainst, _pledgeBondSize, _pledgeBondSize, address(disputeManager)
      ),
      abi.encode(true)
    );

    // It should pay the disputer and slash the proposer
    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.slash.selector, proposer, _proposalBondSize, _proposalBondSize, disputer),
      abi.encode(true)
    );

    // It should emit DisputeResolved event
    vm.expectEmit();
    emit IDisputeManager.DisputeResolved(_proposalId, IEBOStorage.ProposalStatus.DisputerWon);

    // When the proposal status is DisputerWon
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

    // It should unbond the disputer, proposer and pledgers
    _checkAsserts(_proposalId, IEBOStorage.ProposalStatus.DisputerWon, _rewardPerWinningPledge);
  }

  function test_ResolveDisputeWhenTheProposalStatusIsDisputerLost(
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
    uint256 _rewardPerWinningPledge = _pledgeBondSize * _pledgesForDispute / _pledgesAgainstDispute;

    IEBOStorage.Parameters memory _parameters = IEBOStorage.Parameters({
      proposalBondSize: _proposalBondSize,
      minThawingPeriod: 0,
      pledgeBondSize: _pledgeBondSize,
      pledgeWindow: 0,
      pledgeRefreshWindow: 0,
      pledgesMargin: 0,
      maxNumberOfPledges: 0,
      disputeWindow: 0
    });

    // Set the proposal, pledges, disputer, dispute, and bond escalation
    disputeManager.setBondsForTest(proposer, _proposalBondSize);
    disputeManager.setBondsForTest(disputer, _proposalBondSize);
    disputeManager.setBondsForTest(pledgerFor, _pledgeBondSize * _pledgesForDispute);
    disputeManager.setBondsForTest(pledgerAgainst, _pledgeBondSize * _pledgesAgainstDispute);
    disputeManager.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: 0,
      _lastPledgeTimestamp: 0
    });
    disputeManager.setEscalationForTest({
      _proposalId: _proposalId,
      _numberOfPledgesForDispute: _pledgesForDispute,
      _numberOfPledgesAgainstDispute: _pledgesAgainstDispute,
      _rewardPerWinningPledge: 0
    });
    disputeManager.setPledgesAgainstDisputeForTest(_proposalId, pledgerAgainst, _pledgesAgainstDispute);
    disputeManager.setPledgesForDisputeForTest(_proposalId, pledgerFor, _pledgesForDispute);
    disputeManager.setDisputePledgersForForTest(_proposalId, pledgerFor);
    disputeManager.setDisputePledgersAgainstForTest(_proposalId, pledgerAgainst);

    // It should slash the pledgers `for` the dispute
    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(
        IHorizonStaking.slash.selector, pledgerFor, _pledgeBondSize, _pledgeBondSize, address(disputeManager)
      ),
      abi.encode(true)
    );

    // It should pay the proposer and slash the disputer
    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.slash.selector, disputer, _proposalBondSize, _proposalBondSize, proposer),
      abi.encode(true)
    );

    // It should emit DisputeResolved event
    vm.expectEmit();
    emit IDisputeManager.DisputeResolved(_proposalId, IEBOStorage.ProposalStatus.DisputerLost);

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

    // It should unbond the disputer, proposer and pledgers
    _checkAsserts(_proposalId, IEBOStorage.ProposalStatus.DisputerLost, _rewardPerWinningPledge);
  }

  function test_DisputeWindowHasPassedWhenThePeriodHasElapsed(
    uint256 _proposalCreatedAt,
    uint256 _disputeWindow
  ) external {
    _proposalCreatedAt = bound(_proposalCreatedAt, 1, type(uint32).max);
    _disputeWindow = bound(_disputeWindow, 1, type(uint32).max);

    // When the period has elapsed
    vm.warp(block.timestamp + _disputeWindow + _proposalCreatedAt + 1);

    // It should return true
    assertEq(disputeManager.disputeWindowHasPassed(_proposalCreatedAt, _disputeWindow), true);
  }

  function test_DisputeWindowHasPassedWhenThePeriodHasNotElapsed(
    uint256 _proposalCreatedAt,
    uint256 _disputeWindow
  ) external view {
    // When the period has not elapsed
    _proposalCreatedAt = bound(_proposalCreatedAt, 1, type(uint32).max);
    _disputeWindow = bound(_disputeWindow, 1, type(uint32).max);

    // It should return false
    assertEq(disputeManager.disputeWindowHasPassed(_proposalCreatedAt, _disputeWindow), false);
  }

  function test_PledgeWindowHasPassedWhenThePeriodHasElapsed() external {
    IEBOStorage.Parameters memory _parameters;
    IEBOStorage.Dispute memory _dispute;

    // When the period has elapsed
    vm.warp(block.timestamp + 1);

    // It should return true
    assertEq(disputeManager.escalationTimeHasPassed(_dispute, _parameters), true);
  }

  function test_PledgeWindowHasPassedWhenThePeriodHasNotElapsed(uint256 _disputeCreatedAt) external view {
    // When the period has not elapsed
    _disputeCreatedAt = bound(_disputeCreatedAt, block.timestamp + 1, type(uint32).max);

    IEBOStorage.Parameters memory _parameters;

    IEBOStorage.Dispute memory _dispute = IEBOStorage.Dispute({
      disputer: address(0),
      createdAt: _disputeCreatedAt,
      lastPledgeTimestamp: 0,
      numberOfPledgesForDispute: 0,
      numberOfPledgesAgainstDispute: 0,
      rewardPerWinningPledge: 0
    });

    // It should return false
    assertEq(disputeManager.escalationTimeHasPassed(_dispute, _parameters), false);
  }

  /**
   * @notice Helper function to check the asserts
   * @param _proposalId The proposal ID
   * @param _expectedStatus The expected status
   * @param _expectedRewardPerWinningPledge The expected reward per winning pledge
   */
  function _checkAsserts(
    uint256 _proposalId,
    IEBOStorage.ProposalStatus _expectedStatus,
    uint256 _expectedRewardPerWinningPledge
  ) internal view {
    (,,,,,, IEBOStorage.ProposalStatus _proposalStatus) = disputeManager.proposals(_proposalId);
    (,,,,, uint256 _rewardPerWinningPledge) = disputeManager.disputes(_proposalId);

    assertEq(uint8(_proposalStatus), uint8(_expectedStatus));

    // After the dispute is resolved, the disputer and proposer should have 0 bonds
    assertEq(disputeManager.bonds(disputer), 0);
    assertEq(disputeManager.bonds(proposer), 0);

    // After the dispute is resolved, the pledgers should have 0 bonds
    address[] memory _pledgersForDispute = disputeManager.pledgersForDisputeForTest(_proposalId);
    address[] memory _pledgersAgainstDispute = disputeManager.pledgersAgainstDisputeForTest(_proposalId);

    for (uint256 _i = 0; _i < _pledgersForDispute.length; _i++) {
      assertEq(disputeManager.bonds(_pledgersForDispute[_i]), 0);
    }

    for (uint256 _i = 0; _i < _pledgersAgainstDispute.length; _i++) {
      assertEq(disputeManager.bonds(_pledgersAgainstDispute[_i]), 0);
    }

    assertEq(_rewardPerWinningPledge, _expectedRewardPerWinningPledge);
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
    return _pledgeWindowHasPassed(_dispute, _parameters);
  }
}
