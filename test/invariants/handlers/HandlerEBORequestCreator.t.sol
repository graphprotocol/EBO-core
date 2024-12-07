// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {
  ArbitratorModule,
  BaseHandler,
  BondEscalationModule,
  BondedResponseModule,
  EBOFinalityModule,
  EBORequestModule,
  IAccountingExtension,
  IArbitratorModule,
  IBondEscalationAccounting,
  IBondEscalationModule,
  IBondedResponseModule,
  IEBORequestModule,
  IEpochManager,
  IOracle,
  MockEpochManager
} from './BaseHandler.t.sol';

contract HandlerEBORequestCreator is BaseHandler {
  constructor() {
    // Initialize the ghost mapping, allowing to reverse lookup the chain
    for (uint256 i; i < INITIAL_CHAINS.length; i++) {
      _ghost_chainIdToChain[keccak256(abi.encodePacked(INITIAL_CHAINS[i]))] = INITIAL_CHAINS[i];
    }
  }
}
