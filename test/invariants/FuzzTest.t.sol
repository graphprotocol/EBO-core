// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {PropertyParent} from './properties/PropertyParent.t.sol';

contract FuzzTest is PropertyParent {
  function test_debug() public {
    this.property_sanityCheck();
  }
}
