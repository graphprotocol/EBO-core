// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IDisputeManager} from 'interfaces/common/IDisputeManager.sol';

import {BondManager} from 'contracts/common/BondManager.sol';

/**
 * @title DisputeManager contract
 * @notice Contains the reusable logic for the disputing functionality
 */
abstract contract DisputeManager is BondManager, IDisputeManager {}
