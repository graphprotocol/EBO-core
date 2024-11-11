// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BaseHandler, IOracle} from './BaseHandler.t.sol';

contract HandlerOracle is BaseHandler {
  function handleCreateRequest(uint256 _requestSeed, bytes32 _previousId) external returns (bytes32) {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return bytes32(0);

    return oracle.createRequest(_ghost_requestData[requestId], _previousId);
  }

  function handleProposeResponse(
    uint256 _requestSeed,
    uint256 _blockNumber,
    uint256 _actorSeed
  ) external returns (bytes32) {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0) || !_ghost_validRequests[requestId]) {
      return bytes32(0);
    }
    if (_ghost_activeResponses[requestId] != bytes32(0)) return bytes32(0);

    address proposer = _pickActor(_actorSeed);
    _blockNumber = _boundBlockNumber(_blockNumber);

    IOracle.Request memory request = _ghost_requestData[requestId];
    IOracle.Response memory response =
      IOracle.Response({requestId: requestId, response: abi.encode(_blockNumber), proposer: proposer});

    bytes32 responseId = oracle.proposeResponse(request, response);

    // Track response
    _ghost_activeResponses[requestId] = responseId;
    _ghost_responseData[responseId] = response;

    emit ResponseProposed(requestId, responseId);

    return responseId;
  }

  function handleDisputeResponseOracle(uint256 _requestSeed, uint256 _actorSeed) external returns (bytes32) {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0) || !_ghost_validRequests[requestId]) {
      return bytes32(0);
    }

    bytes32 responseId = _ghost_activeResponses[requestId];
    if (responseId == bytes32(0)) return bytes32(0);

    IOracle.Response memory response = _ghost_responseData[responseId];
    if (_ghost_finalizedResponses[responseId]) return bytes32(0);

    address disputer = _pickActor(_actorSeed);
    uint256 bond = _boundAmount(1e18);

    IOracle.Dispute memory dispute =
      IOracle.Dispute({disputer: disputer, proposer: response.proposer, requestId: requestId, responseId: responseId});

    bytes32 disputeId = oracle.disputeResponse(_ghost_requestData[requestId], response, dispute);

    // Track dispute
    _ghost_disputes[requestId].push(disputeId);
    _ghost_disputeData[disputeId] = dispute;
    _ghost_bonds[disputer][requestId] = bond;
    _ghost_disputeStatuses[disputeId] = IOracle.DisputeStatus.Escalated;

    emit DisputeCreated(requestId, responseId, disputeId);

    return disputeId;
  }

  function handleEscalateDispute(uint256 _requestSeed, uint256 _disputeIndex) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    IOracle.Dispute memory dispute = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    if (_ghost_disputeStatuses[keccak256(abi.encode(dispute))] != IOracle.DisputeStatus.Escalated) return;

    IOracle.Response memory response = _ghost_responseData[dispute.responseId];
    oracle.escalateDispute(_ghost_requestData[requestId], response, dispute);
  }

  function handleResolveDispute(uint256 _requestSeed, uint256 _disputeIndex) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    IOracle.Dispute memory dispute = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    IOracle.Response memory response = _ghost_responseData[dispute.responseId];
    oracle.resolveDispute(_ghost_requestData[requestId], response, dispute);
  }

  function handleUpdateDisputeStatus(uint256 _requestSeed, uint256 _disputeIndex, uint256 _statusSeed) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    IOracle.Dispute memory dispute = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    // Generate a valid dispute status (NoResolution, Won, Lost)
    IOracle.DisputeStatus status = IOracle.DisputeStatus(
      bound(_statusSeed, uint8(IOracle.DisputeStatus.NoResolution), uint8(IOracle.DisputeStatus.Lost))
    );

    IOracle.Response memory response = _ghost_responseData[dispute.responseId];
    oracle.updateDisputeStatus(_ghost_requestData[requestId], response, dispute, status);

    bytes32 disputeId = keccak256(abi.encode(dispute));
    _ghost_disputeStatuses[disputeId] = status;

    // If dispute resolved with Lost status, mark response as finalized
    if (status == IOracle.DisputeStatus.Lost) {
      _ghost_finalizedResponses[response.requestId] = true;
    }

    emit DisputeResolved(disputeId, status);
  }

  function handleFinalize(uint256 _requestSeed) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    bytes32 responseId = _ghost_activeResponses[requestId];
    if (responseId == bytes32(0)) return;

    IOracle.Response memory response = _ghost_responseData[responseId];
    oracle.finalize(_ghost_requestData[requestId], response);

    // Update ghost variables
    _ghost_finalizedResponses[responseId] = true;
    delete _ghost_activeResponses[requestId]; // Clear active response
    delete _ghost_disputeStatuses[responseId]; // Clear any dispute status
    _ghost_validRequests[requestId] = false; // Mark request as no longer valid/active

    // If there were any disputes, clear their state
    bytes32[] storage disputes = _ghost_disputes[requestId];
    for (uint256 i = 0; i < disputes.length; i++) {
      bytes32 disputeId = disputes[i];
      delete _ghost_disputeData[disputeId];
      delete _ghost_disputeStatuses[disputeId];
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
