// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {OwnableUpgradeable} from '@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol';
import {UUPSUpgradeable} from '@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol';
import {IERC20} from '@openzeppelin/contracts/token/ERC20/IERC20.sol';

import {IEBO} from 'interfaces/IEBO.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

import {EBOStorage} from 'contracts/common/EBOStorage.sol';

/**
 * @title EBO contract
 * @notice Contains all the EBO logic and delegates the calls to the respective modules
 */
//TODO : REMOVE ABSTRACT ONCE ALL MODULES ARE IMPLEMENTED
abstract contract EBO is EBOStorage, UUPSUpgradeable, OwnableUpgradeable, IEBO {
  constructor() {
    _disableInitializers();
  }

  function initialize(EBOInitializationParams calldata _init) public initializer {
    arbitrator = _init.arbitrator;
    council = _init.council;
    horizonStaking = IHorizonStaking(_init.horizonStaking);
    grt = IERC20(_init.grt);
    // modules
    modules[ACCESS_MANAGER_TYPEHASH] = _init.accessManager;
    modules[BOND_MANAGER_TYPEHASH] = _init.bondManager;
    modules[DISPUTE_MANAGER_TYPEHASH] = _init.disputeManager;
    modules[EBO_CONFIG_MODULE_TYPEHASH] = _init.eboConfigModule;
    modules[EBO_CORE_MODULE_TYPEHASH] = _init.eboCoreModule;
    modules[EBO_DISPUTE_ESCALATION_MODULE_TYPEHASH] = _init.eboDisputeEscalationModule;
    // variables
    minThawingPeriod = _init.minThawingPeriod;
    maxUsersToCheck = _init.maxUsersToCheck;
    startEpoch = _init.startEpoch;
    proposalBond = _init.proposalBond;
    disputeParameters = _init.disputeParameters;

    __Ownable_init(_init.arbitrator);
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
  function _delegate(bytes32 _typeHash) internal {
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
