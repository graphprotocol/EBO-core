// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IERC20} from '@openzeppelin/contracts/token/ERC20/IERC20.sol';

import {IEBOStorage, IHorizonStaking} from 'interfaces/common/IEBOStorage.sol';

/**
 * @title EBOStorage contract
 * @notice Provides the storage layout for the EBO system
 */
abstract contract EBOStorage is IEBOStorage {
  bytes32 public constant ARBITRABLE_MODULE_TYPEHASH = keccak256('ARBITRABLE_MODULE');
  bytes32 public constant DISPUTE_ESCALATION_MODULE_TYPEHASH = keccak256('DISPUTE_ESCALATION_MODULE');
  bytes32 public constant HORIZON_BONDING_MODULE_TYPEHASH = keccak256('HORIZON_BONDING_MODULE');
  bytes32 public constant EBO_CORE_MODULE_TYPEHASH = keccak256('EBO_CORE_MODULE');

  IERC20 public GRT;

  /// @inheritdoc IEBOStorage
  IHorizonStaking public horizonStaking;

  /// @inheritdoc IEBOStorage
  address public council;

  /// @inheritdoc IEBOStorage
  address public pendingCouncil;

  /// @inheritdoc IEBOStorage
  address public arbitrator;

  // TODO: CREATE A SETTER FUNCTION
  /// @inheritdoc IEBOStorage
  uint64 public minThawingPeriod;

  uint128 public maxUsersToCheck;

  /// @inheritdoc IEBOStorage
  uint32 public constant MAX_VERIFIER_CUT = 1_000_000;

  /// @inheritdoc IEBOStorage
  mapping(bytes32 _moduleHash => address _module) public modules;

  /// @inheritdoc IEBOStorage
  mapping(address _bonder => mapping(uint256 _proposalId => uint256 _amount)) public bondedForProposal;

  /// @inheritdoc IEBOStorage
  mapping(address _bonder => uint256 _totalBonded) public totalBonded;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => Proposal _proposal) public proposals;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => EscalationResult _escalationResults) public escalationResults;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => mapping(address _pledger => uint256 pledges)) public pledgesForDispute;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => mapping(address _pledger => uint256 pledges)) public pledgesAgainstDispute;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => uint256 _amount) public pledges;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => Dispute _dispute) public disputes;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => Escalation _escalation) public escalations;
}
