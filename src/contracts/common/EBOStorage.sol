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

  /**
   * @notice The mapping of the module hash to the module address
   */
  mapping(bytes32 _moduleHash => address _module) public modules;
}
