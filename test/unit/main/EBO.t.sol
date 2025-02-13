// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Helpers} from 'test/utils/Helpers.t.sol';

import {Ownable} from '@openzeppelin/contracts/access/Ownable.sol';
import {IERC20} from '@openzeppelin/contracts/token/ERC20/IERC20.sol';
import {UnsafeUpgrades} from '@openzeppelin/foundry-upgrades/src/Upgrades.sol';

import {EBO, IEBO} from 'contracts/EBO.sol';
import {IEBOStorage} from 'interfaces/IEBO.sol';
import {IEBOConfig} from 'interfaces/modules/IEBOConfig.sol';
import {IEBOCore} from 'interfaces/modules/IEBOCore.sol';
import {IEBODisputeEscalation} from 'interfaces/modules/IEBODisputeEscalation.sol';

import {IEpochManager} from 'interfaces/external/IEpochManager.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

contract EBOUnit is Helpers {
  EBO public ebo;
  EBO public eboProxy;

  function setUp() public override {
    super.setUp();

    IEBOStorage.Parameters memory _parameters;

    IEBO.EBOInitializationParams memory _initParams = IEBO.EBOInitializationParams({
      arbitrator: arbitrator,
      council: council,
      horizonStaking: horizonStaking,
      grt: grt,
      // variables
      startEpoch: 0,
      parameters: _parameters
    });

    ebo = new EBO();
    eboProxy = EBO(UnsafeUpgrades.deployUUPSProxy(address(ebo), abi.encodeCall(EBO.initialize, (_initParams))));
  }

  function test_InitializeWhenCalled() external {
    uint256 _startEpoch = 4386;
    IEBOStorage.Parameters memory _parameters = IEBOStorage.Parameters({
      proposalBondSize: 2000,
      minThawingPeriod: 80_100,
      pledgeBondSize: 500,
      escalationWindow: 3600,
      pledgeRefreshWindow: 3600,
      pledgeCallMargin: 2,
      maxNumberOfEscalations: 10,
      disputeWindow: 172_800
    });

    IEBO.EBOInitializationParams memory _initParams = IEBO.EBOInitializationParams({
      arbitrator: arbitrator,
      council: council,
      horizonStaking: horizonStaking,
      grt: grt,
      // variables
      startEpoch: _startEpoch,
      parameters: _parameters
    });

    ebo = new EBO();
    eboProxy = EBO(UnsafeUpgrades.deployUUPSProxy(address(ebo), abi.encodeCall(EBO.initialize, (_initParams))));

    // It should initialize the EBOProxy with the correct initial parameters
    assertEq(eboProxy.startEpoch(), _startEpoch);
    assertEq(eboProxy.arbitrator(), arbitrator);
    assertEq(eboProxy.council(), council);
    assertEq(eboProxy.owner(), council);
    assertEq(address(eboProxy.horizonStaking()), address(horizonStaking));
    assertEq(address(eboProxy.grt()), address(grt));
    assertEq(eboProxy.parametersSnapshotId(), 0);

    // Parameters
    (
      uint256 _proposalBondSize,
      uint256 _minThawingPeriod,
      uint256 _pledgeBondSize,
      uint256 _escalationWindow,
      uint256 _pledgeRefreshWindow,
      uint256 _pledgeCallMargin,
      uint256 _maxNumberOfEscalations,
      uint256 _disputeWindow
    ) = eboProxy.parametersSnapshots(0);

    assertEq(_proposalBondSize, _parameters.proposalBondSize);
    assertEq(_minThawingPeriod, _parameters.minThawingPeriod);
    assertEq(_pledgeBondSize, _parameters.pledgeBondSize);
    assertEq(_escalationWindow, _parameters.escalationWindow);
    assertEq(_pledgeRefreshWindow, _parameters.pledgeRefreshWindow);
    assertEq(_pledgeCallMargin, _parameters.pledgeCallMargin);
    assertEq(_maxNumberOfEscalations, _parameters.maxNumberOfEscalations);
    assertEq(_disputeWindow, _parameters.disputeWindow);
  }

  function test_ClaimEscalationRewardWhenCalled(uint256 _proposalId, address _pledger) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(
      address(ebo), abi.encodeCall(IEBODisputeEscalation.claimEscalationReward, (_proposalId, _pledger)), ''
    );

    eboProxy.claimEscalationReward(_proposalId, _pledger);
  }

  function test_PledgeForDisputeWhenCalled(uint256 _proposalId, address _pledger) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(address(ebo), abi.encodeCall(IEBODisputeEscalation.pledgeForDispute, (_proposalId, _pledger)), '');

    eboProxy.pledgeForDispute(_proposalId, _pledger);
  }

  function test_PledgeAgainstDisputeWhenCalled(uint256 _proposalId, address _pledger) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(
      address(ebo), abi.encodeCall(IEBODisputeEscalation.pledgeAgainstDispute, (_proposalId, _pledger)), ''
    );

    eboProxy.pledgeAgainstDispute(_proposalId, _pledger);
  }

  function test_SettleDisputeWhenCalled(uint256 _proposalId) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(address(ebo), abi.encodeCall(IEBODisputeEscalation.settleDispute, (_proposalId)), '');

    eboProxy.settleDispute(_proposalId);
  }

  function test_ProposeWhenCalled(
    uint256 _epoch,
    string calldata _chainId,
    uint256 _blockNumber,
    address _serviceProvider
  ) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(
      address(ebo), abi.encodeCall(IEBOCore.propose, (_epoch, _chainId, _blockNumber, _serviceProvider)), ''
    );

    eboProxy.propose(_epoch, _chainId, _blockNumber, _serviceProvider);
  }

  function test_DisputeWhenCalled(uint256 _proposalId, address _serviceProvider) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(address(ebo), abi.encodeCall(IEBOCore.dispute, (_proposalId, _serviceProvider)), '');

    eboProxy.dispute(_proposalId, _serviceProvider);
  }

  function test_ResolveWhenCalled(uint256 _proposalId, uint8 _status) external {
    // It should delegate to the EBO implementation
    _status = uint8(_bound(_status, 0, 7));
    IEBOStorage.ProposalStatus _statusEnum = IEBOStorage.ProposalStatus(_status);
    _mockAndExpect(address(ebo), abi.encodeCall(IEBOCore.resolve, (_proposalId, _statusEnum)), '');

    eboProxy.resolve(_proposalId, _statusEnum);
  }

  function test_FinalizeWhenCalled(uint256 _epoch) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(address(ebo), abi.encodeCall(IEBOCore.finalize, (_epoch)), '');

    eboProxy.finalize(_epoch);
  }

  function test_AmendEpochBlockWhenCalled(uint256 _epoch, uint256 _blockNumber) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(address(ebo), abi.encodeCall(IEBOCore.amendEpochBlock, (_epoch, _blockNumber)), '');

    eboProxy.amendEpochBlock(_epoch, _blockNumber);
  }

  function test_SetArbitratorWhenCalled(address _arbitrator) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(address(ebo), abi.encodeCall(IEBOConfig.setArbitrator, (_arbitrator)), '');

    eboProxy.setArbitrator(_arbitrator);
  }

  function test_SetPendingCouncilWhenCalled(address _council) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(address(ebo), abi.encodeCall(IEBOConfig.setPendingCouncil, (_council)), '');

    eboProxy.setPendingCouncil(_council);
  }

  function test_ConfirmCouncilWhenCalled() external {
    // It should delegate to the EBO implementation
    _mockAndExpect(address(ebo), abi.encodeCall(IEBOConfig.confirmCouncil, ()), '');

    eboProxy.confirmCouncil();
  }

  function test_SetGRTWhenCalled(IERC20 _grt) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(address(ebo), abi.encodeCall(IEBOConfig.setGRT, (_grt)), '');

    eboProxy.setGRT(_grt);
  }

  function test_SetStartEpochWhenCalled(uint256 _startEpoch) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(address(ebo), abi.encodeCall(IEBOConfig.setStartEpoch, (_startEpoch)), '');

    eboProxy.setStartEpoch(_startEpoch);
  }

  function test_SetHorizonStakingWhenCalled(IHorizonStaking _horizonStaking) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(address(ebo), abi.encodeCall(IEBOConfig.setHorizonStaking, (_horizonStaking)), '');

    eboProxy.setHorizonStaking(_horizonStaking);
  }

  function test_SetEpochManagerWhenCalled(IEpochManager _epochManager) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(address(ebo), abi.encodeCall(IEBOConfig.setEpochManager, (_epochManager)), '');

    eboProxy.setEpochManager(_epochManager);
  }

  function test_SetParametersWhenCalled(IEBOStorage.Parameters calldata _parameters) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(address(ebo), abi.encodeCall(IEBOConfig.setParameters, (_parameters)), '');

    eboProxy.setParameters(_parameters);
  }

  function test_AddChainIdsWhenCalled(string[] calldata _chainIds) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(address(ebo), abi.encodeCall(IEBOConfig.addChainIds, (_chainIds)), '');

    eboProxy.addChainIds(_chainIds);
  }

  function test_RemoveChainIdsWhenCalled(string[] calldata _chainIds) external {
    // It should delegate to the EBO implementation
    _mockAndExpect(address(ebo), abi.encodeCall(IEBOConfig.removeChainIds, (_chainIds)), '');

    eboProxy.removeChainIds(_chainIds);
  }

  function test_VersionWhenCalled() external view {
    // It should return the semantic version
    string memory _version = ebo.version();
    assertEq(_version, '1.0.0');
  }

  modifier givenCallerIsCouncil() {
    vm.startPrank(council);
    _;
  }

  modifier givenCallerIsNotCouncil() {
    vm.startPrank(makeAddr('NotCouncil'));
    _;
  }

  function test_UpgradeToAndCallRevertGiven_CallerIsNotCouncil() external givenCallerIsNotCouncil {
    // It should revert
    vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, makeAddr('NotCouncil')));

    eboProxy.upgradeToAndCall(address(0), '');
  }

  function test_UpgradeToAndCallGivenCallerIsCouncil() external givenCallerIsCouncil {
    address _newImplementation = address(new EBO());
    eboProxy.upgradeToAndCall(_newImplementation, '');

    bytes32 implSlot = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    address _queriedImplementation = address(uint160(uint256(vm.load(address(eboProxy), implSlot))));

    // It should upgrade the EBO contract to the implementation address
    assertEq(_queriedImplementation, _newImplementation);
  }
}
