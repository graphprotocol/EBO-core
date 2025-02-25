// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from 'forge-std/Test.sol';

import {Deploy} from 'script/Deploy.s.sol';

import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';

import {IERC20} from '@openzeppelin/contracts/token/ERC20/IERC20.sol';

import {IEpochManager} from 'interfaces/external/IEpochManager.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

import {IEBO} from 'interfaces/IEBO.sol';
import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';

import {
  ARBITRATOR_RESOLUTION_WINDOW,
  ARBITRUM_SEPOLIA_EPOCH_MANAGER,
  ARBITRUM_SEPOLIA_GRAPH_TOKEN,
  ARBITRUM_SEPOLIA_HORIZON_STAKING,
  DISPUTE_WINDOW,
  ETHEREUM_CHAIN_ID,
  MAX_NUMBER_OF_PLEDGES,
  MIN_THAWING_PERIOD,
  OPTIMISM_CHAIN_ID,
  PLEDGE_BOND_SIZE,
  PLEDGE_REFRESH_WINDOW,
  PLEDGE_WINDOW,
  PROPOSAL_BOND_SIZE
} from 'script/Constants.sol';

contract IntegrationBase is Deploy, Test {
  uint256 internal constant _ARBITRUM_SEPOLIA_FORK_BLOCK = 83_750_000;

  // Actors
  address internal _proposer;
  address internal _disputer;
  address internal _pledgerA;
  address internal _pledgerB;
  address internal _pledgerC;
  address internal _pledgerD;
  address internal _pledgerE;
  address internal _pledgerF;
  address internal _pledgerG;
  address internal _pledgerH;

  address[] internal _pledgers;

  // Data
  uint256 internal _lastProposalEpoch;
  uint256 internal _lastProposalId;
  uint256 internal _lastProposalBlockNumber;
  uint256 internal _lastProposalCreatedAt;

  function setUp() public virtual override {
    vm.createSelectFork(vm.rpcUrl('arbitrum-sepolia'), _ARBITRUM_SEPOLIA_FORK_BLOCK);

    super.setUp();

    // Set actor accounts
    _proposer = makeAddr('Proposer');
    _disputer = makeAddr('Disputer');
    _pledgerA = makeAddr('PledgerA');
    _pledgerB = makeAddr('PledgerB');
    _pledgerC = makeAddr('PledgerC');
    _pledgerD = makeAddr('PledgerD');
    _pledgerE = makeAddr('PledgerE');
    _pledgerF = makeAddr('PledgerF');
    _pledgerG = makeAddr('PledgerG');
    _pledgerH = makeAddr('PledgerH');

    _pledgers.push(_pledgerA);
    _pledgers.push(_pledgerB);
    _pledgers.push(_pledgerC);
    _pledgers.push(_pledgerD);
    _pledgers.push(_pledgerE);
    _pledgers.push(_pledgerF);
    _pledgers.push(_pledgerG);
    _pledgers.push(_pledgerH);

    // Run deployment script
    run();

    _initalGRTStake();
    _createInitialProvisions();
  }

  /// @inheritdoc Deploy
  function _setInitParams() internal override {
    string[] memory _chainIds = new string[](2);
    _chainIds[0] = ETHEREUM_CHAIN_ID;
    _chainIds[1] = OPTIMISM_CHAIN_ID;

    IEBOStorage.Parameters memory _parameters = IEBOStorage.Parameters({
      proposalBondSize: PROPOSAL_BOND_SIZE,
      minThawingPeriod: MIN_THAWING_PERIOD,
      pledgeBondSize: PLEDGE_BOND_SIZE,
      pledgeWindow: PLEDGE_WINDOW,
      pledgeRefreshWindow: PLEDGE_REFRESH_WINDOW,
      maxNumberOfPledges: MAX_NUMBER_OF_PLEDGES,
      disputeWindow: DISPUTE_WINDOW
    });

    initParams = IEBO.EBOInitializationParams({
      arbitrator: makeAddr('Arbitrator'),
      council: makeAddr('Council'),
      grt: IERC20(ARBITRUM_SEPOLIA_GRAPH_TOKEN),
      horizonStaking: IHorizonStaking(ARBITRUM_SEPOLIA_HORIZON_STAKING),
      epochManager: IEpochManager(ARBITRUM_SEPOLIA_EPOCH_MANAGER),
      startEpoch: 0,
      chainIds: _chainIds,
      parameters: _parameters,
      arbitratorResolutionWindow: ARBITRATOR_RESOLUTION_WINDOW
    });
  }

  function _initalGRTStake() internal {
    _stakeGRT(_proposer, initParams.parameters.proposalBondSize);
    _stakeGRT(_disputer, initParams.parameters.proposalBondSize);
    uint256 _pledgerStake = initParams.parameters.pledgeBondSize * initParams.parameters.maxNumberOfPledges;
    for (uint256 i = 0; i < _pledgers.length; i++) {
      _stakeGRT(_pledgers[i], _pledgerStake);
    }
  }

  function _createInitialProvisions() internal {
    _provision(
      _proposer,
      initParams.parameters.proposalBondSize,
      eboProxy.MAX_MAX_VERIFIER_CUT(),
      uint64(initParams.parameters.minThawingPeriod)
    );
    _provision(
      _disputer,
      initParams.parameters.proposalBondSize,
      eboProxy.MAX_MAX_VERIFIER_CUT(),
      uint64(initParams.parameters.minThawingPeriod)
    );
    uint256 _pledgerStake = initParams.parameters.pledgeBondSize * initParams.parameters.maxNumberOfPledges;
    for (uint256 i = 0; i < _pledgers.length; i++) {
      _provision(
        _pledgers[i], _pledgerStake, eboProxy.MAX_MAX_VERIFIER_CUT(), uint64(initParams.parameters.minThawingPeriod)
      );
    }
  }

  function _stakeGRT(address _actor, uint256 _amount) internal {
    vm.startPrank(_actor);
    deal(address(grt), _actor, _amount, true);
    grt.approve(address(horizonStaking), _amount);
    horizonStaking.stake(_amount);
    vm.stopPrank();
  }

  function _provision(address _provisioner, uint256 _amount, uint32 _maxVerifierCut, uint64 _thawingPeriod) internal {
    vm.startPrank(_provisioner);
    horizonStaking.provision({
      _serviceProvider: _provisioner,
      _verifier: address(eboProxy),
      _tokens: _amount,
      _maxVerifierCut: _maxVerifierCut,
      _thawingPeriod: _thawingPeriod
    });
    vm.stopPrank();
  }

  function _propose(string memory _chainId) internal {
    // Fetch current epoch
    _lastProposalEpoch = initParams.epochManager.currentEpoch();
    _lastProposalBlockNumber = block.number;
    vm.prank(_proposer);
    eboProxy.propose(_lastProposalEpoch, _chainId, _lastProposalBlockNumber, _proposer);
    _lastProposalId++;
    _lastProposalCreatedAt = block.timestamp;
  }

  function _dispute(uint256 _proposalId) internal {
    vm.prank(_disputer);
    eboProxy.dispute(_proposalId, _disputer);
  }

  function _pledgeForDispute(uint256 _proposalId, address _pledger) internal {
    vm.prank(_pledger);
    eboProxy.pledgeForDispute(_proposalId, _pledger);
  }

  function _pledgeAgainstDispute(uint256 _proposalId, address _pledger) internal {
    vm.prank(_pledger);
    eboProxy.pledgeAgainstDispute(_proposalId, _pledger);
  }

  function _settleDispute(uint256 _proposalId) internal {
    eboProxy.settleDispute(_proposalId);
  }

  function _resolveDispute(uint256 _proposalId, IEBOStorage.ProposalStatus _resolutionStatus) internal {
    vm.prank(arbitrator);
    eboProxy.resolve(_proposalId, _resolutionStatus);
  }

  function _claimEscalationReward(uint256 _proposalId, address _pledger) internal {
    eboProxy.claimEscalationReward(_proposalId, _pledger);
  }

  function _finalize(uint256 _proposalId) internal {
    eboProxy.finalize(_proposalId);
  }

  function _amendEpochBlock(uint256 _proposalId, uint256 _blockNumber) internal {
    vm.prank(arbitrator);
    eboProxy.amendEpochBlock(_proposalId, _blockNumber);
  }
}

