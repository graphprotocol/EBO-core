// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IArbitrable} from 'interfaces/modules/IArbitrable.sol';

import {EBOStorage} from 'contracts/common/EBOStorage.sol';

/**
 * @title Arbitrable contract module
 * @notice Arbitrable contract for The Graph to manage arbitrator and council
 */
contract Arbitrable is EBOStorage, IArbitrable {}
