// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BaseHandler, IEBORequestCreator} from './BaseHandler.t.sol';

contract HandlerEBORequestModule is BaseHandler {
  function handleAddEBORequestCreatorRequestModule(uint256 _actorSeed) external {
    address creator = _pickActor(_actorSeed);
    eboRequestModule.addEBORequestCreator(IEBORequestCreator(creator));
  }

  function handleRemoveEBORequestCreatorRequestModule(uint256 _actorSeed) external {
    address creator = _pickActor(_actorSeed);
    eboRequestModule.removeEBORequestCreator(IEBORequestCreator(creator));
  }
}
