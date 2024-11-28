// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BaseHandler, IEBORequestCreator, IOracle} from './BaseHandler.t.sol';

contract HandlerEBOFinalityModule is BaseHandler {
  function handleAmendEpoch(
    uint256 _epoch,
    uint256 _blockNumber,
    uint256[] calldata _chainIdSeeds,
    uint256[] calldata _blockNumbers
  ) external {
    if (_chainIdSeeds.length != _blockNumbers.length) return;

    string[] memory chainIds = new string[](_chainIdSeeds.length);
    uint256[] memory blockNums = new uint256[](_blockNumbers.length);

    for (uint256 i = 0; i < _chainIdSeeds.length; i++) {
      chainIds[i] = _getRandomChain(_chainIdSeeds[i]);
      blockNums[i] = _blockNumber;
    }

    eboFinalityModule.amendEpoch(_epoch, chainIds, blockNums);
  }

  function handleAddEBORequestCreatorFinalityModule(uint256 _actorSeed) external {
    address creator = _pickActor(_actorSeed);
    eboFinalityModule.addEBORequestCreator(IEBORequestCreator(creator));
  }

  function handleRemoveEBORequestCreatorFinalityModule(uint256 _actorSeed) external {
    address creator = _pickActor(_actorSeed);
    eboFinalityModule.removeEBORequestCreator(IEBORequestCreator(creator));
  }
}
