// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IERC20, SafeERC20} from '@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol';
import {EnumerableSet} from '@openzeppelin/contracts/utils/structs/EnumerableSet.sol';
import {AccessManager} from 'contracts/common/AccessManager.sol';
import {DisputeManager} from 'contracts/common/DisputeManager.sol';
import {IEBODisputeEscalation} from 'interfaces/modules/IEBODisputeEscalation.sol';

/**
 * @title EBODisputeEscalation contract module
 * @notice Contains the logic for the dispute escalation functionality
 */
contract EBODisputeEscalation is DisputeManager, AccessManager, IEBODisputeEscalation {
  using SafeERC20 for IERC20;
  using EnumerableSet for EnumerableSet.AddressSet;

  /// @inheritdoc IEBODisputeEscalation
  function slash(uint256 _proposalId, uint256 _usersToSlash, uint256 _maxUsersToSlash) external {
    EscalationResult memory _result = escalationResults[_proposalId];

    if (!_result.resolved) revert EBODisputeEscalation_NoEscalationResult();

    Proposal memory _proposal = proposals[_proposalId];
    ProposalStatus _status = _proposal.status;

    if (_status != ProposalStatus.DisputerLost && _status != ProposalStatus.DisputerWon) {
      revert EBODisputeEscalation_DisputeHasNoResolution();
    }

    _slash(_proposalId, _usersToSlash, _maxUsersToSlash, _result.bondSize, _status);
  }

  /// @inheritdoc IEBODisputeEscalation
  function claimEscalationNoResolution(uint256 _proposalId, address _pledger) external {
    EscalationResult memory _result = escalationResults[_proposalId];
    if (!_result.resolved) revert EBODisputeEscalation_NoEscalationResult();

    Proposal memory _proposal = proposals[_proposalId];
    if (_proposal.status != ProposalStatus.NoResolution) revert EBODisputeEscalation_DisputeHasResolution();

    if (pledgerClaimed[_proposalId][_pledger]) revert EBODisputeEscalation_AlreadyClaimed();

    uint256 _numberOfPledges = pledgesForDispute[_proposalId][_pledger] + pledgesAgainstDispute[_proposalId][_pledger];
    uint256 _pledgeAmount = _result.bondSize * _numberOfPledges;

    pledgerClaimed[_proposalId][_pledger] = true;

    pledges[_proposalId] -= _pledgeAmount;

    // Release the winning pledges to the user
    _unbond(_pledger, _pledgeAmount);

    if (pledges[_proposalId] == 0) {
      delete _disputePledgers[_proposalId];
    }

    emit EscalationNoResolutionClaimed(_proposalId, _pledger, _pledgeAmount);
  }

  /// @inheritdoc IEBODisputeEscalation
  function claimEscalationReward(uint256 _proposalId, address _pledger) external {
    EscalationResult memory _result = escalationResults[_proposalId];
    if (!_result.resolved) revert EBODisputeEscalation_NoEscalationResult();

    Proposal memory _proposal = proposals[_proposalId];
    ProposalStatus _status = _proposal.status;

    if (_status != ProposalStatus.DisputerLost && _status != ProposalStatus.DisputerWon) {
      revert EBODisputeEscalation_DisputeHasNoResolution();
    }
    if (pledgerClaimed[_proposalId][_pledger]) revert EBODisputeEscalation_AlreadyClaimed();

    uint256 _amountPerPledge = _result.amountPerPledge;
    uint256 _numberOfPledges;
    uint256 _pledgeAmount;
    uint256 _claimAmount;
    uint256 _rewardAmount;

    _numberOfPledges = _status == ProposalStatus.DisputerWon
      ? pledgesForDispute[_proposalId][_pledger]
      : pledgesAgainstDispute[_proposalId][_pledger];

    _pledgeAmount = _result.bondSize * _numberOfPledges;
    _claimAmount = _amountPerPledge * _numberOfPledges;
    _rewardAmount = _claimAmount - _pledgeAmount;

    // Check the balance in the contract
    // If not enough balance, slash some users to get enough balance
    while (disputeBalances[_proposalId] < _rewardAmount) {
      _slash(_proposalId, MAX_USERS_TO_SLASH, maxUsersToCheck, _result.bondSize, _status);
    }

    disputeBalances[_proposalId] -= _rewardAmount;

    pledgerClaimed[_proposalId][_pledger] = true;

    pledges[_proposalId] -= _claimAmount;

    if (pledges[_proposalId] == 0) {
      delete _disputePledgers[_proposalId];
    }

    // Release the winning pledges to the user
    _unbond(_pledger, _pledgeAmount);

    // Send the user the amount they won by participating in the dispute
    grt.safeTransfer(_pledger, _rewardAmount);

    emit EscalationRewardClaimed(_proposalId, _pledger, _rewardAmount, _pledgeAmount);
  }

  /// @inheritdoc IEBODisputeEscalation
  function pledgeForDispute(uint256 _proposalId, address _serviceProvider) external onlyOperator(_serviceProvider) {
    uint256 _amount = _pledge(_serviceProvider, _proposalId, true);
    emit PledgedForDispute(_proposalId, _serviceProvider, _amount);
  }

  /// @inheritdoc IEBODisputeEscalation
  function pledgeAgainstDispute(uint256 _proposalId, address _serviceProvider) external onlyOperator(_serviceProvider) {
    uint256 _amount = _pledge(_serviceProvider, _proposalId, false);
    emit PledgedAgainstDispute(_proposalId, _serviceProvider, _amount);
  }

  /// @inheritdoc IEBODisputeEscalation
  function settleEscalation(uint256 _proposalId) external {
    _disputeResolved(_proposalId, ProposalStatus.None);
  }

  /// @inheritdoc IEBODisputeEscalation
  function getEscalationResult(uint256 _proposalId) external view returns (EscalationResult memory _escalationResult) {
    _escalationResult = escalationResults[_proposalId];
  }

  /**
   * @notice Pledge for or against a dispute.
   * @param _pledger The address of the pledger.
   * @param  _proposalId The ID of the proposal
   * @param _forDispute Whether the pledge is for or against the dispute
   * @return _amount The amount pledged.
   */
  function _pledge(address _pledger, uint256 _proposalId, bool _forDispute) internal returns (uint256 _amount) {
    Proposal memory _proposal = proposals[_proposalId];

    if (_proposal.status != ProposalStatus.Disputed) revert EBODisputeEscalation_ProposalIsNotDisputed();

    Escalation memory _escalation = escalations[_proposalId];
    Dispute memory _dispute = disputes[_proposalId];

    _amount = _proposal.disputeParameters.bondSize;

    uint256 _disputeCreatedAt = _dispute.createdAt;

    if (
      block.timestamp
        >= _disputeCreatedAt + _proposal.disputeParameters.escalationDeadline + _proposal.disputeParameters.tyingBuffer
    ) {
      revert EBODisputeEscalation_EscalationOver();
    }

    uint256 _numPledgersForDispute = _escalation.amountOfPledgesForDispute;
    uint256 _numPledgersAgainstDispute = _escalation.amountOfPledgesAgainstDispute;

    if (
      _numPledgersForDispute == _numPledgersAgainstDispute
        && block.timestamp >= _disputeCreatedAt + _proposal.disputeParameters.escalationDeadline
    ) {
      revert EBODisputeEscalation_CannotBreakTieDuringTyingBuffer();
    }

    _disputePledgers[_proposalId].add(_pledger);

    _horizonBond(_pledger, _amount);

    if (_forDispute) {
      if (_numPledgersForDispute == _proposal.disputeParameters.maxNumberOfEscalations) {
        revert EBODisputeEscalation_MaxNumberOfEscalationsReached();
      }
      if (_numPledgersForDispute > _numPledgersAgainstDispute) revert EBODisputeEscalation_CanOnlySurpassByOnePledge();

      _escalation.amountOfPledgesForDispute += 1;
      pledgesForDispute[_proposalId][_pledger] += 1;
    } else {
      if (_numPledgersAgainstDispute == _proposal.disputeParameters.maxNumberOfEscalations) {
        revert EBODisputeEscalation_MaxNumberOfEscalationsReached();
      }
      if (_numPledgersAgainstDispute > _numPledgersForDispute) revert EBODisputeEscalation_CanOnlySurpassByOnePledge();

      _escalation.amountOfPledgesAgainstDispute += 1;
      pledgesAgainstDispute[_proposalId][_pledger] += 1;
    }

    pledges[_proposalId] += _amount;
    escalations[_proposalId] = _escalation;

    // Check if the dispute should be escalated
    _checkEscalateDispute(_proposalId, _escalation, _dispute, _proposal.disputeParameters);
  }

  /**
   * @notice Check if the dispute should be escalated
   * @dev This function is called when a pledge is made for or against a dispute
   * @param _proposalId The ID of the proposal
   * @param _escalation The escalation of the dispute
   * @param _dispute The dispute
   * @param _disputeParameters The dispute parameters
   */
  function _checkEscalateDispute(
    uint256 _proposalId,
    Escalation memory _escalation,
    Dispute memory _dispute,
    DisputeParameters memory _disputeParameters
  ) internal {
    uint256 _numPledgersForDispute = _escalation.amountOfPledgesForDispute;
    uint256 _numPledgersAgainstDispute = _escalation.amountOfPledgesAgainstDispute;

    if (
      (
        _numPledgersForDispute == _disputeParameters.maxNumberOfEscalations
          && _numPledgersAgainstDispute == _disputeParameters.maxNumberOfEscalations
      )
        || (
          _numPledgersForDispute == _numPledgersAgainstDispute
            && block.timestamp >= _dispute.createdAt + _disputeParameters.escalationDeadline
        )
    ) {
      proposals[_proposalId].status = ProposalStatus.Escalated;
      emit DisputeEscalated(_proposalId);
    }
  }

  /**
   * @notice Slash the users that have pledged for a dispute
   * @param _proposalId The dispute id
   * @param _usersToSlash The number of users to slash
   * @param _maxUsersToCheck The maximum number of users to check
   * @param _bondSize The bond size
   * @param _status The dispute status
   */
  function _slash(
    uint256 _proposalId,
    uint256 _usersToSlash,
    uint256 _maxUsersToCheck,
    uint256 _bondSize,
    ProposalStatus _status
  ) internal returns (uint256 _slashedAmount) {
    EnumerableSet.AddressSet storage _users = _disputePledgers[_proposalId];

    uint256 _slashedUsers;
    address _user;
    uint256 _slashAmount;
    uint256 _numberOfPledges;

    uint256 _length = _users.length();

    _maxUsersToCheck = _maxUsersToCheck > _length ? _length : _maxUsersToCheck;

    for (uint256 _i; _i < _maxUsersToCheck && _slashedUsers < _usersToSlash; ++_i) {
      _user = _users.at(0);

      // Check if the user is actually slashable
      // If Won slash the against pledges, if Lost slash the for pledges
      _numberOfPledges = _status == ProposalStatus.DisputerWon
        ? pledgesAgainstDispute[_proposalId][_user]
        : pledgesForDispute[_proposalId][_user];

      _slashAmount = _bondSize * _numberOfPledges;

      if (_slashAmount > 0) {
        // Slash the user
        horizonStaking.slash(_user, _slashAmount, _slashAmount, address(this));

        _unbond(_user, _slashAmount);

        _slashedAmount += _slashAmount;

        ++_slashedUsers;
      }

      // Remove the user from the list of users
      _users.remove(_user);
    }

    disputeBalances[_proposalId] += _slashedAmount;
  }
}
