// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IEBOCore} from 'interfaces/modules/IEBOCore.sol';
import {IEBODisputeEscalation} from 'interfaces/modules/IEBODisputeEscalation.sol';

/**
 * @title IEBO
 * @notice Interface for the EBO contract
 */
interface IEBO is IEBODisputeEscalation, IEBOCore {}
