// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {HandlerArbitrable} from './HandlerArbitrable.t.sol';

import {HandlerBondEscalationModule} from './HandlerBondEscalationModule.t.sol';
import {HandlerBondedResponseModule} from './HandlerBondedResponseModule.t.sol';
import {HandlerCouncilArbitrator} from './HandlerCouncilArbitrator.t.sol';
import {HandlerEBOFinalityModule} from './HandlerEBOFinalityModule.t.sol';
import {HandlerEBORequestCreator} from './HandlerEBORequestCreator.t.sol';
import {HandlerEBORequestModule} from './HandlerEBORequestModule.t.sol';
import {HandlerHorizonAccountingExtension} from './HandlerHorizonAccountingExtension.t.sol';
import {HandlerOracle} from './HandlerOracle.t.sol';

contract HandlerParent is
  HandlerArbitrable,
  HandlerBondedResponseModule,
  HandlerBondEscalationModule,
  HandlerCouncilArbitrator,
  HandlerEBOFinalityModule,
  HandlerEBORequestCreator,
  HandlerEBORequestModule,
  HandlerHorizonAccountingExtension,
  HandlerOracle
{
  //solhint-disable no-empty-blocks
  constructor() {}
}
