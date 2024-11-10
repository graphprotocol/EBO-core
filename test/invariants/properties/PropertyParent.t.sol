// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {PropertyEbo} from './PropertyEbo.t.sol';
import {PropertySanityCheck} from './PropertySanityCheck.t.sol';

contract PropertyParent is PropertyEbo, PropertySanityCheck {
  //solhint-disable no-empty-blocks
  constructor() {}
}
