// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EnumerableSet} from '@openzeppelin/contracts/utils/structs/EnumerableSet.sol';

import {IDisputeManager, IEBOStorage} from 'interfaces/common/IDisputeManager.sol';

import {BondManager} from 'contracts/common/BondManager.sol';

/**
 * @title DisputeManager contract
 * @notice Contains the reusable logic for the disputing functionality
 */
abstract contract DisputeManager is BondManager, IDisputeManager {
  using EnumerableSet for EnumerableSet.AddressSet;

  /**
   * @notice Resolves a dispute
   * @param  _resolveParams The parameters for
   * @dev The possible statuses of a dispute are: NoResolution, DisputerWon, and DisputerLost.
   * This function can also be called by the arbitrator from a external function to resolve the dispute.
   * When invoked by the arbitrator, the function should be called with the final status of the dispute.
   */
  function _resolveDispute(ResolveDisputeParams memory _resolveParams) internal {
    uint256 _pledgesLength = _resolveParams.pledgesForDispute + _resolveParams.pledgesAgainstDispute;

    // If the dispute is resolved after the thawing period, set the status to NoResolution
    if (block.timestamp > _resolveParams.createdAt + _resolveParams.parameters.minThawingPeriod) {
      _resolveParams.disputeStatus = ProposalStatus.NoResolution;
    }

    if (_resolveParams.disputeStatus == ProposalStatus.NoResolution) {
      // Unbond the pledgers of both sides
      _unbondPledges({
        _pledgeBondSize: _resolveParams.parameters.pledgeBondSize,
        _pledgersToUnbond: _disputePledgersFor[_resolveParams.proposalId],
        _pledgesToUnbond: pledgesForDispute[_resolveParams.proposalId]
      });
      _unbondPledges({
        _pledgeBondSize: _resolveParams.parameters.pledgeBondSize,
        _pledgersToUnbond: _disputePledgersAgainst[_resolveParams.proposalId],
        _pledgesToUnbond: pledgesAgainstDispute[_resolveParams.proposalId]
      });
    } else {
      address _payer;
      address _receiver;

      if (_resolveParams.disputeStatus == ProposalStatus.DisputerWon) {
        _payer = _resolveParams.proposer;
        _receiver = _resolveParams.disputer;
      } else {
        _payer = _resolveParams.disputer;
        _receiver = _resolveParams.proposer;
      }

      // Slash the payer and pay the receiver
      horizonStaking.slash({
        _serviceProvider: _payer,
        _tokens: _resolveParams.parameters.proposalBond,
        _tokensVerifier: _resolveParams.parameters.proposalBond,
        _verifierDestination: _receiver
      });

      if (_pledgesLength > 0) {
        uint256 _losingPledges;
        uint256 _winningPledges;
        EnumerableSet.AddressSet storage _pledgersToSlash;
        EnumerableSet.AddressSet storage _pledgersToUnbond;

        if (_resolveParams.disputeStatus == ProposalStatus.DisputerWon) {
          _winningPledges = _resolveParams.pledgesForDispute;
          _losingPledges = _resolveParams.pledgesAgainstDispute;
          _pledgersToSlash = _disputePledgersAgainst[_resolveParams.proposalId];
          _pledgersToUnbond = _disputePledgersFor[_resolveParams.proposalId];
        } else {
          _winningPledges = _resolveParams.pledgesAgainstDispute;
          _losingPledges = _resolveParams.pledgesForDispute;
          _pledgersToSlash = _disputePledgersFor[_resolveParams.proposalId];
          _pledgersToUnbond = _disputePledgersAgainst[_resolveParams.proposalId];
        }

        // Slash the pledgers of the losing side, after each slash the slashed users are unbonded
        _slash({
          _pledgeBondSize: _resolveParams.parameters.pledgeBondSize,
          _pledgersToSlash: _pledgersToSlash,
          _pledgesToSlash: _resolveParams.disputeStatus == ProposalStatus.DisputerWon
            ? pledgesAgainstDispute[_resolveParams.proposalId]
            : pledgesForDispute[_resolveParams.proposalId]
        });

        // Unbond the pledges of the winning side
        _unbondPledges({
          _pledgeBondSize: _resolveParams.parameters.pledgeBondSize,
          _pledgersToUnbond: _pledgersToUnbond,
          _pledgesToUnbond: _resolveParams.disputeStatus == ProposalStatus.DisputerWon
            ? pledgesForDispute[_resolveParams.proposalId]
            : pledgesAgainstDispute[_resolveParams.proposalId]
        });
      }
    }

    // Unbond the disputer and proposer bonds
    _unbond({_bonder: _resolveParams.disputer, _amount: _resolveParams.parameters.proposalBond});
    _unbond({_bonder: _resolveParams.proposer, _amount: _resolveParams.parameters.proposalBond});

    // Update the dispute status
    proposals[_resolveParams.proposalId].status = _resolveParams.disputeStatus;

    emit DisputeResolved(_resolveParams.proposalId, _resolveParams.disputeStatus);
  }

  /**
   * @notice Slash the users of the losing dispute side
   * @param _pledgeBondSize The bond size of the pledges
   * @param _pledgersToSlash The pledgers to slash
   * @param _pledgesToSlash The pledges to slash
   */
  function _slash(
    uint256 _pledgeBondSize,
    EnumerableSet.AddressSet storage _pledgersToSlash,
    mapping(address _pledger => uint256 _pledges) storage _pledgesToSlash
  ) internal {
    address _pledgerToSlash;
    uint256 _slashAmount;

    uint256 _pledgersToSlashLength = _pledgersToSlash.length();

    for (uint256 _i; _i < _pledgersToSlashLength; ++_i) {
      _pledgerToSlash = _pledgersToSlash.at(_i);
      _slashAmount = _pledgeBondSize * _pledgesToSlash[_pledgerToSlash];

      // Slash the user and get the GRT slashed amount in the EBO contract
      horizonStaking.slash({
        _serviceProvider: _pledgerToSlash,
        _tokens: _slashAmount,
        _tokensVerifier: _slashAmount,
        _verifierDestination: address(this)
      });

      _unbond({_bonder: _pledgerToSlash, _amount: _slashAmount});
    }
  }

  /**
   * @notice Releases the pledges of the winning side
   * @param _pledgeBondSize The bond size of the pledges
   * @param _pledgersToUnbond The pledgers to unbond
   * @param _pledgesToUnbond The pledges to unbond
   */
  function _unbondPledges(
    uint256 _pledgeBondSize,
    EnumerableSet.AddressSet storage _pledgersToUnbond,
    mapping(address _pledger => uint256 _pledges) storage _pledgesToUnbond
  ) internal {
    address _pledgerToUnbond;
    uint256 _pledgersToUnbondLength = _pledgersToUnbond.length();

    for (uint256 _i; _i < _pledgersToUnbondLength; ++_i) {
      _pledgerToUnbond = _pledgersToUnbond.at(_i);
      _unbond({_bonder: _pledgerToUnbond, _amount: _pledgeBondSize * _pledgesToUnbond[_pledgerToUnbond]});
    }
  }

  /**
   * @notice Returns true if the dispute window has passed for a proposal
   * @param _proposalCreatedAt The creation time of the proposal
   * @param _disputeWindow The dispute window
   * @return _passed true if the dispute window has passed
   */
  function _disputeWindowHasPassed(
    uint256 _proposalCreatedAt,
    uint256 _disputeWindow
  ) internal view returns (bool _passed) {
    _passed = block.timestamp >= _proposalCreatedAt + _disputeWindow;
  }

  /**
   * @notice Returns true if the escalation time has passed for a dispute
   * @param _dispute The dispute
   * @param _parameters The parameters of the dispute
   * @return _passed true if the escalation time has passed
   */
  function _escalationTimeHasPassed(
    IEBOStorage.Dispute memory _dispute,
    IEBOStorage.Parameters memory _parameters
  ) internal view returns (bool _passed) {
    if (block.timestamp >= _dispute.createdAt + _parameters.escalationWindow) {
      _passed = block.timestamp >= _dispute.lastPledgeTimestamp + _parameters.pledgeRefreshWindow;
    }
  }
}
