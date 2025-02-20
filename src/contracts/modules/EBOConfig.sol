// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IEBOConfig, IERC20, IEpochManager, IHorizonStaking} from 'interfaces/modules/IEBOConfig.sol';

import {AccessManager} from 'contracts/common/AccessManager.sol';

/**
 * @title EBOConfig abstract contract module
 * @notice Contains the configuration logic for EBO
 */
abstract contract EBOConfig is AccessManager, IEBOConfig {
  /// @inheritdoc IEBOConfig
  function setArbitrator(address _arbitrator) external onlyCouncil {
    if (_arbitrator == arbitrator) {
      revert EBOConfig_SetArbitrator_AddressAlreadySet();
    }

    arbitrator = _arbitrator;
    emit ArbitratorSet(_arbitrator);
  }

  /// @inheritdoc IEBOConfig
  function setPendingCouncil(address _pendingCouncil) external onlyCouncil {
    if (_pendingCouncil == pendingCouncil) {
      revert EBOConfig_SetPendingCouncil_AddressAlreadySet();
    }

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
  function setGRT(IERC20 _grt) external onlyCouncil {
    if (_grt == grt) {
      revert EBOConfig_SetGRT_AddressAlreadySet();
    }

    grt = _grt;
    emit GRTSet(_grt);
  }

  /// @inheritdoc IEBOConfig
  function setHorizonStaking(IHorizonStaking _horizonStaking) external onlyCouncil {
    if (_horizonStaking == horizonStaking) {
      revert EBOConfig_SetHorizonStaking_AddressAlreadySet();
    }

    horizonStaking = _horizonStaking;
    emit HorizonStakingSet(_horizonStaking);
  }

  /// @inheritdoc IEBOConfig
  function setEpochManager(IEpochManager _epochManager) external onlyCouncil {
    if (_epochManager == epochManager) {
      revert EBOConfig_SetEpochManager_AddressAlreadySet();
    }

    epochManager = _epochManager;
    emit EpochManagerSet(_epochManager);
  }

  /// @inheritdoc IEBOConfig
  function setParameters(Parameters calldata _parameters, uint256 _arbitratorResolutionWindow) external onlyCouncil {
    _checkParameters(_parameters, _arbitratorResolutionWindow);

    uint256 _parametersSnapshotId = ++parametersSnapshotId;

    parametersSnapshots[_parametersSnapshotId] = _parameters;
    emit ParametersSet(_parameters, _parametersSnapshotId, _arbitratorResolutionWindow);
  }

  /// @inheritdoc IEBOConfig
  function addChainIds(string[] calldata _chainIds) external onlyCouncil {
    string memory _chainId;
    for (uint256 _i; _i < _chainIds.length; ++_i) {
      _chainId = _chainIds[_i];
      if (chainIdsAllowed[_chainId]) revert EBOConfig_AddChainIds_ChainIdAlreadyAdded();

      chainIdsAllowed[_chainId] = true;
      emit ChainIdAdded(_chainId);
    }
  }

  /// @inheritdoc IEBOConfig
  function removeChainIds(string[] calldata _chainIds) external onlyCouncil {
    string memory _chainId;
    for (uint256 _i; _i < _chainIds.length; ++_i) {
      _chainId = _chainIds[_i];
      if (!chainIdsAllowed[_chainId]) revert EBOConfig_RemoveChainIds_ChainIdNotAdded();

      chainIdsAllowed[_chainId] = false;
      emit ChainIdRemoved(_chainId);
    }
  }

  /**
   * @notice Checks if the parameters are valid and compliant with the EBO protocol
   * @param _parameters The parameters to check
   * @param _arbitratorResolutionWindow The arbitrator resolution window
   */
  function _checkParameters(Parameters calldata _parameters, uint256 _arbitratorResolutionWindow) internal pure {
    if (
      _parameters.proposalBondSize == 0 || _parameters.pledgeBondSize == 0 || _parameters.pledgesMargin == 0
        || _parameters.pledgeRefreshWindow == 0 || _parameters.disputeWindow == 0 || _parameters.minThawingPeriod == 0
        || _arbitratorResolutionWindow == 0
    ) {
      revert EBOConfig_CheckParameters_ParametersCannotBeZero();
    }

    if (_parameters.pledgesMargin > _parameters.maxNumberOfPledges) {
      revert EBOConfig_CheckParameters_PledgeMarginExceedsMaxNumberOfPledges();
    }

    if (_parameters.pledgeRefreshWindow > _parameters.pledgeWindow) {
      revert EBOConfig_CheckParameters_PledgeRefreshWindowExceedsPledgeWindow();
    }

    uint256 _maxPledgeCalls = 1 + _ceilDiv(_parameters.maxNumberOfPledges, _parameters.pledgesMargin);
    uint256 _maxCumulativePledgeRefreshWindow = (_maxPledgeCalls - 1) * _parameters.pledgeRefreshWindow;
    if (
      _parameters.disputeWindow + _parameters.pledgeWindow + _maxCumulativePledgeRefreshWindow
        + _arbitratorResolutionWindow > _parameters.minThawingPeriod
    ) {
      revert EBOConfig_CheckParameters_MinThawingPeriodTooShort();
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
