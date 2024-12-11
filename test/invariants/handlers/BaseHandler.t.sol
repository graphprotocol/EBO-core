// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import /*{} from*/ '../Setup.t.sol';
import {Actors} from '../helpers/Actors.t.sol';

// Base handler with tracking logic
contract BaseHandler is Setup, Actors {
  // Track all created request IDs
  bytes32[] internal _ghost_requests;
  // Track all created request IDs per epoch and chainId
  mapping(uint256 _epoch => mapping(string _chainId => bytes32[] _requestIds)) internal _ghost_requestsPerEpochChainId;

  // Track the chainId->chain (reverse the hash)
  mapping(bytes32 _hash => string _chain) internal _ghost_chainIdToChain;

  // Track request details
  mapping(bytes32 _requestId => IOracle.Request _data) internal _ghost_requestData;

  // Track responses for requests
  mapping(bytes32 _requestId => bytes32[] _responsesId) internal _ghost_activeResponses; // requestId => responseId's
  mapping(bytes32 _responseId => IOracle.Response _data) internal _ghost_responseData;
  mapping(bytes32 _responseId => bool _isFinalized) internal _ghost_finalizedResponses;

  // Track disputes
  mapping(bytes32 _requestId => bytes32[] _disputeIds) internal _ghost_disputes; // requestId => disputeIds
  mapping(bytes32 _disputeId => IOracle.Dispute _data) internal _ghost_disputeData;
  mapping(bytes32 _disputeId => bool _escalated) internal _ghost_escalatedDisputes;

  // Track which requests came from EBORequestCreator
  mapping(bytes32 _requestId => bool _isFromRequestCreator) internal _ghost_validRequests;

  // Track bonds and pledges
  mapping(address _owner => mapping(bytes32 _requestId => uint256 _boundedAmount)) internal _ghost_bonds;
  mapping(address _pledger => mapping(bytes32 _disputeId => uint256 _pledgedAmount)) internal _ghost_pledgesFor;
  mapping(address _pledger => mapping(bytes32 _disputeId => uint256 _pledgedAmount)) internal _ghost_pledgesAgainst;

  // Aggregators

  function _totalPledgesFor(bytes32 _disputeId) internal view returns (uint256) {
    return _aggregateSum(_ghost_pledgesFor, _disputeId);
  }

  function _totalPledgesAgainst(bytes32 _disputeId) internal view returns (uint256) {
    return _aggregateSum(_ghost_pledgesAgainst, _disputeId);
  }

  function _aggregateSum(
    mapping(address => mapping(bytes32 => uint256)) storage _data,
    bytes32 _id
  ) internal view returns (uint256) {
    uint256 sum;
    for (uint256 i; i < _ghost_actors.length; i++) {
      sum += _data[_ghost_actors[i]][_id];
    }
    return sum;
  }

  function _forEach(bytes32[] storage _arr, function (bytes32) _fn) internal {
    for (uint256 i; i < _arr.length; i++) {
      _fn(_arr[i]);
    }
  }

  // Helper functions
  function _getRandomChain(uint256 _seed) internal view returns (string memory) {
    bytes32[] memory chainIds = eboRequestCreator.getAllowedChainIds();
    if (chainIds.length == 0) return '';

    return _ghost_chainIdToChain[chainIds[_seed % chainIds.length]];
  }

  function _getRandomRequest(uint256 _seed) internal view returns (bytes32, IOracle.Request memory) {
    if (_ghost_requests.length == 0) {
      return (
        bytes32(0),
        IOracle.Request(
          0,
          address(0),
          address(0),
          address(0),
          address(0),
          address(0),
          address(0),
          bytes(''),
          bytes(''),
          bytes(''),
          bytes(''),
          bytes('')
        )
      );
    }
    bytes32 requestId = _ghost_requests[_seed % _ghost_requests.length];
    return (requestId, _ghost_requestData[requestId]);
  }

  function _getRandomActiveResponse(
    bytes32 _requestId,
    uint256 _seed
  ) internal view returns (bytes32, IOracle.Response memory) {
    bytes32[] storage responses = _ghost_activeResponses[_requestId];
    if (responses.length == 0) {
      return (bytes32(0), IOracle.Response(address(0), bytes32(0), bytes('')));
    }
    bytes32 responseId = responses[_seed % responses.length];
    return (responseId, _ghost_responseData[responseId]);
  }

  function _getRandomDispute(bytes32 _requestId, uint256 _seed) internal view returns (bytes32, IOracle.Dispute memory) {
    bytes32[] storage disputes = _ghost_disputes[_requestId];
    if (disputes.length == 0) {
      return (bytes32(0), IOracle.Dispute(address(0), address(0), bytes32(0), bytes32(0)));
    }
    bytes32 disputeId = disputes[_seed % disputes.length];
    return (disputeId, _ghost_disputeData[disputeId]);
  }

  // Events to track state changes
  event RequestCreated(bytes32 indexed requestId, uint256 epoch, string chainId);
  event ResponseProposed(bytes32 indexed requestId, bytes32 indexed responseId);
  event DisputeCreated(bytes32 indexed requestId, bytes32 indexed responseId, bytes32 indexed disputeId);
  event ResponseFinalized(bytes32 indexed requestId, bytes32 indexed responseId);
  event DisputeResolved(bytes32 indexed disputeId, IOracle.DisputeStatus status);
}
