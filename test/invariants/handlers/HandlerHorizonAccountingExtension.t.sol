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
    (bytes32 requestId, IOracle.Request memory request) = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    (, IOracle.Dispute memory dispute) = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    address pledger = _pickActor(_pledgerSeed);

    horizonAccountingExtension.pledge(pledger, request, dispute, GRT, _amount);
  }

  function handleOnSettleBondEscalation(
    uint256 _requestSeed,
    uint256 _disputeIndex,
    uint256 _amountPerPledger,
    uint256 _winningPledgersLength
  ) external {
    (bytes32 requestId, IOracle.Request memory request) = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    (, IOracle.Dispute memory dispute) = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    horizonAccountingExtension.onSettleBondEscalation(request, dispute, GRT, _amountPerPledger, _winningPledgersLength);
  }

  function handleClaimEscalationReward(uint256 _requestSeed, uint256 _disputeIndex, uint256 _actorSeed) external {
    (bytes32 requestId,) = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    (bytes32 disputeId, IOracle.Dispute memory dispute) = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    address pledger = _pickActor(_actorSeed);

    horizonAccountingExtension.claimEscalationReward(disputeId, pledger);

    // Update ghost variables - clear claimed rewards
    delete _ghost_pledgesFor[pledger][disputeId];
    delete _ghost_pledgesAgainst[pledger][disputeId];
    delete _ghost_bonds[pledger][requestId];
  }

  function handleSlash(
    uint256 _requestSeed,
    uint256 _disputeIndex,
    uint256 _usersToSlash,
    uint256 _maxUsersToCheck
  ) external {
    (bytes32 requestId,) = _getRandomRequest(_requestSeed);
    if (requestId == bytes32(0)) return;

    (bytes32 disputeId, IOracle.Dispute memory dispute) = _getRandomDispute(requestId, _disputeIndex);
    if (dispute.requestId == bytes32(0)) return;

    _usersToSlash = bound(_usersToSlash, 1, 10);
    _maxUsersToCheck = bound(_maxUsersToCheck, _usersToSlash, 20);

    horizonAccountingExtension.slash(disputeId, _usersToSlash, _maxUsersToCheck);

    // Clear bonds for slashed users
    delete _ghost_bonds[dispute.disputer][dispute.requestId];
  }

  function handleSetMaxUsersToCheck(uint256 _maxUsers) external {
    _maxUsers = bound(_maxUsers, 1, 100);
    horizonAccountingExtension.setMaxUsersToCheck(uint128(_maxUsers));
  }

  function _stakeGRT(uint256 _amount) internal {
    GRT.transfer(msg.sender, _amount);

    vm.prank(msg.sender);
    GRT.approve(address(horizonStaking), _amount);

    vm.prank(msg.sender);
    horizonAccountingExtension.approveModule(address(bondEscalationModule));

    vm.prank(msg.sender);
    horizonAccountingExtension.approveModule(address(bondedResponseModule));

    vm.prank(msg.sender);
    horizonStaking.stake(_amount);
  }

  function _provisionGRT(uint256 _amount) internal {
    vm.prank(msg.sender);
    horizonStaking.provision(
      msg.sender,
      address(horizonAccountingExtension),
      _amount,
      horizonAccountingExtension.MAX_VERIFIER_CUT(),
      horizonAccountingExtension.MIN_THAWING_PERIOD()
    );
  }
}
