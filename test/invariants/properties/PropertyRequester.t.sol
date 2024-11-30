// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IEBORequestModule, IOracle} from '../Setup.t.sol';
import {HandlerParent} from '../handlers/HandlerParent.t.sol';

contract PropertyRequester is HandlerParent {
  //solhint-disable no-empty-blocks
  constructor() {}

  event Test(bool);

  /// @custom:property-id 1
  /// @custom:property Requester can always create a request as long as the same chainId/epoch isn't already finalized with response
  /// @custom:property-id 2
  /// @custom:property Requester can always create a request as long as there is no other active request per the same chainId/epoch
  function property_requesterCanAlwaysCreateRequest(uint256 _epoch, uint256 _chainIdSeed) external {
    _epoch = bound(_epoch, START_EPOCH, block.timestamp);

    string memory chainId = _getRandomChain(_chainIdSeed);
    if (bytes(chainId).length == 0) return;

    uint256 requestsPerEpochChainId = _ghost_requestsPerEpochChainId[_epoch][chainId].length;
    bytes32 requestId;
    uint256 activeRequests;
    bool isFinalizedWithResponse;

    // Create request via EBORequestCreator
    try eboRequestCreator.createRequest(_epoch, chainId) {
      // Check if there are active requests and a request finalized with response
      for (uint256 i; i < requestsPerEpochChainId; ++i) {
        requestId = _ghost_requestsPerEpochChainId[_epoch][chainId][i];
        if (oracle.finalizedAt(requestId) == 0) ++activeRequests;
        if (oracle.finalizedResponseId(requestId) != 0) {
          isFinalizedWithResponse = true;
          break;
        }
      }

      // property 1
      assertFalse(isFinalizedWithResponse, 'prop-1: same chainId/epoch request finalized with response');
      // property 2
      assertEq(activeRequests, 0, 'prop-2: same chainId/epoch active request');

      // Get current request data
      IOracle.Request memory requestData = eboRequestCreator.getRequestData();

      // Build request module parameters
      IEBORequestModule.RequestParameters memory requestParams =
        abi.decode(requestData.requestModuleData, (IEBORequestModule.RequestParameters));
      requestParams.epoch = _epoch;
      requestParams.chainId = chainId;
      requestData.requestModuleData = abi.encode(requestParams);

      // Calculate request ID using same logic as Oracle
      bytes32 requestId = keccak256(abi.encode(requestData));

      // Track the request
      _ghost_requests.push(requestId);
      _ghost_requestsPerEpochChainId[_epoch][chainId].push(requestId);
      _ghost_requestData[requestId] = requestData;
      _ghost_validRequests[requestId] = true;

      emit RequestCreated(requestId, _epoch, chainId);
    } catch {
      // Check if there are active requests and a request finalized with response
      for (uint256 i; i < requestsPerEpochChainId; ++i) {
        requestId = _ghost_requestsPerEpochChainId[_epoch][chainId][i];
        if (requestId != bytes32(0) && oracle.finalizedAt(requestId) == 0) ++activeRequests;
        if (requestId != bytes32(0) && oracle.finalizedResponseId(requestId) != 0) {
          isFinalizedWithResponse = true;
          break;
        }
      }

      // property 1 and 2
      emit RequestCreated(requestId, _epoch, chainId);
      emit Test(isFinalizedWithResponse);
      emit Test(activeRequests > 0);
      assertTrue(isFinalizedWithResponse || activeRequests > 0, 'prop-1-2: create request reverted');
    }
  }
}
