// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IHorizonBonding} from 'interfaces/modules/IHorizonBonding.sol';

import {Slasher} from 'contracts/common/Slasher.sol';

/**
 * @title HorizonBonding contract module
 * @notice
 */
contract HorizonBonding is Slasher, IHorizonBonding {}
