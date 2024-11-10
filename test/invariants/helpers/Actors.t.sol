// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.19;

import {Utils} from './Utils.t.sol';

contract Actors is Utils {
  address[] internal _ghost_actors = [
    address(0x10000),
    address(0x20000),
    address(0x30000),
    address(0x40000),
    address(0x50000),
    address(0x60000),
    address(0x70000),
    address(0x80000),
    address(0x90000),
    address(0xa0000)
  ];

  event ActorsLog(string);

  function _pickActor(uint256 _seed) internal view returns (address) {
    return _ghost_actors[_seed % _ghost_actors.length];
  }
}
