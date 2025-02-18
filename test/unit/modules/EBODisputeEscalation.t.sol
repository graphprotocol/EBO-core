// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EBODisputeEscalation, IEBODisputeEscalation} from 'contracts/modules/EBODisputeEscalation.sol';

import {IAccessManager} from 'interfaces/common/IAccessManager.sol';

import {IEBOStorage, IERC20, IHorizonStaking} from 'interfaces/common/IEBOStorage.sol';

import {Helpers} from 'test/utils/Helpers.t.sol';

import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

/**
 * @title EBODisputeEscalation Unit tests
 */
contract EBODisputeEscalationUnit is Helpers {
  /// Contracts
  EBODisputeEscalationForTest public eboDisputeEscalation;

  function setUp() public override {
    eboDisputeEscalation = new EBODisputeEscalationForTest();

    eboDisputeEscalation.setHorizonStakingForTest(IHorizonStaking(horizonStaking));
    eboDisputeEscalation.setGRTForTest(IERC20(grt));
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
    vm.expectRevert(
      abi.encodeWithSelector(
        IEBODisputeEscalation.EBODisputeEscalation_ClaimEscalationReward_DisputeHasNoResolution.selector
      )
    );
    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);
  }

  /**
   * @notice Test that claimEscalationReward reverts when the pledger already claimed
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function test_ClaimEscalationRewardRevertWhen_PledgerAlreadyClaim(uint256 _proposalId, address _pledger) external {
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.DisputerWon
    );
    eboDisputeEscalation.setPledgerClaimedForTest(_proposalId, _pledger, true);

    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_ClaimEscalationReward_AlreadyClaimed.selector)
    );
    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);
  }

  /**
   * @notice Test that claimEscalationReward reverts when there is no reward to claim
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _minThawingPeriod The min thawing period
   * @param _forPledges The number of pledges for dispute
   * @param _againstPledges The number of pledges against dispute
   */
  function test_ClaimEscalationRewardRevertWhen_ThereIsNoRewardToClaim(
    uint256 _proposalId,
    address _pledger,
    uint256 _minThawingPeriod,
    uint256 _forPledges,
    uint256 _againstPledges
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _minThawingPeriod = bound(_minThawingPeriod, 1, type(uint64).max);
    _againstPledges = bound(_againstPledges, 1, type(uint32).max - 1);
    _forPledges = bound(_forPledges, _againstPledges + 1, type(uint32).max);
    uint256 _pledgeBondSize = 0;

    eboDisputeEscalation.setParametersForTest({
      _snapshotId: 0,
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 0,
        minThawingPeriod: _minThawingPeriod,
        pledgeBondSize: _pledgeBondSize,
        pledgeWindow: 0,
        pledgeRefreshWindow: 0,
        pledgesMargin: 0,
        maxNumberOfPledges: 0,
        disputeWindow: 0
      })
    });
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.DisputerWon
    );
    eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, _pledger, _forPledges);
    eboDisputeEscalation.setPledgesAgainstDisputeForTest(_proposalId, _pledger, _againstPledges);

    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_ClaimEscalationReward_NoRewardToClaim.selector)
    );

    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);
  }

  /**
   * @notice Test that claimEscalationReward is called when the dispute is resolved and the disputer won
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _forPledges The number of pledges for dispute
   * @param _againstPledges The number of pledges against dispute
   * @param _rewardPerWinningPledge The reward per winning pledge
   */
  function test_ClaimEscalationRewardWhenCalledDisputeIsResolveDisputerWon(
    uint256 _proposalId,
    address _pledger,
    uint256 _forPledges,
    uint256 _againstPledges,
    uint256 _rewardPerWinningPledge
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _againstPledges = bound(_againstPledges, 1, type(uint32).max - 1);
    _forPledges = bound(_forPledges, _againstPledges + 1, type(uint32).max);
    _rewardPerWinningPledge = bound(_rewardPerWinningPledge, 1, type(uint128).max);

    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.DisputerWon
    );
    eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, _pledger, _forPledges);
    eboDisputeEscalation.setPledgesAgainstDisputeForTest(_proposalId, _pledger, _againstPledges);
    eboDisputeEscalation.setEscalationForTest(_proposalId, _forPledges, _againstPledges, _rewardPerWinningPledge);

    uint256 _rewardAmount = _forPledges * _rewardPerWinningPledge;

    _mockAndExpect(
      address(grt), abi.encodeWithSelector(IERC20.transfer.selector, _pledger, _rewardAmount), abi.encode(true)
    );

    vm.expectEmit();
    emit IEBODisputeEscalation.EscalationRewardClaimed(_proposalId, _pledger, _rewardAmount);

    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);

    assertEq(eboDisputeEscalation.pledgerClaimed(_proposalId, _pledger), true);
  }

  /**
   * @notice Test that claimEscalationReward is called when the dispute is resolved and the disputer lost
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _forPledges The number of pledges for dispute
   * @param _againstPledges The number of pledges against dispute
   * @param _rewardPerWinningPledge The reward per winning pledge
   */
  function test_ClaimEscalationRewardWhenCalledDisputeIsResolveDisputerLost(
    uint256 _proposalId,
    address _pledger,
    uint256 _forPledges,
    uint256 _againstPledges,
    uint256 _rewardPerWinningPledge
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _forPledges = bound(_forPledges, 1, type(uint32).max - 1);
    _againstPledges = bound(_againstPledges, _forPledges + 1, type(uint32).max);
    _rewardPerWinningPledge = bound(_rewardPerWinningPledge, 1, type(uint128).max);

    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.DisputerLost
    );
    eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, _pledger, _forPledges);
    eboDisputeEscalation.setPledgesAgainstDisputeForTest(_proposalId, _pledger, _againstPledges);
    eboDisputeEscalation.setEscalationForTest(_proposalId, _forPledges, _againstPledges, _rewardPerWinningPledge);

    uint256 _rewardAmount = _againstPledges * _rewardPerWinningPledge;

    _mockAndExpect(
      address(grt), abi.encodeWithSelector(IERC20.transfer.selector, _pledger, _rewardAmount), abi.encode(true)
    );

    vm.expectEmit();
    emit IEBODisputeEscalation.EscalationRewardClaimed(_proposalId, _pledger, _rewardAmount);

    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);

    assertEq(eboDisputeEscalation.pledgerClaimed(_proposalId, _pledger), true);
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
    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_Pledge_ProposalNotDisputed.selector)
    );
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
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.Disputed
    );

    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_Pledge_EscalationOver.selector));
    vm.prank(_pledger);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeForDispute reverts when called pledgeFor and is against not surpassed
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledgeBondSize The pledges bond size
   * @param _pledgesMargin The pledge call margin
   */
  function test_PledgeForDisputeRevertWhen_CalledPledgeForAndAgainstDidNotSurpassForVotes(
    uint256 _proposalId,
    address _pledger,
    uint256 _pledgeBondSize,
    uint256 _pledgesMargin
  ) external {
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);
    _pledgesMargin = bound(_pledgesMargin, 1, 4);

    uint256 _maxNumberOfPledges = 4;
    eboDisputeEscalation.setParametersForTest({
      _snapshotId: 0,
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 0,
        minThawingPeriod: 0,
        pledgeBondSize: _pledgeBondSize,
        pledgeWindow: 0,
        pledgeRefreshWindow: 0,
        pledgesMargin: _pledgesMargin,
        maxNumberOfPledges: _maxNumberOfPledges,
        disputeWindow: 0
      })
    });
    eboDisputeEscalation.setDisputeForTest(_proposalId, address(0), block.timestamp + 1, block.timestamp + 1);

    // Set the proposal
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.Disputed
    );

    // Set the pledges for to 1 for dispute and 0 against dispute
    eboDisputeEscalation.setEscalationForTest(_proposalId, 1, 0, 0);

    vm.expectRevert(
      abi.encodeWithSelector(
        IEBODisputeEscalation.EBODisputeEscalation_Pledge_CannotPledgeForUntilAgainstSurpasses.selector
      )
    );

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeForDispute works when called pledgeFor and is the first pledge
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledgeBondSize The pledges bond size
   * @param _pledgesMargin The pledge call margin
   */
  function test_PledgeForDisputeWhenCalledPledgeForAndIsTheFirstPledge(
    uint256 _proposalId,
    address _pledger,
    uint256 _pledgeBondSize,
    uint256 _pledgesMargin
  ) external {
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);
    _pledgesMargin = bound(_pledgesMargin, 1, 4);
    uint256 _maxNumberOfPledges = 5;

    eboDisputeEscalation.setParametersForTest({
      _snapshotId: 0,
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 0,
        minThawingPeriod: 0,
        pledgeBondSize: _pledgeBondSize,
        pledgeWindow: 0,
        pledgeRefreshWindow: 0,
        pledgesMargin: _pledgesMargin,
        maxNumberOfPledges: _maxNumberOfPledges,
        disputeWindow: 0
      })
    });

    // Set the proposal max escalation to 1
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.Disputed
    );

    eboDisputeEscalation.setDisputeForTest(_proposalId, address(0), block.timestamp + 1, block.timestamp + 1);

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, _pledger, address(eboDisputeEscalation)),
      abi.encode(
        IHorizonStaking.Provision({
          tokens: _pledgeBondSize * _pledgesMargin,
          tokensThawing: 0,
          sharesThawing: 0,
          maxVerifierCut: eboDisputeEscalation.MAX_MAX_VERIFIER_CUT(),
          thawingPeriod: 0,
          createdAt: 0,
          maxVerifierCutPending: 0,
          thawingPeriodPending: 0
        })
      )
    );

    vm.expectEmit();
    emit IEBODisputeEscalation.PledgedForDispute(_proposalId, _pledger, _pledgeBondSize * _pledgesMargin);

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);

    (,,,,,, IEBOStorage.ProposalStatus _status) = eboDisputeEscalation.proposals(_proposalId);
    (
      ,
      ,
      uint256 _disputeLastPledgeTimestamp,
      uint256 _numberOfPledgesForDispute,
      uint256 _numberOfPledgesAgainstDispute,
    ) = eboDisputeEscalation.disputes(_proposalId);

    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.Disputed));
    assertEq(_numberOfPledgesForDispute, _pledgesMargin);
    assertEq(_numberOfPledgesAgainstDispute, 0);
    assertEq(eboDisputeEscalation.bonds(_pledger), _pledgeBondSize * _pledgesMargin);
    assertEq(_disputeLastPledgeTimestamp, block.timestamp);
  }

  /**
   * @notice Test that pledgeForDispute works when called pledgeFor and surpassing the against
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledgeBondSize The pledges bond size
   */
  function test_PledgeForDisputeWhenCalledPledgeForSurpassingTheAgainst(
    uint256 _proposalId,
    address _pledger,
    uint256 _pledgeBondSize
  ) external {
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);
    uint256 _maxNumberOfPledges = 5;
    uint256 _pledgesMargin = 2;

    eboDisputeEscalation.setParametersForTest({
      _snapshotId: 0,
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 0,
        minThawingPeriod: 0,
        pledgeBondSize: _pledgeBondSize,
        pledgeWindow: 0,
        pledgeRefreshWindow: 0,
        pledgesMargin: _pledgesMargin,
        maxNumberOfPledges: _maxNumberOfPledges,
        disputeWindow: 0
      })
    });

    eboDisputeEscalation.setDisputeForTest(_proposalId, address(0), block.timestamp + 1, block.timestamp + 1);

    uint256 _pledgeFactor = _calculateRequiredPledges(0, _pledgesMargin, _maxNumberOfPledges, 2);

    // Set the proposal
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.Disputed
    );

    // Set the pledges for to 0 for dispute and 2 against dispute
    eboDisputeEscalation.setEscalationForTest(_proposalId, 0, 2, 0);

    // Pledge factor is 2 because the max escalation is 5 and the pledge is 2
    uint256 _amount = _pledgeBondSize * _pledgeFactor;

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, _pledger, address(eboDisputeEscalation)),
      abi.encode(
        IHorizonStaking.Provision({
          tokens: _amount,
          tokensThawing: 0,
          sharesThawing: 0,
          maxVerifierCut: eboDisputeEscalation.MAX_MAX_VERIFIER_CUT(),
          thawingPeriod: 0,
          createdAt: 0,
          maxVerifierCutPending: 0,
          thawingPeriodPending: 0
        })
      )
    );

    vm.expectEmit();
    emit IEBODisputeEscalation.PledgedForDispute(_proposalId, _pledger, _amount);

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);

    (,,,,,, IEBOStorage.ProposalStatus _status) = eboDisputeEscalation.proposals(_proposalId);
    (,,, uint256 _numberOfPledgesForDispute, uint256 _numberOfPledgesAgainstDispute,) =
      eboDisputeEscalation.disputes(_proposalId);

    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.Disputed));
    assertEq(_numberOfPledgesAgainstDispute, 2);
    assertEq(_numberOfPledgesForDispute, _pledgeFactor);
    assertEq(eboDisputeEscalation.bonds(_pledger), _amount);
  }

  /**
   * @notice Test that pledgeForDispute works when called pledgeFor and the dispute escalate
   * @dev In this case, the dispute escalate because the max number of escalations is reached
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledgeBondSize The pledges bond size
   */
  function test_PledgeForDisputeWhenCalledPledgeForAndTheDisputeEscalate(
    uint256 _proposalId,
    address _pledger,
    uint256 _pledgeBondSize
  ) external {
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);

    uint256 _maxNumberOfPledges = 2;
    uint256 _pledgesMargin = 2;

    eboDisputeEscalation.setParametersForTest({
      _snapshotId: 0,
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 0,
        minThawingPeriod: 0,
        pledgeBondSize: _pledgeBondSize,
        pledgeWindow: 0,
        pledgeRefreshWindow: 0,
        pledgesMargin: _pledgesMargin,
        maxNumberOfPledges: _maxNumberOfPledges,
        disputeWindow: 0
      })
    });

    eboDisputeEscalation.setDisputeForTest(_proposalId, address(0), block.timestamp + 1, block.timestamp + 1);

    uint256 _pledgeFactor = _calculateRequiredPledges(0, _pledgesMargin, _maxNumberOfPledges, 4);

    // Set the proposal max escalation to 1
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.Disputed
    );

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, _pledger, address(eboDisputeEscalation)),
      abi.encode(
        IHorizonStaking.Provision({
          tokens: _pledgeBondSize * _pledgeFactor,
          tokensThawing: 0,
          sharesThawing: 0,
          maxVerifierCut: eboDisputeEscalation.MAX_MAX_VERIFIER_CUT(),
          thawingPeriod: 0,
          createdAt: 0,
          maxVerifierCutPending: 0,
          thawingPeriodPending: 0
        })
      )
    );

    // Set the pledges for to 0 for dispute and 2 against dispute
    eboDisputeEscalation.setEscalationForTest(_proposalId, 0, 2, 0);

    vm.expectEmit();
    emit IEBODisputeEscalation.DisputeEscalated(_proposalId);

    vm.expectEmit();
    emit IEBODisputeEscalation.PledgedForDispute(_proposalId, _pledger, _pledgeBondSize * _pledgeFactor);

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);

    (,,,,,, IEBOStorage.ProposalStatus _status) = eboDisputeEscalation.proposals(_proposalId);
    (,,, uint256 _numberOfPledgesForDispute, uint256 _numberOfPledgesAgainstDispute,) =
      eboDisputeEscalation.disputes(_proposalId);

    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.Escalated));
    assertEq(_numberOfPledgesForDispute, _pledgeFactor);
    assertEq(_numberOfPledgesAgainstDispute, 2);
    assertEq(eboDisputeEscalation.bonds(_pledger), _pledgeBondSize * _pledgeFactor);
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
    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_Pledge_ProposalNotDisputed.selector)
    );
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
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.Disputed
    );

    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_Pledge_EscalationOver.selector));
    vm.prank(_pledger);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeAgainstDispute reverts when called pledgeAgains and is against not surpassed
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledgeBondSize The pledges bond size
   */
  function test_PledgeAgainstDisputeRevertWhen_CalledPledgeAgainstAndForVotesDidNotSurpassAgainstVotes(
    uint256 _proposalId,
    address _pledger,
    uint256 _pledgeBondSize
  ) external {
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);

    uint256 _maxNumberOfPledges = 4;

    eboDisputeEscalation.setParametersForTest({
      _snapshotId: 0,
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 0,
        minThawingPeriod: 0,
        pledgeBondSize: _pledgeBondSize,
        pledgeWindow: 0,
        pledgeRefreshWindow: 0,
        pledgesMargin: 0,
        maxNumberOfPledges: _maxNumberOfPledges,
        disputeWindow: 0
      })
    });

    eboDisputeEscalation.setDisputeForTest(_proposalId, address(0), block.timestamp + 1, block.timestamp + 1);

    // Set the proposal
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.Disputed
    );

    // Set the pledges for to 0 for dispute and 1 against dispute
    eboDisputeEscalation.setEscalationForTest(_proposalId, 0, 1, 0);

    vm.expectRevert(
      abi.encodeWithSelector(
        IEBODisputeEscalation.EBODisputeEscalation_Pledge_CannotPledgeAgainstUntilForSurpasses.selector
      )
    );

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, _pledger);
  }

  /**
   * @notice Test that pledgeAgainstDispute works when called pledgeAgainst and is the first pledge
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledgeBondSize The pledges bond size
   * @param _pledgesMargin The pledges margin
   */
  function test_PledgeAgainstDisputeWhenCalledPledgeAgainstAndIsTheFirstPledge(
    uint256 _proposalId,
    address _pledger,
    uint256 _pledgeBondSize,
    uint256 _pledgesMargin
  ) external {
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);
    _pledgesMargin = bound(_pledgesMargin, 1, 4);
    uint256 _maxNumberOfPledges = 5;

    eboDisputeEscalation.setParametersForTest({
      _snapshotId: 0,
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 0,
        minThawingPeriod: 0,
        pledgeBondSize: _pledgeBondSize,
        pledgeWindow: 0,
        pledgeRefreshWindow: 0,
        pledgesMargin: _pledgesMargin,
        maxNumberOfPledges: _maxNumberOfPledges,
        disputeWindow: 0
      })
    });

    // Set the proposal max escalation to 1
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.Disputed
    );

    eboDisputeEscalation.setDisputeForTest(_proposalId, address(0), block.timestamp + 1, block.timestamp + 1);

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, _pledger, address(eboDisputeEscalation)),
      abi.encode(
        IHorizonStaking.Provision({
          tokens: _pledgeBondSize * _pledgesMargin,
          tokensThawing: 0,
          sharesThawing: 0,
          maxVerifierCut: eboDisputeEscalation.MAX_MAX_VERIFIER_CUT(),
          thawingPeriod: 0,
          createdAt: 0,
          maxVerifierCutPending: 0,
          thawingPeriodPending: 0
        })
      )
    );

    vm.expectEmit();
    emit IEBODisputeEscalation.PledgedAgainstDispute(_proposalId, _pledger, _pledgeBondSize * _pledgesMargin);

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, _pledger);

    (,,,,,, IEBOStorage.ProposalStatus _status) = eboDisputeEscalation.proposals(_proposalId);
    (
      ,
      ,
      uint256 _disputeLastPledgeTimestamp,
      uint256 _numberOfPledgesForDispute,
      uint256 _numberOfPledgesAgainstDispute,
    ) = eboDisputeEscalation.disputes(_proposalId);

    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.Disputed));
    assertEq(_numberOfPledgesForDispute, 0);
    assertEq(_numberOfPledgesAgainstDispute, _pledgesMargin);
    assertEq(eboDisputeEscalation.bonds(_pledger), _pledgeBondSize * _pledgesMargin);
    assertEq(_disputeLastPledgeTimestamp, block.timestamp);
  }

  /**
   * @notice Test that pledgeAgainstDispute works when called pledgeAgainst and surpassing the for
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledgeBondSize The pledges bond size
   */
  function test_PledgeAgainstDisputeWhenCalledPledgeAgainstSurpassingTheFor(
    uint256 _proposalId,
    address _pledger,
    uint256 _pledgeBondSize
  ) external {
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);
    uint256 _maxNumberOfPledges = 5;
    uint256 _pledgesMargin = 2;

    eboDisputeEscalation.setParametersForTest({
      _snapshotId: 0,
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 0,
        minThawingPeriod: 0,
        pledgeBondSize: _pledgeBondSize,
        pledgeWindow: 0,
        pledgeRefreshWindow: 0,
        pledgesMargin: _pledgesMargin,
        maxNumberOfPledges: _maxNumberOfPledges,
        disputeWindow: 0
      })
    });

    eboDisputeEscalation.setDisputeForTest(_proposalId, address(0), block.timestamp + 1, block.timestamp + 1);

    uint256 _pledgeFactor = _calculateRequiredPledges(0, _pledgesMargin, _maxNumberOfPledges, 2);

    // Set the proposal
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.Disputed
    );

    // Set the pledges for to 2 for dispute and 0 against dispute
    eboDisputeEscalation.setEscalationForTest(_proposalId, 2, 0, 0);

    // Pledge factor is 2 because the max escalation is 5 and the pledge is 2
    uint256 _amount = _pledgeBondSize * _pledgeFactor;

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, _pledger, address(eboDisputeEscalation)),
      abi.encode(
        IHorizonStaking.Provision({
          tokens: _amount,
          tokensThawing: 0,
          sharesThawing: 0,
          maxVerifierCut: eboDisputeEscalation.MAX_MAX_VERIFIER_CUT(),
          thawingPeriod: 0,
          createdAt: 0,
          maxVerifierCutPending: 0,
          thawingPeriodPending: 0
        })
      )
    );

    vm.expectEmit();
    emit IEBODisputeEscalation.PledgedAgainstDispute(_proposalId, _pledger, _amount);

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, _pledger);

    (,,,,,, IEBOStorage.ProposalStatus _status) = eboDisputeEscalation.proposals(_proposalId);
    (,,, uint256 _numberOfPledgesForDispute, uint256 _numberOfPledgesAgainstDispute,) =
      eboDisputeEscalation.disputes(_proposalId);

    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.Disputed));
    assertEq(_numberOfPledgesForDispute, 2);
    assertEq(_numberOfPledgesAgainstDispute, _pledgeFactor);
    assertEq(eboDisputeEscalation.bonds(_pledger), _amount);
  }

  /**
   * @notice Test that pledgeAgainstDispute works when called pledgeAgainst and the dispute escalate
   * @dev In this case, the dispute escalate because the block.timestamp is greater than the escalation deadline + createdAt
   * and the number of pledges for dispute is equal to the number of pledges against dispute
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledgeBondSize The pledges bond size
   */
  function test_PledgeAgainstDisputeWhenCalledPledgeAgainstAndTheDisputeEscalate(
    uint256 _proposalId,
    address _pledger,
    uint256 _pledgeBondSize
  ) external {
    _pledgeBondSize = bound(_pledgeBondSize, 1, type(uint32).max);

    eboDisputeEscalation.setParametersForTest({
      _snapshotId: 0,
      _parameters: IEBOStorage.Parameters({
        proposalBondSize: 0,
        minThawingPeriod: 0,
        pledgeBondSize: _pledgeBondSize,
        pledgeWindow: 0,
        pledgeRefreshWindow: 0,
        pledgesMargin: 0,
        maxNumberOfPledges: 1,
        disputeWindow: 0
      })
    });

    eboDisputeEscalation.setDisputeForTest(_proposalId, address(0), block.timestamp + 1, block.timestamp + 1);

    // Set the proposal
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.Disputed
    );

    // Set the pledges for to 1 for dispute and 0 against dispute
    eboDisputeEscalation.setEscalationForTest(_proposalId, 1, 0, 0);

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, _pledger, address(eboDisputeEscalation)),
      abi.encode(
        IHorizonStaking.Provision({
          tokens: _pledgeBondSize,
          tokensThawing: 0,
          sharesThawing: 0,
          maxVerifierCut: eboDisputeEscalation.MAX_MAX_VERIFIER_CUT(),
          thawingPeriod: 0,
          createdAt: 0,
          maxVerifierCutPending: 0,
          thawingPeriodPending: 0
        })
      )
    );

    vm.expectEmit();
    emit IEBODisputeEscalation.DisputeEscalated(_proposalId);

    vm.expectEmit();
    emit IEBODisputeEscalation.PledgedAgainstDispute(_proposalId, _pledger, _pledgeBondSize);

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, _pledger);

    (,,,,,, IEBOStorage.ProposalStatus _status) = eboDisputeEscalation.proposals(_proposalId);
    (,,, uint256 _numberOfPledgesForDispute, uint256 _numberOfPledgesAgainstDispute,) =
      eboDisputeEscalation.disputes(_proposalId);

    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.Escalated));
    assertEq(_numberOfPledgesForDispute, 1);
    assertEq(_numberOfPledgesAgainstDispute, 1);
    assertEq(eboDisputeEscalation.bonds(_pledger), _pledgeBondSize);
  }

  /**
   * @notice Test that settleDispute reverts when the proposal is not disputed
   * @param _proposalId The proposal ID
   */
  function test_SettleEscalationRevertWhen_ProposalIsNotDisputed(uint256 _proposalId) external {
    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_SettleDispute_ProposalNotDisputed.selector)
    );
    eboDisputeEscalation.settleDispute(_proposalId);
  }

  /**
   * @notice Test that settleDispute reverts when the escalation is not over
   * @param _proposalId The proposal ID
   */
  function test_SettleEscalationRevertWhen_EscalationIsNotOver(uint256 _proposalId) external {
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.Disputed
    );

    eboDisputeEscalation.setDisputeForTest(_proposalId, address(0), block.timestamp + 1, block.timestamp + 1);

    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_SettleDispute_EscalationNotOver.selector)
    );
    eboDisputeEscalation.settleDispute(_proposalId);
  }

  /**
   * @notice Test that settleDispute works when called in a tie
   * @param _proposalId The proposal ID
   */
  function test_SettleEscalationWhenCalledInATie(uint256 _proposalId) external {
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.Disputed
    );
    eboDisputeEscalation.setEscalationForTest(_proposalId, 0, 0, 0);

    eboDisputeEscalation.settleDispute(_proposalId);
  }

  /**
   * @notice Test that settleDispute works when called and is not a tie
   * @param _proposalId The proposal ID
   */
  function test_SettleEscalationWhenCalledAndIsNotATie(uint256 _proposalId) external {
    eboDisputeEscalation.setProposalForTest(
      _proposalId, 0, '', 0, address(0), 0, 0, IEBOStorage.ProposalStatus.Disputed
    );
    eboDisputeEscalation.setEscalationForTest(_proposalId, 1, 0, 0);

    eboDisputeEscalation.settleDispute(_proposalId);
  }

  /**
   * @notice Create pledges for disputes
   * @param _proposalId The proposal ID
   * @param _pledgers The pledgers
   */
  function _createPledgesDisputes(uint256 _proposalId, address[] memory _pledgers) internal {
    for (uint256 _i; _i < _pledgers.length; ++_i) {
      // Set the pledges for disputes
      // If the bonder is even, then the bonder is for the dispute, else the bonder is against the dispute
      if (_i % 2 == 0) {
        eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, _pledgers[_i], 1);
      } else {
        eboDisputeEscalation.setPledgesAgainstDisputeForTest(_proposalId, _pledgers[_i], 1);
      }
    }
  }

  /**
   * @notice Calculate the required pledges
   * @param _currentAmount The current amount
   * @param _pledgesMargin The pledge call margin
   * @param _maxNumberOfPledges The max number of escalations
   * @param _difference The difference between the number of pledges for dispute and against dispute
   * @return _requiredPledges The required pledges
   */
  function _calculateRequiredPledges(
    uint256 _currentAmount,
    uint256 _pledgesMargin,
    uint256 _maxNumberOfPledges,
    uint256 _difference
  ) internal pure returns (uint256 _requiredPledges) {
    _requiredPledges = _pledgesMargin + _difference;
    _requiredPledges =
      _currentAmount + _requiredPledges > _maxNumberOfPledges ? _maxNumberOfPledges - _currentAmount : _requiredPledges;
  }
}

contract EBODisputeEscalationForTest is EBODisputeEscalation, StorageHelper {}
