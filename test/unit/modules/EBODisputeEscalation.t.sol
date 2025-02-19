// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EBODisputeEscalation, IEBODisputeEscalation} from 'contracts/modules/EBODisputeEscalation.sol';

import {IAccessManager} from 'interfaces/common/IAccessManager.sol';
import {IDisputeManager} from 'interfaces/common/IDisputeManager.sol';
import {IEBOStorage, IERC20, IHorizonStaking} from 'interfaces/common/IEBOStorage.sol';

import {Helpers} from 'test/utils/Helpers.t.sol';

import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

/**
 * @title EBODisputeEscalation Unit tests
 */
contract EBODisputeEscalationUnit is Helpers {
  /// Contracts
  EBODisputeEscalationForTest public eboDisputeEscalation;

  IEBOStorage.Parameters public parameters;

  function setUp() public override {
    super.setUp();

    eboDisputeEscalation = new EBODisputeEscalationForTest();

    eboDisputeEscalation.setHorizonStakingForTest(IHorizonStaking(horizonStaking));
    eboDisputeEscalation.setGRTForTest(IERC20(grt));
    parameters = IEBOStorage.Parameters({
      proposalBondSize: 1e18 * 150_000,
      minThawingPeriod: 2_592_000,
      pledgeBondSize: 1e18 * 20_000,
      pledgeWindow: 259_200,
      pledgeRefreshWindow: 3600,
      pledgesMargin: 2,
      maxNumberOfPledges: 10,
      disputeWindow: 604_800
    });

    eboDisputeEscalation.setParametersForTest({_snapshotId: 0, _parameters: parameters});
  }

  function test_ClaimEscalationRewardRevertWhen_TheProposalStatusIsNeitherDisputerWonNorDisputerLost(
    uint256 _proposalId,
    address _pledger,
    uint8 _status
  ) external {
    _status = uint8(bound(uint256(_status), 0, uint256(type(IEBOStorage.ProposalStatus).max)));
    vm.assume(
      _status != uint8(IEBOStorage.ProposalStatus.DisputerWon)
        && _status != uint8(IEBOStorage.ProposalStatus.DisputerLost)
    );

    // When the proposal status is neither DisputerWon nor DisputerLost
    eboDisputeEscalation.setProposalForTest({
      _proposalId: _proposalId,
      _proposal: IEBOStorage.Proposal({
        epoch: 0,
        chainId: '',
        blockNumber: 0,
        proposer: proposer,
        createdAt: block.timestamp,
        parametersSnapshotId: 0,
        status: IEBOStorage.ProposalStatus(_status)
      })
    });

    // It should revert
    vm.expectRevert(
      abi.encodeWithSelector(
        IEBODisputeEscalation.EBODisputeEscalation_ClaimEscalationReward_DisputeHasNoResolution.selector
      )
    );
    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);
  }

  function test_ClaimEscalationRewardRevertWhen_ThePledgerAlreadyClaimed(
    uint256 _proposalId,
    address _pledger
  ) external {
    eboDisputeEscalation.setProposalForTest({
      _proposalId: _proposalId,
      _proposal: IEBOStorage.Proposal({
        epoch: 0,
        chainId: '',
        blockNumber: 0,
        proposer: proposer,
        createdAt: block.timestamp,
        parametersSnapshotId: 0,
        status: IEBOStorage.ProposalStatus.DisputerWon
      })
    });

    // When the pledger already claimed
    eboDisputeEscalation.setPledgerClaimedForTest(_proposalId, _pledger, true);

    // It should revert
    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_ClaimEscalationReward_AlreadyClaimed.selector)
    );
    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);
  }

  function test_ClaimEscalationRewardRevertWhen_ThereIsNoRewardToClaim(
    uint256 _proposalId,
    address _pledger,
    uint256 _forPledges
  ) external {
    _forPledges = bound(_forPledges, 1, type(uint32).max);

    eboDisputeEscalation.setProposalForTest({
      _proposalId: _proposalId,
      _proposal: IEBOStorage.Proposal({
        epoch: 0,
        chainId: '',
        blockNumber: 0,
        proposer: proposer,
        createdAt: block.timestamp,
        parametersSnapshotId: 0,
        status: IEBOStorage.ProposalStatus.DisputerWon
      })
    });

    eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, _pledger, _forPledges);

    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_ClaimEscalationReward_NoRewardToClaim.selector)
    );

    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);
  }

  function test_ClaimEscalationRewardWhenAllThePreconditionsAreMetAndTheStatusIsDisputerWon(
    uint256 _proposalId,
    uint256 _forPledges,
    uint256 _againstPledges,
    uint256 _rewardPerWinningPledge
  ) external {
    _againstPledges = bound(_againstPledges, 1, type(uint32).max - 1);
    _forPledges = bound(_forPledges, _againstPledges + 1, type(uint32).max);
    _rewardPerWinningPledge = bound(_rewardPerWinningPledge, 1, type(uint128).max);

    eboDisputeEscalation.setPledgesAgainstDisputeForTest(_proposalId, pledgerAgainst, _againstPledges);
    eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, pledgerFor, _forPledges);

    eboDisputeEscalation.setDisputeRewardPerWinningPledgeForTest(_proposalId, _rewardPerWinningPledge);
    // When all the preconditions are met and the status is DisputerWon
    eboDisputeEscalation.setProposalStatusForTest(_proposalId, IEBOStorage.ProposalStatus.DisputerWon);

    uint256 _rewardAmount = _forPledges * _rewardPerWinningPledge;

    // It should transfer the reward to the winning pledger
    _mockAndExpect(
      address(grt), abi.encodeWithSelector(IERC20.transfer.selector, pledgerFor, _rewardAmount), abi.encode(true)
    );

    // It should emit the EscalationRewardClaimed event
    vm.expectEmit();
    emit IEBODisputeEscalation.EscalationRewardClaimed(_proposalId, pledgerFor, _rewardAmount);

    eboDisputeEscalation.claimEscalationReward(_proposalId, pledgerFor);

    // It should update the pledger claimed mapping
    assertEq(eboDisputeEscalation.pledgerClaimed(_proposalId, pledgerFor), true);
  }

  function test_ClaimEscalationRewardWhenAllThePreconditionsAreMetAndTheStatusIsDisputerLost(
    uint256 _proposalId,
    address _pledger,
    uint256 _forPledges,
    uint256 _againstPledges,
    uint256 _rewardPerWinningPledge
  ) external {
    _forPledges = bound(_forPledges, 1, type(uint32).max - 1);
    _againstPledges = bound(_againstPledges, _forPledges + 1, type(uint32).max);
    _rewardPerWinningPledge = bound(_rewardPerWinningPledge, 1, type(uint128).max);

    eboDisputeEscalation.setPledgesAgainstDisputeForTest(_proposalId, _pledger, _againstPledges);
    eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, _pledger, _forPledges);

    eboDisputeEscalation.setDisputeRewardPerWinningPledgeForTest(_proposalId, _rewardPerWinningPledge);
    // When all the preconditions are met and the status is DisputerLost
    eboDisputeEscalation.setProposalStatusForTest(_proposalId, IEBOStorage.ProposalStatus.DisputerLost);

    uint256 _rewardAmount = _againstPledges * _rewardPerWinningPledge;

    // It should transfer the reward to the winning pledger
    _mockAndExpect(
      address(grt), abi.encodeWithSelector(IERC20.transfer.selector, _pledger, _rewardAmount), abi.encode(true)
    );

    // It should emit the EscalationRewardClaimed event
    vm.expectEmit();
    emit IEBODisputeEscalation.EscalationRewardClaimed(_proposalId, _pledger, _rewardAmount);

    eboDisputeEscalation.claimEscalationReward(_proposalId, _pledger);

    // It should update the pledger claimed mapping
    assertEq(eboDisputeEscalation.pledgerClaimed(_proposalId, _pledger), true);
  }

  function test_PledgeForDisputeRevertWhen_TheCallerIsNotAValidOperator(uint256 _proposalId) external {
    // When the caller is not a valid operator
    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(
        IHorizonStaking.isAuthorized.selector, pledgerFor, address(eboDisputeEscalation), notProtocolActor
      ),
      abi.encode(false)
    );

    // It should revert
    vm.expectRevert(abi.encodeWithSelector(IAccessManager.AccessManager_OnlyOperator.selector));
    vm.prank(notProtocolActor);
    eboDisputeEscalation.pledgeForDispute(_proposalId, pledgerFor);
  }

  function test_PledgeForDisputeRevertWhen_TheProposalIsNotDisputed(
    uint256 _proposalId,
    address _pledger,
    uint256 _status
  ) external {
    _status = uint8(bound(uint256(_status), 0, uint256(type(IEBOStorage.ProposalStatus).max)));
    vm.assume(_status != uint8(IEBOStorage.ProposalStatus.Disputed));

    // When the proposal is not disputed
    eboDisputeEscalation.setProposalForTest({
      _proposalId: _proposalId,
      _proposal: IEBOStorage.Proposal({
        epoch: 0,
        chainId: '',
        blockNumber: 0,
        proposer: proposer,
        createdAt: block.timestamp,
        parametersSnapshotId: 0,
        status: IEBOStorage.ProposalStatus(_status)
      })
    });

    // It should revert
    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_Pledge_ProposalNotDisputed.selector)
    );

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);
  }

  function test_PledgeForDisputeRevertWhen_ThePledgeWindowHasPassed(uint256 _proposalId, address _pledger) external {
    eboDisputeEscalation.setProposalForTest({
      _proposalId: _proposalId,
      _proposal: IEBOStorage.Proposal({
        epoch: 0,
        chainId: '',
        blockNumber: 0,
        proposer: proposer,
        createdAt: block.timestamp,
        parametersSnapshotId: 0,
        status: IEBOStorage.ProposalStatus.Disputed
      })
    });

    // When the pledge window has passed
    vm.warp(block.timestamp + parameters.pledgeWindow);

    // It should revert
    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_Pledge_EscalationOver.selector));
    vm.prank(_pledger);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);
  }

  function test_PledgeForDisputeRevertWhen_TheAgainstPledgesDoNotSurpassTheForPledges(
    uint256 _proposalId,
    address _pledger
  ) external {
    eboDisputeEscalation.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    // When the 'against' pledges do not surpass the 'for' pledges
    eboDisputeEscalation.setDisputePledgesNumberForTest({
      _proposalId: _proposalId,
      _numberOfPledgesForDispute: 1,
      _numberOfPledgesAgainstDispute: 0
    });

    // It should revert
    vm.expectRevert(
      abi.encodeWithSelector(
        IEBODisputeEscalation.EBODisputeEscalation_Pledge_CannotPledgeForUntilAgainstSurpasses.selector
      )
    );

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeForDispute(_proposalId, _pledger);
  }

  function test_PledgeForDisputeWhenItIsTheFirstPledge(uint256 _proposalId) external {
    eboDisputeEscalation.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    // It should bond the pledge amount
    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, pledgerFor, address(eboDisputeEscalation)),
      abi.encode(
        IHorizonStaking.Provision({
          tokens: parameters.pledgeBondSize * parameters.pledgesMargin,
          tokensThawing: 0,
          sharesThawing: 0,
          maxVerifierCut: eboDisputeEscalation.MAX_MAX_VERIFIER_CUT(),
          thawingPeriod: uint64(parameters.minThawingPeriod),
          createdAt: 0,
          maxVerifierCutPending: 0,
          thawingPeriodPending: 0
        })
      )
    );

    // It should emit the PledgedForDispute event
    vm.expectEmit();
    emit IEBODisputeEscalation.PledgedForDispute(
      _proposalId, pledgerFor, parameters.pledgeBondSize * parameters.pledgesMargin
    );

    vm.prank(pledgerFor);

    // When it is the first pledge
    eboDisputeEscalation.pledgeForDispute(_proposalId, pledgerFor);
    (
      ,
      ,
      uint256 _disputeLastPledgeTimestamp,
      uint256 _numberOfPledgesForDispute,
      uint256 _numberOfPledgesAgainstDispute,
    ) = eboDisputeEscalation.disputes(_proposalId);

    // It should update the dispute number of pledgers `for`
    assertEq(_numberOfPledgesForDispute, parameters.pledgesMargin);
    assertEq(_numberOfPledgesAgainstDispute, 0);

    // It should update the pledger pledges number
    assertEq(eboDisputeEscalation.pledgesForDispute(_proposalId, pledgerFor), parameters.pledgesMargin);

    // It should bond the pledge amount
    assertEq(eboDisputeEscalation.bonds(pledgerFor), parameters.pledgeBondSize * parameters.pledgesMargin);

    // It should set the last pledge timestamp
    assertEq(_disputeLastPledgeTimestamp, block.timestamp);

    // It should add the pledger to the dispute pledgers `for` enum
    assertTrue(_containsAddress(pledgerFor, eboDisputeEscalation.pledgersForDispute(_proposalId)));
  }

  function test_PledgeForDisputeWhenItsNotTheFirstPledge(uint256 _proposalId) external {
    eboDisputeEscalation.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    uint256 _requiredPledges = _calculateRequiredPledges({
      _currentPledgesNumber: 0,
      _pledgesMargin: parameters.pledgesMargin,
      _maxNumberOfPledges: parameters.maxNumberOfPledges,
      _pledgesToSurpass: parameters.pledgesMargin
    });

    // When it is not the first pledge
    eboDisputeEscalation.setDisputePledgesNumberForTest({
      _proposalId: _proposalId,
      _numberOfPledgesForDispute: 0,
      _numberOfPledgesAgainstDispute: parameters.pledgesMargin
    });

    uint256 _amount = parameters.pledgeBondSize * _requiredPledges;

    // It should bond the pledge amount
    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, pledgerFor, address(eboDisputeEscalation)),
      abi.encode(
        IHorizonStaking.Provision({
          tokens: _amount,
          tokensThawing: 0,
          sharesThawing: 0,
          maxVerifierCut: eboDisputeEscalation.MAX_MAX_VERIFIER_CUT(),
          thawingPeriod: uint64(parameters.minThawingPeriod),
          createdAt: 0,
          maxVerifierCutPending: 0,
          thawingPeriodPending: 0
        })
      )
    );

    // It should emit the PledgedForDispute event
    vm.expectEmit();
    emit IEBODisputeEscalation.PledgedForDispute(_proposalId, pledgerFor, _amount);

    vm.prank(pledgerFor);

    // When it is not the first pledge
    eboDisputeEscalation.pledgeForDispute(_proposalId, pledgerFor);

    (,, uint256 _lastPledgeTimestamp, uint256 _numberOfPledgesForDispute,,) = eboDisputeEscalation.disputes(_proposalId);

    // It should set the last pledge timestamp
    assertEq(_lastPledgeTimestamp, block.timestamp);

    // It should add the pledger to the dispute pledgers `for` enum
    assertTrue(_containsAddress(pledgerFor, eboDisputeEscalation.pledgersForDispute(_proposalId)));

    // It should update the dispute number of pledgers `for`
    assertEq(_numberOfPledgesForDispute, _requiredPledges);

    // It should update the pledger pledges number
    assertEq(eboDisputeEscalation.pledgesForDispute(_proposalId, pledgerFor), _requiredPledges);

    // It should bond the pledge amount
    assertEq(eboDisputeEscalation.bonds(pledgerFor), _amount);
  }

  function test_PledgeForDisputeWhenTheMaxPledgeNumberIsReached(uint256 _proposalId) external {
    eboDisputeEscalation.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    uint256 _requiredPledges = _calculateRequiredPledges({
      _currentPledgesNumber: 0,
      _pledgesMargin: parameters.pledgesMargin,
      _maxNumberOfPledges: parameters.maxNumberOfPledges,
      _pledgesToSurpass: parameters.pledgesMargin
    });

    uint256 _amount = parameters.pledgeBondSize * _requiredPledges;

    // It should bond the pledge amount
    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, pledgerFor, address(eboDisputeEscalation)),
      abi.encode(
        IHorizonStaking.Provision({
          tokens: _amount,
          tokensThawing: 0,
          sharesThawing: 0,
          maxVerifierCut: eboDisputeEscalation.MAX_MAX_VERIFIER_CUT(),
          thawingPeriod: uint64(parameters.minThawingPeriod),
          createdAt: 0,
          maxVerifierCutPending: 0,
          thawingPeriodPending: 0
        })
      )
    );

    eboDisputeEscalation.setDisputePledgesNumberForTest({
      _proposalId: _proposalId,
      _numberOfPledgesForDispute: parameters.maxNumberOfPledges - parameters.pledgesMargin * 2,
      _numberOfPledgesAgainstDispute: parameters.maxNumberOfPledges
    });

    // It should emit the DisputeEscalated event
    vm.expectEmit();
    emit IEBODisputeEscalation.DisputeEscalated(_proposalId);

    // It should emit the PledgedForDispute event
    vm.expectEmit();
    emit IEBODisputeEscalation.PledgedForDispute(_proposalId, pledgerFor, _amount);

    vm.prank(pledgerFor);
    eboDisputeEscalation.pledgeForDispute(_proposalId, pledgerFor);

    (,,,,,, IEBOStorage.ProposalStatus _status) = eboDisputeEscalation.proposals(_proposalId);
    (,, uint256 _lastPledgeTimestamp, uint256 _numberOfPledgesForDispute,,) = eboDisputeEscalation.disputes(_proposalId);

    // It should set the last pledge timestamp
    assertEq(_lastPledgeTimestamp, block.timestamp);

    // It should set the proposal status to Escalated
    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.Escalated));

    // It should update the dispute number of pledgers `for`
    assertEq(_numberOfPledgesForDispute, parameters.maxNumberOfPledges);

    // It should update the pledger pledges number
    assertEq(eboDisputeEscalation.pledgesForDispute(_proposalId, pledgerFor), _requiredPledges);

    // It should bond the pledge amount
    assertEq(eboDisputeEscalation.bonds(pledgerFor), _amount);
  }

  function test_PledgeAgainstDisputeRevertWhen_TheCallerIsNotAValidOperator(uint256 _proposalId) external {
    // When the caller is not a valid operator
    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(
        IHorizonStaking.isAuthorized.selector, pledgerAgainst, address(eboDisputeEscalation), notProtocolActor
      ),
      abi.encode(false)
    );

    // It should revert
    vm.expectRevert(abi.encodeWithSelector(IAccessManager.AccessManager_OnlyOperator.selector));
    vm.prank(notProtocolActor);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, pledgerAgainst);
  }

  function test_PledgeAgainstDisputeRevertWhen_TheProposalIsNotDisputed(
    uint256 _proposalId,
    address _pledger,
    uint256 _status
  ) external {
    _status = uint8(bound(uint256(_status), 0, uint256(type(IEBOStorage.ProposalStatus).max)));
    vm.assume(_status != uint8(IEBOStorage.ProposalStatus.Disputed));

    // When the proposal is not disputed
    eboDisputeEscalation.setProposalForTest({
      _proposalId: _proposalId,
      _proposal: IEBOStorage.Proposal({
        epoch: 0,
        chainId: '',
        blockNumber: 0,
        proposer: proposer,
        createdAt: block.timestamp,
        parametersSnapshotId: 0,
        status: IEBOStorage.ProposalStatus(_status)
      })
    });

    // It should revert
    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_Pledge_ProposalNotDisputed.selector)
    );

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, _pledger);
  }

  function test_PledgeAgainstDisputeRevertWhen_ThePledgeWindowHasPassed(uint256 _proposalId, address _pledger) external {
    eboDisputeEscalation.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    // When the pledge window has passed
    vm.warp(block.timestamp + parameters.pledgeWindow);

    // It should revert
    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_Pledge_EscalationOver.selector));
    vm.prank(_pledger);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, _pledger);
  }

  function test_PledgeAgainstDisputeRevertWhen_TheForPledgesDoNotSurpassTheAgainstPledges(
    uint256 _proposalId,
    address _pledger
  ) external {
    eboDisputeEscalation.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    // When the 'for' pledges do not surpass the 'against' pledges
    eboDisputeEscalation.setDisputePledgesNumberForTest({
      _proposalId: _proposalId,
      _numberOfPledgesForDispute: 0,
      _numberOfPledgesAgainstDispute: 1
    });

    // It should revert
    vm.expectRevert(
      abi.encodeWithSelector(
        IEBODisputeEscalation.EBODisputeEscalation_Pledge_CannotPledgeAgainstUntilForSurpasses.selector
      )
    );

    vm.prank(_pledger);
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, _pledger);
  }

  function test_PledgeAgainstDisputeWhenItIsTheFirstPledge(uint256 _proposalId) external {
    eboDisputeEscalation.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    uint256 _amount = parameters.pledgeBondSize * parameters.pledgesMargin;

    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, pledgerAgainst, address(eboDisputeEscalation)),
      abi.encode(
        IHorizonStaking.Provision({
          tokens: _amount,
          tokensThawing: 0,
          sharesThawing: 0,
          maxVerifierCut: eboDisputeEscalation.MAX_MAX_VERIFIER_CUT(),
          thawingPeriod: uint64(parameters.minThawingPeriod),
          createdAt: 0,
          maxVerifierCutPending: 0,
          thawingPeriodPending: 0
        })
      )
    );

    // It should emit the PledgedAgainstDispute event
    vm.expectEmit();
    emit IEBODisputeEscalation.PledgedAgainstDispute(_proposalId, pledgerAgainst, _amount);

    vm.prank(pledgerAgainst);

    // When it is the first pledge
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, pledgerAgainst);
    (
      ,
      ,
      uint256 _disputeLastPledgeTimestamp,
      uint256 _numberOfPledgesForDispute,
      uint256 _numberOfPledgesAgainstDispute,
    ) = eboDisputeEscalation.disputes(_proposalId);

    // It should update the dispute number of pledgers `against`
    assertEq(_numberOfPledgesAgainstDispute, parameters.pledgesMargin);
    assertEq(_numberOfPledgesForDispute, 0);

    // It should update the pledger pledges number
    assertEq(eboDisputeEscalation.pledgesAgainstDispute(_proposalId, pledgerAgainst), parameters.pledgesMargin);

    // It should bond the pledge amount
    assertEq(eboDisputeEscalation.bonds(pledgerAgainst), _amount);

    // It should set the last pledge timestamp
    assertEq(_disputeLastPledgeTimestamp, block.timestamp);

    // It should add the pledger to the dispute pledgers `against` enum
    assertTrue(_containsAddress(pledgerAgainst, eboDisputeEscalation.pledgersAgainstDispute(_proposalId)));
  }

  function test_PledgeAgainstDisputeWhenItsNotTheFirstPledge(uint256 _proposalId) external {
    eboDisputeEscalation.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    uint256 _requiredPledges = _calculateRequiredPledges({
      _currentPledgesNumber: 0,
      _pledgesMargin: parameters.pledgesMargin,
      _maxNumberOfPledges: parameters.maxNumberOfPledges,
      _pledgesToSurpass: parameters.pledgesMargin
    });

    // When it is not the first pledge
    eboDisputeEscalation.setDisputePledgesNumberForTest({
      _proposalId: _proposalId,
      _numberOfPledgesForDispute: parameters.pledgesMargin,
      _numberOfPledgesAgainstDispute: 0
    });

    uint256 _amount = parameters.pledgeBondSize * _requiredPledges;

    // It should bond the pledge amount
    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, pledgerAgainst, address(eboDisputeEscalation)),
      abi.encode(
        IHorizonStaking.Provision({
          tokens: _amount,
          tokensThawing: 0,
          sharesThawing: 0,
          maxVerifierCut: eboDisputeEscalation.MAX_MAX_VERIFIER_CUT(),
          thawingPeriod: uint64(parameters.minThawingPeriod),
          createdAt: 0,
          maxVerifierCutPending: 0,
          thawingPeriodPending: 0
        })
      )
    );

    // It should emit the PledgedAgainstDispute event
    vm.expectEmit();
    emit IEBODisputeEscalation.PledgedAgainstDispute(_proposalId, pledgerAgainst, _amount);

    vm.prank(pledgerAgainst);

    // When it is not the first pledge
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, pledgerAgainst);

    (,, uint256 _lastPledgeTimestamp,, uint256 _numberOfPledgesAgainstDispute,) =
      eboDisputeEscalation.disputes(_proposalId);

    // It should set the last pledge timestamp
    assertEq(_lastPledgeTimestamp, block.timestamp);

    // It should add the pledger to the dispute pledgers `against` enum
    assertTrue(_containsAddress(pledgerAgainst, eboDisputeEscalation.pledgersAgainstDispute(_proposalId)));

    // It should update the dispute number of pledgers `against`
    assertEq(_numberOfPledgesAgainstDispute, _requiredPledges);

    // It should update the pledger pledges number
    assertEq(eboDisputeEscalation.pledgesAgainstDispute(_proposalId, pledgerAgainst), _requiredPledges);

    // It should bond the pledge amount
    assertEq(eboDisputeEscalation.bonds(pledgerAgainst), _amount);
  }

  function test_PledgeAgainstDisputeWhenTheMaxPledgeNumberIsReached(uint256 _proposalId) external {
    eboDisputeEscalation.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    uint256 _requiredPledges = _calculateRequiredPledges({
      _currentPledgesNumber: 0,
      _pledgesMargin: parameters.pledgesMargin,
      _maxNumberOfPledges: parameters.maxNumberOfPledges,
      _pledgesToSurpass: parameters.pledgesMargin
    });

    uint256 _amount = parameters.pledgeBondSize * _requiredPledges;

    // It should bond the pledge amount
    _mockAndExpect(
      address(horizonStaking),
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, pledgerAgainst, address(eboDisputeEscalation)),
      abi.encode(
        IHorizonStaking.Provision({
          tokens: _amount,
          tokensThawing: 0,
          sharesThawing: 0,
          maxVerifierCut: eboDisputeEscalation.MAX_MAX_VERIFIER_CUT(),
          thawingPeriod: uint64(parameters.minThawingPeriod),
          createdAt: 0,
          maxVerifierCutPending: 0,
          thawingPeriodPending: 0
        })
      )
    );

    eboDisputeEscalation.setDisputePledgesNumberForTest({
      _proposalId: _proposalId,
      _numberOfPledgesForDispute: parameters.maxNumberOfPledges,
      _numberOfPledgesAgainstDispute: parameters.maxNumberOfPledges - parameters.pledgesMargin * 2
    });

    // It should emit the DisputeEscalated event
    vm.expectEmit();
    emit IEBODisputeEscalation.DisputeEscalated(_proposalId);

    // It should emit the PledgedAgainstDispute event
    vm.expectEmit();
    emit IEBODisputeEscalation.PledgedAgainstDispute(_proposalId, pledgerAgainst, _amount);

    vm.prank(pledgerAgainst);

    // When the max pledge number is reached
    eboDisputeEscalation.pledgeAgainstDispute(_proposalId, pledgerAgainst);

    (,,,,,, IEBOStorage.ProposalStatus _status) = eboDisputeEscalation.proposals(_proposalId);
    (,, uint256 _lastPledgeTimestamp,, uint256 _numberOfPledgesAgainstDispute,) =
      eboDisputeEscalation.disputes(_proposalId);

    // It should set the last pledge timestamp
    assertEq(_lastPledgeTimestamp, block.timestamp);

    // It should set the proposal status to Escalated
    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.Escalated));

    // It should update the dispute number of pledgers `against`
    assertEq(_numberOfPledgesAgainstDispute, parameters.maxNumberOfPledges);

    // It should update the pledger pledges number
    assertEq(eboDisputeEscalation.pledgesAgainstDispute(_proposalId, pledgerAgainst), _requiredPledges);

    // It should bond the pledge amount
    assertEq(eboDisputeEscalation.bonds(pledgerAgainst), _amount);
  }

  function test_SettleDisputeRevertWhen_TheProposalIsNotDisputed(uint256 _proposalId) external {
    // When the proposal is not disputed

    // It should revert
    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_SettleDispute_ProposalNotDisputed.selector)
    );
    eboDisputeEscalation.settleDispute(_proposalId);
  }

  function test_SettleDisputeRevertWhen_ThePledgeWindowHasNotPassed(uint256 _proposalId) external {
    // When the pledge window has not passed
    eboDisputeEscalation.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    // It should revert
    vm.expectRevert(
      abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_SettleDispute_EscalationNotOver.selector)
    );
    eboDisputeEscalation.settleDispute(_proposalId);
  }

  function test_SettleDisputeWhenCalledAndPledgesForAndAgainstAreZero(uint256 _proposalId) external {
    eboDisputeEscalation.setProposalForTest({
      _proposalId: _proposalId,
      _proposal: IEBOStorage.Proposal({
        epoch: 0,
        chainId: '',
        blockNumber: 0,
        proposer: proposer,
        createdAt: block.timestamp,
        parametersSnapshotId: 0,
        status: IEBOStorage.ProposalStatus.Disputed
      })
    });

    eboDisputeEscalation.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    // When the pledges for and against are zero
    vm.warp(block.timestamp + parameters.pledgeWindow);

    // It should emit the DisputeResolved event
    vm.expectEmit();
    emit IDisputeManager.DisputeResolved(_proposalId, IEBOStorage.ProposalStatus.NoResolution);

    eboDisputeEscalation.settleDispute(_proposalId);

    (,,,,,, IEBOStorage.ProposalStatus _status) = eboDisputeEscalation.proposals(_proposalId);

    // It should unbond the disputer
    assertEq(eboDisputeEscalation.bonds(disputer), 0);

    // It should unbond the proposer
    assertEq(eboDisputeEscalation.bonds(proposer), 0);

    // It should set the proposal status to NoResolution
    assertEq(uint8(_status), uint8(IEBOStorage.ProposalStatus.NoResolution));
  }

  function test_SettleDisputeWhenTheResolutionStatusIsDisputerWonAndTheMinThawingPeriodHasNotPassed(uint256 _proposalId)
    external
  {
    eboDisputeEscalation.setProposalForTest({
      _proposalId: _proposalId,
      _proposal: IEBOStorage.Proposal({
        epoch: 0,
        chainId: '',
        blockNumber: 0,
        proposer: proposer,
        createdAt: block.timestamp,
        parametersSnapshotId: 0,
        status: IEBOStorage.ProposalStatus.Disputed
      })
    });

    eboDisputeEscalation.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    // When the resolution status is DisputerWon
    eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, pledgerFor, 2);
    eboDisputeEscalation.setPledgesAgainstDisputeForTest(_proposalId, pledgerAgainst, 1);

    // It should slash the pledgers `against` the dispute
    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(
        IHorizonStaking.slash.selector,
        pledgerAgainst,
        parameters.pledgeBondSize,
        parameters.pledgeBondSize,
        address(eboDisputeEscalation)
      ),
      ''
    );

    // It should slash the proposer and pay the disputer
    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(
        IHorizonStaking.slash.selector, proposer, parameters.proposalBondSize, parameters.proposalBondSize, disputer
      ),
      ''
    );

    // It should emit the DisputeResolved event with the DisputerWon status
    vm.expectEmit();
    emit IDisputeManager.DisputeResolved(_proposalId, IEBOStorage.ProposalStatus.DisputerWon);

    // When the min thawing period has not passed
    vm.warp(block.timestamp + parameters.pledgeWindow);

    vm.prank(arbitrator);
    eboDisputeEscalation.settleDispute(_proposalId);

    (,,,,,, IEBOStorage.ProposalStatus _proposalStatus) = eboDisputeEscalation.proposals(_proposalId);

    (,,,,, uint256 _rewardPerWinningPledge) = eboDisputeEscalation.disputes(_proposalId);

    // It should unbond the disputer
    assertEq(eboDisputeEscalation.bonds(disputer), 0);

    // It should unbond the proposer
    assertEq(eboDisputeEscalation.bonds(proposer), 0);

    // It should unbond the pledgers `for` the dispute
    assertEq(eboDisputeEscalation.bonds(pledgerFor), 0);

    // It should unbond the pledgers `against` the dispute
    assertEq(eboDisputeEscalation.bonds(pledgerAgainst), 0);

    // It should set the proposal status to DisputerWon
    assertEq(uint8(_proposalStatus), uint8(IEBOStorage.ProposalStatus.DisputerWon));

    // It should set the dispute reward per winning pledge
    assertEq(_rewardPerWinningPledge, parameters.pledgeBondSize / 2);
  }

  function test_SettleDisputeWhenTheResolutionStatusIsDisputerLostAndTheMinThawingPeriodHasNotPassed(
    uint256 _proposalId
  ) external {
    eboDisputeEscalation.setProposalForTest({
      _proposalId: _proposalId,
      _proposal: IEBOStorage.Proposal({
        epoch: 0,
        chainId: '',
        blockNumber: 0,
        proposer: proposer,
        createdAt: block.timestamp,
        parametersSnapshotId: 0,
        status: IEBOStorage.ProposalStatus.Disputed
      })
    });

    eboDisputeEscalation.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    // When the resolution status is DisputerLost
    eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, pledgerFor, 1);
    eboDisputeEscalation.setPledgesAgainstDisputeForTest(_proposalId, pledgerAgainst, 2);

    // It should slash the pledgers `for` the dispute
    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(
        IHorizonStaking.slash.selector,
        pledgerFor,
        parameters.pledgeBondSize,
        parameters.pledgeBondSize,
        address(eboDisputeEscalation)
      ),
      ''
    );

    // It should slash the disputer and pay the proposer
    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(
        IHorizonStaking.slash.selector, disputer, parameters.proposalBondSize, parameters.proposalBondSize, proposer
      ),
      ''
    );

    // It should emit the DisputeResolved event
    vm.expectEmit();
    emit IDisputeManager.DisputeResolved(_proposalId, IEBOStorage.ProposalStatus.DisputerLost);

    // When the min thawing period has not passed
    vm.warp(block.timestamp + parameters.disputeWindow);

    vm.prank(arbitrator);

    eboDisputeEscalation.settleDispute(_proposalId);

    (,,,,,, IEBOStorage.ProposalStatus _proposalStatus) = eboDisputeEscalation.proposals(_proposalId);

    (,,,,, uint256 _rewardPerWinningPledge) = eboDisputeEscalation.disputes(_proposalId);

    // It should unbond the disputer
    assertEq(eboDisputeEscalation.bonds(disputer), 0);

    // It should unbond the proposer
    assertEq(eboDisputeEscalation.bonds(proposer), 0);

    // It should unbond the pledgers `for` the dispute
    assertEq(eboDisputeEscalation.bonds(pledgerFor), 0);

    // It should unbond the pledgers `against` the dispute
    assertEq(eboDisputeEscalation.bonds(pledgerAgainst), 0);

    // It should set the proposal status to DisputerLost
    assertEq(uint8(_proposalStatus), uint8(IEBOStorage.ProposalStatus.DisputerLost));

    // It should set the dispute reward per winning pledge
    assertEq(_rewardPerWinningPledge, parameters.pledgeBondSize / 2);
  }

  function test_SettleDisputeWhenTheResolutionStatusIsDisputerWonAndTheMinThawingPeriodHasPassed(uint256 _proposalId)
    external
  {
    eboDisputeEscalation.setProposalForTest({
      _proposalId: _proposalId,
      _proposal: IEBOStorage.Proposal({
        epoch: 0,
        chainId: '',
        blockNumber: 0,
        proposer: proposer,
        createdAt: block.timestamp,
        parametersSnapshotId: 0,
        status: IEBOStorage.ProposalStatus.Disputed
      })
    });

    eboDisputeEscalation.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, pledgerFor, 2);
    eboDisputeEscalation.setPledgesAgainstDisputeForTest(_proposalId, pledgerAgainst, 1);

    // It should emit the DisputeResolved event with the NoResolution status
    vm.expectEmit();
    emit IDisputeManager.DisputeResolved(_proposalId, IEBOStorage.ProposalStatus.NoResolution);

    // Min thawing period has passed
    vm.warp(block.timestamp + parameters.minThawingPeriod + 1);

    vm.prank(arbitrator);

    // When the resolution status is DisputerWon and the min thawing period has passed
    eboDisputeEscalation.settleDispute(_proposalId);

    (,,,,,, IEBOStorage.ProposalStatus _proposalStatus) = eboDisputeEscalation.proposals(_proposalId);

    // It should unbond the disputer
    assertEq(eboDisputeEscalation.bonds(disputer), 0);

    // It should unbond the proposer
    assertEq(eboDisputeEscalation.bonds(proposer), 0);

    // It should unbond the pledgers `for` the dispute
    assertEq(eboDisputeEscalation.bonds(pledgerFor), 0);

    // It should unbond the pledgers `against` the dispute
    assertEq(eboDisputeEscalation.bonds(pledgerAgainst), 0);

    // It should set the proposal status to NoResolution
    assertEq(uint8(_proposalStatus), uint8(IEBOStorage.ProposalStatus.NoResolution));
  }

  function test_SettleDisputeWhenTheResolutionStatusIsDisputerLostAndTheMinThawingPeriodHasPassed(uint256 _proposalId)
    external
  {
    eboDisputeEscalation.setProposalForTest({
      _proposalId: _proposalId,
      _proposal: IEBOStorage.Proposal({
        epoch: 0,
        chainId: '',
        blockNumber: 0,
        proposer: proposer,
        createdAt: block.timestamp,
        parametersSnapshotId: 0,
        status: IEBOStorage.ProposalStatus.Disputed
      })
    });

    eboDisputeEscalation.setDisputeForTest({
      _proposalId: _proposalId,
      _disputer: disputer,
      _createdAt: block.timestamp,
      _lastPledgeTimestamp: 0
    });

    eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, pledgerFor, 1);
    eboDisputeEscalation.setPledgesAgainstDisputeForTest(_proposalId, pledgerAgainst, 2);

    // It should emit the DisputeResolved event with the NoResolution status
    vm.expectEmit();
    emit IDisputeManager.DisputeResolved(_proposalId, IEBOStorage.ProposalStatus.NoResolution);

    // Min thawing period has passed
    vm.warp(block.timestamp + parameters.minThawingPeriod + 1);

    vm.prank(arbitrator);

    // When the resolution status is DisputerLost and the min thawing period has passed
    eboDisputeEscalation.settleDispute(_proposalId);

    (,,,,,, IEBOStorage.ProposalStatus _proposalStatus) = eboDisputeEscalation.proposals(_proposalId);

    // It should unbond the disputer
    assertEq(eboDisputeEscalation.bonds(disputer), 0);

    // It should unbond the proposer
    assertEq(eboDisputeEscalation.bonds(proposer), 0);

    // It should unbond the pledgers `for` the dispute
    assertEq(eboDisputeEscalation.bonds(pledgerFor), 0);

    // It should unbond the pledgers `against` the dispute
    assertEq(eboDisputeEscalation.bonds(pledgerAgainst), 0);

    // It should set the proposal status to NoResolution
    assertEq(uint8(_proposalStatus), uint8(IEBOStorage.ProposalStatus.NoResolution));
  }

  /**
   * @notice Calculate the required pledges
   * @param _currentPledgesNumber The current number of pledges
   * @param _pledgesMargin The pledge call margin
   * @param _pledgesToSurpass The number of pledges to surpass by pledge margin
   * @param _maxNumberOfPledges The max number of escalations
   * @return _requiredPledges The required pledges
   */
  function _calculateRequiredPledges(
    uint256 _currentPledgesNumber,
    uint256 _pledgesMargin,
    uint256 _pledgesToSurpass,
    uint256 _maxNumberOfPledges
  ) internal pure returns (uint256 _requiredPledges) {
    _requiredPledges = _pledgesToSurpass - _currentPledgesNumber + _pledgesMargin;
    _requiredPledges = _currentPledgesNumber + _requiredPledges > _maxNumberOfPledges
      ? _maxNumberOfPledges - _currentPledgesNumber
      : _requiredPledges;
  }
}

contract EBODisputeEscalationForTest is EBODisputeEscalation, StorageHelper {}
