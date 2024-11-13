// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BaseHandler, IOracle} from './BaseHandler.t.sol';

contract HandlerBondedResponseModule is BaseHandler {
  function handleReleaseUnutilizedResponse(uint256 _requestSeed) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    IOracle.Response memory response = _getRandomActiveResponse(requestId, _requestSeed);
    if (response.requestId == bytes32(0)) return;

    bondedResponseModule.releaseUnutilizedResponse(_ghost_requestData[requestId], response);

    // Update ghost variables - clear response state
    bytes32 responseId = keccak256(abi.encode(response));
    delete _ghost_activeResponses[requestId];
    delete _ghost_responseData[responseId];
    delete _ghost_bonds[response.proposer][requestId];
  }
}
