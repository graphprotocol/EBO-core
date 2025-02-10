// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';
import {IEBOConfig} from 'interfaces/modules/IEBOConfig.sol';
import {IEBOCore} from 'interfaces/modules/IEBOCore.sol';
import {IEBODisputeEscalation} from 'interfaces/modules/IEBODisputeEscalation.sol';
import {ISemver} from 'interfaces/universal/ISemver.sol';

/**
 * @title IEBO
 * @notice Interface for the EBO contract
 */
interface IEBO is IEBODisputeEscalation, IEBOConfig, IEBOCore, ISemver {
  /**
   * @param arbitrator The address of The Graph's Arbitrator
   * @param council The address of The Graph's Council
   * @param horizonStaking The address of the Oracle
   * @param grt The address of the GRT token
   * @param eboConfigModule The address of the EBOConfigModule
   * @param eboDisputeEscalationModule The address of the EBODisputeEscalationModule
   * @param eboCoreModule The address of the EBOCoreModule
   * @param startEpoch The start epoch
   * @param parameters The parameters for proposals and disputes
   */
  struct EBOInitializationParams {
    address arbitrator;
    address council;
    address horizonStaking;
    address grt;
    // modules
    address eboConfigModule;
    address eboCoreModule;
    address eboDisputeEscalationModule;
    // variables
    uint256 startEpoch;
    IEBOStorage.Parameters parameters;
  }
}
