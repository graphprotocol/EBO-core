// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IEBOConfig, IEBOStorage, IERC20, IEpochManager, IHorizonStaking} from 'interfaces/modules/IEBOConfig.sol';

import {AccessManager} from 'contracts/common/AccessManager.sol';

/**
 * @title EBOConfig contract module
 * @notice Contains the configuration logic for EBO
 */
contract EBOConfig is AccessManager, IEBOConfig {
  /// @inheritdoc IEBOConfig
  function setArbitrator(address _arbitrator) external onlyCouncil {
    arbitrator = _arbitrator;
    emit ArbitratorSet(_arbitrator);
  }

  /// @inheritdoc IEBOConfig
  function setPendingCouncil(address _pendingCouncil) external onlyCouncil {
    pendingCouncil = _pendingCouncil;
    emit PendingCouncilSet(_pendingCouncil);
  }

  /// @inheritdoc IEBOConfig
  function confirmCouncil() external onlyPendingCouncil {
    council = pendingCouncil;
    delete pendingCouncil;

    emit CouncilConfirmed(council);
  }

  /// @inheritdoc IEBOConfig
  function setGRT(IERC20 _grt) external onlyArbitrator {
    grt = _grt;
    emit GRTSet(_grt);
  }

  /// @inheritdoc IEBOConfig
  function setHorizonStaking(IHorizonStaking _horizonStaking) external onlyArbitrator {
    horizonStaking = _horizonStaking;
    emit HorizonStakingSet(_horizonStaking);
  }

  /// @inheritdoc IEBOConfig
  function setEpochManager(IEpochManager _epochManager) external onlyArbitrator {
    epochManager = _epochManager;
    emit EpochManagerSet(_epochManager);
  }

  /// @inheritdoc IEBOConfig
  function setParametersSnapshot(IEBOStorage.Parameters calldata _parameters) external onlyArbitrator {
    uint256 _eboParametersNonce = ++eboParametersNonce;
    parametersSnapshots[_eboParametersNonce] = _parameters;
    emit ParametersSnapshotSet(_parameters, _eboParametersNonce);
  }

  /// @inheritdoc IEBOConfig
  function setStartEpoch(uint256 _startEpoch) external onlyArbitrator {
    startEpoch = _startEpoch;
    emit StartEpochSet(_startEpoch);
  }

  /// @inheritdoc IEBOConfig
  function addChainIds(string[] calldata _chainIds) external onlyArbitrator {
    string memory _chainId;
    for (uint256 _i; _i < _chainIds.length; ++_i) {
      _chainId = _chainIds[_i];

      if (!chainIdsAllowed[_chainId]) {
        chainIdsAllowed[_chainId] = true;
        emit ChainIdAdded(_chainId);
      }
    }
  }

  /// @inheritdoc IEBOConfig
  function removeChainIds(string[] calldata _chainIds) external onlyArbitrator {
    string memory _chainId;
    for (uint256 _i; _i < _chainIds.length; ++_i) {
      _chainId = _chainIds[_i];

      if (chainIdsAllowed[_chainId]) {
        chainIdsAllowed[_chainId] = false;
        emit ChainIdRemoved(_chainId);
      }
    }
  }

  /// @inheritdoc IEBOConfig
  function setModule(bytes32 _moduleTypeHash, address _module) external onlyArbitrator {
    if (modules[_moduleTypeHash] == _module) revert EBOConfig_SetModule_AlreadySet();
    modules[_moduleTypeHash] = _module;
    emit ModuleSet(_moduleTypeHash, _module);
  }
}
