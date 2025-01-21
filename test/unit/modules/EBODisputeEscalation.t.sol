// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EBODisputeEscalation, IEBODisputeEscalation} from 'contracts/modules/EBODisputeEscalation.sol';

import {IAccessManager} from 'interfaces/common/IAccessManager.sol';

import {EnumerableSet} from '@openzeppelin/contracts/utils/structs/EnumerableSet.sol';

import {IEBOStorage, IERC20, IHorizonStaking} from 'interfaces/common/IEBOStorage.sol';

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
      _proposalId, 0, '', 0, address(0), 0, IEBOStorage.ProposalStatus.NoResolution
    );

    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_DisputeHasNoResolution.selector));
    eboDisputeEscalation.slash(_proposalId, _usersToSlash, _maxUsersToSlash);
  }

  /**
   * @notice Test that slash is called when the proposal status is DisputerWon
   * @param _proposalId The proposal ID
   * @param _usersToSlash The number of users to slash
   * @param _maxUsersToSlash The maximum number of users to slash
   * @param _bondSize The bond size
   * @param _pledgers The pledgers
   */
  function test_SlashWhenCalledProposalStatusDisputerWon(
    uint256 _proposalId,
    uint256 _usersToSlash,
    uint256 _maxUsersToSlash,
    uint256 _bondSize,
    address[] memory _pledgers
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _bondSize = bound(_bondSize, 1, type(uint32).max);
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
      _proposalId, 0, '', 0, address(0), 0, IEBOStorage.ProposalStatus.DisputerWon
    );
    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, 0, _bondSize);

    uint256 _disputeBalances;

    // Mock the slash call
    for (uint256 _i; _i < _cleanLength; ++_i) {
      if (_i % 2 != 0) {
        _mockAndExpect(
          horizonStaking,
          abi.encodeWithSelector(
            IHorizonStaking.slash.selector, _cleanPledgers.at(_i), _bondSize, _bondSize, address(eboDisputeEscalation)
          ),
          abi.encode(true)
        );

        eboDisputeEscalation.setTotalBondedForTest(_cleanPledgers.at(_i), _bondSize);

        _disputeBalances += _bondSize;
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
   * @param _bondSize The bond size
   * @param _pledgers The pledgers
   */
  function test_SlashWhenCalledProposalStatusDisputerLost(
    uint256 _proposalId,
    uint256 _usersToSlash,
    uint256 _maxUsersToSlash,
    uint256 _bondSize,
    address[] memory _pledgers
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _bondSize = bound(_bondSize, 1, type(uint32).max);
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
      _proposalId, 0, '', 0, address(0), 0, IEBOStorage.ProposalStatus.DisputerLost
    );
    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, 0, _bondSize);

    uint256 _disputeBalances;

    // Mock the slash call
    for (uint256 _i; _i < _cleanLength; ++_i) {
      if (_i % 2 == 0) {
        _mockAndExpect(
          horizonStaking,
          abi.encodeWithSelector(
            IHorizonStaking.slash.selector, _cleanPledgers.at(_i), _bondSize, _bondSize, address(eboDisputeEscalation)
          ),
          abi.encode(true)
        );

        eboDisputeEscalation.setTotalBondedForTest(_cleanPledgers.at(_i), _bondSize);

        _disputeBalances += _bondSize;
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
      _proposalId, 0, '', 0, address(0), 0, IEBOStorage.ProposalStatus.NoResolution
    );
    eboDisputeEscalation.setPledgerClaimedForTest(_proposalId, _pledger, true);

    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_AlreadyClaimed.selector));
    eboDisputeEscalation.claimEscalationNoResolution(_proposalId, _pledger);
  }

  /**
   * @notice Test that claimEscalationNoResolution is called when the escalation is resolved with no resolution
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _bondSize The bond size
   */
  function test_ClaimEscalationNoResolutionWhenCalled(
    uint256 _proposalId,
    address _pledger,
    uint256 _bondSize
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _bondSize = bound(_bondSize, 1, type(uint32).max);

    uint256 _pledgeAmount = _bondSize * 2;

    // Set the escalation results
    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, 0, _bondSize);
    // Set the proposal status to NoResolution
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, IEBOStorage.ProposalStatus.NoResolution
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
      _proposalId, 0, '', 0, address(0), 0, IEBOStorage.ProposalStatus.DisputerWon
    );
    eboDisputeEscalation.setPledgerClaimedForTest(_proposalId, _pledger, true);

    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_AlreadyClaimed.selector));
    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);
  }

  /**
   * @notice Test that claimEscalationReward is called when the dispute is resolved and the disputer won
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _bondSize The bond size
   * @param _amountPerPledge The amount per pledge
   */
  function test_ClaimEscalationRewardWhenCalledDisputeIsResolveDisputerWon(
    uint256 _proposalId,
    address _pledger,
    uint256 _bondSize,
    uint256 _amountPerPledge
  ) external {
    _bondSize = bound(_bondSize, 1, type(uint32).max);
    _amountPerPledge = bound(_amountPerPledge, _bondSize, type(uint64).max);

    uint256 _rewardAmount = _amountPerPledge - _bondSize;

    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, _amountPerPledge, _bondSize);
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, IEBOStorage.ProposalStatus.DisputerWon
    );
    eboDisputeEscalation.setDisputePledgers(_proposalId, _pledger);
    eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, _pledger, 1);
    eboDisputeEscalation.setPledgesForTest(_proposalId, _amountPerPledge);
    eboDisputeEscalation.setTotalBondedForTest(_pledger, _bondSize);
    eboDisputeEscalation.setDisputeBalancesForTest(_proposalId, _rewardAmount);

    _mockAndExpect(
      address(grt), abi.encodeWithSelector(IERC20.transfer.selector, _pledger, _rewardAmount), abi.encode(true)
    );

    vm.expectEmit();
    emit EscalationRewardClaimed(_proposalId, _pledger, _rewardAmount, _bondSize);

    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);

    assertEq(eboDisputeEscalation.pledgerClaimed(_proposalId, _pledger), true);
    assertEq(eboDisputeEscalation.pledges(_proposalId), 0);
    assertEq(eboDisputeEscalation.totalBonded(_pledger), 0);
  }

  /**
   * @notice Test that claimEscalationReward is called when the dispute is resolved and the disputer lost
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _bondSize The bond size
   * @param _amountPerPledge The amount per pledge
   */
  function test_ClaimEscalationRewardWhenCalledDisputeIsResolveDisputerLost(
    uint256 _proposalId,
    address _pledger,
    uint256 _bondSize,
    uint256 _amountPerPledge
  ) external {
    _bondSize = bound(_bondSize, 1, type(uint32).max);
    _amountPerPledge = bound(_amountPerPledge, _bondSize, type(uint64).max);

    uint256 _rewardAmount = _amountPerPledge - _bondSize;

    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, _amountPerPledge, _bondSize);
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, IEBOStorage.ProposalStatus.DisputerLost
    );
    eboDisputeEscalation.setDisputePledgers(_proposalId, _pledger);
    eboDisputeEscalation.setPledgesAgainstDisputeForTest(_proposalId, _pledger, 1);
    eboDisputeEscalation.setPledgesForTest(_proposalId, _amountPerPledge);
    eboDisputeEscalation.setTotalBondedForTest(_pledger, _bondSize);
    eboDisputeEscalation.setDisputeBalancesForTest(_proposalId, _rewardAmount);

    _mockAndExpect(
      address(grt), abi.encodeWithSelector(IERC20.transfer.selector, _pledger, _rewardAmount), abi.encode(true)
    );

    vm.expectEmit();
    emit EscalationRewardClaimed(_proposalId, _pledger, _rewardAmount, _bondSize);

    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);

    assertEq(eboDisputeEscalation.pledgerClaimed(_proposalId, _pledger), true);
    assertEq(eboDisputeEscalation.pledges(_proposalId), 0);
    assertEq(eboDisputeEscalation.totalBonded(_pledger), 0);
  }

  function test_PledgeForDisputeRevertWhen_CallerIsNotValidOperator(uint256 _proposalId, address _pledger) external {
    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(
        IHorizonStaking.isAuthorized.selector, _pledger, address(eboDisputeEscalation), address(this)
      ),
      abi.encode(false)
    );
    vm.expectRevert(abi.encodeWithSelector(IAccessManager.AccessManager_OnlyOperator.selector));
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);
  }

  function test_PledgeForDisputeRevertWhen_EscalationIsOver(uint256 _proposalId, address _pledger) external {
    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeManager_EscalationOver.selector));
    vm.prank(_pledger);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);
  }

  function test_PledgeForDisputeRevertWhen_BreakTieDuringTyingBuffer(uint256 _proposalId, address _pledger) external {
    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeManager_CannotBreakTieDuringTyingBuffer.selector)
    );
    vm.prank(_pledger);

    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);
  }

  function test_PledgeForDisputeRevertWhen_MaxEscalationIsReached() external {
    // It should revert
  }

  function test_PledgeForDisputeRevertWhen_SurpassByMoreThanOne() external {
    // It should revert
  }

  function test_PledgeForDisputeWhenCalled() external {
    // It should bond the pledge amount
    // It should pledge for
    // It emit DisputeEscalated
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
