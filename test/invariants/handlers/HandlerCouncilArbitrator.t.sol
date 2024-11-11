// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BaseHandler, IOracle} from './BaseHandler.t.sol';

contract HandlerCouncilArbitrator is BaseHandler {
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
    // Update ghost variables
    _ghost_disputeStatuses[disputeId] = status;

    // If dispute lost, potentially update request finalization state
    if (status == IOracle.DisputeStatus.Lost) {
      _ghost_finalizedResponses[dispute.responseId] = true;
    }

    emit DisputeResolved(disputeId, status);
  }
}
