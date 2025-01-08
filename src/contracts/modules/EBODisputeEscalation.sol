// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IEBODisputeEscalation} from 'interfaces/modules/IEBODisputeEscalation.sol';

import {AccessManager} from 'contracts/common/AccessManager.sol';
import {DisputeManager} from 'contracts/common/DisputeManager.sol';

/**
 * @title EBODisputeEscalation contract module
 * @notice Contains the logic for the dispute escalation functionality
 */
contract EBODisputeEscalation is DisputeManager, AccessManager, IEBODisputeEscalation {}
