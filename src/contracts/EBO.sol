// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {OwnableUpgradeable} from '@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol';
import {UUPSUpgradeable} from '@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol';
import {IERC20} from '@openzeppelin/contracts/token/ERC20/IERC20.sol';

import {IEBO} from 'interfaces/IEBO.sol';
import {IEpochManager} from 'interfaces/external/IEpochManager.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';
import {IEBOConfig} from 'interfaces/modules/IEBOConfig.sol';
import {IEBOCore} from 'interfaces/modules/IEBOCore.sol';
import {IEBODisputeEscalation} from 'interfaces/modules/IEBODisputeEscalation.sol';

import {EBOStorage, IEBOStorage} from 'contracts/common/EBOStorage.sol';

/**
 * @title EBO contract
 * @notice Contains all the EBO logic and delegates the calls to the respective modules
 */
contract EBO is EBOStorage, UUPSUpgradeable, OwnableUpgradeable, IEBO {
  constructor() {
    _disableInitializers();
  }

  function initialize(EBOInitializationParams calldata _init) public initializer {
    arbitrator = _init.arbitrator;
    council = _init.council;
    horizonStaking = IHorizonStaking(_init.horizonStaking);
    grt = IERC20(_init.grt);
    // modules
    modules[EBO_CONFIG_MODULE_TYPEHASH] = _init.eboConfigModule;
    modules[EBO_CORE_MODULE_TYPEHASH] = _init.eboCoreModule;
    modules[EBO_DISPUTE_ESCALATION_MODULE_TYPEHASH] = _init.eboDisputeEscalationModule;
    // variables
    startEpoch = _init.startEpoch;
    parametersSnapshots[eboParametersNonce] = _init.parameters;

    __Ownable_init(_init.council);
  }

  ////////////////////////////////////////////////////////
  //////           EBO DISPUTE ESCALATION           //////
  ////////////////////////////////////////////////////////

  /// @inheritdoc IEBODisputeEscalation
  function claimEscalationNoResolution(uint256, /* _proposalId */ address /* _pledger */ ) external {
    _delegate(EBO_DISPUTE_ESCALATION_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBODisputeEscalation
  function claimEscalationReward(uint256, /* _proposalId */ address /* _pledger */ ) external {
    _delegate(EBO_DISPUTE_ESCALATION_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBODisputeEscalation
  function pledgeForDispute(uint256, /* _proposalId */ address /* _pledger */ ) external {
    _delegate(EBO_DISPUTE_ESCALATION_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBODisputeEscalation
  function pledgeAgainstDispute(uint256, /* _proposalId */ address /* _pledger */ ) external {
    _delegate(EBO_DISPUTE_ESCALATION_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBODisputeEscalation
  function settleDispute(uint256 /* _proposalId */ ) external {
    _delegate(EBO_DISPUTE_ESCALATION_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBODisputeEscalation
  function getEscalationResult(uint256 /* _proposalId */ )
    external /* view */
    returns (IEBOStorage.EscalationResult memory /* _escalationResult */ )
  {
    _delegate(EBO_DISPUTE_ESCALATION_MODULE_TYPEHASH);
  }

  /////////////////////////////////////////////////////////
  //////                 EBO CORE                   //////
  ///////////////////////////////////////////////////////

  /// @inheritdoc IEBOCore
  function propose(
    uint256, /* _epoch */
    string calldata, /* _chainId */
    uint256, /* _blockNumber */
    address /* _serviceProvider */
  ) external {
    _delegate(EBO_CORE_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBOCore
  function dispute(uint256, /* _proposalId */ address /* _serviceProvider */ ) external {
    _delegate(EBO_CORE_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBOCore
  function escalate(uint256 /* _proposalId */ ) external {
    _delegate(EBO_CORE_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBOCore
  function resolve(uint256, /* _proposalId */ IEBOStorage.ProposalStatus /* _status */ ) external {
    _delegate(EBO_CORE_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBOCore
  function finalize(uint256 /* _epoch */ ) external {
    _delegate(EBO_CORE_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBOCore
  function amendEpochBlock(uint256, /* _proposalId */ uint256 /* _blockNumber */ ) external {
    _delegate(EBO_CORE_MODULE_TYPEHASH);
  }

  /////////////////////////////////////////////////////////
  //////                 EBO CONFIG                 //////
  ///////////////////////////////////////////////////////

  /// @inheritdoc IEBOConfig
  function setArbitrator(address /* _arbitrator */ ) external {
    _delegate(EBO_CONFIG_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBOConfig
  function setPendingCouncil(address /* _council */ ) external {
    _delegate(EBO_CONFIG_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBOConfig
  function confirmCouncil() external {
    _delegate(EBO_CONFIG_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBOConfig
  function setEpochManager(IEpochManager /* _epochManager */ ) external {
    _delegate(EBO_CONFIG_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBOConfig
  function setHorizonStaking(IHorizonStaking /* _horizonStaking */ ) external {
    _delegate(EBO_CONFIG_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBOConfig
  function setGRT(IERC20 /* _grt */ ) external {
    _delegate(EBO_CONFIG_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBOConfig
  function setStartEpoch(uint256 /* _startEpoch */ ) external {
    _delegate(EBO_CONFIG_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBOConfig
  function setParametersSnapshot(IEBOStorage.Parameters calldata /* _parameters */ ) external {
    _delegate(EBO_CONFIG_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBOConfig
  function addChainIds(string[] calldata /* _chainIds */ ) external {
    _delegate(EBO_CONFIG_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBOConfig
  function removeChainIds(string[] calldata /* _chainIds */ ) external {
    _delegate(EBO_CONFIG_MODULE_TYPEHASH);
  }

  /// @inheritdoc IEBOConfig
  function setModule(bytes32, /* _typeHash */ address /* _module */ ) external {
    _delegate(EBO_CONFIG_MODULE_TYPEHASH);
  }

  /**
   * @notice Semantic version.
   * @custom:semver 1.0.0
   */
  function version() external pure returns (string memory) {
    return '1.0.0';
  }

  /**
   * @notice Perform a `delegatcall`
   * @param _typeHash The module typeHash identifier to delegate execution to
   */
  function _delegate(bytes32 _typeHash) private {
    address _delegatee = modules[_typeHash];
    assembly {
      // Copy msg.data. We take full control of memory in this inline assembly
      // block because it will not return to Solidity code. We overwrite the
      // Solidity scratch pad at memory position 0.
      calldatacopy(0, 0, calldatasize())

      // Call the implementation.
      // out and outsize are 0 because we don't know the size yet.
      let result := delegatecall(gas(), _delegatee, 0, calldatasize(), 0, 0)

      // Copy the returned data.
      returndatacopy(0, 0, returndatasize())

      switch result
      // delegatecall returns 0 on error.
      case 0 { revert(0, returndatasize()) }
      default { return(0, returndatasize()) }
    }
  }

  /// @inheritdoc UUPSUpgradeable
  function _authorizeUpgrade(address) internal virtual override onlyOwner {}
}
