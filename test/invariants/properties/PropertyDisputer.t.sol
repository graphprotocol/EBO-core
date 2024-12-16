// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IBondEscalationModule, IOracle} from '../Setup.t.sol';
import {HandlerParent} from '../handlers/HandlerParent.t.sol';

contract PropertyDisputer is HandlerParent {
  /// @custom:property-id 6
  /// @custom:property A disputer can always dispute a response before the finalisation, if no previous dispute has been made
  function property_disputerCanAlwaysCreateDispute(uint256 _requestSeed, uint256 _responseSeed) public {
    // Pick random request
    (bytes32 _requestId, IOracle.Request memory _requestData) = _getRandomRequest(_requestSeed);
    if (_requestId == bytes32(0) || !_ghost_validRequests[_requestId]) {
      return;
    }

    // Pick random response
    (bytes32 _responseId, IOracle.Response memory _responseData) = _getRandomActiveResponse(_requestId, _responseSeed);
    if (_responseId == bytes32(0)) return;

    // Build dispute data
    IOracle.Dispute memory _disputeData = IOracle.Dispute({
      disputer: msg.sender,
      proposer: _responseData.proposer,
      responseId: _responseId,
      requestId: _requestId
    });

    // Stake and provision some GRT in Horizon
    _stakeGRT(DISPUTE_BOND_SIZE);
    _provisionGRT(DISPUTE_BOND_SIZE);

    bytes32 _prevDisputeId = oracle.disputeOf(_responseId);

    // Dispute response
    vm.prank(msg.sender);
    try oracle.disputeResponse(_requestData, _responseData, _disputeData) returns (bytes32 _disputeId) {
      // check if no previous dispute
      assertEq(_prevDisputeId, 0, 'property 6: new dispute duplicate');

      // add to ghost disputes
      _ghost_disputes[_requestId].push(_disputeId);
      _ghost_disputeData[_disputeId] = _disputeData;
      _ghost_bonds[msg.sender][_requestId] += DISPUTE_BOND_SIZE;
      if (_ghost_disputes[_requestId].length > 1) {
        _ghost_escalatedDisputes[_disputeId] = true;
      }

      emit DisputeCreated(_requestId, _responseId, _disputeId);
    } catch {
      // check that there was a previous dispute, or
      // outside of the dispute window, or
      // request already finalized
      assertTrue(
        _prevDisputeId != bytes32(0)
          || block.timestamp > oracle.responseCreatedAt(_responseId) + RESPONSE_DISPUTE_WINDOW
          || oracle.finalizedAt(_requestId) != 0,
        'property 6: fails but no previous active dispute'
      );
    }
  }

  /// @custom:property-id 7
  /// @custom:property A disputer can only escalate the first disputed response
  function property_disputerEscalateFirstDisputedResponse(uint256 _requestSeed, uint256 _disputeSeed) public {
    // Pick random request
    (bytes32 _requestId, IOracle.Request memory _requestData) = _getRandomRequest(_requestSeed);
    if (_requestId == bytes32(0) || !_ghost_validRequests[_requestId]) {
      return;
    }

    // Pick random dispute
    (bytes32 _disputeId, IOracle.Dispute memory _disputeData) = _getRandomDispute(_requestId, _disputeSeed);
    if (_disputeId == bytes32(0)) return;

    // Get disputed response
    IOracle.Response memory _responseData = _ghost_responseData[_disputeData.responseId];

    // Stake and provision some GRT in Horizon
    _stakeGRT(DISPUTE_BOND_SIZE);
    _provisionGRT(DISPUTE_BOND_SIZE);

    // Escalate dispute
    vm.prank(msg.sender);
    try oracle.escalateDispute(_requestData, _responseData, _disputeData) {
      // check that the dispute is the first one
      assertEq(_ghost_activeResponses[_requestId][0], _disputeData.responseId, 'property 7: not first dispute');

      // add to ghost escalated disputes
      _ghost_escalatedDisputes[_disputeId] = true;
    } catch {
      IBondEscalationModule.BondEscalation memory _escalation = bondEscalationModule.getEscalation(_disputeId);

      // not first dispute, or
      // not past the bond escalation deadline, or
      // already escalated/not active anymore (status none, or finalized, etc)
      // bond not tied
      assertTrue(
        _ghost_activeResponses[_requestId][0] != _disputeData.responseId
          || block.timestamp <= oracle.disputeCreatedAt(_disputeId) + DISPUTE_DEADLINE
          || _ghost_escalatedDisputes[_disputeId]
          || _escalation.status != IBondEscalationModule.BondEscalationStatus.Active
          || _totalPledgesFor(_disputeId) != _totalPledgesAgainst(_disputeId),
        // || _escalation.amountOfPledgesForDispute != _escalation.amountOfPledgesAgainstDispute,
        'property 7: fails on first disputed response'
      );
    }
  }

  /// @custom:property-id 8a
  /// @custom:property A pledger can only pledge for the correct side for an active dispute or resolution, during the tying buffer or before the deadline
  function property_pledgerCanPledgeFor(uint256 _requestSeed, uint256 _disputeSeed) public {
    _stakeGRT(DISPUTE_BOND_SIZE);

    // Pick random dispute
    (bytes32 _requestId, IOracle.Request memory _requestData) = _getRandomRequest(_requestSeed);
    (bytes32 _disputeId, IOracle.Dispute memory _disputeData) = _getRandomDispute(_requestId, _disputeSeed);

    vm.prank(msg.sender);
    try bondEscalationModule.pledgeForDispute(_requestData, _disputeData) {
      assertTrue(
        _totalPledgesFor(_disputeId) <= _totalPledgesAgainst(_disputeId), 'property 8a: pledging for the wrong side'
      );
    } catch {
      // add tying buffer to deadline

      IBondEscalationModule.BondEscalation memory _escalation = bondEscalationModule.getEscalation(_disputeId);

      assertTrue(
        !_ghost_escalatedDisputes[_disputeId]
          || block.timestamp > oracle.disputeCreatedAt(_disputeId) + DISPUTE_DEADLINE
          || _escalation.status != IBondEscalationModule.BondEscalationStatus.Active
          || _totalPledgesFor(_disputeId) > _totalPledgesAgainst(_disputeId),
        'property 8a: fails on pledging for the correct side'
      );
    }
  }

  /// @custom:property-id 8b
  /// @custom:property A pledger can only pledge for the correct side for an active dispute or resolution, during the tying buffer or before the deadline
  function property_pledgerCanPledgeAgainst(uint256 _requestSeed, uint256 _disputeSeed) public {
    _stakeGRT(DISPUTE_BOND_SIZE);

    // Pick random dispute
    (bytes32 _requestId, IOracle.Request memory _requestData) = _getRandomRequest(_requestSeed);
    (bytes32 _disputeId, IOracle.Dispute memory _disputeData) = _getRandomDispute(_requestId, _disputeSeed);

    vm.prank(msg.sender);
    try bondEscalationModule.pledgeForDispute(_requestData, _disputeData) {
      assertTrue(
        _totalPledgesFor(_disputeId) >= _totalPledgesAgainst(_disputeId), 'property 8b: pledging for the wrong side'
      );
    } catch {
      // add tying buffer to deadline
      IBondEscalationModule.BondEscalation memory _escalation = bondEscalationModule.getEscalation(_disputeId);

      assertTrue(
        !_ghost_escalatedDisputes[_disputeId]
          || block.timestamp > oracle.disputeCreatedAt(_disputeId) + DISPUTE_DEADLINE
          || _escalation.status != IBondEscalationModule.BondEscalationStatus.Active
          || _totalPledgesFor(_disputeId) < _totalPledgesAgainst(_disputeId),
        'property 8b: fails on pledging for the correct side'
      );
    }
  }

  /// @custom:property-id 9
  /// @custom:property An arbitrator can always settle a dispute if it has not been finalised yet
  function property_arbitratorCanSettle(uint256 _requestSeed, uint256 _disputeSeed, uint256 _whoWonSeed) public {
    // Pick random dispute
    (bytes32 _requestId,) = _getRandomRequest(_requestSeed);
    (bytes32 _disputeId,) = _getRandomDispute(_requestId, _disputeSeed);

    // Pick random outcome (won, lost, noResolution)
    IOracle.DisputeStatus _whoWon = IOracle.DisputeStatus(
      bound(_whoWonSeed, uint256(IOracle.DisputeStatus.Won), uint256(IOracle.DisputeStatus.NoResolution))
    );

    // This test contract is the default arbitrator
    try councilArbitrator.arbitrateDispute(_disputeId, _whoWon) {
      // Dispute is finalised, with _whoWon
      //
      // ghost updates
    } catch {
      // not arbitrator or
      //
      //
    }
  }
}
