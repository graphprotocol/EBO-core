// SPDX-License-Identifier: GPL-3.0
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
   * @param Active Proposal active, not disputed
   * @param Disputed Proposal disputed
   * @param Escalated Escalation done. Resolution module active
   * @param DisputerWon Disputer won
   * @param DisputerLost Disputer Lost
   * @param NoResolution No resolution. Return funds
   * @param Finalized Finalized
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
   * @param disputeParameters The parameters of the dispute
   * @param status The status of the proposal
   */
  struct Proposal {
    uint256 epoch;
    string chainId;
    uint256 blockNumber;
    address proposer;
    uint256 createdAt;
    uint256 proposalBond;
    DisputeParameters disputeParameters;
    ProposalStatus status;
  }

  /**
   * @notice Contains the data of a dispute
   * @param disputer The address of the disputer
   * @param createdAt The creation timestamp of the dispute
   */
  struct Dispute {
    address disputer;
    uint256 createdAt;
  }

  /**
   * @notice Contains the parameters of a dispute
   * @param pledgeBondSize The size of the bond of the pledges
   * @param escalationWindow The window of time in which the  escalation can be done
   * @param tyingBuffer The buffer for the tying condition
   * @param maxNumberOfEscalations The maximum number of escalations
   * @param escalationDeadline The deadline for the  escalation
   * @param disputeWindow The window of time in which the dispute can be done
   */
  struct DisputeParameters {
    uint256 pledgeBondSize;
    uint256 escalationWindow;
    uint256 tyingBuffer;
    uint256 maxNumberOfEscalations;
    uint256 escalationDeadline;
    uint256 disputeWindow;
  }

  /**
   * @notice Contains the data of the result of an escalation. Is used by users to claim their pledges
   * @param rewardPerPledge  The reward amount per pledge
   * @param pledgeBondSize  The size of the bond of the pledges
   */
  struct EscalationResult {
    uint256 rewardPerPledge;
    uint256 pledgeBondSize;
  }

  /**
   * @notice Contains the data of the escalation
   * @param amountOfPledgesForDispute The amount of pledges made in favor of the dispute
   * @param amountOfPledgesAgainstDispute The amount of pledges made against the dispute
   */
  struct Escalation {
    uint256 amountOfPledgesForDispute;
    uint256 amountOfPledgesAgainstDispute;
  }

  /*///////////////////////////////////////////////////////////////
                              VARIABLES
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Returns the typehash of the ArbitrableModule
   * @return _arbitrableModuleTypehash The typehash of the ArbitrableModule
   */
  function ARBITRABLE_MODULE_TYPEHASH() external view returns (bytes32 _arbitrableModuleTypehash);

  /**
   * @notice Returns the typehash of the DisputeEscalationModule
   * @return _disputeEscalationModuleTypehash The typehash of the DisputeEscalationModule
   */
  function DISPUTE_ESCALATION_MODULE_TYPEHASH() external view returns (bytes32 _disputeEscalationModuleTypehash);

  /**
   * @notice Returns the typehash of the HorizonBondingModule
   * @return _horizonBondingModuleTypehash The typehash of the HorizonBondingModule
   */
  function HORIZON_BONDING_MODULE_TYPEHASH() external view returns (bytes32 _horizonBondingModuleTypehash);

  /**
   * @notice Returns the typehash of the EBOCoreModule
   * @return _eboCoreModuleTypehash The typehash of the EBOCoreModule
   */
  function EBO_CORE_MODULE_TYPEHASH() external view returns (bytes32 _eboCoreModuleTypehash);

  /**
   * @notice Returns the maximum verifier cut
   * @return _maxVerifierCut The maximum verifier cut
   */
  function MAX_VERIFIER_CUT() external view returns (uint32 _maxVerifierCut);

  /**
   * @notice Returns the maximum users to slash
   * @return _maxUsersToSlash The maximum users to slash
   */
  function MAX_USERS_TO_SLASH() external view returns (uint32 _maxUsersToSlash);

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
   * @notice Returns the parameters of the dispute
   * @return _pledgeBondSize The bond size of the pledges
   * @return _escalationWindow The escalation window
   * @return _tyingBuffer The tying buffer
   * @return _maxNumberOfEscalations The max number of escalations
   * @return _escalationDeadline The escalation deadline
   * @return _disputeWindow The dispute window
   */
  function disputeParameters()
    external
    view
    returns (
      uint256 _pledgeBondSize,
      uint256 _escalationWindow,
      uint256 _tyingBuffer,
      uint256 _maxNumberOfEscalations,
      uint256 _escalationDeadline,
      uint256 _disputeWindow
    );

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
   * @notice Returns the bond of the proposal
   * @return _proposalBond The bond of the proposal
   */
  function proposalBond() external view returns (uint256 _proposalBond);

  /**
   * @notice Returns the ID of the active proposal
   * @return _proposalId The ID of the active proposal
   */
  function proposalId() external view returns (uint256 _proposalId);

  /**
   * @notice Returns the minimum thawing period
   * @return _minThawingPeriod The minimum thawing period
   */
  function minThawingPeriod() external view returns (uint64 _minThawingPeriod);

  /**
   * @notice Returns the maximum users to check
   * @return _maxUsersToCheck The maximum users to check
   */
  function maxUsersToCheck() external view returns (uint128 _maxUsersToCheck);

  /**
   * @notice Returns the start epoch
   * @return _startEpoch The start epoch
   */
  function startEpoch() external view returns (uint256 _startEpoch);

  /**
   * @notice Returns the active proposal for the given epoch and chainId
   * @param _epoch The epoch
   * @param _encodedChainId The encoded chainId
   * @return _proposalId The ID of the active proposal
   */
  function activeProposal(uint256 _epoch, bytes32 _encodedChainId) external view returns (uint256 _proposalId);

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

  /**
   * @notice Returns the data of the proposal
   * @param _proposalId The ID of the proposal
   * @return _epoch The epoch of the proposal
   * @return _chainId The chain ID of the proposal
   * @return _blockNumber The block number of the proposed chain ID
   * @return _proposer The address of the proposer
   * @return _createdAt The creation time of the proposal
   * @return _proposalBond The bond of the proposal
   * @return _disputeParameters The parameters of the dispute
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
      uint256 _proposalBond,
      DisputeParameters memory _disputeParameters,
      ProposalStatus _status
    );

  /**
   * @notice The escalation result of a dispute
   * @param _proposalId The ID of the dispute
   * @return _rewardPerPledge The amount of token paid to each of the winning pledgers
   * @return _pledgeBondSize The size of the bond required for bond escalation
   */
  function escalationResults(uint256 _proposalId)
    external
    view
    returns (uint256 _rewardPerPledge, uint256 _pledgeBondSize);

  /**
   * @notice Returns the amount of pledges that a particular pledger has made for a given dispute.
   * @param _proposalId The id of the request to get the pledges for.
   * @param _pledger The address of the pledger to get the pledges for.
   * @return _numPledges The number of pledges made by the pledger for the dispute.
   */
  function pledgesForDispute(uint256 _proposalId, address _pledger) external view returns (uint256 _numPledges);

  /**
   * @notice Returns the amount of pledges that a particular pledger has made against a given dispute.
   * @param _proposalId The id of the request to get the pledges for.
   * @param _pledger The address of the pledger to get the pledges for.
   * @return _numPledges The number of pledges made by the pledger against the dispute.
   */
  function pledgesAgainstDispute(uint256 _proposalId, address _pledger) external view returns (uint256 _numPledges);

  /**
   * @notice Returns the total amount of tokens pledged for a given dispute
   * @param _proposalId The id of the request to get the pledges for.
   * @return _amount The total pledged tokens
   */
  function pledges(uint256 _proposalId) external view returns (uint256 _amount);

  /**
   * @notice Returns the data of the dispute
   * @param _proposalId The ID of the dispute
   * @return _disputer The address of the disputer
   * @return _createdAt The creation timestamp of the dispute
   */
  function disputes(uint256 _proposalId) external view returns (address _disputer, uint256 _createdAt);

  /**
   * @notice Returns the data of the bond escalation
   * @param _proposalId The ID of the dispute
   * @return _amountOfPledgesForDispute The amount of pledges made in favor of the dispute
   * @return _amountOfPledgesAgainstDispute The amount of pledges made against the dispute
   */
  function escalations(uint256 _proposalId)
    external
    view
    returns (uint256 _amountOfPledgesForDispute, uint256 _amountOfPledgesAgainstDispute);

  /**
   * @notice Returns the balance of the disputed proposal
   * @param _proposalId The ID of the proposal
   * @return _balance The balance of the dispute
   */
  function disputeBalances(uint256 _proposalId) external view returns (uint256 _balance);

  /**
   * @notice Returns true if the pledger has claimed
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
  function chainIdsAllowed(bytes32 _chainId) external view returns (bool _allowed);
}
