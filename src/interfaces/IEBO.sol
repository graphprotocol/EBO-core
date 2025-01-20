// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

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
   * @param arbitratorModule The address of the ArbitratorModule
   * @param disputeEscalationModule The address of the DisputeEscalationModule
   * @param horizonBondingModule The address of the HorizonBondingModule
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
    address arbitrableModule;
    address disputeEscalationModule;
    address horizonBondingModule;
    address eboCoreModule;
    //
    uint64 _minThawingPeriod;
    uint128 _maxUsersToCheck;
  }

  /**
   * @notice Error thrown when the caller is not the owner
   * @dev In the case of UUPSUpgradeable, the owner is the arbitrator, set when the EBO is initialized
   */
  error EBO_OnlyOwner();
}
