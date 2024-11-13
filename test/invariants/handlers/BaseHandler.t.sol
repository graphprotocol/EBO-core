// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import /*{} from*/ '../Setup.t.sol';
import {Actors} from '../helpers/Actors.t.sol';

// Base handler with tracking logic
contract BaseHandler is Setup, Actors {
  // Track all created request IDs
  bytes32[] internal _ghost_requests;

  // Track request details
  mapping(bytes32 _requestId => IOracle.Request _data) internal _ghost_requestData;

  // Track responses for requests
  mapping(bytes32 _requestId => bytes32 _responseId) internal _ghost_activeResponses; // requestId => responseId
  mapping(bytes32 _responseId => IOracle.Response _data) internal _ghost_responseData;
  mapping(bytes32 _responseId => bool _isFinalized) internal _ghost_finalizedResponses;

  // Track disputes
  mapping(bytes32 _requestId => bytes32[] _disputeIds) internal _ghost_disputes; // requestId => disputeIds
  mapping(bytes32 _disputeId => IOracle.Dispute _data) internal _ghost_disputeData;
  mapping(bytes32 _disputeId => IOracle.DisputeStatus _status) internal _ghost_disputeStatuses;

  // Track which requests came from EBORequestCreator
  mapping(bytes32 _requestId => bool _isFromRequestCreator) internal _ghost_validRequests;

  // Track chain IDs used per epoch to prevent duplicates
  mapping(uint256 _epoch => mapping(string _chainId => bool _isRequested)) internal _ghost_epochChainIds;

  // Track bonds and pledges
  mapping(address _owner => mapping(bytes32 _requestId => uint256 _boundedAmount)) internal _ghost_bonds;
  mapping(address _pledger => mapping(bytes32 _disputeId => uint256 _pledgedAmount)) internal _ghost_pledgesFor;
  mapping(address _pledger => mapping(bytes32 _disputeId => uint256 _pledgedAmount)) internal _ghost_pledgesAgainst;

  // Helper functions
  function _boundEpoch(uint256 _epoch) internal view returns (uint256) {
    return bound(_epoch, START_EPOCH, START_EPOCH + 1000);
  }

  function _boundAmount(uint256 _amount) internal pure returns (uint256) {
    return bound(_amount, 1, 1_000_000e18);
  }

  function _boundBlockNumber(uint256 _blockNumber) internal view returns (uint256) {
    return bound(_blockNumber, block.number - 1000, block.number);
  }

  function _generateChainId(uint256 _seed) internal pure returns (string memory) {
    string[3] memory chains = ['mainnet', 'optimism', 'arbitrum'];
    return chains[_seed % 3];
  }

  function _getRandomRequest(uint256 _seed) internal view returns (bytes32) {
    if (_ghost_requests.length == 0) return bytes32(0);
    return _ghost_requests[_seed % _ghost_requests.length];
  }

  function _getRandomActiveResponse(bytes32 _requestId) internal view returns (IOracle.Response memory) {
    bytes32 responseId = _ghost_activeResponses[_requestId];
    return _ghost_responseData[responseId];
  }

  function _getRandomDispute(bytes32 _requestId, uint256 _seed) internal view returns (IOracle.Dispute memory) {
    bytes32[] storage disputes = _ghost_disputes[_requestId];
    if (disputes.length == 0) {
      return IOracle.Dispute(address(0), address(0), bytes32(0), 0);
    }
    bytes32 disputeId = disputes[_seed % disputes.length];
    return _ghost_disputeData[disputeId];
  }

  // Events to track state changes
  event RequestCreated(bytes32 indexed requestId, uint256 epoch, string chainId);
  event ResponseProposed(bytes32 indexed requestId, bytes32 indexed responseId);
  event DisputeCreated(bytes32 indexed requestId, bytes32 indexed responseId, bytes32 indexed disputeId);
  event ResponseFinalized(bytes32 indexed requestId, bytes32 indexed responseId);
  event DisputeResolved(bytes32 indexed disputeId, IOracle.DisputeStatus status);
}
