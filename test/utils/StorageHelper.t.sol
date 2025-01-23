// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EBOStorage, IERC20, IHorizonStaking} from 'contracts/common/EBOStorage.sol';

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
   * @notice Sets the proposal bond
   *
   * @param _proposalBond The proposal bond
   */
  function setProposalBondForTest(uint256 _proposalBond) external {
    proposalBond = _proposalBond;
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
   * @notice Sets the dispute parameters
   *
   * @param _pledgeBondSize The pledges bond size
   * @param _escalationWindow The escalation window
   * @param _tyingBuffer The tying buffer
   * @param _maxNumberOfEscalations The max number of escalations
   * @param _escalationDeadline The escalation deadline
   * @param _disputeWindow The dispute window
   */
  function setDisputeParametersForTest(
    uint256 _pledgeBondSize,
    uint256 _escalationWindow,
    uint256 _tyingBuffer,
    uint256 _maxNumberOfEscalations,
    uint256 _escalationDeadline,
    uint256 _disputeWindow
  ) external {
    disputeParameters = DisputeParameters({
      pledgeBondSize: _pledgeBondSize,
      escalationWindow: _escalationWindow,
      tyingBuffer: _tyingBuffer,
      maxNumberOfEscalations: _maxNumberOfEscalations,
      escalationDeadline: _escalationDeadline,
      disputeWindow: _disputeWindow
    });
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

  /**
   * @notice Sets the proposal
   *
   * @param _proposalId The proposal ID
   * @param _epoch The epoch
   * @param _chainId The chain ID
   * @param _value The value
   * @param _proposer The proposer
   * @param _createdAt The created at
   * @param _proposalBond The proposal bond
   * @param _disputeParameters The dispute parameters
   * @param _status The status
   */
  function setProposalForTest(
    uint256 _proposalId,
    uint256 _epoch,
    string memory _chainId,
    uint256 _value,
    address _proposer,
    uint256 _createdAt,
    uint256 _proposalBond,
    DisputeParameters memory _disputeParameters,
    ProposalStatus _status
  ) external {
    proposals[_proposalId] = Proposal({
      epoch: _epoch,
      chainId: _chainId,
      value: _value,
      proposer: _proposer,
      createdAt: _createdAt,
      proposalBond: _proposalBond,
      disputeParameters: _disputeParameters,
      status: _status
    });
  }

  /**
   * @notice Sets the escalation results
   *
   * @param _proposalId The proposal ID
   * @param _amountPerPledge The amount per pledge
   * @param _pledgeBondSize The pledges bond size
   */
  function setEscalationResultsForTest(uint256 _proposalId, uint256 _amountPerPledge, uint256 _pledgeBondSize) external {
    escalationResults[_proposalId] =
      EscalationResult({amountPerPledge: _amountPerPledge, pledgeBondSize: _pledgeBondSize, resolved: true});
  }

  /**
   * @notice Sets the pledges for dispute
   *
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledges The pledges
   */
  function setPledgesForDisputeForTest(uint256 _proposalId, address _pledger, uint256 _pledges) external {
    pledgesForDispute[_proposalId][_pledger] = _pledges;
  }

  /**
   * @notice Sets the pledges against dispute
   *
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   * @param _pledges The pledges
   */
  function setPledgesAgainstDisputeForTest(uint256 _proposalId, address _pledger, uint256 _pledges) external {
    pledgesAgainstDispute[_proposalId][_pledger] = _pledges;
  }

  /**
   * @notice Sets the pledges
   *
   * @param _proposalId The proposal ID
   * @param _amount The amount of the tokens pledged
   */
  function setPledgesForTest(uint256 _proposalId, uint256 _amount) external {
    pledges[_proposalId] = _amount;
  }

  /**
   * @notice Sets the dispute
   *
   * @param _proposalId The proposal ID
   * @param _disputer The disputer
   * @param _createdAt The created at
   */
  function setDisputeForTest(uint256 _proposalId, address _disputer, uint256 _createdAt) external {
    disputes[_proposalId] = Dispute({disputer: _disputer, createdAt: _createdAt});
  }

  /**
   * @notice Sets the  escalation
   *
   * @param _proposalId The proposal ID
   * @param _amountOfPledgesForDispute The amount of pledges for dispute
   * @param _amountOfPledgesAgainstDispute The amount of pledges against dispute
   */
  function setEscalationForTest(
    uint256 _proposalId,
    uint256 _amountOfPledgesForDispute,
    uint256 _amountOfPledgesAgainstDispute
  ) external {
    escalations[_proposalId] = Escalation({
      amountOfPledgesForDispute: _amountOfPledgesForDispute,
      amountOfPledgesAgainstDispute: _amountOfPledgesAgainstDispute
    });
  }

  /**
   * @notice Sets the dispute parameters
   *
   * @param _proposalId The proposal ID
   * @param _pledger The pledger
   */
  function setDisputePledgers(uint256 _proposalId, address _pledger) external {
    _disputePledgers[_proposalId].add(_pledger);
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

  function setDisputeBalancesForTest(uint256 _proposalId, uint256 _amount) external {
    disputeBalances[_proposalId] = _amount;
  }
}
