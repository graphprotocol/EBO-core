// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {FixedPointMathLib} from 'solmate/src/utils/FixedPointMathLib.sol';

import {IDisputeManager, IEBOStorage} from 'interfaces/common/IDisputeManager.sol';

import {BondManager} from 'contracts/common/BondManager.sol';

/**
 * @title DisputeManager contract
 * @notice Contains the reusable logic for the disputing functionality
 */
abstract contract DisputeManager is BondManager, IDisputeManager {
  /**
   * @notice Resolves a dispute
   * @param _proposalId The proposal ID
   * @param _disputeStatus The final status of the dispute
   * @dev The possible statuses of a dispute are: NoResolution, DisputerWon, and DisputerLost.
   * This function can also be called by the arbitrator from a external function to resolve the dispute.
   * When invoked by the arbitrator, the function should be called with the final status of the dispute.
   */
  function _disputeResolved(uint256 _proposalId, ProposalStatus _disputeStatus) internal {
    Proposal memory _proposal = proposals[_proposalId];
    Dispute memory _dispute = disputes[_proposalId];
    Escalation memory _escalation = escalations[_proposalId];

    uint256 _pledgesForDispute = _escalation.amountOfPledgesForDispute;
    uint256 _pledgesAgainstDispute = _escalation.amountOfPledgesAgainstDispute;
    uint256 _pledgesLength = _pledgesForDispute + _pledgesAgainstDispute;
    uint256 _pledgeBondSize = _proposal.disputeParameters.pledgeBondSize;
    uint256 _proposalBond = _proposal.proposalBond;
    bool _disputerWon;

    if (_disputeStatus == ProposalStatus.NoResolution) {
      // The resolution module failed to reach a resolution
      // Refund the disputer and all pledgers, the status continue in escalated

      if (_pledgesLength > 0) {
        escalationResults[_proposalId] =
          EscalationResult({rewardPerPledge: _pledgeBondSize, pledgeBondSize: _pledgeBondSize});

        emit DisputeSettled(_proposalId, _pledgeBondSize, _pledgesLength);
      }

      _release(_dispute.disputer, _proposalId, _proposalBond);
    }

    // If the dispute status is None, we need to check if the escalation deadline has passed and the result of votes `for` and `against the dispute
    if (_disputeStatus == ProposalStatus.None) {
      if (_proposal.status != IEBOStorage.ProposalStatus.Disputed) {
        revert DisputeManager_ProposalNotDisputed();
      }

      if (!_escalationDeadlineHasPassed(_proposal, _dispute)) {
        revert DisputeManager_EscalationNotOver();
      }

      if (_pledgesForDispute == _pledgesAgainstDispute) {
        revert DisputeManager_ShouldBeEscalated();
      }

      _disputeStatus =
        _pledgesForDispute > _pledgesAgainstDispute ? ProposalStatus.DisputerWon : ProposalStatus.DisputerLost;
    }

    if (_disputeStatus == ProposalStatus.DisputerWon || _disputeStatus == ProposalStatus.DisputerLost) {
      // One of the sides won
      // Pay the winner (proposer/disputer) and the pledgers, the bond escalation status changes to DisputerWon/DisputerLost
      _disputerWon = _disputeStatus == ProposalStatus.DisputerWon;

      if (_pledgesLength > 0) {
        uint256 _rewardPerPledge = _disputerWon
          ? _pledgeBondSize + FixedPointMathLib.mulDivDown(_pledgesAgainstDispute, _pledgeBondSize, _pledgesForDispute)
          : _pledgeBondSize + FixedPointMathLib.mulDivDown(_pledgesForDispute, _pledgeBondSize, _pledgesAgainstDispute);

        uint256 _winningPledgersLength = _disputerWon ? _pledgesForDispute : _pledgesAgainstDispute;

        escalationResults[_proposalId] =
          EscalationResult({rewardPerPledge: _rewardPerPledge, pledgeBondSize: _pledgeBondSize});

        emit DisputeSettled(_proposalId, _rewardPerPledge, _winningPledgersLength);
      }

      _pay({
        _proposalId: _proposalId,
        _payer: _disputerWon ? _proposal.proposer : _dispute.disputer,
        _receiver: _disputerWon ? _dispute.disputer : _proposal.proposer,
        _amount: _proposalBond
      });
    }

    // Update the dispute status
    proposals[_proposalId].status = _disputeStatus;

    // If the disputer won release the bond to the disputer
    // If the disputer lost or there was no resolution, release the bond to the proposer
    if (_disputerWon) {
      _release(_dispute.disputer, _proposalId, _proposalBond);
    } else {
      _release(_proposal.proposer, _proposalId, _proposalBond);
    }

    emit ProposalResolved(_proposalId, _disputeStatus);
  }

  /**
   * @notice Check if the dispute can be escalated and set the status to Escalated
   * @dev This function is called when a pledge is made for or against a dispute or when the dispute is going to be settled
   * @param _proposalId The ID of the proposal
   * @param _amountPledgersForDispute The amount of pledges for the dispute
   * @param _amountPledgersAgainstDispute The amount of pledges against the dispute
   * @param _disputeCreatedAt The creation time of the dispute
   * @param _disputeParameters The dispute parameters
   * @return _escalated True if the dispute is escalated
   */
  function _checkEscalateDispute(
    uint256 _proposalId,
    uint256 _amountPledgersForDispute,
    uint256 _amountPledgersAgainstDispute,
    uint256 _disputeCreatedAt,
    DisputeParameters memory _disputeParameters
  ) internal returns (bool _escalated) {
    if (
      (
        _amountPledgersForDispute == _disputeParameters.maxNumberOfEscalations
          && _amountPledgersAgainstDispute == _disputeParameters.maxNumberOfEscalations
      )
        || (
          _amountPledgersForDispute == _amountPledgersAgainstDispute
            && block.timestamp >= _disputeCreatedAt + _disputeParameters.escalationDeadline
        )
    ) {
      proposals[_proposalId].status = ProposalStatus.Escalated;
      _escalated = true;

      emit DisputeEscalated(_proposalId);
    }
  }

  /**
   * @notice Returns true if the dispute window has passed for a proposal
   * @param _proposal The proposal
   * @return _passed true if the dispute window has passed
   */
  function _disputeWindowHasPassed(Proposal memory _proposal) internal view returns (bool _passed) {
    return block.timestamp >= _proposal.createdAt + _proposal.disputeParameters.disputeWindow;
  }

  /**
   * Returns true if the escalation deadline has passed for a dispute
   * @param _proposal The proposal
   * @param _dispute The dispute
   * @return _passed true if the escalation deadline has passed
   */
  function _escalationDeadlineHasPassed(
    Proposal memory _proposal,
    Dispute memory _dispute
  ) internal view returns (bool _passed) {
    return block.timestamp
      >= _dispute.createdAt + _proposal.disputeParameters.escalationDeadline + _proposal.disputeParameters.tyingBuffer;
  }
}
