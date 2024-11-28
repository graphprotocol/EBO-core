// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {ValidatorLib} from '@defi-wonderland/prophet-core/solidity/libraries/ValidatorLib.sol';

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
import {IArbitrator} from '@defi-wonderland/prophet-modules/solidity/interfaces/IArbitrator.sol';
import {IAccountingExtension} from
  '@defi-wonderland/prophet-modules/solidity/interfaces/extensions/IAccountingExtension.sol';
import {IBondEscalationAccounting} from
  '@defi-wonderland/prophet-modules/solidity/interfaces/extensions/IBondEscalationAccounting.sol';

import {IArbitrable, IArbitratorModule, ICouncilArbitrator, IOracle} from 'interfaces/ICouncilArbitrator.sol';

import {Utils} from './helpers/Utils.t.sol';

import {IEBOFinalityModule} from 'interfaces/IEBOFinalityModule.sol';
import {IEBORequestModule} from 'interfaces/IEBORequestModule.sol';

import {IEpochManager} from 'interfaces/external/IEpochManager.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

import {FuzzERC20, IERC20} from './helpers/FuzzERC20.sol';

import {IOracle, Oracle} from '@defi-wonderland/prophet-core/solidity/contracts/Oracle.sol';

import {BondEscalationModule} from
  '@defi-wonderland/prophet-modules/solidity/contracts/modules/dispute/BondEscalationModule.sol';
import {BondedResponseModule} from
  '@defi-wonderland/prophet-modules/solidity/contracts/modules/response/BondedResponseModule.sol';

import {Arbitrable} from 'contracts/Arbitrable.sol';
import {CouncilArbitrator} from 'contracts/CouncilArbitrator.sol';
import {EBOFinalityModule} from 'contracts/EBOFinalityModule.sol';
import {EBORequestCreator, IEBORequestCreator} from 'contracts/EBORequestCreator.sol';
import {EBORequestModule} from 'contracts/EBORequestModule.sol';

import {HorizonAccountingExtension} from 'contracts/HorizonAccountingExtension.sol';

import {MockEpochManager} from './helpers/MockEpochManager.t.sol';
import {MockHorizonStaking} from './helpers/MockHorizonStaking.t.sol';

