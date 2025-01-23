// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EBODisputeEscalation, IEBODisputeEscalation} from 'contracts/modules/EBODisputeEscalation.sol';

import {IAccessManager} from 'interfaces/common/IAccessManager.sol';

import {EnumerableSet} from '@openzeppelin/contracts/utils/structs/EnumerableSet.sol';

import {IEBOStorage, IERC20, IHorizonStaking} from 'interfaces/common/IEBOStorage.sol';

import {IDisputeManager} from 'interfaces/common/IDisputeManager.sol';

import {Helpers} from 'test/utils/Helpers.t.sol';

import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

/**
 * @title EBODisputeEscalation Unit tests
 */
contract EBODisputeEscalationTest is Helpers {
  using EnumerableSet for EnumerableSet.AddressSet;

  /// Contracts
  EBODisputeEscalationForTest public eboDisputeEscalation;

  /// Variables
  EnumerableSet.AddressSet internal _cleanPledgers;

  /// Events
  event EscalationNoResolutionClaimed(uint256 indexed _proposalId, address indexed _pledger, uint256 _released);
  event EscalationRewardClaimed(
    uint256 indexed _proposalId, address indexed _pledger, uint256 _reward, uint256 _released
  );
  event PledgedForDispute(uint256 indexed _proposalId, address indexed _pledger, uint256 _amount);
  event PledgedAgainstDispute(uint256 indexed _proposalId, address indexed _pledger, uint256 _amount);
  event DisputeEscalated(uint256 indexed _proposalId);

  function setUp() public override {
    eboDisputeEscalation = new EBODisputeEscalationForTest();

    eboDisputeEscalation.setHorizonStakingForTest(IHorizonStaking(horizonStaking));
    eboDisputeEscalation.setGRTForTest(IERC20(grt));
  }

  /**
   * @notice Test that the contract reverts when the escalation is not resolved
   * @param _proposalId The proposal ID
   * @param _usersToSlash The number of users to slash
   * @param _maxUsersToSlash The maximum number of users to slash
   */
  function test_SlashRevertWhen_EscalationIsNotResolved(
    uint256 _proposalId,
    uint256 _usersToSlash,
    uint256 _maxUsersToSlash
  ) external {
    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_NoEscalationResult.selector));
    eboDisputeEscalation.slash(_proposalId, _usersToSlash, _maxUsersToSlash);
  }

  /**
   * @notice Test that the contract reverts when the proposal status is NoResolution
   * @param _proposalId The proposal ID
   * @param _usersToSlash The number of users to slash
   * @param _maxUsersToSlash The maximum number of users to slash
   */
  function test_SlashRevertWhen_ProposalStatusHasNoResolution(
    uint256 _proposalId,
    uint256 _usersToSlash,
    uint256 _maxUsersToSlash
  ) external {
    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, 0, 0);
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.NoResolution
    );

    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_DisputeHasNoResolution.selector));
    eboDisputeEscalation.slash(_proposalId, _usersToSlash, _maxUsersToSlash);
  }

  /**
   * @notice Test that slash is called when the proposal status is DisputerWon
   * @param _proposalId The proposal ID
   * @param _usersToSlash The number of users to slash
   * @param _maxUsersToSlash The maximum number of users to slash
   * @param _pledgeBondSize The pledges bond size
   * @param _pledgers The pledgers
   */
  function test_SlashWhenCalledProposalStatusDisputerWon(
    uint256 _proposalId,
    uint256 _usersToSlash,
    uint256 _maxUsersToSlash,
    uint256 _pledgeBondSize,
    address[] memory _pledgers
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);
    _maxUsersToSlash = bound(_maxUsersToSlash, type(uint16).max, type(uint32).max);

    // Clean the duplicate pledgers
    for (uint256 _i; _i < _pledgers.length; ++_i) {
      _cleanPledgers.add(_pledgers[_i]);
    }

    uint256 _cleanLength = _cleanPledgers.length();
    // Set the reasonable bounds for the number of max users to slash
    _usersToSlash = _cleanLength % 2 == 0 ? _cleanLength / 2 : (_cleanLength / 2) + 1;

    // Create pledges for disputes
    _createPledgesDisputes(_proposalId, _cleanPledgers.values());

    // Set the proposal status to DisputerWon
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.DisputerWon
    );
    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, 0, _pledgeBondSize);

    uint256 _disputeBalances;

    // Mock the slash call
    for (uint256 _i; _i < _cleanLength; ++_i) {
      if (_i % 2 != 0) {
        _mockAndExpect(
          horizonStaking,
          abi.encodeWithSelector(
            IHorizonStaking.slash.selector,
            _cleanPledgers.at(_i),
            _pledgeBondSize,
            _pledgeBondSize,
            address(eboDisputeEscalation)
          ),
          abi.encode(true)
        );

        eboDisputeEscalation.setTotalBondedForTest(_cleanPledgers.at(_i), _pledgeBondSize);

        _disputeBalances += _pledgeBondSize;
      }
    }

    eboDisputeEscalation.slash(_proposalId, _usersToSlash, _maxUsersToSlash);

    assertEq(_disputeBalances, eboDisputeEscalation.disputeBalances(_proposalId));
  }

  /**
   * @notice Test that slash is called when the proposal status is DisputerLost
   * @param _proposalId The proposal ID
   * @param _usersToSlash The number of users to slash
   * @param _maxUsersToSlash The maximum number of users to slash
   * @param _pledgeBondSize The pledges bond size
   * @param _pledgers The pledgers
   */
  function test_SlashWhenCalledProposalStatusDisputerLost(
    uint256 _proposalId,
    uint256 _usersToSlash,
    uint256 _maxUsersToSlash,
    uint256 _pledgeBondSize,
    address[] memory _pledgers
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);
    _maxUsersToSlash = bound(_maxUsersToSlash, type(uint16).max, type(uint32).max);

    // Clean the duplicate pledgers
    for (uint256 _i; _i < _pledgers.length; ++_i) {
      _cleanPledgers.add(_pledgers[_i]);
    }

    uint256 _cleanLength = _cleanPledgers.length();

    // Set the reasonable bounds for the number of max users to slash
    _usersToSlash = _cleanLength % 2 == 0 ? _cleanLength / 2 : (_cleanLength / 2) + 1;

    // Create pledges for disputes
    _createPledgesDisputes(_proposalId, _cleanPledgers.values());

    // Set the proposal status to DisputerLost
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.DisputerLost
    );
    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, 0, _pledgeBondSize);

    uint256 _disputeBalances;

    // Mock the slash call
    for (uint256 _i; _i < _cleanLength; ++_i) {
      if (_i % 2 == 0) {
        _mockAndExpect(
          horizonStaking,
          abi.encodeWithSelector(
            IHorizonStaking.slash.selector,
            _cleanPledgers.at(_i),
            _pledgeBondSize,
            _pledgeBondSize,
            address(eboDisputeEscalation)
          ),
          abi.encode(true)
        );

        eboDisputeEscalation.setTotalBondedForTest(_cleanPledgers.at(_i), _pledgeBondSize);

        _disputeBalances += _pledgeBondSize;
      }
    }

    eboDisputeEscalation.slash(_proposalId, _usersToSlash, _maxUsersToSlash);

    assertEq(_disputeBalances, eboDisputeEscalation.disputeBalances(_proposalId));
  }

  /**
   * @notice Test that claimEscalationNoResolution reverts when the escalation is not resolved
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function test_ClaimEscalationNoResolutionRevertWhen_EscalationIsNotResolved(
    uint256 _proposalId,
    address _pledger
  ) external {
    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_NoEscalationResult.selector));
    eboDisputeEscalation.claimEscalationNoResolution(_proposalId, _pledger);
  }

  /**
   * @notice Test that claimEscalationNoResolution reverts when the proposal status has resolution
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function test_ClaimEscalationNoResolutionRevertWhen_ProposalStatusHasResolution(
    uint256 _proposalId,
    address _pledger
  ) external {
    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, 0, 0);

    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_DisputeHasResolution.selector));
    eboDisputeEscalation.claimEscalationNoResolution(_proposalId, _pledger);
  }

  /**
   * @notice Test that claimEscalationNoResolution reverts when the pledger already claimed
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function test_ClaimEscalationNoResolutionRevertWhen_PledgerAlreadyClaim(
    uint256 _proposalId,
    address _pledger
  ) external {
    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, 0, 0);
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.NoResolution
    );
    eboDisputeEscalation.setPledgerClaimedForTest(_proposalId, _pledger, true);

    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_AlreadyClaimed.selector));
    eboDisputeEscalation.claimEscalationNoResolution(_proposalId, _pledger);
  }

  /**
   * @notice Test that claimEscalationNoResolution is called when the escalation is resolved with no resolution
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledgeBondSize The pledges bond size
   */
  function test_ClaimEscalationNoResolutionWhenCalled(
    uint256 _proposalId,
    address _pledger,
    uint256 _pledgeBondSize
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);

    uint256 _pledgeAmount = _pledgeBondSize * 2;

    // Set the escalation results
    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, 0, _pledgeBondSize);
    // Set the proposal status to NoResolution
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.NoResolution
    );
    // Set the dispute pledgers , 1 for dispute and 1 against dispute
    eboDisputeEscalation.setDisputePledgers(_proposalId, _pledger);
    eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, _pledger, 1);
    eboDisputeEscalation.setPledgesAgainstDisputeForTest(_proposalId, _pledger, 1);
    eboDisputeEscalation.setPledgesForTest(_proposalId, _pledgeAmount);
    eboDisputeEscalation.setTotalBondedForTest(_pledger, _pledgeAmount);

    vm.expectEmit();
    emit EscalationNoResolutionClaimed(_proposalId, _pledger, _pledgeAmount);

    eboDisputeEscalation.claimEscalationNoResolution(_proposalId, _pledger);

    assertEq(eboDisputeEscalation.pledges(_proposalId), 0);
    assertEq(eboDisputeEscalation.pledgerClaimed(_proposalId, _pledger), true);
    assertEq(eboDisputeEscalation.totalBonded(_pledger), 0);
  }

  /**
   * @notice Test that claimEscalationReward reverts when the escalation is not resolved
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function test_ClaimEscalationRewardRevertWhen_EscalationIsNotResolved(uint256 _proposalId, address _pledger) external {
    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_NoEscalationResult.selector));
    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);
  }

  /**
   * @notice Test that claimEscalationReward reverts when the proposal status has no resolution
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function test_ClaimEscalationRewardRevertWhen_ProposalStatusHasNoResolution(
    uint256 _proposalId,
    address _pledger
  ) external {
    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, 0, 0);

    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_DisputeHasNoResolution.selector));
    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);
  }

  /**
   * @notice Test that claimEscalationReward reverts when the pledger already claimed
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function test_ClaimEscalationRewardRevertWhen_PledgerAlreadyClaim(uint256 _proposalId, address _pledger) external {
    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, 0, 0);
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.DisputerWon
    );
    eboDisputeEscalation.setPledgerClaimedForTest(_proposalId, _pledger, true);

    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_AlreadyClaimed.selector));
    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);
  }

  /**
   * @notice Test that claimEscalationReward is called when the dispute is resolved and the disputer won
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledgeBondSize The pledges bond size
   * @param _amountPerPledge The amount per pledge
   */
  function test_ClaimEscalationRewardWhenCalledDisputeIsResolveDisputerWon(
    uint256 _proposalId,
    address _pledger,
    uint256 _pledgeBondSize,
    uint256 _amountPerPledge
  ) external {
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);
    _amountPerPledge = bound(_amountPerPledge, _pledgeBondSize, type(uint64).max);

    uint256 _rewardAmount = _amountPerPledge - _pledgeBondSize;

    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, _amountPerPledge, _pledgeBondSize);
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.DisputerWon
    );
    eboDisputeEscalation.setDisputePledgers(_proposalId, _pledger);
    eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, _pledger, 1);
    eboDisputeEscalation.setPledgesForTest(_proposalId, _amountPerPledge);
    eboDisputeEscalation.setTotalBondedForTest(_pledger, _pledgeBondSize);
    eboDisputeEscalation.setDisputeBalancesForTest(_proposalId, _rewardAmount);

    _mockAndExpect(
      address(grt), abi.encodeWithSelector(IERC20.transfer.selector, _pledger, _rewardAmount), abi.encode(true)
    );

    vm.expectEmit();
    emit EscalationRewardClaimed(_proposalId, _pledger, _rewardAmount, _pledgeBondSize);

    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);

    assertEq(eboDisputeEscalation.pledgerClaimed(_proposalId, _pledger), true);
    assertEq(eboDisputeEscalation.pledges(_proposalId), 0);
    assertEq(eboDisputeEscalation.totalBonded(_pledger), 0);
  }

  /**
   * @notice Test that claimEscalationReward is called when the dispute is resolved and the disputer lost
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledgeBondSize The pledges bond size
   * @param _amountPerPledge The amount per pledge
   */
  function test_ClaimEscalationRewardWhenCalledDisputeIsResolveDisputerLost(
    uint256 _proposalId,
    address _pledger,
    uint256 _pledgeBondSize,
    uint256 _amountPerPledge
  ) external {
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);
    _amountPerPledge = bound(_amountPerPledge, _pledgeBondSize, type(uint64).max);

    uint256 _rewardAmount = _amountPerPledge - _pledgeBondSize;

    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, _amountPerPledge, _pledgeBondSize);
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.DisputerLost
    );
    eboDisputeEscalation.setDisputePledgers(_proposalId, _pledger);
    eboDisputeEscalation.setPledgesAgainstDisputeForTest(_proposalId, _pledger, 1);
    eboDisputeEscalation.setPledgesForTest(_proposalId, _amountPerPledge);
    eboDisputeEscalation.setTotalBondedForTest(_pledger, _pledgeBondSize);
    eboDisputeEscalation.setDisputeBalancesForTest(_proposalId, _rewardAmount);

    _mockAndExpect(
      address(grt), abi.encodeWithSelector(IERC20.transfer.selector, _pledger, _rewardAmount), abi.encode(true)
    );

    vm.expectEmit();
    emit EscalationRewardClaimed(_proposalId, _pledger, _rewardAmount, _pledgeBondSize);

    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);

    assertEq(eboDisputeEscalation.pledgerClaimed(_proposalId, _pledger), true);
    assertEq(eboDisputeEscalation.pledges(_proposalId), 0);
    assertEq(eboDisputeEscalation.totalBonded(_pledger), 0);
  }

  /**
   * @notice Test that pledgeForDispute reverts when the caller is not a valid operator
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _badCaller The bad caller
   */
  function test_PledgeForDisputeRevertWhen_CallerIsNotValidOperator(
    uint256 _proposalId,
    address _pledger,
    address _badCaller
  ) external {
    vm.assume(_badCaller != _pledger);
    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.isAuthorized.selector, _pledger, address(eboDisputeEscalation), _badCaller),
      abi.encode(false)
    );

    vm.expectRevert(abi.encodeWithSelector(IAccessManager.AccessManager_OnlyOperator.selector));
    vm.prank(_badCaller);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeForDispute reverts when the proposal is not disputed
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function test_PledgeForDisputeRevertWhen_ProposalIsNotDisputed(uint256 _proposalId, address _pledger) external {
    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_ProposalIsNotDisputed.selector));
    vm.prank(_pledger);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeForDispute reverts when the escalation is over
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function test_PledgeForDisputeRevertWhen_EscalationIsOver(uint256 _proposalId, address _pledger) external {
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.Disputed
    );

    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_EscalationOver.selector));
    vm.prank(_pledger);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeForDispute reverts when the tie is broken during the tying buffer
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _tyingBuffer The tying buffer
   */
  function test_PledgeForDisputeRevertWhen_BreakTieDuringTyingBuffer(
    uint256 _proposalId,
    address _pledger,
    uint256 _tyingBuffer
  ) external {
    _tyingBuffer = bound(_tyingBuffer, block.timestamp + 1, type(uint32).max);

    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, _tyingBuffer, 0, 0, 0),
      IEBOStorage.ProposalStatus.Disputed
    );

    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_CannotBreakTieDuringTyingBuffer.selector)
    );
    vm.prank(_pledger);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeForDispute reverts when the max escalation is reached
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _escalationDeadline The escalation deadline
   * @param _pledgeBondSize The pledges bond size
   */
  function test_PledgeForDisputeRevertWhen_MaxEscalationIsReached(
    uint256 _proposalId,
    address _pledger,
    uint256 _escalationDeadline,
    uint256 _pledgeBondSize
  ) external {
    _escalationDeadline = bound(_escalationDeadline, block.timestamp + 1, type(uint32).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);

    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(_pledgeBondSize, 0, 0, 0, _escalationDeadline, 0),
      IEBOStorage.ProposalStatus.Disputed
    );

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, _pledger, address(eboDisputeEscalation)),
      abi.encode(IHorizonStaking.Provision(_pledgeBondSize, 0, 0, eboDisputeEscalation.MAX_VERIFIER_CUT(), 0, 0, 0, 0))
    );

    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_MaxNumberOfEscalationsReached.selector)
    );

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeForDispute reverts when the number of pledges surpasses the number of pledges against by more than one
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledgesForDispute The number of pledges for dispute
   * @param _escalationDeadline The escalation deadline
   * @param _pledgeBondSize The pledges bond size
   */
  function test_PledgeForDisputeRevertWhen_SurpassByMoreThanOne(
    uint256 _proposalId,
    address _pledger,
    uint256 _pledgesForDispute,
    uint256 _escalationDeadline,
    uint256 _pledgeBondSize
  ) external {
    _escalationDeadline = bound(_escalationDeadline, block.timestamp + 1, type(uint32).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);
    _pledgesForDispute = bound(_pledgesForDispute, 2, type(uint32).max);

    // Set the proposal
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(_pledgeBondSize, 0, 0, _pledgesForDispute + 1, _escalationDeadline, 0),
      IEBOStorage.ProposalStatus.Disputed
    );

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, _pledger, address(eboDisputeEscalation)),
      abi.encode(IHorizonStaking.Provision(_pledgeBondSize, 0, 0, eboDisputeEscalation.MAX_VERIFIER_CUT(), 0, 0, 0, 0))
    );

    // Set the pledges for to 1 for dispute and 0 against dispute
    eboDisputeEscalation.setEscalationForTest(_proposalId, 1, 0);
    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_CanOnlySurpassByOnePledge.selector)
    );
    vm.prank(_pledger);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeForDispute works when called pledgeFor and the dispute escalate
   * @dev In this case, the dispute escalate because the max number of escalations is reached
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _escalationDeadline The escalation deadline
   * @param _pledgeBondSize The pledges bond size
   */
  function test_PledgeForDisputeWhenCalledPledgeForAndTheDisputeEscalate(
    uint256 _proposalId,
    address _pledger,
    uint256 _escalationDeadline,
    uint256 _pledgeBondSize
  ) external {
    _escalationDeadline = bound(_escalationDeadline, block.timestamp + 1, type(uint32).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);

    // Set the proposal max escalation to 1
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(_pledgeBondSize, 0, 0, 1, _escalationDeadline, 0),
      IEBOStorage.ProposalStatus.Disputed
    );

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, _pledger, address(eboDisputeEscalation)),
      abi.encode(IHorizonStaking.Provision(_pledgeBondSize, 0, 0, eboDisputeEscalation.MAX_VERIFIER_CUT(), 0, 0, 0, 0))
    );

    // Set the pledges for to 0 for dispute and 1 against dispute
    eboDisputeEscalation.setEscalationForTest(_proposalId, 0, 1);
    eboDisputeEscalation.setPledgesForTest(_proposalId, _pledgeBondSize);

    vm.expectEmit();
    emit DisputeEscalated(_proposalId);

    vm.expectEmit();
    emit PledgedForDispute(_proposalId, _pledger, _pledgeBondSize);

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);

    (,,,,,,, IEBOStorage.ProposalStatus _status) = eboDisputeEscalation.proposals(_proposalId);
    (uint256 _amountOfPledgesForDispute, uint256 _amountOfPledgesAgainstDispute) =
      eboDisputeEscalation.escalations(_proposalId);

    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.Escalated));
    assertEq(_amountOfPledgesForDispute, 1);
    assertEq(_amountOfPledgesAgainstDispute, 1);
    assertEq(eboDisputeEscalation.pledges(_proposalId), _pledgeBondSize * 2);
    assertEq(eboDisputeEscalation.totalBonded(_pledger), _pledgeBondSize);
  }

  /**
   * @notice Test that pledgeAgainstDispute reverts when the caller is not a valid operator
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _badCaller The bad caller
   */
  function test_PledgeAgainstDisputeRevertWhen_CallerIsNotValidOperator(
    uint256 _proposalId,
    address _pledger,
    address _badCaller
  ) external {
    vm.assume(_badCaller != _pledger);
    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.isAuthorized.selector, _pledger, address(eboDisputeEscalation), _badCaller),
      abi.encode(false)
    );

    vm.expectRevert(abi.encodeWithSelector(IAccessManager.AccessManager_OnlyOperator.selector));
    vm.prank(_badCaller);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeForDispute reverts when the proposal is not disputed
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function test_PledgeAgainstDisputeRevertWhen_ProposalIsNotDisputed(uint256 _proposalId, address _pledger) external {
    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_ProposalIsNotDisputed.selector));
    vm.prank(_pledger);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeAgainstDispute reverts when the escalation is over
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function test_PledgeAgainstDisputeRevertWhen_EscalationIsOver(uint256 _proposalId, address _pledger) external {
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.Disputed
    );

    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_EscalationOver.selector));
    vm.prank(_pledger);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeAgainstDispute reverts when the tie is broken during the tying buffer
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _tyingBuffer The tying buffer
   */
  function test_PledgeAgainstDisputeRevertWhen_BreakTieDuringTyingBuffer(
    uint256 _proposalId,
    address _pledger,
    uint256 _tyingBuffer
  ) external {
    _tyingBuffer = bound(_tyingBuffer, block.timestamp + 1, type(uint32).max);

    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, _tyingBuffer, 0, 0, 0),
      IEBOStorage.ProposalStatus.Disputed
    );

    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_CannotBreakTieDuringTyingBuffer.selector)
    );
    vm.prank(_pledger);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeAgainstDispute reverts when the max escalation is reached
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _escalationDeadline The escalation deadline
   * @param _pledgeBondSize The pledges bond size
   */
  function test_PledgeAgainstDisputeRevertWhen_MaxEscalationIsReached(
    uint256 _proposalId,
    address _pledger,
    uint256 _escalationDeadline,
    uint256 _pledgeBondSize
  ) external {
    _escalationDeadline = bound(_escalationDeadline, block.timestamp + 1, type(uint32).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);

    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(_pledgeBondSize, 0, 0, 0, _escalationDeadline, 0),
      IEBOStorage.ProposalStatus.Disputed
    );

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, _pledger, address(eboDisputeEscalation)),
      abi.encode(IHorizonStaking.Provision(_pledgeBondSize, 0, 0, eboDisputeEscalation.MAX_VERIFIER_CUT(), 0, 0, 0, 0))
    );

    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_MaxNumberOfEscalationsReached.selector)
    );

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeAgainstDispute reverts when the number of pledges surpasses the number of pledges for by more than one
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledgesAgainstDispute The number of pledges against dispute
   * @param _escalationDeadline The escalation deadline
   * @param _pledgeBondSize The pledges bond size
   */
  function test_PledgeAgainstDisputeRevertWhen_SurpassByMoreThanOne(
    uint256 _proposalId,
    address _pledger,
    uint256 _pledgesAgainstDispute,
    uint256 _escalationDeadline,
    uint256 _pledgeBondSize
  ) external {
    _escalationDeadline = bound(_escalationDeadline, block.timestamp + 1, type(uint32).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);
    _pledgesAgainstDispute = bound(_pledgesAgainstDispute, 2, type(uint32).max);

    // Set the proposal
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(_pledgeBondSize, 0, 0, _pledgesAgainstDispute + 1, _escalationDeadline, 0),
      IEBOStorage.ProposalStatus.Disputed
    );

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, _pledger, address(eboDisputeEscalation)),
      abi.encode(IHorizonStaking.Provision(_pledgeBondSize, 0, 0, eboDisputeEscalation.MAX_VERIFIER_CUT(), 0, 0, 0, 0))
    );

    // Set the pledges for to 0 for dispute and 1 against dispute
    eboDisputeEscalation.setEscalationForTest(_proposalId, 0, 1);
    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_CanOnlySurpassByOnePledge.selector)
    );
    vm.prank(_pledger);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeAgainstDispute works when called pledgeAgainst and the dispute escalate
   * @dev In this case, the dispute escalate because the block.timestamp is greater than the escalation deadline + createdAt
   * and the number of pledges for dispute is equal to the number of pledges against dispute
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledgeBondSize The pledges bond size
   * @param _tyingBuffer The tying buffer
   */
  function test_PledgeAgainstDisputeWhenCalledPledgeAgainstAndTheDisputeEscalate(
    uint256 _proposalId,
    address _pledger,
    uint256 _pledgeBondSize,
    uint256 _tyingBuffer,
    uint256 _maxEscalation
  ) external {
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);
    _tyingBuffer = bound(_tyingBuffer, block.timestamp + 1, type(uint32).max);
    _maxEscalation = bound(_maxEscalation, 2, type(uint32).max);

    // Set the proposal
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(_pledgeBondSize, 0, _tyingBuffer, _maxEscalation, 0, 0),
      IEBOStorage.ProposalStatus.Disputed
    );

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, _pledger, address(eboDisputeEscalation)),
      abi.encode(IHorizonStaking.Provision(_pledgeBondSize, 0, 0, eboDisputeEscalation.MAX_VERIFIER_CUT(), 0, 0, 0, 0))
    );

    // Set the pledges for to 1 for dispute and 0 against dispute
    eboDisputeEscalation.setEscalationForTest(_proposalId, 1, 0);
    eboDisputeEscalation.setPledgesForTest(_proposalId, _pledgeBondSize);

    vm.expectEmit();
    emit DisputeEscalated(_proposalId);

    vm.expectEmit();
    emit PledgedAgainstDispute(_proposalId, _pledger, _pledgeBondSize);

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, _pledger);

    (,,,,,,, IEBOStorage.ProposalStatus _status) = eboDisputeEscalation.proposals(_proposalId);
    (uint256 _amountOfPledgesForDispute, uint256 _amountOfPledgesAgainstDispute) =
      eboDisputeEscalation.escalations(_proposalId);

    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.Escalated));
    assertEq(_amountOfPledgesForDispute, 1);
    assertEq(_amountOfPledgesAgainstDispute, 1);
    assertEq(eboDisputeEscalation.pledges(_proposalId), _pledgeBondSize * 2);
    assertEq(eboDisputeEscalation.totalBonded(_pledger), _pledgeBondSize);
  }

  /**
   * @notice Test that settleEscalation works when called
   * @dev As all internal is tested, we only need to test that the function is callable
   * @param _proposalId The proposal ID
   */
  function test_SettleEscalationWhenCalled(uint256 _proposalId) external {
    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, 0, 0);
    vm.expectRevert(abi.encodeWithSelector(IDisputeManager.DisputeManager_AlreadyResolved.selector));
    eboDisputeEscalation.settleEscalation(_proposalId);
  }

  /**
   * @notice Test that getEscalationResult works when called
   * @param _proposalId The proposal ID
   * @param _amountPerPledge The amount per pledge
   * @param _pledgeBondSize The pledges bond size
   */
  function test_GetEscalationResultWhenCalled(
    uint256 _proposalId,
    uint256 _amountPerPledge,
    uint256 _pledgeBondSize
  ) external {
    _amountPerPledge = bound(_amountPerPledge, 1, type(uint32).max);
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);

    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, _amountPerPledge, _pledgeBondSize);

    IEBOStorage.EscalationResult memory _escalationResult = eboDisputeEscalation.getEscalationResult(_proposalId);

    assertEq(_escalationResult.amountPerPledge, _amountPerPledge);
    assertEq(_escalationResult.pledgeBondSize, _pledgeBondSize);
    assertEq(_escalationResult.resolved, true);
  }

  /**
   * @notice Create pledges for disputes
   * @param _proposalId The proposal ID
   * @param _users The users
   */
  function _createPledgesDisputes(uint256 _proposalId, address[] memory _users) internal {
    for (uint256 _i; _i < _users.length; ++_i) {
      eboDisputeEscalation.setDisputePledgers(_proposalId, _users[_i]);

      // Set the pledges for disputes
      // If the user is even, then the user is for the dispute, else the user is against the dispute
      if (_i % 2 == 0) {
        eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, _users[_i], 1);
      } else {
        eboDisputeEscalation.setPledgesAgainstDisputeForTest(_proposalId, _users[_i], 1);
      }
    }
  }
}

contract EBODisputeEscalationForTest is EBODisputeEscalation, StorageHelper {}
