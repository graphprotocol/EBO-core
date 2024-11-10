// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BaseHandler, IOracle} from './BaseHandler.t.sol';

contract HandlerBondedResponseModule is BaseHandler {
  function handlePropose(uint256 _requestSeed, uint256 _blockNumber, uint256 _actorSeed) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0) || !_ghost_validRequests[requestId]) return;
    if (_ghost_activeResponses[requestId] != bytes32(0)) return; // Only one active response at a time

    // Create response data
    address proposer = _pickActor(_actorSeed);
    _blockNumber = _boundBlockNumber(_blockNumber);

    IOracle.Request memory request = _ghost_requestData[requestId];
    IOracle.Response memory response =
      IOracle.Response({requestId: requestId, response: abi.encode(_blockNumber), proposer: proposer});

    // Submit response
    bondedResponseModule.propose(request, response, proposer);

    // Track response
    bytes32 responseId = keccak256(abi.encode(response));
    _ghost_activeResponses[requestId] = responseId;
    _ghost_responseData[responseId] = response;

    emit ResponseProposed(requestId, responseId);
  }

  function handleFinalizeRequestResponseModule(uint256 _requestSeed) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0) || !_ghost_validRequests[requestId]) return;

    bytes32 responseId = _ghost_activeResponses[requestId];
    if (responseId == bytes32(0)) return;

    IOracle.Response memory response = _ghost_responseData[responseId];
    if (_ghost_finalizedResponses[responseId]) return;

    bondedResponseModule.finalizeRequest(_ghost_requestData[requestId], response, response.proposer);

    _ghost_finalizedResponses[responseId] = true;
    emit ResponseFinalized(requestId, responseId);
  }

  function handleReleaseUnutilizedResponse(uint256 _requestSeed) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    IOracle.Response memory response = _getRandomActiveResponse(requestId);
    if (response.requestId == bytes32(0)) return;

    bondedResponseModule.releaseUnutilizedResponse(_ghost_requestData[requestId], response);
  }
}