contract Setup is Utils {
  // Core contracts
  Oracle internal oracle;
  EBORequestCreator internal eboRequestCreator;
  EBORequestModule internal eboRequestModule;
  BondedResponseModule internal bondedResponseModule;
  BondEscalationModule internal bondEscalationModule;
  CouncilArbitrator internal councilArbitrator;
  EBOFinalityModule internal eboFinalityModule;
  Arbitrable internal arbitrable;
  HorizonAccountingExtension internal horizonAccountingExtension;
  ArbitratorModule internal arbitratorModule;

  // External contracts (mocked)
  IHorizonStaking internal horizonStaking;
  IERC20 internal GRT;
  IEpochManager internal epochManager;

  // Constants
  uint256 internal immutable START_EPOCH = block.timestamp;
  uint64 internal constant MIN_THAWING_PERIOD = 1 days;
  uint128 internal constant INITIAL_MAX_USERS_TO_CHECK = 10;
  uint32 internal constant MAX_VERIFIER_CUT = 1_000_000;

  uint256 internal constant PAYMENT_AMOUNT = 0 ether;

  uint256 internal constant RESPONSE_BOND_SIZE = 0.5 ether;
  uint256 internal constant RESPONSE_DEADLINE = 5 days;
  uint256 internal constant RESPONSE_DISPUTE_WINDOW = 1 weeks;

  uint256 internal constant DISPUTE_BOND_SIZE = 0.3 ether;
  uint256 internal constant MAX_NB_ESCALATION = 2;
  uint256 internal constant DISPUTE_DEADLINE = 10 days;
  uint256 internal constant TYING_BUFFER = 3 days;
  uint256 internal constant DISPUTE_DISPUTE_WINDOW = 2 weeks;

  string[] internal INITIAL_CHAINS = ['mainnet', 'optimism', 'arbitrum'];

  constructor() {
    // Deploy mock contracts
    GRT = IERC20(address(new FuzzERC20()));
    epochManager = IEpochManager(address(new MockEpochManager()));
    horizonStaking = IHorizonStaking(address(new MockHorizonStaking(GRT)));

    // Deploy core contracts
    arbitrable = new Arbitrable(
      address(this), // Initial arbitrator
      address(this) // Initial council
    );

    oracle = new Oracle();

    eboRequestModule = new EBORequestModule(
      oracle,
      EBORequestCreator(address(0)), //eboRequestCreator will be set after creation
      arbitrable
    );

    bondedResponseModule = new BondedResponseModule(oracle);

    bondEscalationModule = new BondEscalationModule(oracle);

    arbitratorModule = new ArbitratorModule(oracle);

    councilArbitrator = new CouncilArbitrator(arbitratorModule, arbitrable);

    eboFinalityModule = new EBOFinalityModule(
      oracle,
      EBORequestCreator(address(0)), // Will be set after creation
      arbitrable
    );

    // Set up accounting extension
    address[] memory authorizedCallers = new address[](1);
    authorizedCallers[0] = address(bondEscalationModule);

    horizonAccountingExtension = new HorizonAccountingExtension(
      horizonStaking, oracle, GRT, arbitrable, MIN_THAWING_PERIOD, INITIAL_MAX_USERS_TO_CHECK, authorizedCallers
    );

    // Create EBO request creator with initial parameters
    IOracle.Request memory initialRequest = IOracle.Request({
      requestModule: address(eboRequestModule),
      responseModule: address(bondedResponseModule),
      disputeModule: address(bondEscalationModule),
      resolutionModule: address(arbitratorModule),
      finalityModule: address(eboFinalityModule),
      requester: address(0), // Will be set to eboRequestCreator's address
      requestModuleData: '',
      responseModuleData: '',
      disputeModuleData: '',
      resolutionModuleData: '',
      finalityModuleData: '',
      nonce: 0
    });

    eboRequestCreator = new EBORequestCreator(oracle, epochManager, arbitrable, initialRequest);

    // Initialize modules with eboRequestCreator
    eboRequestModule.addEBORequestCreator(eboRequestCreator);
    eboFinalityModule.addEBORequestCreator(eboRequestCreator);

    // Set up module permissions
    horizonAccountingExtension.approveModule(address(bondedResponseModule));
    horizonAccountingExtension.approveModule(address(bondEscalationModule));

    // Set up initial chain IDs
    for (uint256 i; i < INITIAL_CHAINS.length; i++) {
      eboRequestCreator.addChain(INITIAL_CHAINS[i]);
    }

    // Set up initial module parameters
    _setupModuleParameters();

    // System health check
    _sanityCheck();
  }

  function _setupModuleParameters() internal {
    // Set up request module parameters
    IEBORequestModule.RequestParameters memory requestParams = IEBORequestModule.RequestParameters({
      epoch: START_EPOCH,
      chainId: 'mainnet',
      accountingExtension: IAccountingExtension(address(horizonAccountingExtension)),
      paymentAmount: PAYMENT_AMOUNT
    });
    eboRequestCreator.setRequestModuleData(address(eboRequestModule), requestParams);

    // Set up response module parameters
    IBondedResponseModule.RequestParameters memory responseParams = IBondedResponseModule.RequestParameters({
      accountingExtension: IAccountingExtension(address(horizonAccountingExtension)),
      bondToken: GRT,
      bondSize: RESPONSE_BOND_SIZE,
      deadline: RESPONSE_DEADLINE,
      disputeWindow: RESPONSE_DISPUTE_WINDOW
    });
    eboRequestCreator.setResponseModuleData(address(bondedResponseModule), responseParams);

    // Set up dispute module parameters
    IBondEscalationModule.RequestParameters memory disputeParams = IBondEscalationModule.RequestParameters({
      accountingExtension: IBondEscalationAccounting(address(horizonAccountingExtension)),
      bondToken: GRT,
      bondSize: DISPUTE_BOND_SIZE,
      maxNumberOfEscalations: MAX_NB_ESCALATION,
      bondEscalationDeadline: DISPUTE_DEADLINE,
      tyingBuffer: TYING_BUFFER,
      disputeWindow: DISPUTE_DISPUTE_WINDOW
    });
    eboRequestCreator.setDisputeModuleData(address(bondEscalationModule), disputeParams);

    // Set up resolution module parameters
    IArbitratorModule.RequestParameters memory resolutionParams =
      IArbitratorModule.RequestParameters({arbitrator: address(councilArbitrator)});
    eboRequestCreator.setResolutionModuleData(address(arbitratorModule), resolutionParams);

    // Set finality module
    eboRequestCreator.setFinalityModuleData(address(eboFinalityModule));
  }

  /// @custom:property-id 0
  /// @custom:property Check if eboRequestCreator has the correct properties, including the ones set after its initial deployment
  function _sanityCheck() internal {
    assertEq(address(eboRequestCreator.ORACLE()), address(oracle), 'prop-0: wrong oracle address');

    assertEq(address(eboRequestCreator.ARBITRABLE()), address(arbitrable), 'prop-0: wrong arbitrable address');

    assertEq(eboRequestCreator.START_EPOCH(), START_EPOCH, 'prop-0: wrong start epoch');

    assertEq(address(eboRequestCreator.epochManager()), address(epochManager), 'prop-0: wrong epoch manager address');

    IOracle.Request memory initialRequestStored = eboRequestCreator.getRequestData();

    assertEq(
      initialRequestStored.requestModule, address(eboRequestModule), 'prop-0: wrong request module in initialRequest'
    );

    assertEq(
      initialRequestStored.responseModule,
      address(bondedResponseModule),
      'prop-0: wrong response module in initialRequest'
    );

    assertEq(
      initialRequestStored.disputeModule, address(bondEscalationModule), 'prop-0: wrong disputeModule in initialRequest'
    );

    assertEq(
      initialRequestStored.resolutionModule,
      address(arbitratorModule),
      'prop-0: wrong resolutionModule in initialRequest'
    );

    assertEq(
      initialRequestStored.finalityModule, address(eboFinalityModule), 'prop-0: wrong finalityModule in initialRequest'
    );

    assertEq(initialRequestStored.requester, address(eboRequestCreator), 'prop-0: wrong requester in initialRequest');

    assertEq(
      initialRequestStored.requestModuleData,
      abi.encode(
        IEBORequestModule.RequestParameters({
          epoch: START_EPOCH,
          chainId: 'mainnet',
          accountingExtension: IAccountingExtension(address(horizonAccountingExtension)),
          paymentAmount: PAYMENT_AMOUNT
        })
      ),
      'prop-0: wrong requestModuleData in initialRequest'
    );

    assertEq(
      initialRequestStored.responseModuleData,
      abi.encode(
        IBondedResponseModule.RequestParameters({
          accountingExtension: IAccountingExtension(address(horizonAccountingExtension)),
          bondToken: GRT,
          bondSize: RESPONSE_BOND_SIZE,
          deadline: RESPONSE_DEADLINE,
          disputeWindow: RESPONSE_DISPUTE_WINDOW
        })
      ),
      'prop-0: wrong responseModuleData module data in initialRequest'
    );

    assertEq(
      initialRequestStored.disputeModuleData,
      abi.encode(
        IBondEscalationModule.RequestParameters({
          accountingExtension: IBondEscalationAccounting(address(horizonAccountingExtension)),
          bondToken: GRT,
          bondSize: DISPUTE_BOND_SIZE,
          maxNumberOfEscalations: MAX_NB_ESCALATION,
          bondEscalationDeadline: DISPUTE_DEADLINE,
          tyingBuffer: TYING_BUFFER,
          disputeWindow: DISPUTE_DISPUTE_WINDOW
        })
      ),
      'prop-0: wrong disputeModuleData in initialRequest'
    );

    assertEq(
      initialRequestStored.resolutionModuleData,
      abi.encode(IArbitratorModule.RequestParameters({arbitrator: address(councilArbitrator)})),
      'prop-0: wrong resolutionModuleData in initialRequest'
    );

    assertEq(initialRequestStored.finalityModuleData, bytes(''), 'prop-0: wrong finality module data in initialRequest');

    assertEq(initialRequestStored.nonce, 0, 'prop-0: wrong nonce in initialRequest');
  }
}
