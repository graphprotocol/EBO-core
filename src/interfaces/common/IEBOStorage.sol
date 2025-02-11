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
   * @param NoResolution No resolution, no user is penalized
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
   * @param nonce The nonce of the proposal and dispute parameters
   * @param status The status of the proposal
   */
  struct Proposal {
    uint256 epoch;
    string chainId;
    uint256 blockNumber;
    address proposer;
    uint256 createdAt;
    uint256 nonce;
    ProposalStatus status;
  }

  /**
   * @notice Contains the parameters for proposals and disputes
   * @param proposalBond The bond of the proposal
   * @param minThawingPeriod The minimum thawing period
   * @param pledgeBondSize The bond size of the pledges
   * @param escalationWindow The escalation window
   * @param pledgeRefreshWindow The pledge refresh window
   * @param pledgeCallMargin The pledge call margin
   * @param maxNumberOfEscalations The max number of escalations for disputes
   * @param escalationDeadline The escalation deadline
   * @param disputeWindow The dispute window
   */
  struct Parameters {
    uint256 proposalBond;
    uint256 minThawingPeriod;
    uint256 pledgeBondSize;
    uint256 escalationWindow;
    uint256 pledgeRefreshWindow;
    uint256 pledgeCallMargin;
    uint256 maxNumberOfEscalations;
    uint256 escalationDeadline;
    uint256 disputeWindow;
  }

  /**
   * @notice Contains the data of a dispute
   * @param disputer The address of the disputer
   * @param createdAt The creation timestamp of the dispute
   * @param lastPledgeTimestamp  The timestamp of the last pledge
   */
  struct Dispute {
    address disputer;
    uint256 createdAt;
    uint256 lastPledgeTimestamp;
  }

  /**
   * @notice Contains the result of an escalation. Is used by users to claim their pledges
   * @param rewardPerPledge  The reward amount per pledge
   * @param pledgeBondSize  The pledges bond size
   */
  struct EscalationResult {
    uint256 rewardPerPledge;
    uint256 pledgeBondSize;
  }

  /**
   * @notice Contains the escalation data
   * @param amountOfPledgesForDispute The amount of pledges in favor of the dispute
   * @param amountOfPledgesAgainstDispute The amount of pledges against the dispute
   */
  struct Escalation {
    uint256 amountOfPledgesForDispute;
    uint256 amountOfPledgesAgainstDispute;
  }

  /*///////////////////////////////////////////////////////////////
                              VARIABLES
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Returns the typehash of the EBOConfigModule
   * @return _eboConfigModuleTypehash The typehash of the EBOConfigModule
   */
  function EBO_CONFIG_MODULE_TYPEHASH() external view returns (bytes32 _eboConfigModuleTypehash);

  /**
   * @notice Returns the typehash of the EBOCoreModule
   * @return _eboCoreModuleTypehash The typehash of the EBOCoreModule
   */
  function EBO_CORE_MODULE_TYPEHASH() external view returns (bytes32 _eboCoreModuleTypehash);

  /**
   * @notice Returns the typehash of the EBODisputeEscalationModule
   * @return _eboDisputeEscalationModuleTypehash The typehash of the EBODisputeEscalationModule
   */
  function EBO_DISPUTE_ESCALATION_MODULE_TYPEHASH() external view returns (bytes32 _eboDisputeEscalationModuleTypehash);

  /**
   * @notice Returns the maximum verifier cut
   * @return _maxVerifierCut The maximum verifier cut
   */
  function MAX_VERIFIER_CUT() external view returns (uint32 _maxVerifierCut);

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
   * @notice Returns the nonce of the current parameters snapshot
   * @return _eboParametersNonce The nonce of the current parameters snapshot
   */
  function eboParametersNonce() external view returns (uint256 _eboParametersNonce);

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
   * @notice Returns the address of the module with the given hash
   * @param _moduleHash The hash of the module
   * @return _module The address of the module
   */
  function modules(bytes32 _moduleHash) external view returns (address _module);

  /**
   * @notice Returns the total amount bonded by a user
   * @param _bonder The address of the bonder
   * @return _totalBonded The total amount bonded
   */
  function totalBonded(address _bonder) external view returns (uint256 _totalBonded);

  /**
   * @notice Returns the data of the proposal
   * @param _proposalId The ID of the proposal
   * @return _epoch The epoch of the proposal
   * @return _chainId The chain ID of the proposal
   * @return _blockNumber The block number of the proposed chain ID
   * @return _proposer The address of the proposer
   * @return _createdAt The creation time of the proposal
   * @return _nonce The nonce of the proposal and dispute parameters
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
      uint256 _nonce,
      ProposalStatus _status
    );

  /**
   * @notice Returns the parameters of the proposal and dispute for the given eboParametersNonce
   * @param _eboParametersNonce The eboParametersNonce
   * @return _proposalBond The bond of the proposal
   * @return _minThawingPeriod The minimum thawing period
   * @return _pledgeBondSize The bond size of the pledges
   * @return _escalationWindow The escalation window
   * @return _pledgeRefreshWindow The pledge refresh window
   * @return _pledgeCallMargin The pledge call margin
   * @return _maxNumberOfEscalations The max number of escalations
   * @return _escalationDeadline The escalation deadline
   * @return _disputeWindow The dispute window
   */
  function parametersSnapshots(uint256 _eboParametersNonce)
    external
    view
    returns (
      uint256 _proposalBond,
      uint256 _minThawingPeriod,
      uint256 _pledgeBondSize,
      uint256 _escalationWindow,
      uint256 _pledgeRefreshWindow,
      uint256 _pledgeCallMargin,
      uint256 _maxNumberOfEscalations,
      uint256 _escalationDeadline,
      uint256 _disputeWindow
    );

  /**
   * @notice Returns the amount of pledges of a user for a given dispute
   * @param _proposalId The ID of the proposal
   * @param _pledger The address of the pledger
   * @return _numPledges The number of pledges made by the pledger for the dispute
   */
  function pledgesForDispute(uint256 _proposalId, address _pledger) external view returns (uint256 _numPledges);

  /**
   * @notice Returns the amount of pledges of a user against a given dispute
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
   */
  function disputes(uint256 _proposalId)
    external
    view
    returns (address _disputer, uint256 _createdAt, uint256 _lastPledgeTimestamp);

  /**
   * @notice Returns the bond escalation data
   * @param _proposalId The ID of the dispute
   * @return _amountOfPledgesForDispute The amount of pledges in favor of the dispute
   * @return _amountOfPledgesAgainstDispute The amount of pledges against the dispute
   */
  function escalations(uint256 _proposalId)
    external
    view
    returns (uint256 _amountOfPledgesForDispute, uint256 _amountOfPledgesAgainstDispute);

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
