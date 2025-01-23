// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';

import {IEBOConfig} from 'interfaces/modules/IEBOConfig.sol';

import {AccessManager} from 'contracts/common/AccessManager.sol';

/**
 * @title EBOConfig contract module
 * @notice Contains the configuration logic for EBO
 */
contract EBOConfig is AccessManager, IEBOConfig {}
