// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from 'forge-std/Test.sol';
import {IHorizonStaking} from 'src/interfaces/external/IHorizonStaking.sol';

interface ILegacyHorizonStaking {
  struct LegacyProvision {
    // Service provider tokens in the provision (does not include delegated tokens)
    uint256 tokens;
    // Service provider tokens that are being thawed (and will stop being slashable soon)
    uint256 tokensThawing;
    // Shares representing the thawing tokens
    uint256 sharesThawing;
    // Max amount that can be taken by the verifier when slashing, expressed in parts-per-million of the amount slashed
    uint32 maxVerifierCut;
    // Time, in seconds, tokens must thaw before being withdrawn
    uint64 thawingPeriod;
    // Timestamp when the provision was created
    uint64 createdAt;
    // Pending value for `maxVerifierCut`. Verifier needs to accept it before it becomes active.
    uint32 maxVerifierCutPending;
    // Pending value for `thawingPeriod`. Verifier needs to accept it before it becomes active.
    uint64 thawingPeriodPending;
  }

  function getProvision(address serviceProvider, address verifier) external view returns (LegacyProvision memory);
}

/**
 * @title HorizonStakingAdapter
 * @notice This contract is used to adapt the HorizonStaking the outdated version deployed on Arbitrum Sepolia
 */
contract HorizonStakingAdapter is IHorizonStaking, Test {
  IHorizonStaking private immutable _HORIZON_STAKING;

  constructor(IHorizonStaking _horizonStakingContract) {
    _HORIZON_STAKING = _horizonStakingContract;
  }

  function stake(uint256 tokens) external {
    vm.stopPrank();
    vm.prank(msg.sender);
    _HORIZON_STAKING.stake(tokens);
  }

  function thaw(address serviceProvider, address verifier, uint256 tokens) external returns (bytes32) {
    vm.stopPrank();
    vm.prank(msg.sender);
    return _HORIZON_STAKING.thaw(serviceProvider, verifier, tokens);
  }

  function setOperator(address verifier, address operator, bool allowed) external {
    vm.stopPrank();
    vm.prank(verifier);

    // The isAuthorized function in the currently deployed HorizonStaking contract on Arbitrum Sepolia differs from the implementation in our codebase.
    // For this reason, we need to call the setOperator function with the verifier as the caller, and use the service provider as verifier
    // TODO: once the new version of the HorizonStaking contract is deployed on Arbitrum Sepolia update the following calls to:
    // prank(_serviceProvider)
    // setOperator(_verifier, _operator, _allowed)

    _HORIZON_STAKING.setOperator({verifier: msg.sender, operator: operator, allowed: allowed});
  }

  function provision(
    address serviceProvider,
    address verifier,
    uint256 tokens,
    uint32 maxVerifierCut,
    uint64 thawingPeriod
  ) external {
    vm.stopPrank();
    vm.prank(msg.sender);
    _HORIZON_STAKING.provision(serviceProvider, verifier, tokens, maxVerifierCut, thawingPeriod);
  }

  function getProvision(address serviceProvider, address verifier) external view returns (Provision memory _provision) {
    ILegacyHorizonStaking.LegacyProvision memory _legacyProvision =
      ILegacyHorizonStaking(address(_HORIZON_STAKING)).getProvision(serviceProvider, verifier);

    _provision = Provision({
      tokens: _legacyProvision.tokens,
      tokensThawing: _legacyProvision.tokensThawing,
      sharesThawing: _legacyProvision.sharesThawing,
      maxVerifierCut: _legacyProvision.maxVerifierCut,
      thawingPeriod: _legacyProvision.thawingPeriod,
      createdAt: _legacyProvision.createdAt,
      maxVerifierCutPending: _legacyProvision.maxVerifierCutPending,
      thawingPeriodPending: _legacyProvision.thawingPeriodPending,
      thawingNonce: 0
    });
  }

  function isAuthorized(address serviceProvider, address verifier, address operator) external view returns (bool) {
    return _HORIZON_STAKING.isAuthorized({serviceProvider: serviceProvider, verifier: verifier, operator: operator});
  }

  function slash(address serviceProvider, uint256 tokens, uint256 tokensVerifier, address verifierDestination) external {
    vm.prank(msg.sender);
    _HORIZON_STAKING.slash(serviceProvider, tokens, tokensVerifier, verifierDestination);
  }
}
