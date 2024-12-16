// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IOracle, ValidatorLib} from '../Setup.t.sol';
import {HandlerParent} from '../handlers/HandlerParent.t.sol';

contract PropertyProposer is HandlerParent {
  /// @custom:property-id 3
  /// @custom:property A proposer can always propose an answer before the deadline, if no response has been submitted
  /// @custom:property-id 4
  /// @custom:property A proposer can always propose an answer before the deadline, if previous response is disputed without losing
  function property_proposerProposeBeforeDeadline(uint256 _requestSeed) public {
    // Pick random request
    (bytes32 requestId, IOracle.Request memory requestData) = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0) || !_ghost_validRequests[requestId]) return;

    // Build response data
    IOracle.Response memory responseData = IOracle.Response(msg.sender, requestId, abi.encode(block.number));

    // Stake and provision some GRT in Horizon
    _stakeGRT(RESPONSE_BOND_SIZE);
    _provisionGRT(RESPONSE_BOND_SIZE);

    bool activeResponses = _ghost_activeResponses[requestId].length > 0;
    bytes32 prevResponseId;
    bytes32 prevDisputeId;
    IOracle.DisputeStatus status;
    if (activeResponses) {
      prevResponseId = _ghost_activeResponses[requestId][_ghost_activeResponses[requestId].length - 1];
      prevDisputeId = oracle.disputeOf(prevResponseId);
      status = oracle.disputeStatus(prevDisputeId);
    }

    // Propose response
    vm.prank(msg.sender);
    try oracle.proposeResponse(requestData, responseData) returns (bytes32 responseId) {
      // property 3 and 4
      assertTrue(
        !activeResponses || prevDisputeId != 0 && status != IOracle.DisputeStatus.Lost,
        'prop-3-4: active response not disputed or with lost dispute'
      );

      // Track response
      _ghost_activeResponses[requestId].push(responseId);
      _ghost_responseData[responseId] = responseData;
      _ghost_bonds[msg.sender][requestId] += RESPONSE_BOND_SIZE;

      emit ResponseProposed(requestId, responseId);
    } catch {
      // property 3 and 4 + cannot propose the same response twice
      bytes32 responseId = ValidatorLib._validateResponse(requestData, responseData);

      assertTrue(
        prevResponseId == responseId || activeResponses && (prevDisputeId == 0 || status == IOracle.DisputeStatus.Lost)
          || block.timestamp >= oracle.requestCreatedAt(requestId) + RESPONSE_DEADLINE,
        'prop-3-4: fails but no active response disputed or with lost dispute'
      );
    }
  }
}