contract SanityChecks is IntegrationBase {
  function test_FinalizeSanityCheck() public {
    _propose(ETHEREUM_CHAIN_ID);

    // The dispute window elapses
    vm.warp(block.timestamp + initParams.parameters.disputeWindow);

    _finalize(_lastProposalId);

    (
      uint256 _epoch,
      string memory _chainId,
      uint256 _blockNumber,
      address _proposer,
      uint256 _proposalCreatedAt,
      uint256 _parametersSnapshotId,
      IEBOStorage.ProposalStatus _proposalStatus
    ) = eboProxy.proposals(_lastProposalId);

    assertEq(_epoch, _lastProposalEpoch);
    assertEq(_chainId, ETHEREUM_CHAIN_ID);
    assertEq(_blockNumber, _lastProposalBlockNumber);
    assertEq(_proposer, _proposer);
    assertEq(_proposalCreatedAt, _lastProposalCreatedAt);
    assertEq(_parametersSnapshotId, 1);
    assertEq(uint8(_proposalStatus), uint8(IEBOStorage.ProposalStatus.Finalized));
  }

  function test_ResolveSanityCheck() public {
    _propose(ETHEREUM_CHAIN_ID);
    _dispute(_lastProposalId);

    _pledgeForDispute(_lastProposalId, _pledgerA);
    _pledgeAgainstDispute(_lastProposalId, _pledgerB);

    _pledgeForDispute(_lastProposalId, _pledgerA);
    _pledgeAgainstDispute(_lastProposalId, _pledgerB);

    // Last pledge for reaching the max number of pledges for both sides of the dispute
    _pledgeForDispute(_lastProposalId, _pledgerA);

    _resolveDispute(_lastProposalId, IEBOStorage.ProposalStatus.DisputerWon);

    (
      uint256 _epoch,
      string memory _chainId,
      uint256 _blockNumber,
      address _proposer,
      uint256 _proposalCreatedAt,
      uint256 _parametersSnapshotId,
      IEBOStorage.ProposalStatus _proposalStatus
    ) = eboProxy.proposals(_lastProposalId);

    assertEq(_epoch, _lastProposalEpoch);
    assertEq(_chainId, ETHEREUM_CHAIN_ID);
    assertEq(_blockNumber, block.number);
    assertEq(_proposer, _proposer);
    assertEq(_proposalCreatedAt, block.timestamp);
    assertEq(_parametersSnapshotId, 1);
    assertEq(uint8(_proposalStatus), uint8(IEBOStorage.ProposalStatus.DisputerWon));
    assertEq(grt.balanceOf(_disputer), initParams.parameters.proposalBondSize);

    // Claim escalation reward
    _claimEscalationReward(_lastProposalId, _pledgerA);
    assertEq(grt.balanceOf(_pledgerA), initParams.parameters.pledgeBondSize * initParams.parameters.maxNumberOfPledges);
  }

  function test_SettleDisputeSanityCheck() public {
    _propose(ETHEREUM_CHAIN_ID);
    _dispute(_lastProposalId);
    _pledgeForDispute(_lastProposalId, _pledgerA);
    _pledgeAgainstDispute(_lastProposalId, _pledgerB);

    vm.warp(block.timestamp + initParams.parameters.pledgeWindow);
    _settleDispute(_lastProposalId);

    (
      uint256 _epoch,
      string memory _chainId,
      uint256 _blockNumber,
      address _proposer,
      uint256 _proposalCreatedAt,
      uint256 _parametersSnapshotId,
      IEBOStorage.ProposalStatus _proposalStatus
    ) = eboProxy.proposals(_lastProposalId);

    assertEq(_epoch, _lastProposalEpoch);
    assertEq(_chainId, ETHEREUM_CHAIN_ID);
    assertEq(_blockNumber, _lastProposalBlockNumber);
    assertEq(_proposer, _proposer);
    assertEq(_proposalCreatedAt, _lastProposalCreatedAt);
    assertEq(_parametersSnapshotId, 1);
    assertEq(uint8(_proposalStatus), uint8(IEBOStorage.ProposalStatus.DisputerLost));

    assertEq(grt.balanceOf(_proposer), initParams.parameters.proposalBondSize);

    // Claim escalation reward
    _claimEscalationReward(_lastProposalId, _pledgerB);
    assertEq(grt.balanceOf(_pledgerB), initParams.parameters.pledgeBondSize);
  }

  function test_AmendEpochBlockSanityCheck() public {
    _propose(ETHEREUM_CHAIN_ID);

    // The dispute window elapses
    vm.warp(block.timestamp + initParams.parameters.disputeWindow);

    _finalize(_lastProposalId);

    uint256 _amendedBlockNumber = _lastProposalBlockNumber + 1;

    _amendEpochBlock(_lastProposalId, _amendedBlockNumber);

    (
      uint256 _epoch,
      string memory _chainId,
      uint256 _blockNumber,
      address _proposer,
      uint256 _proposalCreatedAt,
      uint256 _parametersSnapshotId,
      IEBOStorage.ProposalStatus _proposalStatus
    ) = eboProxy.proposals(_lastProposalId);

    assertEq(_epoch, _lastProposalEpoch);
    assertEq(_chainId, ETHEREUM_CHAIN_ID);
    assertEq(_blockNumber, _amendedBlockNumber);
    assertEq(_proposer, _proposer);
    assertEq(_proposalCreatedAt, _lastProposalCreatedAt);
    assertEq(_parametersSnapshotId, 1);
    assertEq(uint8(_proposalStatus), uint8(IEBOStorage.ProposalStatus.Finalized));
  }
}
