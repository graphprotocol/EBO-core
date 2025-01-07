// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IArbitrable} from 'interfaces/modules/IArbitrable.sol';
import {IDisputeEscalation} from 'interfaces/modules/IDisputeEscalation.sol';
import {IEBOCore} from 'interfaces/modules/IEBOCore.sol';
import {IHorizonBonding} from 'interfaces/modules/IHorizonBonding.sol';

/**
 * @title IEBO
 * @notice Interface for the EBO contract
 */
interface IEBO is IArbitrable, IDisputeEscalation, IEBOCore, IHorizonBonding {}
