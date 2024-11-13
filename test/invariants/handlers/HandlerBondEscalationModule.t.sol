// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BaseHandler, IOracle} from './BaseHandler.t.sol';

contract HandlerBondEscalationModule is BaseHandler {
  function handlePledgeForDispute(uint256 _requestSeed, uint256 _disputeIndex, uint256 _actorSeed) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    IOracle.Dispute memory dispute = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    if (_ghost_disputeStatuses[keccak256(abi.encode(dispute))] != IOracle.DisputeStatus.Escalated) return;

    address pledger = _pickActor(_actorSeed);
    bondEscalationModule.pledgeForDispute(_ghost_requestData[requestId], dispute);

    bytes32 disputeId = keccak256(abi.encode(dispute));
    _ghost_pledgesFor[pledger][disputeId] += DISPUTE_BOND_SIZE;
    _ghost_bonds[pledger][requestId] += DISPUTE_BOND_SIZE; // Track bond amount
  }

  function handlePledgeAgainstDispute(uint256 _requestSeed, uint256 _disputeIndex, uint256 _actorSeed) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    IOracle.Dispute memory dispute = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    if (_ghost_disputeStatuses[keccak256(abi.encode(dispute))] != IOracle.DisputeStatus.Escalated) return;

    address pledger = _pickActor(_actorSeed);
    bondEscalationModule.pledgeAgainstDispute(_ghost_requestData[requestId], dispute);

    bytes32 disputeId = keccak256(abi.encode(dispute));
    _ghost_pledgesAgainst[pledger][disputeId] += DISPUTE_BOND_SIZE;
    _ghost_bonds[pledger][requestId] += DISPUTE_BOND_SIZE; // Track bond amount
  }

  function handleSettleBondEscalation(uint256 _requestSeed, uint256 _disputeIndex) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    IOracle.Dispute memory dispute = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    IOracle.Response memory response = _ghost_responseData[dispute.responseId];
    bondEscalationModule.settleBondEscalation(_ghost_requestData[requestId], response, dispute);

    // Update ghost variables
    bytes32 disputeId = keccak256(abi.encode(dispute));
    // Clear dispute pledges as they're now settled
    delete _ghost_pledgesFor[dispute.disputer][disputeId];
    delete _ghost_pledgesAgainst[dispute.disputer][disputeId];
    // Update dispute status
    _ghost_disputeStatuses[disputeId] = IOracle.DisputeStatus.NoResolution;
  }
}
