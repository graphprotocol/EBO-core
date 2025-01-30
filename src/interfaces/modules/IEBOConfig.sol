// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IERC20} from '@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol';
import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';
import {IEpochManager} from 'interfaces/external/IEpochManager.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

/**
 * @title EBOConfig
 * @notice Makes a contract to config EBO
 */
interface IEBOConfig {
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
   * @notice Emitted when the proposal bond is set
   * @param _proposalBond The proposal bond
   */
  event ProposalBondSet(uint256 _proposalBond);

  /**
   * @notice Emitted when the start epoch is set
   * @param _startEpoch The start epoch
   */
  event StartEpochSet(uint256 _startEpoch);

  /**
   * @notice Emitted when the dispute parameters are set
   * @param _disputeParameters The dispute parameters
   */
  event DisputeParametersSet(IEBOStorage.DisputeParameters _disputeParameters);

  /**
   * @notice Emitted when the min thawing period is set
   * @param _minThawingPeriod The min thawing period
   */
  event MinThawingPeriodSet(uint64 _minThawingPeriod);

  /**
   * @notice Emitted when the max users to check is set
   * @param _maxUsersToCheck The max users to check
   */
  event MaxUsersToCheckSet(uint128 _maxUsersToCheck);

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
   * @notice Sets the proposal bond
   * @param _proposalBond The proposal bond
   */
  function setProposalBond(uint256 _proposalBond) external;

  /**
   * @notice Sets the start epoch
   * @param _startEpoch The start epoch
   */
  function setStartEpoch(uint256 _startEpoch) external;

  /**
   * @notice Sets the dispute parameters
   * @param _disputeParameters The dispute parameters
   */
  function setDisputeParameters(IEBOStorage.DisputeParameters calldata _disputeParameters) external;

  /**
   * @notice Sets the min thawing period
   * @param _minThawingPeriod The min thawing period
   */
  function setMinThawingPeriod(uint64 _minThawingPeriod) external;

  /**
   * @notice Sets the max users to check
   * @param _maxUsersToCheck The max users to check
   */
  function setMaxUsersToCheck(uint128 _maxUsersToCheck) external;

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
