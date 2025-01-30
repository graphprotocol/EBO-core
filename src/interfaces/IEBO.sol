// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';
import {IEBOCore} from 'interfaces/modules/IEBOCore.sol';
import {IEBODisputeEscalation} from 'interfaces/modules/IEBODisputeEscalation.sol';
import {ISemver} from 'interfaces/universal/ISemver.sol';

/**
 * @title IEBO
 * @notice Interface for the EBO contract
 */
interface IEBO is IEBODisputeEscalation, IEBOCore, ISemver {
  /**
   * @param arbitrator The address of The Graph's Arbitrator
   * @param council The address of The Graph's Council
   * @param horizonStaking The address of the Oracle
   * @param grt The address of the GRT token
   * @param accessManager The address of the AccessManager
   * @param bondManager The address of the BondManager
   * @param disputeManager The address of the DisputeManager
   * @param eboConfigModule The address of the EBOConfigModule
   * @param eboDisputeEscalationModule The address of the EBODisputeEscalationModule
   * @param eboCoreModule The address of the EBOCoreModule
   * @param minThawingPeriod The minimum thawing period for the staking
   * @param maxUsersToCheck The maximum number of users to check
   */
  struct EBOInitializationParams {
    address arbitrator;
    address council;
    address horizonStaking;
    address grt;
    // modules
    address accessManager;
    address bondManager;
    address disputeManager;
    address eboConfigModule;
    address eboCoreModule;
    address eboDisputeEscalationModule;
    //
    uint64 minThawingPeriod;
    uint128 maxUsersToCheck;
    uint256 startEpoch;
    uint256 proposalBond;
    IEBOStorage.DisputeParameters disputeParameters;
  }
}
