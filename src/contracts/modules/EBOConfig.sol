// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IEBOConfig, IEBOStorage, IERC20, IEpochManager, IHorizonStaking} from 'interfaces/modules/IEBOConfig.sol';

import {AccessManager} from 'contracts/common/AccessManager.sol';

/**
 * @title EBOConfig abstract contract module
 * @notice Contains the configuration logic for EBO
 */
abstract contract EBOConfig is AccessManager, IEBOConfig {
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
  function setParameters(
    IEBOStorage.Parameters calldata _parameters,
    uint256 _arbitratorResolutionWindow
  ) external onlyArbitrator {
    _checkParameters(_parameters, _arbitratorResolutionWindow);

    uint256 _parametersSnapshotId = ++parametersSnapshotId;

    parametersSnapshots[_parametersSnapshotId] = _parameters;
    emit ParametersSet(_parameters, _parametersSnapshotId, _arbitratorResolutionWindow);
  }

  /// @inheritdoc IEBOConfig
  function setStartEpoch(uint256 _startEpoch) external onlyArbitrator {
    if (startEpoch >= _startEpoch) {
      revert EBOConfig_SetStartEpoch_CannotBeSetBackwards();
    }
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

  /**
   * @notice Checks if the parameters are valid and compliant with the EBO protocol
   * @param _parameters The parameters to check
   * @param _arbitratorResolutionWindow The arbitrator resolution window
   */
  function _checkParameters(
    IEBOStorage.Parameters calldata _parameters,
    uint256 _arbitratorResolutionWindow
  ) internal pure {
    if (
      _parameters.proposalBondSize == 0 || _parameters.pledgeBondSize == 0 || _parameters.pledgesMargin == 0
        || _parameters.pledgeRefreshWindow == 0 || _parameters.disputeWindow == 0 || _parameters.minThawingPeriod == 0
        || _arbitratorResolutionWindow == 0
    ) {
      revert EBOConfig_SetParameters_ParametersCannotBeZero();
    }

    if (_parameters.pledgesMargin > _parameters.maxNumberOfPledges) {
      revert EBOConfig_SetParameters_PledgeMarginExceedsMaxPledges();
    }

    if (_parameters.pledgeRefreshWindow > _parameters.pledgeWindow) {
      revert EBOConfig_SetParameters_PledgeRefreshWindowExceedsPledgeWindow();
    }

    uint256 _maxPledgeCalls = 1 + _ceilDiv(_parameters.maxNumberOfPledges, _parameters.pledgesMargin);
    uint256 _maxExtensionWindow = _maxPledgeCalls * _parameters.pledgeRefreshWindow;
    if (
      _parameters.disputeWindow + _parameters.pledgeWindow + _maxExtensionWindow + _arbitratorResolutionWindow
        > _parameters.minThawingPeriod
    ) {
      revert EBOConfig_SetParameters_MinThawingPeriodTooShort();
    }
  }

  /**
   * @notice Returns the ceiling of the division of two numbers
   * @param _a The dividend
   * @param _b The divisor
   * @return _result The ceiling of the division
   */
  function _ceilDiv(uint256 _a, uint256 _b) internal pure returns (uint256 _result) {
    _result = (_a + _b - 1) / _b;
  }
}
