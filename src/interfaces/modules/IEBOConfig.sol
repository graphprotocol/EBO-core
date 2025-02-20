// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IERC20} from '@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol';

import {IAccessManager} from 'interfaces/common/IAccessManager.sol';
import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';
import {IEpochManager} from 'interfaces/external/IEpochManager.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

/**
 * @title IEBOConfig
 * @notice Makes a contract to config EBO
 */
interface IEBOConfig is IAccessManager {
  /*///////////////////////////////////////////////////////////////
                              EVENTS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Emitted when the arbitrator is set
   * @param _arbitrator The address of the arbitrator
   */
  event ArbitratorSet(address indexed _arbitrator);

  /**
   * @notice Emitted when the pending council is set
   * @param _pendingCouncil The address of the pending council
   */
  event PendingCouncilSet(address indexed _pendingCouncil);

  /**
   * @notice Emitted when the council is confirmed
   * @param _council The address of the council
   */
  event CouncilConfirmed(address indexed _council);

  /**
   * @notice Emitted when the GRT is set
   * @param _grt The address of the GRT
   */
  event GRTSet(IERC20 indexed _grt);

  /**
   * @notice Emitted when the horizon staking is set
   * @param _horizonStaking The address of the horizon staking
   */
  event HorizonStakingSet(IHorizonStaking indexed _horizonStaking);

  /**
   * @notice Emitted when the epoch manager is set
   * @param _epochManager The address of the epoch manager
   */
  event EpochManagerSet(IEpochManager indexed _epochManager);

  /**
   * @notice Emitted when the parameters for proposal and disputes are set
   * @param _parameters The parameters for proposals and disputes
   * @param _parametersSnapshotId The snapshotId of the parameters
   * @param _arbitratorResolutionWindow The arbitrator resolution window
   */
  event ParametersSet(
    IEBOStorage.Parameters _parameters, uint256 indexed _parametersSnapshotId, uint256 _arbitratorResolutionWindow
  );

  /**
   * @notice Emitted when the chain ID is added
   * @param _chainId The chain ID
   */
  event ChainIdAdded(string indexed _chainId);

  /**
   * @notice Emitted when the chain IDs are removed
   * @param _chainId The chain ID
   */
  event ChainIdRemoved(string indexed _chainId);

  /*///////////////////////////////////////////////////////////////
                              ERRORS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Thrown when checking parameters and the min thawing period is too short
   */
  error EBOConfig_CheckParameters_MinThawingPeriodTooShort();

  /**
   * @notice Thrown when checking parameters and a parameter is zero
   */
  error EBOConfig_CheckParameters_ParametersCannotBeZero();

  /**
   * @notice Thrown when checking parameters and the pledge margin exceeds the max number of pledges
   */
  error EBOConfig_CheckParameters_PledgeMarginExceedsMaxNumberOfPledges();

  /**
   * @notice Thrown when checking parameters and the pledge refresh window exceeds the pledge window
   */
  error EBOConfig_CheckParameters_PledgeRefreshWindowExceedsPledgeWindow();

  /**
   * @notice Thrown when setting the arbitrator with an address that is already set
   */
  error EBOConfig_SetArbitrator_AddressAlreadySet();

  /**
   * @notice Thrown when setting the pending council with an address that is already set
   */
  error EBOConfig_SetPendingCouncil_AddressAlreadySet();

  /**
   * @notice Thrown when setting the GRT with an address that is already set
   */
  error EBOConfig_SetGRT_AddressAlreadySet();

  /**
   * @notice Thrown when setting the horizon staking with an address that is already set
   */
  error EBOConfig_SetHorizonStaking_AddressAlreadySet();

  /**
   * @notice Thrown when setting the epoch manager with an address that is already set
   */
  error EBOConfig_SetEpochManager_AddressAlreadySet();

  /**
   * @notice Thrown when adding a chain ID that is already added
   */
  error EBOConfig_AddChainIds_ChainIdAlreadyAdded();

  /**
   * @notice Thrown when removing a chain ID that is not added
   */
  error EBOConfig_RemoveChainIds_ChainIdNotAdded();

  /*///////////////////////////////////////////////////////////////
                              FUNCTIONS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Sets the arbitrator
   * @param _arbitrator The address of the arbitrator
   */
  function setArbitrator(address _arbitrator) external;

  /**
   * @notice Sets the pending council
   * @param _pendingCouncil The address of the pending council
   */
  function setPendingCouncil(address _pendingCouncil) external;

  /**
   * @notice Confirms the council
   */
  function confirmCouncil() external;

  /**
   * @notice Sets the epoch manager
   * @param _epochManager The address of the epoch manager
   */
  function setEpochManager(IEpochManager _epochManager) external;

  /**
   * @notice Sets the horizon staking
   * @param _horizonStaking The address of the horizon staking
   */
  function setHorizonStaking(IHorizonStaking _horizonStaking) external;

  /**
   * @notice Sets the GRT
   * @param _grt The address of the GRT
   */
  function setGRT(IERC20 _grt) external;

  /**
   * @notice Sets the parameters for proposals and disputes
   * @param _parameters The parameters for proposals and disputes
   * @param _arbitratorResolutionWindow The arbitrator resolution window
   */
  function setParameters(IEBOStorage.Parameters calldata _parameters, uint256 _arbitratorResolutionWindow) external;

  /**
   * @notice Add an array of chain IDs
   * @param _chainIds The chain IDs
   */
  function addChainIds(string[] calldata _chainIds) external;

  /**
   * @notice Removes an array of chain IDs
   * @param _chainIds The chain IDs
   */
  function removeChainIds(string[] calldata _chainIds) external;
}
