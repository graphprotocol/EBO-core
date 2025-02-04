// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {EnumerableSet} from '@openzeppelin/contracts/utils/structs/EnumerableSet.sol';

import {IEBOStorage, IERC20, IEpochManager, IHorizonStaking} from 'interfaces/common/IEBOStorage.sol';

/**
 * @title EBOStorage contract
 * @notice Provides the storage layout for the EBO system
 */
abstract contract EBOStorage is IEBOStorage {
  using EnumerableSet for EnumerableSet.AddressSet;
  using EnumerableSet for EnumerableSet.Bytes32Set;

  /// @inheritdoc IEBOStorage
  bytes32 public constant ACCESS_MANAGER_TYPEHASH = keccak256('ACCESS_MANAGER');

  /// @inheritdoc IEBOStorage
  bytes32 public constant BOND_MANAGER_TYPEHASH = keccak256('BOND_MANAGER');

  /// @inheritdoc IEBOStorage
  bytes32 public constant DISPUTE_MANAGER_TYPEHASH = keccak256('DISPUTE_MANAGER');

  /// @inheritdoc IEBOStorage
  bytes32 public constant EBO_CONFIG_MODULE_TYPEHASH = keccak256('EBO_CONFIG_MODULE');

  /// @inheritdoc IEBOStorage
  bytes32 public constant EBO_CORE_MODULE_TYPEHASH = keccak256('EBO_CORE_MODULE');

  /// @inheritdoc IEBOStorage
  bytes32 public constant EBO_DISPUTE_ESCALATION_MODULE_TYPEHASH = keccak256('EBO_DISPUTE_ESCALATION_MODULE');

  /// @inheritdoc IEBOStorage
  uint32 public constant MAX_VERIFIER_CUT = 1_000_000;

  /// @inheritdoc IEBOStorage
  uint32 public constant MAX_USERS_TO_SLASH = 1;

  /// @inheritdoc IEBOStorage
  IERC20 public grt;

  /// @inheritdoc IEBOStorage
  IHorizonStaking public horizonStaking;

  /// @inheritdoc IEBOStorage
  IEpochManager public epochManager;

  /// @inheritdoc IEBOStorage
  address public council;

  /// @inheritdoc IEBOStorage
  address public pendingCouncil;

  /// @inheritdoc IEBOStorage
  address public arbitrator;

  /// @inheritdoc IEBOStorage
  uint256 public startEpoch;

  /// @inheritdoc IEBOStorage
  uint256 public proposalId;

  /// @inheritdoc IEBOStorage
  uint256 public eboParametersNonce;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _epoch => mapping(bytes32 _encodedChainId => uint256 _proposalId)) public activeProposal;

  /// @inheritdoc IEBOStorage
  mapping(bytes32 _moduleHash => address _module) public modules;

  /// @inheritdoc IEBOStorage
  mapping(address _bonder => mapping(uint256 _proposalId => uint256 _amount)) public bondedForProposal;

  /// @inheritdoc IEBOStorage
  mapping(address _bonder => uint256 _totalBonded) public totalBonded;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => Proposal _proposal) public proposals;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _eboParametersNonce => Parameters _parameters) public parametersSnapshots;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => EscalationResult _escalationResults) public escalationResults;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => mapping(address _pledger => uint256 _pledges)) public pledgesForDispute;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => mapping(address _pledger => uint256 _pledges)) public pledgesAgainstDispute;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => uint256 _amount) public pledges;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => Dispute _dispute) public disputes;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => Escalation _escalation) public escalations;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => uint256 _balances) public disputeBalances;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => mapping(address _pledger => bool _claimed)) public pledgerClaimed;

  /// @inheritdoc IEBOStorage
  mapping(bytes32 _chainId => bool _allowed) public chainIdsAllowed;

  /**
   * @notice Storing the users that have pledged for a dispute
   */
  mapping(uint256 _proposalId => EnumerableSet.AddressSet _pledgersForDispute) internal _disputePledgersFor;

  /**
   * @notice Storing the users that have pledged against a dispute
   */
  mapping(uint256 _proposalId => EnumerableSet.AddressSet _pledgersAgainstDispute) internal _disputePledgersAgainst;
}
