// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IEBORequestModule, IOracle} from '../Setup.t.sol';
import {HandlerParent} from '../handlers/HandlerParent.t.sol';

contract PropertyFinalize is HandlerParent {
  /// @custom:property-id 10
  /// @custom:property An answer can only be finalized after the deadline
  function property_finalizeAfterDeadline(uint256 _requestIdSeed, uint256 _responseIdSeed) public {
    // Pick random Response
    (bytes32 _requestId, IOracle.Request memory _requestData) = _getRandomRequest(_requestIdSeed);
    (bytes32 _responseId, IOracle.Response memory _responseData) = _getRandomActiveResponse(_requestId, _responseIdSeed);

    vm.prank(msg.sender);
    try oracle.finalize(_requestData, _responseData) {
      // After deadline
      //
      // Update ghosts
    } catch {
      // Before response deadline or
      // No response if there is one or
      // Unresolved disputed or
      //
    }
  }

  // TODO: consider adding property for releasing unfinalizible ones?
}
