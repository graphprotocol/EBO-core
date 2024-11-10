// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {PropertyA} from './PropertyA.t.sol';

contract PropertyParent is PropertyA {
  //solhint-disable no-empty-blocks
  constructor() {}
}
