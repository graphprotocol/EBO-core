// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BaseHandler, IOracle} from './BaseHandler.t.sol';

contract HandlerHorizonAccountingExtension is BaseHandler {
  function handleApproveModule(uint256 _actorSeed) external {
    address module = _pickActor(_actorSeed);
    horizonAccountingExtension.approveModule(module);
  }

  function handleRevokeModule(uint256 _actorSeed) external {
    address module = _pickActor(_actorSeed);
    horizonAccountingExtension.revokeModule(module);
  }

  function handlePledge(uint256 _pledgerSeed, uint256 _requestSeed, uint256 _disputeIndex, uint256 _amount) external {
    address pledger = _pickActor(_pledgerSeed);
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    IOracle.Dispute memory dispute = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    _amount = _boundAmount(_amount);
    horizonAccountingExtension.pledge(pledger, _ghost_requestData[requestId], dispute, GRT, _amount);
  }

  function handleOnSettleBondEscalation(
    uint256 _requestSeed,
    uint256 _disputeIndex,
    uint256 _amountPerPledger,
    uint256 _winningPledgersLength
  ) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    IOracle.Dispute memory dispute = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    _amountPerPledger = _boundAmount(_amountPerPledger);
    horizonAccountingExtension.onSettleBondEscalation(
      _ghost_requestData[requestId], dispute, GRT, _amountPerPledger, _winningPledgersLength
    );
  }

  function handleClaimEscalationReward(uint256 _requestSeed, uint256 _disputeIndex, uint256 _actorSeed) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    IOracle.Dispute memory dispute = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    address pledger = _pickActor(_actorSeed);
    bytes32 disputeId = keccak256(abi.encode(dispute));

    horizonAccountingExtension.claimEscalationReward(disputeId, pledger);
  }

  function handlePay(uint256 _requestSeed, uint256 _payerSeed, uint256 _receiverSeed, uint256 _amount) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    address payer = _pickActor(_payerSeed);
    address receiver = _pickActor(_receiverSeed);
    _amount = _boundAmount(_amount);

    horizonAccountingExtension.pay(requestId, payer, receiver, GRT, _amount);
  }

  function handleBond(uint256 _bonderSeed, uint256 _requestSeed, uint256 _amount) external {
    address bonder = _pickActor(_bonderSeed);
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    _amount = _boundAmount(_amount);
    horizonAccountingExtension.bond(bonder, requestId, GRT, _amount);
  }

  function handleBondWithSender(
    uint256 _bonderSeed,
    uint256 _requestSeed,
    uint256 _amount,
    uint256 _senderSeed
  ) external {
    address bonder = _pickActor(_bonderSeed);
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    _amount = _boundAmount(_amount);
    address sender = _pickActor(_senderSeed);

    horizonAccountingExtension.bond(bonder, requestId, GRT, _amount, sender);
  }

  function handleRelease(uint256 _bonderSeed, uint256 _requestSeed, uint256 _amount) external {
    address bonder = _pickActor(_bonderSeed);
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    _amount = _boundAmount(_amount);
    horizonAccountingExtension.release(bonder, requestId, GRT, _amount);
  }

  function handleSlash(
    uint256 _requestSeed,
    uint256 _disputeIndex,
    uint256 _usersToSlash,
    uint256 _maxUsersToCheck
  ) external {
    bytes32 requestId = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    IOracle.Dispute memory dispute = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    bytes32 disputeId = keccak256(abi.encode(dispute));
    _usersToSlash = bound(_usersToSlash, 1, 10);
    _maxUsersToCheck = bound(_maxUsersToCheck, _usersToSlash, 20);

    horizonAccountingExtension.slash(disputeId, _usersToSlash, _maxUsersToCheck);
  }

  function handleSetMaxUsersToCheck(uint256 _maxUsers) external {
    _maxUsers = bound(_maxUsers, 1, 100);
    horizonAccountingExtension.setMaxUsersToCheck(uint128(_maxUsers));
  }
}
