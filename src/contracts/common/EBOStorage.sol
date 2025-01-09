// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IEBOStorage, IHorizonStaking} from 'interfaces/common/IEBOStorage.sol';

/**
 * @title EBOStorage contract
 * @notice Provides the storage layout for the EBO system
 */
abstract contract EBOStorage is IEBOStorage {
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

  /// @inheritdoc IEBOStorage
  uint32 public constant MAX_VERIFIER_CUT = 1_000_000;

  /// @inheritdoc IEBOStorage
  mapping(bytes32 _moduleHash => address _module) public modules;

  /// @inheritdoc IEBOStorage
  mapping(address _bonder => mapping(uint256 _proposalId => uint256 _amount)) public bondedForProposal;

  /// @inheritdoc IEBOStorage
  mapping(address _bonder => uint256 _totalBonded) public totalBonded;
}
