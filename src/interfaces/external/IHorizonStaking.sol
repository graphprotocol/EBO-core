// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

/**
 * @title IHorizonStaking
 * @notice Interface for the HorizonStaking contract
 */
interface IHorizonStaking {
  struct Provision {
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

  /**
   * @notice Gets the details of a provision.
   * @param _serviceProvider The address of the service provider.
   * @param _verifier The address of the verifier.
   * @return The provision details.
   */
  function getProvision(address _serviceProvider, address _verifier) external view returns (Provision memory);

  /**
   * @notice Check if an operator is authorized for the caller on a specific verifier / data service.
   * @param _serviceProvider The service provider on behalf of whom they're claiming to act
   * @param _verifier The verifier / data service on which they're claiming to act
   * @param _operator The address to check for auth
   * @return Whether the operator is authorized or not
   */
  function isAuthorized(address _serviceProvider, address _verifier, address _operator) external view returns (bool);

  /**
   * @notice Slash a service provider. This can only be called by a verifier to which
   * the provider has provisioned stake, and up to the amount of tokens they have provisioned.
   * If the service provider's stake is not enough, the associated delegation pool might be slashed
   * depending on the value of the global delegation slashing flag.
   *
   * Part of the slashed tokens are sent to the `verifierDestination` as a reward.
   *
   * @dev Requirements:
   * - `tokens` must be less than or equal to the amount of tokens provisioned by the service provider.
   * - `tokensVerifier` must be less than the provision's tokens times the provision's maximum verifier cut.
   *
   * Emits a {ProvisionSlashed} and {VerifierTokensSent} events.
   * Emits a {DelegationSlashed} or {DelegationSlashingSkipped} event depending on the global delegation slashing
   * flag.
   *
   * @param _serviceProvider The service provider to slash
   * @param _tokens The amount of tokens to slash
   * @param _tokensVerifier The amount of tokens to transfer instead of burning
   * @param _verifierDestination The address to transfer the verifier cut to
   */
  function slash(
    address _serviceProvider,
    uint256 _tokens,
    uint256 _tokensVerifier,
    address _verifierDestination
  ) external;
}
