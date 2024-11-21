// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IOracle, Oracle} from '@defi-wonderland/prophet-core/solidity/contracts/Oracle.sol';

import {IAccessController} from '@defi-wonderland/prophet-core/solidity/interfaces/access/IAccessController.sol';
import {
  BondEscalationModule,
  IBondEscalationModule
} from '@defi-wonderland/prophet-modules/solidity/contracts/modules/dispute/BondEscalationModule.sol';
import {
  ArbitratorModule,
  IArbitratorModule
} from '@defi-wonderland/prophet-modules/solidity/contracts/modules/resolution/ArbitratorModule.sol';
import {
  BondedResponseModule,
  IBondedResponseModule
} from '@defi-wonderland/prophet-modules/solidity/contracts/modules/response/BondedResponseModule.sol';
import {
  IAccountingExtension,
  IBondEscalationAccounting
} from '@defi-wonderland/prophet-modules/solidity/interfaces/extensions/IBondEscalationAccounting.sol';
import {IERC20} from '@openzeppelin/contracts/interfaces/IERC20.sol';

import {Arbitrable, IArbitrable} from 'contracts/Arbitrable.sol';
import {CouncilArbitrator, ICouncilArbitrator} from 'contracts/CouncilArbitrator.sol';
import {IEpochManager} from 'interfaces/external/IEpochManager.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

import {EBOAccessModule, IEBOAccessModule} from 'contracts/EBOAccessModule.sol';
import {EBOFinalityModule, IEBOFinalityModule} from 'contracts/EBOFinalityModule.sol';
import {EBORequestCreator, IEBORequestCreator} from 'contracts/EBORequestCreator.sol';
import {EBORequestModule, IEBORequestModule} from 'contracts/EBORequestModule.sol';
import {HorizonAccountingExtension, IHorizonAccountingExtension} from 'contracts/HorizonAccountingExtension.sol';

import {
  _ARBITRUM_SEPOLIA_ARBITRATOR,
  _ARBITRUM_SEPOLIA_COUNCIL,
  _ARBITRUM_SEPOLIA_EPOCH_MANAGER,
  _ARBITRUM_SEPOLIA_GRAPH_TOKEN,
  _ARBITRUM_SEPOLIA_HORIZON_STAKING,
  _MAX_USERS_TO_CHECK,
  _MIN_THAWING_PERIOD
} from 'script/Constants.sol';

import {Vm} from 'forge-std/Vm.sol';

import 'forge-std/Script.sol';

