// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IDisputeEscalation} from 'interfaces/modules/IDisputeEscalation.sol';

import {Disputer} from 'contracts/common/Disputer.sol';
import {OperatorAccess} from 'contracts/common/OperatorAccess.sol';

/**
 * @title DisputeEscalation contract module
 * @notice Contains the logic for the dispute escalation functionality
 */
contract DisputeEscalation is Disputer, OperatorAccess, IDisputeEscalation {}
