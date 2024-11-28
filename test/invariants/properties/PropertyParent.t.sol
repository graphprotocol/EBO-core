// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {PropertyDispute} from './PropertyDispute.t.sol';

import {PropertyFinalize} from './PropertyFinalize.t.sol';
import {PropertyProposer} from './PropertyProposer.t.sol';
import {PropertyRequester} from './PropertyRequester.t.sol';

contract PropertyParent is PropertyRequester, PropertyProposer, PropertyDispute, PropertyFinalize {
// | 11  | bonded token can never be used on behalf of someone else, unless allowed by the Horizon staking contract                              |      | [ ]    |
}
