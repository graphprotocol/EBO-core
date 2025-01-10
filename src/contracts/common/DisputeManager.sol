// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {FixedPointMathLib} from 'solmate/src/utils/FixedPointMathLib.sol';

import {IDisputeManager} from 'interfaces/common/IDisputeManager.sol';

import {BondManager} from 'contracts/common/BondManager.sol';

/**
 * @title DisputeManager contract
 * @notice Contains the reusable logic for the disputing functionality
 */
abstract contract DisputeManager is BondManager, IDisputeManager {
  /**
   * @notice Resolves a dispute
   * @dev The states of the dispute are NoResolution, DisputerWon, DisputerLost,
   * @param _proposalId The proposal ID
   */
  function _disputeResolved(uint256 _proposalId) internal {
    if (escalationResults[_proposalId].proposalId != 0) {
      revert DisputeManager_AlreadyResolved();
    }

    Proposal memory _proposal = proposals[_proposalId];
    Dispute memory _dispute = disputes[_proposalId];
    DisputeParameters memory _disputeParameters = _proposal.disputeParameters;
    BondEscalation memory _escalation = escalations[_proposalId];

    Status _disputeStatus = _proposal.status;
    uint256 _bondSize = _disputeParameters.bondSize;

    uint256 _pledgesForDispute = _escalation.amountOfPledgesForDispute;
    uint256 _pledgesAgainstDispute = _escalation.amountOfPledgesAgainstDispute;
    uint256 _pledgesLength = _pledgesForDispute + _pledgesAgainstDispute;

    if (_disputeStatus == Status.NoResolution) {
      // The resolution module failed to reach a resolution
      // Refund the disputer and all pledgers, the status continue in escalated

      // TODO: CHECK IF IS THE BEHAVIOR WE WANT
      proposals[_proposalId].status = Status.Escalated;

      if (_pledgesLength > 0) {
        // TODO: CHECK IF IS NEEDED I THINK SO,
        if (_pledgesLength * _bondSize > pledges[_proposalId]) revert DisputeManager_InsufficientFunds();

        // TODO: CHECK IF WE NEED TO STORE THE PROPOSAL ID BEING THE KEY OF THE ESCALATION RESULTS
        escalationResults[_proposalId] =
          EscalationResult({amountPerPledge: _bondSize, bondSize: _bondSize, proposalId: _proposalId});

        emit BondEscalationSettled({
          _proposalId: _proposalId,
          _amountPerPledge: _bondSize,
          _winningPledgersLength: _pledgesLength
        });
      }

      _release(_dispute.disputer, _proposalId, _bondSize);
    } else {
      // One of the sides won
      // Pay the winner (proposer/disputer) and the pledgers, the bond escalation status changes to DisputerWon/DisputerLost
      bool _won = _disputeStatus == Status.DisputerWon;

      if (_pledgesLength > 0) {
        uint256 _amountPerPledge = _won
          ? _bondSize + FixedPointMathLib.mulDivDown(_pledgesAgainstDispute, _bondSize, _pledgesForDispute)
          : _bondSize + FixedPointMathLib.mulDivDown(_pledgesForDispute, _bondSize, _pledgesAgainstDispute);

        uint256 _winningPledgersLength = _won ? _pledgesForDispute : _pledgesAgainstDispute;

        // TODO: CHECK IF IS NEEDED I THINK SO,
        if (_winningPledgersLength * _amountPerPledge > pledges[_proposalId]) revert DisputeManager_InsufficientFunds();

        // TODO: CHECK IF WE NEED TO STORE THE PROPOSAL ID BEING THE KEY OF THE ESCALATION RESULTS
        escalationResults[_proposalId] =
          EscalationResult({amountPerPledge: _amountPerPledge, bondSize: _bondSize, proposalId: _proposalId});

        emit BondEscalationSettled(_proposalId, _amountPerPledge, _winningPledgersLength);
      }

      _pay({
        _proposalId: _proposalId,
        _payer: _won ? _proposal.proposer : _dispute.disputer,
        _receiver: _won ? _dispute.disputer : _proposal.proposer,
        _amount: _bondSize
      });

      if (_won) {
        _release(_dispute.disputer, _proposalId, _bondSize);
      }
    }
  }
}
