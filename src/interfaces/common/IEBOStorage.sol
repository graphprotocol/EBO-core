// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

/**
 * @title IEBOStorage
 * @notice Interface for the EBOStorage abstract contract
 */
interface IEBOStorage {
  /**
   * @notice Returns the address of the HorizonStaking contract
   * @return _horizonStaking The address of the HorizonStaking contract
   */
  function horizonStaking() external view returns (IHorizonStaking _horizonStaking);

  /**
   * @notice Returns the address of the council
   * @return _council The address of the council
   */
  function council() external view returns (address _council);

  /**
   * @notice Returns the address of the pending council
   * @return _pendingCouncil The address of the pending council
   */
  function pendingCouncil() external view returns (address _pendingCouncil);

  /**
   * @notice Returns the address of the arbitrator
   * @return _arbitrator The address of the arbitrator
   */
  function arbitrator() external view returns (address _arbitrator);

  /**
   * @notice Returns the minimum thawing period
   * @return _minThawingPeriod The minimum thawing period
   */
  function minThawingPeriod() external view returns (uint64 _minThawingPeriod);

  /**
   * @notice Returns the maximum verifier cut
   * @return _MAX_VERIFIER_CUT The maximum verifier cut
   */
  function MAX_VERIFIER_CUT() external view returns (uint32 _MAX_VERIFIER_CUT);

  /**
   * @notice Returns the address of the module with the given hash
   * @param _moduleHash The hash of the module
   * @return _module The address of the module
   */
  function modules(bytes32 _moduleHash) external view returns (address _module);

  /**
   * @notice Returns the amount bonded by the bonder for the proposal
   * @param _bonder The address of the bonder
   * @param _proposalId The ID of the proposal
   * @return _amount The amount bonded
   */
  function bondedForProposal(address _bonder, uint256 _proposalId) external view returns (uint256 _amount);

  /**
   * @notice Returns the total amount bonded by the bonder
   * @param _bonder The address of the bonder
   * @return _totalBonded The total amount bonded
   */
  function totalBonded(address _bonder) external view returns (uint256 _totalBonded);
}
