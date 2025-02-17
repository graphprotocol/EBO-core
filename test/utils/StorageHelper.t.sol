// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EBOStorage, IEBOStorage, IERC20, IEpochManager, IHorizonStaking} from 'contracts/common/EBOStorage.sol';

import {EnumerableSet} from '@openzeppelin/contracts/utils/structs/EnumerableSet.sol';

/**
 * @title EBOStorageHelper
 * @notice Helper contract for EBOStorage
 */
contract StorageHelper is EBOStorage {
  using EnumerableSet for EnumerableSet.AddressSet;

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
   * @notice Sets the GRT address
   *
   * @param _grt The GRT address
   */
  function setGRTForTest(IERC20 _grt) external {
    grt = _grt;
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
   * @notice Sets the snapshot parameters
   *
   * @param _snapshotId The snapshotId
   * @param _parameters The parameters
   */
  function setParametersForTest(uint256 _snapshotId, IEBOStorage.Parameters memory _parameters) external {
    parametersSnapshots[_snapshotId] = _parameters;
  }

  /**
   * @notice Sets the parametersSnapshotId
   *
   * @param _parametersSnapshotId The parametersSnapshotId
   */
  function setParametersSnapshotIdForTest(uint256 _parametersSnapshotId) external {
    parametersSnapshotId = _parametersSnapshotId;
  }

  /**
   * @notice Sets the bonder total bonded amount
   *
   * @param _bonder The bonder address
   * @param _bondSize The bonder bonded amount
   */
  function setBondsForTest(address _bonder, uint256 _bondSize) external {
    bonds[_bonder] = _bondSize;
  }

  /**
   * @notice Sets the proposal
   *
   * @param _proposalId The proposal ID
   * @param _epoch The epoch
   * @param _chainId The chain ID
   * @param _blockNumber The block number
   * @param _proposer The proposer
   * @param _createdAt The created at
   * @param _snapshotId The snapshotId
   * @param _status The status
   */
  function setProposalForTest(
    uint256 _proposalId,
    uint256 _epoch,
    string memory _chainId,
    uint256 _blockNumber,
    address _proposer,
    uint256 _createdAt,
    uint256 _snapshotId,
    ProposalStatus _status
  ) external {
    proposals[_proposalId] = Proposal({
      epoch: _epoch,
      chainId: _chainId,
      blockNumber: _blockNumber,
      proposer: _proposer,
      createdAt: _createdAt,
      parametersSnapshotId: _snapshotId,
      status: _status
    });
  }

  /**
   * @notice Sets the pledges for dispute
   *
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledges The pledges
   */
  function setPledgesForDisputeForTest(uint256 _proposalId, address _pledger, uint256 _pledges) external {
    _disputePledgersFor[_proposalId].add(_pledger);
    bonds[_pledger] += parametersSnapshots[proposals[_proposalId].parametersSnapshotId].pledgeBondSize * _pledges;
    pledgesForDispute[_proposalId][_pledger] = _pledges;
    disputes[_proposalId].numberOfPledgesForDispute += _pledges;
  }

  /**
   * @notice Sets the pledges against dispute
   *
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledges The pledges
   */
  function setPledgesAgainstDisputeForTest(uint256 _proposalId, address _pledger, uint256 _pledges) external {
    _disputePledgersAgainst[_proposalId].add(_pledger);
    bonds[_pledger] += parametersSnapshots[proposals[_proposalId].parametersSnapshotId].pledgeBondSize * _pledges;
    pledgesAgainstDispute[_proposalId][_pledger] = _pledges;
    disputes[_proposalId].numberOfPledgesAgainstDispute += _pledges;
  }

  /**
   * @notice Sets the dispute
   *
   * @param _proposalId The proposal ID
   * @param _disputer The disputer
   * @param _createdAt The created at
   * @param _lastPledgeTimestamp The last pledge timestamp
   */
  function setDisputeForTest(
    uint256 _proposalId,
    address _disputer,
    uint256 _createdAt,
    uint256 _lastPledgeTimestamp
  ) external {
    disputes[_proposalId] = Dispute({
      disputer: _disputer,
      createdAt: _createdAt,
      lastPledgeTimestamp: _lastPledgeTimestamp,
      numberOfPledgesForDispute: 0,
      numberOfPledgesAgainstDispute: 0,
      rewardPerWinningPledge: 0
    });
  }

  /**
   * @notice Sets the  escalation
   *
   * @param _proposalId The proposal ID
   * @param _numberOfPledgesForDispute The amount of pledges for dispute
   * @param _numberOfPledgesAgainstDispute The amount of pledges against dispute
   * @param _rewardPerWinningPledge The reward per winning pledge
   */
  function setEscalationForTest(
    uint256 _proposalId,
    uint256 _numberOfPledgesForDispute,
    uint256 _numberOfPledgesAgainstDispute,
    uint256 _rewardPerWinningPledge
  ) external {
    disputes[_proposalId].numberOfPledgesForDispute = _numberOfPledgesForDispute;
    disputes[_proposalId].numberOfPledgesAgainstDispute = _numberOfPledgesAgainstDispute;
    disputes[_proposalId].rewardPerWinningPledge = _rewardPerWinningPledge;
  }

  /**
   * @notice Sets the pledger claimed
   *
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function setPledgerClaimedForTest(uint256 _proposalId, address _pledger, bool _claimed) external {
    pledgerClaimed[_proposalId][_pledger] = _claimed;
  }

  /**
   * @notice Sets the active proposal
   *
   * @param _epoch The epoch
   * @param _chainId The chain ID
   * @param _proposalId The proposal ID
   */
  function setActiveProposalForTest(uint256 _epoch, string calldata _chainId, uint256 _proposalId) external {
    activeProposal[_epoch][_chainId] = _proposalId;
  }

  /**
   * @notice Sets the proposal ID
   *
   * @param _proposalId The proposal ID
   */
  function setProposalIdForTest(uint256 _proposalId) external {
    proposalId = _proposalId;
  }

  /**
   * @notice Sets the epoch manager
   *
   * @param _epochManager The epoch manager
   */
  function setEpochManagerForTest(IEpochManager _epochManager) external {
    epochManager = _epochManager;
  }

  /**
   * @notice Sets the chain IDs allowed
   *
   * @param _chainId The chain ID
   */
  function setChainIdsAllowedForTest(string calldata _chainId) external {
    chainIdsAllowed[_chainId] = true;
  }

  /**
   * @notice Sets the chain IDs allowed
   *
   * @param _chainIds The chain IDs
   */
  function setChainIdsAllowedForTest(string[] calldata _chainIds) external {
    for (uint256 _i; _i < _chainIds.length; ++_i) {
      chainIdsAllowed[_chainIds[_i]] = true;
    }
  }

  /**
   * @notice Sets the start epoch
   *
   * @param _startEpoch The start epoch
   */
  function setStartEpochForTest(uint256 _startEpoch) external {
    startEpoch = _startEpoch;
  }

  /**
   * @notice Sets the dispute pledgers for
   *
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function setDisputePledgersForForTest(uint256 _proposalId, address _pledger) external {
    _disputePledgersFor[_proposalId].add(_pledger);
  }

  /**
   * @notice Sets the dispute pledgers against
   *
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function setDisputePledgersAgainstForTest(uint256 _proposalId, address _pledger) external {
    _disputePledgersAgainst[_proposalId].add(_pledger);
  }

  /**
   * @notice Gets the dispute pledgers for
   *
   * @param _proposalId The proposal ID
   * @return _length The dispute pledgers length
   */
  function getDisputePledgersForLengthForTest(uint256 _proposalId) external view returns (uint256 _length) {
    _length = _disputePledgersFor[_proposalId].length();
  }

  /**
   * @notice Gets the dispute pledgers against length
   *
   * @param _proposalId The proposal ID
   * @return _length The dispute pledgers against length
   */
  function getDisputePledgersAgainstLengthForTest(uint256 _proposalId) external view returns (uint256 _length) {
    _length = _disputePledgersAgainst[_proposalId].length();
  }

  /**
   * @notice Gets the pledgers for dispute
   *
   * @param _proposalId The proposal ID
   * @return _pledgers The pledgers
   * @dev Although the pledges are exposed in EBODisputeEscalation the common contracts don't have access to it
   */
  function pledgersForDisputeForTest(uint256 _proposalId) external view returns (address[] memory _pledgers) {
    _pledgers = _disputePledgersFor[_proposalId].values();
  }

  /**
   * @notice Gets the pledgers against dispute
   *
   * @param _proposalId The proposal ID
   * @return _pledgers The pledgers
   * @dev Although the pledges are exposed in EBODisputeEscalation the common contracts don't have access to it
   */
  function pledgersAgainstDisputeForTest(uint256 _proposalId) external view returns (address[] memory _pledgers) {
    _pledgers = _disputePledgersAgainst[_proposalId].values();
  }
}
