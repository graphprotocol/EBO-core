// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {OwnableUpgradeable} from '@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol';
import {UUPSUpgradeable} from '@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol';
import {IERC20} from '@openzeppelin/contracts/token/ERC20/IERC20.sol';

import {IEBO} from 'interfaces/IEBO.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

import {EBOConfig} from 'contracts/modules/EBOConfig.sol';
import {EBOCore} from 'contracts/modules/EBOCore.sol';
import {EBODisputeEscalation} from 'contracts/modules/EBODisputeEscalation.sol';

/**
 * @title EBO contract
 * @notice Contains all the EBO logic
 */
contract EBO is EBOCore, EBODisputeEscalation, EBOConfig, UUPSUpgradeable, OwnableUpgradeable, IEBO {
  constructor() {
    _disableInitializers();
  }

  function initialize(EBOInitializationParams calldata _init) public initializer {
    arbitrator = _init.arbitrator;
    council = _init.council;
    horizonStaking = IHorizonStaking(_init.horizonStaking);
    grt = IERC20(_init.grt);
    // variables
    startEpoch = _init.startEpoch;
    parametersSnapshots[parametersSnapshotId] = _init.parameters;

    __Ownable_init(_init.council);
  }

  /**
   * @notice Semantic version.
   * @custom:semver 1.0.0
   */
  function version() external pure returns (string memory) {
    return '1.0.0';
  }

  /// @inheritdoc UUPSUpgradeable
  function _authorizeUpgrade(address) internal override onlyOwner {}
}
