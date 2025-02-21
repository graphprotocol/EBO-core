// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {UUPSUpgradeable} from '@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol';

import {IEBO} from 'interfaces/IEBO.sol';

import {EBOConfig} from 'contracts/modules/EBOConfig.sol';
import {EBOCore} from 'contracts/modules/EBOCore.sol';
import {EBODisputeEscalation} from 'contracts/modules/EBODisputeEscalation.sol';

/**
 * @title EBO contract
 * @notice Contains all the EBO logic
 */
contract EBO is EBOCore, EBODisputeEscalation, EBOConfig, UUPSUpgradeable, IEBO {
  constructor() {
    _disableInitializers();
  }

  function initialize(EBOInitializationParams calldata _init) external initializer {
    _setArbitrator(_init.arbitrator);
    _setCouncil(_init.council);
    _setGRT(_init.grt);
    _setHorizonStaking(_init.horizonStaking);
    _setEpochManager(_init.epochManager);
    _setStartEpoch(_init.startEpoch);
    _addChainIds(_init.chainIds);
    _setParameters(_init.parameters, _init.arbitratorResolutionWindow);
  }

  /**
   * @notice Semantic version.
   * @custom:semver 1.0.0
   */
  function version() external pure returns (string memory) {
    return '1.0.0';
  }

  /// @inheritdoc UUPSUpgradeable
  function _authorizeUpgrade(address) internal override onlyCouncil {}
}
