// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BaseHandler, IOracle} from './BaseHandler.t.sol';

contract HandlerCouncilArbitrator is BaseHandler {
  function handleResolve(uint256 _requestSeed, uint256 _disputeIndex) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    IOracle.Dispute memory dispute = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    IOracle.Response memory response = _ghost_responseData[dispute.responseId];
    councilArbitrator.resolve(_ghost_requestData[requestId], response, dispute);
  }

  function handleArbitrateDispute(uint256 _requestSeed, uint256 _disputeIndex, uint256 _statusSeed) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    IOracle.Dispute memory dispute = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    bytes32 disputeId = keccak256(abi.encode(dispute));

    // Generate a valid dispute status (NoResolution, Won, Lost)
    IOracle.DisputeStatus status = IOracle.DisputeStatus(
      bound(_statusSeed, uint8(IOracle.DisputeStatus.NoResolution), uint8(IOracle.DisputeStatus.Lost))
    );

    councilArbitrator.arbitrateDispute(disputeId, status);
    _ghost_disputeStatuses[disputeId] = status;

    emit DisputeResolved(disputeId, status);
  }
}