contract Deploy is Script {
  uint256 public constant DEPLOYMENT_COUNT = 11;
  uint256 public constant OFFSET_EBO_REQUEST_CREATOR = DEPLOYMENT_COUNT - 1;

  // Oracle
  IOracle public oracle;

  // Modules
  IEBORequestModule public eboRequestModule;
  IBondedResponseModule public bondedResponseModule;
  IBondEscalationModule public bondEscalationModule;
  IArbitratorModule public arbitratorModule;
  IEBOFinalityModule public eboFinalityModule;
  IEBOAccessModule public eboAccessModule;

  // Extensions
  IHorizonAccountingExtension public horizonAccountingExtension;

  // Periphery
  IEBORequestCreator public eboRequestCreator;
  ICouncilArbitrator public councilArbitrator;
  IArbitrable public arbitrable;

  // The Graph
  IERC20 public graphToken;
  IHorizonStaking public horizonStaking;
  IEpochManager public epochManager;
  address public arbitrator;
  address public council;

  // Data
  uint256 public paymentAmount;
  uint256 public responseBondSize;
  uint256 public responseDeadline;
  uint256 public responseDisputeWindow;
  uint256 public disputeBondSize;
  uint256 public maxNumberOfEscalations;
  uint256 public disputeDeadline;
  uint256 public tyingBuffer;
  uint256 public disputeDisputeWindow;

  //
  uint256 public constant ENOUGH_BALANCE = 33e18;
  uint256 public constant NOT_ENOUGH_BALANCE = 0.3e18;

  error Deploy_InvalidPrecomputedAddress();
  error Deploy_DeployerNotEnoughBalance();

  address deployer;
  address agent;

  function setUp() public virtual {
    // Define The Graph accounts
    graphToken = IERC20(_ARBITRUM_SEPOLIA_GRAPH_TOKEN);
    horizonStaking = IHorizonStaking(_ARBITRUM_SEPOLIA_HORIZON_STAKING);
    epochManager = IEpochManager(_ARBITRUM_SEPOLIA_EPOCH_MANAGER);
    arbitrator = _ARBITRUM_SEPOLIA_ARBITRATOR;
    council = _ARBITRUM_SEPOLIA_COUNCIL;

    // Set request module params
    paymentAmount = 0 ether;

    // Set response module params
    // TODO: Review production params (responseBondSize == disputeBondSize)
    responseBondSize = 0.5 ether;
    responseDeadline = 5 days;
    responseDisputeWindow = 1 weeks;

    // Set dispute module params
    // TODO: Review production params (disputeBondSize == responseBondSize)
    disputeBondSize = 0.3 ether;
    maxNumberOfEscalations = 2;
    disputeDeadline = 10 days;
    tyingBuffer = 3 days;
    disputeDisputeWindow = 2 weeks;

    deployer = vm.rememberKey(vm.envUint('DEPLOYER_PRIVATE_KEY'));
    agent = vm.rememberKey(vm.envUint('AGENT_PRIVATE_KEY'));
    vm.label(deployer, 'deployer');
    vm.label(agent, 'agent');
  }

  function deploy() public {
    vm.startBroadcast(deployer);

    // Precompute address of `EBORequestCreator`
    IEBORequestCreator _precomputedEBORequestCreator =
      IEBORequestCreator(_precomputeCreateAddress(OFFSET_EBO_REQUEST_CREATOR));

    // Deploy `Oracle`
    oracle = new Oracle();
    console.log('`Oracle` deployed at:', address(oracle));

    // Deploy `Arbitrable`
    arbitrable = new Arbitrable(arbitrator, council);
    console.log('`Arbitrable` deployed at:', address(arbitrable));

    // Deploy `EBORequestModule`
    eboRequestModule = new EBORequestModule(oracle, _precomputedEBORequestCreator, arbitrable);
    console.log('`EBORequestModule` deployed at:', address(eboRequestModule));

    // Deploy `BondedResponseModule`
    bondedResponseModule = new BondedResponseModule(oracle);
    console.log('`BondedResponseModule` deployed at:', address(bondedResponseModule));

    // Deploy `BondEscalationModule`
    bondEscalationModule = new BondEscalationModule(oracle);
    console.log('`BondEscalationModule` deployed at:', address(bondEscalationModule));

    // Deploy `ArbitratorModule`
    arbitratorModule = new ArbitratorModule(oracle);
    console.log('`ArbitratorModule` deployed at:', address(arbitratorModule));

    // Deploy `EBOFinalityModule`
    eboFinalityModule = new EBOFinalityModule(oracle, _precomputedEBORequestCreator, arbitrable);
    console.log('`EBOFinalityModule` deployed at:', address(eboFinalityModule));

    // Deploy `HorizonAccountingExtension`
    address[] memory _authorizedCallers = _instantiateAuthorizedCallers();
    _authorizedCallers[0] = address(bondedResponseModule);

    horizonAccountingExtension = new HorizonAccountingExtension({
      _horizonStaking: horizonStaking,
      _oracle: oracle,
      _grt: graphToken,
      _arbitrable: arbitrable,
      _minThawingPeriod: _MIN_THAWING_PERIOD,
      _maxUsersToCheck: _MAX_USERS_TO_CHECK,
      _authorizedCallers: _authorizedCallers
    });
    // vm.label(address(horizonAccountingExtension), 'horizonAccountingExtension');
    console.log('`HorizonAccountingExtension` deployed at:', address(horizonAccountingExtension));

    // Deploy `CouncilArbitrator`
    councilArbitrator = new CouncilArbitrator(arbitratorModule, arbitrable);
    console.log('`CouncilArbitrator` deployed at:', address(councilArbitrator));

    // Deploy `EBOAccessModule`
    eboAccessModule = new EBOAccessModule(oracle, arbitrable, horizonAccountingExtension);
    console.log('`EBOAccessModule` deployed at:', address(eboAccessModule));

    // Deploy `EBORequestCreator`
    IOracle.Request memory _requestData = _instantiateRequestData();
    eboRequestCreator = new EBORequestCreator(oracle, epochManager, arbitrable, _requestData);
    console.log('`EBORequestCreator` deployed at:', address(eboRequestCreator));

    // Assert that `EBORequestCreator` was deployed at the precomputed address
    if (eboRequestCreator != _precomputedEBORequestCreator) revert Deploy_InvalidPrecomputedAddress();

    vm.stopBroadcast();

    setupEBO();

    _labelContracts();
  }

  function setupBalances() public {
    // checks chain id
    // check grt balance
    // check ether balance
    uint256 _balanceD = address(deployer).balance;
    console.log('deployer balance', _balanceD / 1e18);
    if (_balanceD < NOT_ENOUGH_BALANCE) {
      revert Deploy_DeployerNotEnoughBalance();
    }
    uint256 _balanceA = address(agent).balance;
    if (_balanceA < NOT_ENOUGH_BALANCE) {
      agent.call{value: ENOUGH_BALANCE}('');
      console.log('agent balance from %d to %d', _balanceA / 1e18, agent.balance / 1e18);
    } else {
      console.log('agent balance', address(agent).balance / 1e18);
    }

    // deployer funds agent
    vm.startBroadcast(deployer);
    console.log('GRT balance of agent %d', graphToken.balanceOf(agent) / 1e18);
    if (graphToken.balanceOf(agent) < NOT_ENOUGH_BALANCE) {
      horizonAccountingExtension.GRT().transfer(agent, ENOUGH_BALANCE);
    }
    vm.stopBroadcast();
  }

  function setupEBO() public {
    string memory chainId = string.concat('eip155:421614');

    vm.startBroadcast(deployer);

    eboRequestModule.addEBORequestCreator(eboRequestCreator);
    eboRequestCreator.addChain(chainId);

    vm.stopBroadcast();
  }

  function setupAgent() public {
    /// agent setup
    vm.startBroadcast(agent);

    horizonAccountingExtension.GRT().approve(address(horizonAccountingExtension.HORIZON_STAKING()), 20e18);
    horizonAccountingExtension.HORIZON_STAKING().stake(1e18);
    // approve EBO modules in HAE
    horizonAccountingExtension.approveModule(address(bondEscalationModule));
    horizonAccountingExtension.approveModule(address(bondedResponseModule));

    horizonAccountingExtension.HORIZON_STAKING().provision(
      agent,
      address(horizonAccountingExtension),
      1e18,
      horizonAccountingExtension.MAX_VERIFIER_CUT(),
      horizonAccountingExtension.MIN_THAWING_PERIOD()
    );
    // horizonAccountingExtension.HORIZON_STAKING().addToProvision(agent, address(horizonAccountingExtension), 0.5e18);

    vm.stopBroadcast();
  }

  //
  function _labelContracts() internal {
    // convert to a loop?
    vm.label(address(oracle), 'Oracle');
    vm.label(address(eboAccessModule), 'eboAccessModule');
    vm.label(address(eboRequestModule), 'RequestModule');
    vm.label(address(bondedResponseModule), 'bondedResponseModule');
    vm.label(address(bondEscalationModule), 'bondEscalationModule');
    vm.label(address(eboRequestCreator), 'EBORequestCreator');
    //
    vm.label(address(graphToken), 'GraphToken');
    vm.label(address(horizonStaking), 'HorizonStaking');
    vm.label(address(epochManager), 'EpochManager');
  }

  function _loadContracts() internal returns (bool) {
    if (address(oracle) == address(0)) {
      oracle = IOracle(vm.envOr('SETUP_ADDRESS_Oracle', address(0)));
      arbitrable = IArbitrable(vm.envOr('SETUP_ADDRESS_Arbitrable', address(0)));
      eboRequestModule = IEBORequestModule(vm.envOr('SETUP_ADDRESS_EBORequestModule', address(0)));
      bondedResponseModule = IBondedResponseModule(vm.envOr('SETUP_ADDRESS_BondedResponseModule', address(0)));
      bondEscalationModule = IBondEscalationModule(vm.envOr('SETUP_ADDRESS_BondEscalationModule', address(0)));
      arbitratorModule = IArbitratorModule(vm.envOr('SETUP_ADDRESS_ArbitratorModule', address(0)));
      eboFinalityModule = IEBOFinalityModule(vm.envOr('SETUP_ADDRESS_EBOFinalityModule', address(0)));
      horizonAccountingExtension =
        IHorizonAccountingExtension(vm.envOr('SETUP_ADDRESS_HorizonAccountingExtension', address(0)));
      councilArbitrator = ICouncilArbitrator(vm.envOr('SETUP_ADDRESS_CouncilArbitrator', address(0)));
      eboAccessModule = IEBOAccessModule(vm.envOr('SETUP_ADDRESS_EBOAccessModule', address(0)));
      eboRequestCreator = IEBORequestCreator(vm.envOr('SETUP_ADDRESS_EBORequestCreator', address(0)));
    }

    // check if the request creator has been instantiated
    if (address(eboRequestCreator) == address(0)) {
      return false;
    }

    _labelContracts();
    return true;
  }

  function setupDemo() public {
    // if contracts aren't loaded, we deploy them for the demo
    if (!_loadContracts()) {
      deploy();
    }
    setupBalances();
    setupAgent();

    // demo start
  }

  function all() public {
    deploy();
    setupDemo();
    go();
  }

  function go() public {
    if (!_loadContracts()) {
      return;
    }

    console.log(eboRequestCreator.START_EPOCH());
    console.log(eboRequestCreator.epochManager().currentEpoch());
    vm.startBroadcast(agent);
    // uint256 _epoch = epochManager.currentEpoch();
    // return;
    console.log(address(eboRequestCreator.epochManager()));
    string memory chainId = string.concat('eip155:421614');
    console.log('chainId', chainId);
    (IOracle.Request memory _request, bytes32 _requestId) = _create();

    IAccessController.AccessControl memory _selfAC = IAccessController.AccessControl({user: agent, data: bytes('')});

    IOracle.Response memory _goodResponse =
      IOracle.Response({proposer: agent, requestId: _requestId, response: bytes('good-data')});
    IOracle.Response memory _badResponse =
      IOracle.Response({proposer: agent, requestId: _requestId, response: bytes('bad-data')});
    oracle.proposeResponse(_request, _badResponse, _selfAC);

    IOracle.Dispute memory _dispute = IOracle.Dispute({
      disputer: agent,
      proposer: agent,
      requestId: _requestId,
      responseId: keccak256(abi.encode(_badResponse))
    });
    oracle.disputeResponse(_request, _badResponse, _dispute, _selfAC);

    vm.stopBroadcast();
  }

  function _create() internal returns (IOracle.Request memory, bytes32) {
    string memory chainId = string.concat('eip155:421614');
    uint256 epoch = epochManager.currentEpoch();
    console.log('current epoch', epoch);
    vm.recordLogs();

    eboRequestCreator.createRequest(epochManager.currentEpoch(), chainId);

    Vm.Log[] memory entries = vm.getRecordedLogs();
    assert(entries.length == 2);
    assert(entries[1].emitter == address(eboRequestCreator));

    bytes32 _requestId = entries[1].topics[1];
    (IOracle.Request memory _request) = abi.decode(entries[1].data, (IOracle.Request));
    assert(_requestId == keccak256(abi.encode(_request)));

    console.log('request id');
    console.logBytes32(_requestId);

    return (_request, _requestId);
  }

  function _proposeResponse(
    IOracle.Request memory _request,
    IOracle.Response memory _response,
    IAccessController.AccessControl memory _ac
  ) internal returns (IOracle.Response memory, bytes32) {
    console.log('Proposing bad response');
    return (_response, oracle.proposeResponse(_request, _response, _ac));
  }

  function _instantiateRequestData() internal view returns (IOracle.Request memory _requestData) {
    // Set placeholder nonce
    _requestData.nonce = 0;

    // Set requester and modules

    _requestData.requester = address(eboRequestCreator);
    _requestData.accessModule = address(eboAccessModule);
    _requestData.requestModule = address(eboRequestModule);
    _requestData.responseModule = address(bondedResponseModule);
    _requestData.disputeModule = address(bondEscalationModule);
    _requestData.resolutionModule = address(arbitratorModule);
    _requestData.finalityModule = address(eboFinalityModule);

    // Set modules data
    IEBORequestModule.RequestParameters memory _requestParams = _instantiateRequestParams();
    IBondedResponseModule.RequestParameters memory _responseParams = _instantiateResponseParams();
    IBondEscalationModule.RequestParameters memory _disputeParams = _instantiateDisputeParams();
    IArbitratorModule.RequestParameters memory _resolutionParams = _instantiateResolutionParams();
    _requestData.requestModuleData = abi.encode(_requestParams);
    _requestData.responseModuleData = abi.encode(_responseParams);
    _requestData.disputeModuleData = abi.encode(_disputeParams);
    _requestData.resolutionModuleData = abi.encode(_resolutionParams);
  }

  function _instantiateRequestParams()
    internal
    view
    returns (IEBORequestModule.RequestParameters memory _requestParams)
  {
    _requestParams.accountingExtension = IAccountingExtension(address(horizonAccountingExtension));
    _requestParams.paymentAmount = paymentAmount;
  }

  function _instantiateResponseParams()
    internal
    view
    returns (IBondedResponseModule.RequestParameters memory _responseParams)
  {
    _responseParams.accountingExtension = IAccountingExtension(address(horizonAccountingExtension));
    _responseParams.bondToken = graphToken;
    _responseParams.bondSize = responseBondSize;
    _responseParams.deadline = responseDeadline;
    _responseParams.disputeWindow = responseDisputeWindow;
  }

  function _instantiateDisputeParams()
    internal
    view
    returns (IBondEscalationModule.RequestParameters memory _disputeParams)
  {
    _disputeParams.accountingExtension = IBondEscalationAccounting(address(horizonAccountingExtension));
    _disputeParams.bondToken = graphToken;
    _disputeParams.bondSize = disputeBondSize;
    _disputeParams.maxNumberOfEscalations = maxNumberOfEscalations;
    _disputeParams.bondEscalationDeadline = disputeDeadline;
    _disputeParams.tyingBuffer = tyingBuffer;
    _disputeParams.disputeWindow = disputeDisputeWindow;
  }

  function _instantiateResolutionParams()
    internal
    view
    returns (IArbitratorModule.RequestParameters memory _resolutionParams)
  {
    _resolutionParams.arbitrator = address(councilArbitrator);
  }

  function _instantiateAuthorizedCallers() internal view returns (address[] memory _authorizedCallers) {
    _authorizedCallers = new address[](2);
    _authorizedCallers[0] = address(bondEscalationModule);
  }

  function _precomputeCreateAddress(uint256 _deploymentOffset) internal view virtual returns (address _targetAddress) {
    // Get nonce for the target deployment
    uint256 _targetNonce = vm.getNonce(tx.origin) + _deploymentOffset;
    // Precompute address of the target deployment
    _targetAddress = vm.computeCreateAddress(tx.origin, _targetNonce);
  }
}
