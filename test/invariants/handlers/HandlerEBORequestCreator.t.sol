// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {
  BaseHandler,
  IArbitratorModule,
  IBondEscalationModule,
  IBondedResponseModule,
  IEBORequestModule,
  IEpochManager,
  IOracle
} from './BaseHandler.t.sol';

contract HandlerEBORequestCreator is BaseHandler {
  function handleCreateRequest(uint256 _epoch, uint256 _chainIdSeed) external {
    _epoch = _boundEpoch(_epoch);
    string memory chainId = _generateChainId(_chainIdSeed);

    // Prevent duplicate chainId for same epoch
    if (_ghost_epochChainIds[_epoch][chainId]) return;

    // Create request via EBORequestCreator
    eboRequestCreator.createRequest(_epoch, chainId);

    // Get current request data
    IOracle.Request memory requestData = eboRequestCreator.getRequestData();

    // Calculate request ID using same logic as Oracle
    bytes32 requestId = keccak256(abi.encode(requestData));

    // Track the request
    _ghost_requests.push(requestId);
    _ghost_requestData[requestId] = requestData;
    _ghost_validRequests[requestId] = true;
    _ghost_epochChainIds[_epoch][chainId] = true;

    emit RequestCreated(requestId, _epoch, chainId);
  }

  function handleAddChain(uint256 _chainIdSeed) external {
    string memory chainId = _generateChainId(_chainIdSeed);
    eboRequestCreator.addChain(chainId);
  }

  function handleRemoveChain(uint256 _chainIdSeed) external {
    string memory chainId = _generateChainId(_chainIdSeed);
    eboRequestCreator.removeChain(chainId);
  }

  function handleSetRequestModuleData(
    uint256 _actorSeed,
    IEBORequestModule.RequestParameters calldata _params
  ) external {
    address module = _pickActor(_actorSeed);
    eboRequestCreator.setRequestModuleData(module, _params);
  }

  function handleSetResponseModuleData(
    uint256 _actorSeed,
    IBondedResponseModule.RequestParameters calldata _params
  ) external {
    address module = _pickActor(_actorSeed);
    eboRequestCreator.setResponseModuleData(module, _params);
  }

  function handleSetDisputeModuleData(
    uint256 _actorSeed,
    IBondEscalationModule.RequestParameters calldata _params
  ) external {
    address module = _pickActor(_actorSeed);
    eboRequestCreator.setDisputeModuleData(module, _params);
  }

  function handleSetResolutionModuleData(
    uint256 _actorSeed,
    IArbitratorModule.RequestParameters calldata _params
  ) external {
    address module = _pickActor(_actorSeed);
    eboRequestCreator.setResolutionModuleData(module, _params);
  }

  function handleSetFinalityModuleData(uint256 _actorSeed) external {
    address module = _pickActor(_actorSeed);
    eboRequestCreator.setFinalityModuleData(module);
  }

  function handleSetEpochManager(uint256 _actorSeed) external {
    address manager = _pickActor(_actorSeed);
    eboRequestCreator.setEpochManager(IEpochManager(manager));
  }
}
