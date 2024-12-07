// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IEBORequestModule, IOracle} from '../Setup.t.sol';
import {HandlerParent} from '../handlers/HandlerParent.t.sol';

contract PropertyRequester is HandlerParent {
  //solhint-disable no-empty-blocks
  constructor() {}

  event Test(bool);
  event TestUint(uint256);

  /// @custom:property-id 1
  /// @custom:property Requester can always create a request as long as the same chainId/epoch isn't already finalized with response
  /// @custom:property-id 2
  /// @custom:property Requester can always create a request as long as there is no other active request per the same chainId/epoch
  function property_requesterCanAlwaysCreateRequest(uint256 _epoch, uint256 _chainIdSeed) external {
    _epoch = bound(_epoch, START_EPOCH, block.timestamp);

    string memory chainId = _getRandomChain(_chainIdSeed);
    if (bytes(chainId).length == 0) return;

    uint256 requestsPerEpochChainId = _ghost_requestsPerEpochChainId[_epoch][chainId].length;
    uint256 activeRequests;
    bool isFinalizedWithResponse;

    // Calculate request ID using same logic as Oracle
    // Get current request data
    IOracle.Request memory requestData = eboRequestCreator.getRequestData();
    IEBORequestModule.RequestParameters memory requestParams =
      abi.decode(requestData.requestModuleData, (IEBORequestModule.RequestParameters));
    requestParams.epoch = _epoch;
    requestParams.chainId = chainId;
    requestData.requestModuleData = abi.encode(requestParams);
    bytes32 requestId = keccak256(abi.encode(requestData));
    emit TestUint(_epoch);
    // Create request via EBORequestCreator
    try eboRequestCreator.createRequest(_epoch, chainId) {
      // Check if there are active requests and a request finalized with response
      for (uint256 i; i < requestsPerEpochChainId; ++i) {
        bytes32 _currRequestId = _ghost_requestsPerEpochChainId[_epoch][chainId][i];
        if (oracle.finalizedAt(_currRequestId) == 0) ++activeRequests;
        if (oracle.finalizedResponseId(_currRequestId) != 0) {
          isFinalizedWithResponse = true;
          break;
        }
      }

      // property 1
      assertFalse(isFinalizedWithResponse, 'prop-1: same chainId/epoch request finalized with response');
      // property 2
      assertEq(activeRequests, 0, 'prop-2: same chainId/epoch active request');

      // Track the request
      _ghost_requests.push(requestId);
      _ghost_requestsPerEpochChainId[_epoch][chainId].push(requestId);
      _ghost_requestData[requestId] = requestData;
      _ghost_validRequests[requestId] = true;

      emit RequestCreated(requestId, _epoch, chainId);
    } catch {
      // Check if there are active requests and a request finalized with response
      for (uint256 i; i < requestsPerEpochChainId; ++i) {
        bytes32 currRequestId = _ghost_requestsPerEpochChainId[_epoch][chainId][i];

        // active because not finalized
        if (oracle.finalizedAt(currRequestId) == 0) ++activeRequests;

        // active because finalized without answer
        if ((oracle.finalizedAt(currRequestId) != 0 && oracle.finalizedResponseId(currRequestId) == 0)) {
          ++activeRequests;
        }

        // not active
        if (oracle.finalizedResponseId(currRequestId) != 0) {
          isFinalizedWithResponse = true;
          break;
        }
      }

      // property 1 and 2
      emit Test(isFinalizedWithResponse);
      emit Test(activeRequests > 0);
      assertTrue(isFinalizedWithResponse || activeRequests > 0, 'prop-1-2: create request reverted');
    }
  }
}
