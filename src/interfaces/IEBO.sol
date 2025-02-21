// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IERC20} from '@openzeppelin/contracts/token/ERC20/IERC20.sol';

import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';

import {IEpochManager} from 'interfaces/external/IEpochManager.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';
import {IEBOConfig} from 'interfaces/modules/IEBOConfig.sol';
import {IEBOCore} from 'interfaces/modules/IEBOCore.sol';
import {IEBODisputeEscalation} from 'interfaces/modules/IEBODisputeEscalation.sol';
import {ISemver} from 'interfaces/universal/ISemver.sol';

/**
 * @title IEBO
 * @notice Interface for the EBO contract
 */
interface IEBO is IEBOCore, IEBODisputeEscalation, IEBOConfig, ISemver {
  /**
   * @param arbitrator The address of The Graph's Arbitrator
   * @param council The address of The Graph's Council
   * @param grt The address of the GRT token
   * @param horizonStaking The address of the HorizonStaking
   * @param epochManager The address of the EpochManager
   * @param startEpoch The start epoch
   * @param chainIds The chain IDs
   * @param parameters The parameters for proposals and disputes
   * @param arbitratorResolutionWindow The arbitrator resolution window
   */
  struct EBOInitializationParams {
    address arbitrator;
    address council;
    IERC20 grt;
    IHorizonStaking horizonStaking;
    IEpochManager epochManager;
    uint256 startEpoch;
    string[] chainIds;
    IEBOStorage.Parameters parameters;
    uint256 arbitratorResolutionWindow;
  }
}
