// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {ISlasher} from 'interfaces/common/ISlasher.sol';

/**
 * @title Slasher contract
 * @notice Contains the reusable logic for the slashing functionality
 */
abstract contract Slasher is ISlasher {}
