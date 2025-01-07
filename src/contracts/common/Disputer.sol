// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IDisputer} from 'interfaces/common/IDisputer.sol';

import {Slasher} from 'contracts/common/Slasher.sol';

/**
 * @title Disputer contract
 * @notice Contains the reusable logic for the disputing functionality
 */
abstract contract Disputer is Slasher, IDisputer {}
