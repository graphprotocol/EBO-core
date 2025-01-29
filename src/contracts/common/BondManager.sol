// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IBondManager} from 'interfaces/common/IBondManager.sol';

import {EBOStorage, IHorizonStaking} from 'contracts/common/EBOStorage.sol';

/**
 * @title BondManager contract
 * @notice Contains the reusable logic for the bond functionality
 */
abstract contract BondManager is EBOStorage, IBondManager {
  /**
   * @notice Bonds the tokens of the user for a proposal
   * @param _bonder The address of the user
   * @param _proposalId The ID of the proposal
   * @param _amount The amount of tokens to bond
   */
  function _bond(address _bonder, uint256 _proposalId, uint256 _amount) internal {
    bondedForProposal[_bonder][_proposalId] += _amount;

    _horizonBond(_bonder, _amount);

    emit Bonded(_proposalId, _bonder, _amount);
  }

  /**
   * @notice Unbonds the tokens of the user
   * @param _bonder The address of the user
   * @param _amount The amount of tokens to unbond
   */
  function _unbond(address _bonder, uint256 _amount) internal {
    if (_amount > totalBonded[_bonder]) revert BondManager_InsufficientBondedTokens();
    totalBonded[_bonder] -= _amount;
  }

  /**
   * @notice Bonds the tokens of the user calling the Horizon Staking contract
   * @param _bonder The address of the bonder
   * @param _amount The amount of tokens to bond
   */
  function _horizonBond(address _bonder, uint256 _amount) internal {
    IHorizonStaking.Provision memory _provisionData = horizonStaking.getProvision(_bonder, address(this));

    if (_provisionData.maxVerifierCut != MAX_VERIFIER_CUT) revert BondManager_InvalidMaxVerifierCut();
    if (_provisionData.thawingPeriod < minThawingPeriod) revert BondManager_InvalidThawingPeriod();

    uint256 _availableTokens = _provisionData.tokens - _provisionData.tokensThawing;
    if (_amount > _availableTokens) revert BondManager_InsufficientTokens();

    totalBonded[_bonder] += _amount;

    if (totalBonded[_bonder] > _availableTokens) {
      revert BondManager_InsufficientBondedTokens();
    }
  }

  /**
   * @notice Releases the bond amount for the proposal
   * @param _bonder The address of the bonder
   * @param _proposalId The ID of the proposal
   * @param _amount The amount of tokens to release
   */
  function _release(
    address _bonder,
    uint256 _proposalId,
    uint256 _amount
  ) internal sufficientBondForProposal(_bonder, _proposalId, _amount) {
    // Release the bond amount for the proposal for the user
    bondedForProposal[_bonder][_proposalId] -= _amount;

    _unbond(_bonder, _amount);

    emit Released(_proposalId, _bonder, _amount);
  }

  /**
   * @notice Pays the receiver with the bond amount of the payer
   * @dev Slashes the payer to pay the receiver, tokens are not transferred to the receiver yet in this function
   * @param _proposalId The ID of the proposal
   * @param _payer The address of the payer
   * @param _receiver The address of the receiver
   * @param _amount The amount of tokens to pay
   */
  function _pay(
    uint256 _proposalId,
    address _payer,
    address _receiver,
    uint256 _amount
  ) internal sufficientBondForProposal(_payer, _proposalId, _amount) {
    // Decrease the payer bondedForProposal
    bondedForProposal[_payer][_proposalId] -= _amount;

    // Decrease the payer totalBonded
    _unbond(_payer, _amount);

    // Slash a payer to pay the receiver
    horizonStaking.slash(_payer, _amount, _amount, _receiver);

    emit Paid(_proposalId, _receiver, _payer, _amount);
  }

  /**
   * @notice Modifier to check if the bonder has enough bonded tokens for the proposal
   * @param _bonder The address of the bonder
   * @param _proposalId The ID of the proposal
   * @param _amount The amount of tokens to check
   */
  modifier sufficientBondForProposal(address _bonder, uint256 _proposalId, uint256 _amount) {
    if (_amount > bondedForProposal[_bonder][_proposalId]) revert BondManager_InsufficientBondedTokens();
    _;
  }
}
