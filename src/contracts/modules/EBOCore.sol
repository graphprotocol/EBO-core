// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IEBOCore} from 'interfaces/modules/IEBOCore.sol';

import {Disputer} from 'contracts/common/Disputer.sol';
import {OperatorAccess} from 'contracts/common/OperatorAccess.sol';

/**
 * @title EBOCore contract module
 * @notice Contains the core logic for EBO
 */
contract EBOCore is OperatorAccess, Disputer, IEBOCore {}
