// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IERC20} from '@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol';

import {IEpochManager} from 'interfaces/external/IEpochManager.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

/**
 * @title IEBOStorage
 * @notice Interface for the EBOStorage abstract contract
 */
interface IEBOStorage {
  /*///////////////////////////////////////////////////////////////
                              ENUMS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice The status of the proposal
   * @param None No proposal
   * @param Active Proposal active
   * @param Disputed Proposal disputed
   * @param Escalated The dispute is escalated
   * @param DisputerWon The Disputer won
   * @param DisputerLost The Disputer Lost
   * @param NoResolution No resolution, no bonder is penalized
   * @param Finalized Finalized, the update is finalized and valid
   */
  enum ProposalStatus {
    None,
    Active,
    Disputed,
    Escalated,
    DisputerWon,
    DisputerLost,
    NoResolution,
    Finalized
  }
  /*///////////////////////////////////////////////////////////////
                              STRUCTS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Contains the data of a proposal
   * @param epoch The epoch of the proposal
   * @param chainId The chain ID of the proposal
   * @param blockNumber The block number of the proposed chain ID
   * @param proposer The address of the proposer
   * @param createdAt The creation time of the proposal
   * @param parametersSnapshotId The snapshotId of the proposal and dispute parameters
   * @param status The status of the proposal
   */
  struct Proposal {
    uint256 epoch;
    string chainId;
    uint256 blockNumber;
    address proposer;
    uint256 createdAt;
    uint256 parametersSnapshotId;
    ProposalStatus status;
  }

  /**
   * @notice Contains the parameters for proposals and disputes
   * @param proposalBondSize The proposal bond size
   * @param pledgeBondSize The bond size of the pledges
   * @param minThawingPeriod The minimum thawing period
   * @param disputeWindow The dispute window
   * @param pledgeWindow The pledge window
   * @param pledgeRefreshWindow The pledge refresh window
   * @param pledgesMargin The pledges margin
   * @param maxNumberOfPledges The max number of pledges for disputes
   */
  struct Parameters {
    uint256 proposalBondSize;
    uint256 pledgeBondSize;
    uint256 minThawingPeriod;
    uint256 disputeWindow;
    uint256 pledgeWindow;
    uint256 pledgeRefreshWindow;
    uint256 pledgesMargin;
    uint256 maxNumberOfPledges;
  }

  /**
   * @notice Contains the data of a dispute
   * @param disputer The address of the disputer
   * @param createdAt The creation timestamp of the dispute
   * @param lastPledgeTimestamp  The timestamp of the last pledge
   * @param numberOfPledgesForDispute The number of pledges in favor of the dispute
   * @param numberOfPledgesAgainstDispute The number of pledges against the dispute
   * @param rewardPerWinningPledge The reward per winning pledge
   */
  struct Dispute {
    address disputer;
    uint256 createdAt;
    uint256 lastPledgeTimestamp;
    uint256 numberOfPledgesForDispute;
    uint256 numberOfPledgesAgainstDispute;
    uint256 rewardPerWinningPledge;
  }

  /*///////////////////////////////////////////////////////////////
                              VARIABLES
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Returns the maximum value that can be set as the maxVerifierCut in a HorizonStaking provision
   * @dev It is equivalent to 100% in parts-per-million
   * @return _maxMaxVerifierCut The maximum value that can be set as the maxVerifierCut in a HorizonStaking provision
   */
  function MAX_MAX_VERIFIER_CUT() external view returns (uint32 _maxMaxVerifierCut);

  /**
   * @notice Returns the address of the GRT token
   * @return _grt The address of the GRT token
   */
  function grt() external view returns (IERC20 _grt);
  /**
   * @notice Returns the address of the HorizonStaking contract
   * @return _horizonStaking The address of the HorizonStaking contract
   */
  function horizonStaking() external view returns (IHorizonStaking _horizonStaking);

  /**
   * @notice Returns the address of the epoch manager
   * @return _epochManager The address of the epoch manager
   */
  function epochManager() external view returns (IEpochManager _epochManager);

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
   * @notice Returns the ID of the active proposal
   * @return _proposalId The ID of the active proposal
   */
  function proposalId() external view returns (uint256 _proposalId);

  /**
   * @notice Returns the snapshotId of the current parameters snapshot
   * @return _parametersSnapshotId The snapshotId of the current parameters snapshot
   */
  function parametersSnapshotId() external view returns (uint256 _parametersSnapshotId);

