// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IEBOCore} from 'interfaces/modules/IEBOCore.sol';

import {AccessManager} from 'contracts/common/AccessManager.sol';
import {DisputeManager} from 'contracts/common/DisputeManager.sol';

/**
 * @title EBOCore contract module
 * @notice Contains the core logic for EBO
 */
contract EBOCore is AccessManager, DisputeManager, IEBOCore {}
