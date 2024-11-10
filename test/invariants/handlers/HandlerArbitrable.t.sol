// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BaseHandler} from './BaseHandler.t.sol';

contract HandlerArbitrable is BaseHandler {
  function handleValidateArbitrator(uint256 _actorSeed) external {
    address caller = _pickActor(_actorSeed);
    arbitrable.validateArbitrator(caller);
  }

  function handleSetArbitrator(uint256 _actorSeed) external {
    address newArbitrator = _pickActor(_actorSeed);
    arbitrable.setArbitrator(newArbitrator);
  }

  function handleSetPendingCouncil(uint256 _actorSeed) external {
    address pendingCouncil = _pickActor(_actorSeed);
    arbitrable.setPendingCouncil(pendingCouncil);
  }

  function handleConfirmCouncil() external {
    arbitrable.confirmCouncil();
  }
}
