// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IBondManager} from 'interfaces/common/IBondManager.sol';

import {EBOStorage, IHorizonStaking} from 'contracts/common/EBOStorage.sol';

/**
 * @title BondManager abstract contract
 * @notice Contains the reusable logic for the bond functionality
 */
abstract contract BondManager is EBOStorage, IBondManager {
  /**
   * @notice Bonds the tokens of the user calling the Horizon Staking contract
   * @param _bonder The address of the bonder
   * @param _amount The amount of tokens to bond
   */
  function _bond(address _bonder, uint256 _amount) internal {
    IHorizonStaking.Provision memory _provisionData = horizonStaking.getProvision(_bonder, address(this));

    if (_provisionData.maxVerifierCut != MAX_VERIFIER_CUT) revert BondManager_InvalidMaxVerifierCut();
    if (_provisionData.thawingPeriod < parametersSnapshots[parametersSnapshotId].minThawingPeriod) {
      revert BondManager_InvalidThawingPeriod();
    }

    uint256 _availableTokens = _provisionData.tokens - _provisionData.tokensThawing;
    if (_amount > _availableTokens) revert BondManager_InsufficientTokens();

    usersBondSize[_bonder] += _amount;

    if (usersBondSize[_bonder] > _availableTokens) {
      revert BondManager_InsufficientBondedTokens();
    }
  }

  /**
   * @notice Unbonds the tokens of the user
   * @param _bonder The address of the user
   * @param _amount The amount of tokens to unbond
   */
  function _unbond(address _bonder, uint256 _amount) internal {
    if (_amount > usersBondSize[_bonder]) revert BondManager_InsufficientBondedTokens();

    usersBondSize[_bonder] -= _amount;
  }
}
