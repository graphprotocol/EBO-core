// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BaseHandler, IEBORequestCreator, IOracle} from './BaseHandler.t.sol';

contract HandlerEBOFinalityModule is BaseHandler {
  function handleFinalizeRequestFinalityModule(uint256 _requestSeed) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0) || !_ghost_validRequests[requestId]) return;

    bytes32 responseId = _ghost_activeResponses[requestId];
    if (responseId == bytes32(0)) return;

    IOracle.Response memory response = _ghost_responseData[responseId];
    eboFinalityModule.finalizeRequest(_ghost_requestData[requestId], response, response.proposer);
  }

  function handleAmendEpoch(
    uint256 _epoch,
    uint256[] calldata _chainIdSeeds,
    uint256[] calldata _blockNumbers
  ) external {
    if (_chainIdSeeds.length != _blockNumbers.length) return;

    _epoch = _boundEpoch(_epoch);
    string[] memory chainIds = new string[](_chainIdSeeds.length);
    uint256[] memory blockNums = new uint256[](_blockNumbers.length);

    for (uint256 i = 0; i < _chainIdSeeds.length; i++) {
      chainIds[i] = _generateChainId(_chainIdSeeds[i]);
      blockNums[i] = _boundBlockNumber(_blockNumbers[i]);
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
