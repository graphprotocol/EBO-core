// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EBOStorage, IHorizonStaking} from 'contracts/common/EBOStorage.sol';

/**
 * @title EBOStorageHelper
 * @notice Helper contract for EBOStorage
 */
contract StorageHelper is EBOStorage {
  /**
   * @notice Sets all storage variables
   *
   * @param _horizonStaking The HorizonStaking address
   * @param _arbitrator The arbitrator address
   * @param _council The council address
   * @param _pendingCouncil The pending council address
   */
  function setAllStorageForTest(
    IHorizonStaking _horizonStaking,
    address _arbitrator,
    address _council,
    address _pendingCouncil
  ) external {
    horizonStaking = _horizonStaking;
    arbitrator = _arbitrator;
    council = _council;
    pendingCouncil = _pendingCouncil;
  }

  /**
   * @notice Sets the HorizonStaking address
   *
   * @param _horizonStaking The HorizonStaking address
   */
  function setHorizonStakingForTest(IHorizonStaking _horizonStaking) external {
    horizonStaking = _horizonStaking;
  }

  /**
   * @notice Sets the arbitrator address
   *
   * @param _arbitrator The arbitrator address
   */
  function setArbitratorForTest(address _arbitrator) external {
    arbitrator = _arbitrator;
  }

  /**
   * @notice Sets the council address
   *
   * @param _council The council address
   */
  function setCouncilForTest(address _council) external {
    council = _council;
  }

  /**
   * @notice Sets the pending council address
   *
   * @param _pendingCouncil The pending council address
   */
  function setPendingCouncilForTest(address _pendingCouncil) external {
    pendingCouncil = _pendingCouncil;
  }

  /**
   * @notice Sets the min thawing period
   *
   * @param _minThawingPeriod The min thawing period
   */
  function setMinThawingPeriodForTest(uint64 _minThawingPeriod) external {
    minThawingPeriod = _minThawingPeriod;
  }

  /**
   * @notice Sets the module address
   *
   * @param _moduleHash The module hash
   * @param _module The module address
   */
  function setModuleForTest(bytes32 _moduleHash, address _module) external {
    modules[_moduleHash] = _module;
  }

  /**
   * @notice Sets the bonded amount for the proposal
   *
   * @param _bonder The bonder address
   * @param _proposalId The proposal ID
   * @param _amount The amount
   */
  function setBondedForProposalForTest(address _bonder, uint256 _proposalId, uint256 _amount) external {
    bondedForProposal[_bonder][_proposalId] = _amount;
  }

  /**
   * @notice Sets the total bonded amount
   *
   * @param _bonder The bonder address
   * @param _totalBonded The total bonded amount
   */
  function setTotalBondedForTest(address _bonder, uint256 _totalBonded) external {
    totalBonded[_bonder] = _totalBonded;
  }
}
