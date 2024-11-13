// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {HandlerParent} from '../handlers/HandlerParent.t.sol';

contract PropertyEbo is HandlerParent {
  //solhint-disable no-empty-blocks
  constructor() {}

  /// @custom:property-id 1
  /// @custom:property Requester can always create a request as long as the same chainId/epoch isn't requested yet
  // function property_canAlwaysCreateRequest(uint256 _epoch, uint256 _chainId) external {
  //   _epoch = _boundEpoch(_epoch);
  //   string memory _chainId = _generateChainId(_chainId);
  // }
}
