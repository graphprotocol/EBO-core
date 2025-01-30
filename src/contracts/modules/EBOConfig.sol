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
  function setDisputeParameters(IEBOStorage.DisputeParameters calldata _disputeParameters) external onlyArbitrator {
    disputeParameters = _disputeParameters;
    emit DisputeParametersSet(_disputeParameters);
  }

  /// @inheritdoc IEBOConfig
  function setProposalBond(uint256 _proposalBond) external onlyArbitrator {
    proposalBond = _proposalBond;
    emit ProposalBondSet(_proposalBond);
  }

  /// @inheritdoc IEBOConfig
  function setStartEpoch(uint256 _startEpoch) external onlyArbitrator {
    startEpoch = _startEpoch;
    emit StartEpochSet(_startEpoch);
  }

  /// @inheritdoc IEBOConfig
  function setMinThawingPeriod(uint64 _minThawingPeriod) external onlyArbitrator {
    minThawingPeriod = _minThawingPeriod;
    emit MinThawingPeriodSet(_minThawingPeriod);
  }

  /// @inheritdoc IEBOConfig
  function setMaxUsersToCheck(uint128 _maxUsersToCheck) external onlyArbitrator {
    maxUsersToCheck = _maxUsersToCheck;

    emit MaxUsersToCheckSet(_maxUsersToCheck);
  }

  /// @inheritdoc IEBOConfig
  function addChainIds(string[] calldata _chainIds) external onlyArbitrator {
    bytes32 _encodedChainId;
    for (uint256 _i; _i < _chainIds.length; _i++) {
      _encodedChainId = keccak256(abi.encode(_chainIds[_i]));
      if (!chainIdsAllowed[_encodedChainId]) {
        chainIdsAllowed[_encodedChainId] = true;
        emit ChainIdAdded(_chainIds[_i]);
      }
    }
  }

  /// @inheritdoc IEBOConfig
  function removeChainIds(string[] calldata _chainIds) external onlyArbitrator {
    bytes32 _encodedChainId;
    for (uint256 _i; _i < _chainIds.length; _i++) {
      _encodedChainId = keccak256(abi.encode(_chainIds[_i]));
      if (chainIdsAllowed[_encodedChainId]) {
        chainIdsAllowed[_encodedChainId] = false;
        emit ChainIdRemoved(_chainIds[_i]);
      }
    }
  }
}
