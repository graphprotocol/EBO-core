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

  address eboConfigModule;
  address eboCoreModule;
  address eboDisputeEscalationModule;

  function setUp() public override {
    super.setUp();

    eboConfigModule = makeAddr('EBOConfigModule');
    eboCoreModule = makeAddr('EBOCoreModule');
    eboDisputeEscalationModule = makeAddr('EBODisputeEscalationModule');

    IEBOStorage.Parameters memory _parameters;

    IEBO.EBOInitializationParams memory _initParams = IEBO.EBOInitializationParams({
      arbitrator: arbitrator,
      council: council,
      horizonStaking: horizonStaking,
      grt: grt,
      // modules
      eboConfigModule: eboConfigModule,
      eboCoreModule: eboCoreModule,
      eboDisputeEscalationModule: eboDisputeEscalationModule,
      // variables
      startEpoch: 0,
      parameters: _parameters
    });

    address _impl = address(new EBO());
    ebo = EBO(UnsafeUpgrades.deployUUPSProxy(_impl, abi.encodeCall(EBO.initialize, (_initParams))));
  }

  function test_InitializeWhenCalled() external {
    uint256 _startEpoch = 4386;
    IEBOStorage.Parameters memory _parameters = IEBOStorage.Parameters({
      proposalBond: 2000,
      minThawingPeriod: 80_100,
      pledgeBondSize: 500,
      escalationWindow: 3600,
      tyingBuffer: 1000,
      maxNumberOfEscalations: 10,
      escalationDeadline: 86_400,
      disputeWindow: 172_800
    });

    IEBO.EBOInitializationParams memory _initParams = IEBO.EBOInitializationParams({
      arbitrator: arbitrator,
      council: council,
      horizonStaking: horizonStaking,
      grt: grt,
      // modules
      eboConfigModule: eboConfigModule,
      eboCoreModule: eboCoreModule,
      eboDisputeEscalationModule: eboDisputeEscalationModule,
      // variables
      startEpoch: _startEpoch,
      parameters: _parameters
    });

    address _impl = address(new EBO());
    ebo = EBO(UnsafeUpgrades.deployUUPSProxy(_impl, abi.encodeCall(EBO.initialize, (_initParams))));

    // It should initialize the EBO with the correct initial parameters
    assertEq(ebo.startEpoch(), _startEpoch);
    assertEq(ebo.arbitrator(), arbitrator);
    assertEq(ebo.council(), council);
    assertEq(ebo.owner(), council);
    assertEq(address(ebo.horizonStaking()), address(horizonStaking));
    assertEq(address(ebo.grt()), address(grt));
    assertEq(address(ebo.modules(ebo.EBO_CONFIG_MODULE_TYPEHASH())), eboConfigModule);
    assertEq(address(ebo.modules(ebo.EBO_CORE_MODULE_TYPEHASH())), eboCoreModule);
    assertEq(address(ebo.modules(ebo.EBO_DISPUTE_ESCALATION_MODULE_TYPEHASH())), eboDisputeEscalationModule);
    assertEq(ebo.eboParametersNonce(), 0);

    // Parameters
    (
      uint256 _proposalBond,
      uint256 _minThawingPeriod,
      uint256 _pledgeBondSize,
      uint256 _escalationWindow,
      uint256 _tyingBuffer,
      uint256 _maxNumberOfEscalations,
      uint256 _escalationDeadline,
      uint256 _disputeWindow
    ) = ebo.parametersSnapshots(0);

    assertEq(_proposalBond, _parameters.proposalBond);
    assertEq(_minThawingPeriod, _parameters.minThawingPeriod);
    assertEq(_pledgeBondSize, _parameters.pledgeBondSize);
    assertEq(_escalationWindow, _parameters.escalationWindow);
    assertEq(_tyingBuffer, _parameters.tyingBuffer);
    assertEq(_maxNumberOfEscalations, _parameters.maxNumberOfEscalations);
    assertEq(_escalationDeadline, _parameters.escalationDeadline);
    assertEq(_disputeWindow, _parameters.disputeWindow);
  }

  function test_ClaimEscalationNoResolutionWhenCalled(uint256 _proposalId, address _pledger) external {
    // It should delegate to the EBODisputeEscalation module
    _mockAndExpect(
      eboDisputeEscalationModule,
      abi.encodeCall(IEBODisputeEscalation.claimEscalationNoResolution, (_proposalId, _pledger)),
      ''
    );

    ebo.claimEscalationNoResolution(_proposalId, _pledger);
  }

  function test_ClaimEscalationRewardWhenCalled(uint256 _proposalId, address _pledger) external {
    // It should delegate to the EBODisputeEscalation module
    _mockAndExpect(
      eboDisputeEscalationModule,
      abi.encodeCall(IEBODisputeEscalation.claimEscalationReward, (_proposalId, _pledger)),
      ''
    );

    ebo.claimEscalationReward(_proposalId, _pledger);
  }

  function test_PledgeForDisputeWhenCalled(uint256 _proposalId, address _pledger) external {
    // It should delegate to the EBODisputeEscalation module
    _mockAndExpect(
      eboDisputeEscalationModule, abi.encodeCall(IEBODisputeEscalation.pledgeForDispute, (_proposalId, _pledger)), ''
    );

    ebo.pledgeForDispute(_proposalId, _pledger);
  }

  function test_PledgeAgainstDisputeWhenCalled(uint256 _proposalId, address _pledger) external {
    // It should delegate to the EBODisputeEscalation module
    _mockAndExpect(
      eboDisputeEscalationModule,
      abi.encodeCall(IEBODisputeEscalation.pledgeAgainstDispute, (_proposalId, _pledger)),
      ''
    );

    ebo.pledgeAgainstDispute(_proposalId, _pledger);
  }

  function test_SettleDisputeWhenCalled(uint256 _proposalId) external {
    // It should delegate to the EBODisputeEscalation module
    _mockAndExpect(eboDisputeEscalationModule, abi.encodeCall(IEBODisputeEscalation.settleDispute, (_proposalId)), '');

    ebo.settleDispute(_proposalId);
  }

  function test_GetEscalationResultWhenCalled(uint256 _proposalId) external {
    bytes memory _escalationResult = abi.encode(IEBOStorage.EscalationResult({rewardPerPledge: 1, pledgeBondSize: 1}));

    // It should delegate to the EBODisputeEscalation module
    _mockAndExpect(
      eboDisputeEscalationModule,
      abi.encodeCall(IEBODisputeEscalation.getEscalationResult, (_proposalId)),
      _escalationResult
    );

    ebo.getEscalationResult(_proposalId);
  }

  function test_ProposeWhenCalled(
    uint256 _epoch,
    string calldata _chainId,
    uint256 _blockNumber,
    address _serviceProvider
  ) external {
    // It should delegate to the EBOCore module
    _mockAndExpect(
      eboCoreModule, abi.encodeCall(IEBOCore.propose, (_epoch, _chainId, _blockNumber, _serviceProvider)), ''
    );

    ebo.propose(_epoch, _chainId, _blockNumber, _serviceProvider);
  }

  function test_DisputeWhenCalled(uint256 _proposalId, address _serviceProvider) external {
    // It should delegate to the EBOCore module
    _mockAndExpect(eboCoreModule, abi.encodeCall(IEBOCore.dispute, (_proposalId, _serviceProvider)), '');

    ebo.dispute(_proposalId, _serviceProvider);
  }

  function test_EscalateWhenCalled(uint256 _proposalId) external {
    // It should delegate to the EBOCore module
    _mockAndExpect(eboCoreModule, abi.encodeCall(IEBOCore.escalate, (_proposalId)), '');

    ebo.escalate(_proposalId);
  }

  function test_ResolveWhenCalled(uint256 _proposalId, uint8 _status) external {
    // It should delegate to the EBOCore module
    _status = uint8(_bound(_status, 0, 7));
    IEBOStorage.ProposalStatus _statusEnum = IEBOStorage.ProposalStatus(_status);
    _mockAndExpect(eboCoreModule, abi.encodeCall(IEBOCore.resolve, (_proposalId, _statusEnum)), '');

    ebo.resolve(_proposalId, _statusEnum);
  }

  function test_FinalizeWhenCalled(uint256 _epoch) external {
    // It should delegate to the EBOCore module
    _mockAndExpect(eboCoreModule, abi.encodeCall(IEBOCore.finalize, (_epoch)), '');

    ebo.finalize(_epoch);
  }

  function test_AmendEpochBlockWhenCalled(uint256 _epoch, uint256 _blockNumber) external {
    // It should delegate to the EBOCore module
    _mockAndExpect(eboCoreModule, abi.encodeCall(IEBOCore.amendEpochBlock, (_epoch, _blockNumber)), '');

    ebo.amendEpochBlock(_epoch, _blockNumber);
  }

  function test_SetArbitratorWhenCalled(address _arbitrator) external {
    // It should delegate to the EBOConfig module
    _mockAndExpect(eboConfigModule, abi.encodeCall(IEBOConfig.setArbitrator, (_arbitrator)), '');

    ebo.setArbitrator(_arbitrator);
  }

  function test_SetPendingCouncilWhenCalled(address _council) external {
    // It should delegate to the EBOConfig module
    _mockAndExpect(eboConfigModule, abi.encodeCall(IEBOConfig.setPendingCouncil, (_council)), '');

    ebo.setPendingCouncil(_council);
  }

  function test_ConfirmCouncilWhenCalled() external {
    // It should delegate to the EBOConfig module
    _mockAndExpect(eboConfigModule, abi.encodeCall(IEBOConfig.confirmCouncil, ()), '');

    ebo.confirmCouncil();
  }

  function test_SetGRTWhenCalled(IERC20 _grt) external {
    // It should delegate to the EBOConfig module
    _mockAndExpect(eboConfigModule, abi.encodeCall(IEBOConfig.setGRT, (_grt)), '');

    ebo.setGRT(_grt);
  }

  function test_SetStartEpochWhenCalled(uint256 _startEpoch) external {
    // It should delegate to the EBOConfig module
    _mockAndExpect(eboConfigModule, abi.encodeCall(IEBOConfig.setStartEpoch, (_startEpoch)), '');

    ebo.setStartEpoch(_startEpoch);
  }

  function test_SetHorizonStakingWhenCalled(IHorizonStaking _horizonStaking) external {
    // It should delegate to the EBOConfig module
    _mockAndExpect(eboConfigModule, abi.encodeCall(IEBOConfig.setHorizonStaking, (_horizonStaking)), '');

    ebo.setHorizonStaking(_horizonStaking);
  }

  function test_SetEpochManagerWhenCalled(IEpochManager _epochManager) external {
    // It should delegate to the EBOConfig module
    _mockAndExpect(eboConfigModule, abi.encodeCall(IEBOConfig.setEpochManager, (_epochManager)), '');

    ebo.setEpochManager(_epochManager);
  }

  function test_SetParametersSnapshotWhenCalled(IEBOStorage.Parameters calldata _parameters) external {
    // It should delegate to the EBOConfig module
    _mockAndExpect(eboConfigModule, abi.encodeCall(IEBOConfig.setParametersSnapshot, (_parameters)), '');

    ebo.setParametersSnapshot(_parameters);
  }

  function test_AddChainIdsWhenCalled(string[] calldata _chainIds) external {
    // It should delegate to the EBOConfig module
    _mockAndExpect(eboConfigModule, abi.encodeCall(IEBOConfig.addChainIds, (_chainIds)), '');

    ebo.addChainIds(_chainIds);
  }

  function test_RemoveChainIdsWhenCalled(string[] calldata _chainIds) external {
    // It should delegate to the EBOConfig module
    _mockAndExpect(eboConfigModule, abi.encodeCall(IEBOConfig.removeChainIds, (_chainIds)), '');

    ebo.removeChainIds(_chainIds);
  }

  function test_SetModuleWhenCalled(bytes32 _typeHash, address _module) external {
    // It should delegate to the EBOConfig module
    _mockAndExpect(eboConfigModule, abi.encodeCall(IEBOConfig.setModule, (_typeHash, _module)), '');

    ebo.setModule(_typeHash, _module);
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

    ebo.upgradeToAndCall(address(0), '');
  }

  function test_UpgradeToAndCallGivenCallerIsCouncil() external givenCallerIsCouncil {
    address _newImplementation = address(new EBO());
    ebo.upgradeToAndCall(_newImplementation, '');

    bytes32 implSlot = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    address _queriedImplementation = address(uint160(uint256(vm.load(address(ebo), implSlot))));

    // It should upgrade the EBO contract to the implementation address
    assertEq(_queriedImplementation, _newImplementation);
  }
}
