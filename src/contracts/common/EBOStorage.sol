// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {EnumerableSet} from '@openzeppelin/contracts/utils/structs/EnumerableSet.sol';
import {IEBOStorage, IERC20, IHorizonStaking} from 'interfaces/common/IEBOStorage.sol';

/**
 * @title EBOStorage contract
 * @notice Provides the storage layout for the EBO system
 */
abstract contract EBOStorage is IEBOStorage {
  using EnumerableSet for EnumerableSet.AddressSet;

  /// @inheritdoc IEBOStorage
  IHorizonStaking public horizonStaking;

  /// @inheritdoc IEBOStorage
  IERC20 public immutable GRT;

  /// @inheritdoc IEBOStorage
  address public council;

  /// @inheritdoc IEBOStorage
  address public pendingCouncil;

  /// @inheritdoc IEBOStorage
  address public arbitrator;

  // TODO: CREATE A SETTER FUNCTION
  /// @inheritdoc IEBOStorage
  uint64 public minThawingPeriod;

  /// @inheritdoc IEBOStorage
  uint128 public maxUsersToCheck;

  /// @inheritdoc IEBOStorage
  uint32 public constant MAX_VERIFIER_CUT = 1_000_000;

  /// @inheritdoc IEBOStorage
  uint32 public constant MAX_USERS_TO_SLASH = 1;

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
  mapping(uint256 _proposalId => BondEscalation _bondEscalation) public escalations;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => uint256 _balances) public disputeBalances;

  /// @inheritdoc IEBOStorage
  mapping(uint256 _proposalId => mapping(address _pledger => bool _claimed)) public pledgerClaimed;

  /**
   * @notice Storing the users that have pledged for a dispute
   */
  mapping(uint256 _proposalId => EnumerableSet.AddressSet _pledgers) internal _disputePledgers;
}
