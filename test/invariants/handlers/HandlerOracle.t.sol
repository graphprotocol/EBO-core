// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BaseHandler, IOracle} from './BaseHandler.t.sol';

contract HandlerOracle is BaseHandler {
  function handleCreateRequest(uint256 _requestSeed, bytes32 _previousId) external returns (bytes32) {
    (bytes32 requestId, IOracle.Request memory request) = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return bytes32(0);

    return oracle.createRequest(request, _previousId);
  }

  function handleProposeResponse(
    uint256 _requestSeed,
    uint256 _blockNumber,
    uint256 _actorSeed
  ) external returns (bytes32) {
    (bytes32 requestId, IOracle.Request memory request) = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0) || !_ghost_validRequests[requestId]) {
      return bytes32(0);
    }

    address proposer = _pickActor(_actorSeed);

    IOracle.Response memory response =
      IOracle.Response({requestId: requestId, response: abi.encode(_blockNumber), proposer: proposer});

    bytes32 responseId = oracle.proposeResponse(request, response);

    // Track response
    _ghost_activeResponses[requestId].push(responseId);
    _ghost_responseData[responseId] = response;
    _ghost_bonds[proposer][requestId] += RESPONSE_BOND_SIZE;

    emit ResponseProposed(requestId, responseId);

    return responseId;
  }

  function handleDisputeResponseOracle(
    uint256 _requestSeed,
    uint256 _responseSeed,
    uint256 _actorSeed
  ) external returns (bytes32) {
    (bytes32 requestId, IOracle.Request memory request) = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0) || !_ghost_validRequests[requestId]) {
      return bytes32(0);
    }

    (bytes32 responseId, IOracle.Response memory response) = _getRandomActiveResponse(requestId, _responseSeed);
    if (responseId == bytes32(0) || _ghost_finalizedResponses[responseId]) return bytes32(0);

    address disputer = _pickActor(_actorSeed);

    IOracle.Dispute memory dispute =
      IOracle.Dispute({disputer: disputer, proposer: response.proposer, requestId: requestId, responseId: responseId});

    bytes32 disputeId = oracle.disputeResponse(request, response, dispute);

    // Track dispute
    _ghost_disputes[requestId].push(disputeId);
    _ghost_disputeData[disputeId] = dispute;
    _ghost_bonds[disputer][requestId] += DISPUTE_BOND_SIZE;
    if (_ghost_disputes[requestId].length > 1) {
      _ghost_escalatedDisputes[disputeId] = true;
    }

    emit DisputeCreated(requestId, responseId, disputeId);

    return disputeId;
  }

  function handleEscalateDispute(uint256 _requestSeed, uint256 _disputeSeed) external {
    (bytes32 requestId, IOracle.Request memory request) = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0) || !_ghost_validRequests[requestId]) return;

    (bytes32 disputeId, IOracle.Dispute memory dispute) = _getRandomDispute(requestId, _disputeSeed);
    if (disputeId == bytes32(0)) return;

    if (oracle.disputeStatus(disputeId) != IOracle.DisputeStatus.Active) return;

    IOracle.Response memory response = _ghost_responseData[dispute.responseId];

    oracle.escalateDispute(request, response, dispute);

    // Track escalated dispute
    _ghost_escalatedDisputes[disputeId] = true;
  }

  function handleResolveDispute(uint256 _requestSeed, uint256 _disputeSeed) external {
    (bytes32 requestId, IOracle.Request memory request) = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    (, IOracle.Dispute memory dispute) = _getRandomDispute(requestId, _disputeSeed);
    if (dispute.requestId == bytes32(0)) return;

    IOracle.Response memory response = _ghost_responseData[dispute.responseId];
    oracle.resolveDispute(request, response, dispute);
  }

  function handleFinalize(uint256 _requestSeed) external {
    (bytes32 requestId, IOracle.Request memory request) = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    if (_ghost_activeResponses[requestId].length == 0) return;
    bytes32 responseId = _ghost_activeResponses[requestId][0];

    IOracle.Response memory response = _ghost_responseData[responseId];
    oracle.finalize(request, response);

    // Update ghost variables
    _ghost_finalizedResponses[responseId] = true;
    delete _ghost_activeResponses[requestId]; // Clear active response
    _ghost_validRequests[requestId] = false; // Mark request as no longer valid/active

    // If there were any disputes, clear their state
    bytes32[] storage disputes = _ghost_disputes[requestId];
    for (uint256 i = 0; i < disputes.length; i++) {
      bytes32 disputeId = disputes[i];
      delete _ghost_disputeData[disputeId];
    }
    delete _ghost_disputes[requestId];

    // Update bonds and pledges
    address proposer = response.proposer;
    if (proposer != address(0)) {
      delete _ghost_bonds[proposer][requestId];
    }

    emit ResponseFinalized(requestId, responseId);
  }
}
