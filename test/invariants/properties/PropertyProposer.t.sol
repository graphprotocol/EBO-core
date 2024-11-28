// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IOracle} from '../Setup.t.sol';
import {HandlerParent} from '../handlers/HandlerParent.t.sol';

contract PropertyProposer is HandlerParent {
  /// @custom:property-id 3
  /// @custom:property A proposer can always propose an answer before the deadline, if no response has been submitted
  /// @custom:property-id 4
  /// @custom:property A proposer can always propose an answer before the deadline, if previous response is disputed and has staked
  function property_proposeBeforeDeadlineAndNoAnswer(uint256 _requestIdSeed, bytes calldata _response) public {
    // Pick random request
    (bytes32 requestId, IOracle.Request memory requestData) = _getRandomRequest(_requestIdSeed);
    if (requestId == bytes32(0) || !_ghost_validRequests[requestId]) return;

    // address proposer = _pickActor(_actorSeed);

    // Build response data
    IOracle.Response memory responseData = IOracle.Response(msg.sender, requestId, _response); // abi.encode(_blockNumber)?

    // Calculate response ID using same logic as Oracle
    bytes32 responseId = keccak256(abi.encode(responseData));

    // Stake some GRT in Horizon
    _stakeGRT(RESPONSE_BOND_SIZE);
    // Provision some GRT in Horizon
    _provisionGRT(RESPONSE_BOND_SIZE);
    // Approve response module
    vm.prank(msg.sender);
    horizonAccountingExtension.approveModule(address(bondedResponseModule));

    // Propose response
    vm.prank(msg.sender);
    try oracle.proposeResponse(requestData, responseData) {
      // Track response
      _ghost_activeResponses[requestId].push(responseId);
      _ghost_responseData[responseId] = responseData;

      emit ResponseProposed(requestId, responseId);
    } catch {
      // assert(false);
    }
  }
}
