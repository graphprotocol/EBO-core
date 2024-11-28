// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {
  ArbitratorModule,
  BaseHandler,
  BondEscalationModule,
  BondedResponseModule,
  EBOFinalityModule,
  EBORequestModule,
  IAccountingExtension,
  IArbitratorModule,
  IBondEscalationAccounting,
  IBondEscalationModule,
  IBondedResponseModule,
  IEBORequestModule,
  IEpochManager,
  IOracle,
  MockEpochManager
} from './BaseHandler.t.sol';

contract HandlerEBORequestCreator is BaseHandler {
  constructor() {
    // Initialize the ghost mapping, allowing to reverse lookup the chain
    for (uint256 i; i < INITIAL_CHAINS.length; i++) {
      _ghost_chainIdToChain[keccak256(abi.encodePacked(INITIAL_CHAINS[i]))] = INITIAL_CHAINS[i];
    }
  }

  function handleCreateRequest(uint256 _epoch, uint256 _chainIdSeed) external {
    _epoch = bound(_epoch, START_EPOCH, block.timestamp);

    string memory chainId = _getRandomChain(_chainIdSeed);
    if (bytes(chainId).length == 0) return;

    // Create request via EBORequestCreator
    eboRequestCreator.createRequest(_epoch, chainId);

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
  }

  function handleAddChain(string memory _chainId) external {
    eboRequestCreator.addChain(_chainId);

    // Track the chain
    _ghost_chainIdToChain[keccak256(abi.encodePacked(_chainId))] = _chainId;
  }

  // function handleRemoveChain(uint256 _chainIdSeed) external {
  //   string memory chainId = _getRandomChainId(_chainIdSeed);
  //   eboRequestCreator.removeChain(chainId);
  // }
}