  /**
   * @notice Returns the start epoch
   * @return _startEpoch The start epoch
   */
  function startEpoch() external view returns (uint256 _startEpoch);

  /**
   * @notice Returns the active proposal for the given epoch and chain ID
   * @param _epoch The epoch
   * @param _chainId The chain ID
   * @return _proposalId The ID of the active proposal
   */
  function activeProposal(uint256 _epoch, string calldata _chainId) external view returns (uint256 _proposalId);

  /**
   * @notice Returns the total amount bonded by a bonder
   * @param _bonder The address of the bonder
   * @return _bondSize The total amount bonded
   */
  function bonds(address _bonder) external view returns (uint256 _bondSize);

  /**
   * @notice Returns the data of the proposal
   * @param _proposalId The ID of the proposal
   * @return _epoch The epoch of the proposal
   * @return _chainId The chain ID of the proposal
   * @return _blockNumber The block number of the proposed chain ID
   * @return _proposer The address of the proposer
   * @return _createdAt The creation time of the proposal
   * @return _parametersSnapshotId The snapshotId of the proposal and dispute parameters
   * @return _status The status of the proposal
   */
  function proposals(uint256 _proposalId)
    external
    view
    returns (
      uint256 _epoch,
      string memory _chainId,
      uint256 _blockNumber,
      address _proposer,
      uint256 _createdAt,
      uint256 _parametersSnapshotId,
      ProposalStatus _status
    );

  /**
   * @notice Returns the parameters of the proposal and dispute for the given parametersSnapshotId
   * @param _parametersSnapshotId The parametersSnapshotId
   * @return _proposalBondSize The proposal bond size
   * @return _pledgeBondSize The bond size of the pledges
   * @return _minThawingPeriod The minimum thawing period
   * @return _disputeWindow The dispute window
   * @return _pledgeWindow The pledge window
   * @return _pledgeRefreshWindow The pledge refresh window
   * @return _pledgesMargin The pledges margin
   * @return _maxNumberOfPledges The max number of pledges
   */
  function parametersSnapshots(uint256 _parametersSnapshotId)
    external
    view
    returns (
      uint256 _proposalBondSize,
      uint256 _pledgeBondSize,
      uint256 _minThawingPeriod,
      uint256 _disputeWindow,
      uint256 _pledgeWindow,
      uint256 _pledgeRefreshWindow,
      uint256 _pledgesMargin,
      uint256 _maxNumberOfPledges
    );

  /**
   * @notice Returns the amount of pledges of a bonder for a given dispute
   * @param _proposalId The ID of the proposal
   * @param _pledger The address of the pledger
   * @return _numPledges The number of pledges made by the pledger for the dispute
   */
  function pledgesForDispute(uint256 _proposalId, address _pledger) external view returns (uint256 _numPledges);

  /**
   * @notice Returns the amount of pledges of a bonder against a given dispute
   * @param _proposalId The ID of the proposal
   * @param _pledger The address of the pledger
   * @return _numPledges The number of pledges made by the pledger against the dispute
   */
  function pledgesAgainstDispute(uint256 _proposalId, address _pledger) external view returns (uint256 _numPledges);

  /**
   * @notice Returns the data of the dispute
   * @param _proposalId The ID of the dispute
   * @return _disputer The address of the disputer
   * @return _createdAt The creation timestamp of the dispute
   * @return _lastPledgeTimestamp The timestamp of the last pledge
   * @return _numberOfPledgesForDispute The number of pledges in favor of the dispute
   * @return _numberOfPledgesAgainstDispute The number of pledges against the dispute
   * @return _rewardPerWinningPledge The reward per winning pledge
   */
  function disputes(uint256 _proposalId)
    external
    view
    returns (
      address _disputer,
      uint256 _createdAt,
      uint256 _lastPledgeTimestamp,
      uint256 _numberOfPledgesForDispute,
      uint256 _numberOfPledgesAgainstDispute,
      uint256 _rewardPerWinningPledge
    );

  /**
   * @notice Returns true if the pledger has claimed the escalation reward
   * @param _proposalId The ID of the proposal
   * @param _pledger The address of the pledger
   * @return _claimed True if the pledger has claimed
   */
  function pledgerClaimed(uint256 _proposalId, address _pledger) external view returns (bool _claimed);

  /**
   * @notice Returns true if the chain is allowed
   * @param _chainId The chain ID
   * @return _allowed True if the chain is allowed
   */
  function chainIdsAllowed(string calldata _chainId) external view returns (bool _allowed);
}
