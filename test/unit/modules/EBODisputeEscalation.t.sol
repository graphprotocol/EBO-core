// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EBODisputeEscalation, IEBODisputeEscalation} from 'contracts/modules/EBODisputeEscalation.sol';

import {EnumerableSet} from '@openzeppelin/contracts/utils/structs/EnumerableSet.sol';

import {IEBOStorage} from 'interfaces/common/IEBOStorage.sol';

import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

import {Helpers} from 'test/utils/Helpers.t.sol';

import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

/**
 * @title EBODisputeEscalation Unit tests
 */
contract EBODisputeEscalationTestSlash is Helpers {
  using EnumerableSet for EnumerableSet.AddressSet;

  /// Contracts
  EBODisputeEscalationForTest public eboDisputeEscalation;

  /// Events
  event EscalationRewardClaimed(
    uint256 indexed _proposalId, address indexed _pledger, uint256 _reward, uint256 _released
  );
  event PledgedForDispute(uint256 indexed _proposalId, address indexed _pledger, uint256 _amount);
  event PledgedAgainstDispute(uint256 indexed _proposalId, address indexed _pledger, uint256 _amount);

  /// Variables
  EnumerableSet.AddressSet internal _cleanPledgers;

  function setUp() public override {
    eboDisputeEscalation = new EBODisputeEscalationForTest();

    eboDisputeEscalation.setHorizonStakingForTest(IHorizonStaking(horizonStaking));
  }

  /**
   * @notice Test that the contract reverts when the escalation is not resolved
   * @param _proposalId The proposal ID
   * @param _usersToSlash The number of users to slash
   * @param _maxUsersToSlash The maximum number of users to slash
   */
  function test_RevertWhen_EscalationIsNotResolved(
    uint256 _proposalId,
    uint256 _usersToSlash,
    uint256 _maxUsersToSlash
  ) external {
    vm.expectRevert(abi.encodeWithSelector(IEBODisputeEscalation.EBODisputeEscalation_NoEscalationResult.selector));
    eboDisputeEscalation.slash(_proposalId, _usersToSlash, _maxUsersToSlash);
  }

  /**
   * @notice Test that slash is not called when the proposal status is NoResolution
   * @param _proposalId The proposal ID
   * @param _usersToSlash The number of users to slash
   * @param _maxUsersToSlash The maximum number of users to slash
   */
  function test_WhenCalledProposalStatusNoResolution(
    uint256 _proposalId,
    uint256 _usersToSlash,
    uint256 _maxUsersToSlash
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _usersToSlash = bound(_usersToSlash, 1, type(uint256).max);
    _maxUsersToSlash = bound(_maxUsersToSlash, 1, _usersToSlash);

    // Set the proposal status to NoResolution
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.NoResolution
    );
    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, 0, 0);

    vm.expectCall(horizonStaking, abi.encodeWithSelector(IHorizonStaking.slash.selector), 0);

    eboDisputeEscalation.slash(_proposalId, _usersToSlash, _maxUsersToSlash);
  }

  /**
   * @notice Test that slash is called when the proposal status is DisputerWon
   * @param _proposalId The proposal ID
   * @param _usersToSlash The number of users to slash
   * @param _maxUsersToSlash The maximum number of users to slash
   */
  function test_WhenCalledProposalStatusDisputerWon(
    uint256 _proposalId,
    uint256 _usersToSlash,
    uint256 _maxUsersToSlash,
    uint256 _bondSize,
    address[] memory _pledgers
  ) external {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _bondSize = bound(_bondSize, 1, type(uint32).max);

    // Set the reasonable bounds for the number pledgers
    _pledgers.length == bound(_pledgers.length, 4, type(uint16).max);

    // Clean the duplicate pledgers
    for (uint256 _i; _i < _pledgers.length; ++_i) {
      _cleanPledgers.add(_pledgers[_i]);
    }

    uint256 _cleanLength = _cleanPledgers.length();

    // Set the reasonable bounds for the number of max users to slash
    _usersToSlash = _cleanLength / 2;
    _maxUsersToSlash = bound(_maxUsersToSlash, type(uint16).max, type(uint32).max);

    // Create pledges for disputes
    _createPledgesDisputes(_proposalId, _cleanPledgers.values());

    // Set the proposal status to DisputerWon
    eboDisputeEscalation.setProposalForTest(
      _proposalId,
      0,
      '',
      0,
      address(0),
      0,
      0,
      IEBOStorage.DisputeParameters(0, 0, 0, 0, 0, 0),
      IEBOStorage.ProposalStatus.DisputerWon
    );
    eboDisputeEscalation.setEscalationResultsForTest(_proposalId, 0, _bondSize);

    // Mock the slash call
    for (uint256 _i; _i < _cleanLength; ++_i) {
      if (_i % 2 != 0) {
        _mockAndExpect(
          horizonStaking,
          abi.encodeWithSelector(
            IHorizonStaking.slash.selector, _cleanPledgers.at(_i), _bondSize, _bondSize, address(eboDisputeEscalation)
          ),
          abi.encode(true)
        );

        eboDisputeEscalation.setTotalBondedForTest(_cleanPledgers.at(_i), _bondSize);
      }
    }

    eboDisputeEscalation.slash(_proposalId, _usersToSlash, _maxUsersToSlash);
  }

  function test_WhenCalledProposalStatusDisputerLost() external {
    // It should slash for pledgers
  }

  /**
   * @notice Create pledges for disputes
   * @param _proposalId The proposal ID
   * @param _users The users
   */
  function _createPledgesDisputes(uint256 _proposalId, address[] memory _users) internal {
    for (uint256 _i; _i < _users.length; ++_i) {
      eboDisputeEscalation.setDisputePledgers(_proposalId, _users[_i]);

      // Set the pledges for disputes
      // If the user is even, then the user is for the dispute, else the user is against the dispute
      if (_i % 2 == 0) {
        eboDisputeEscalation.setPledgesForDisputeForTest(_proposalId, _users[_i], 1);
      } else {
        eboDisputeEscalation.setPledgesAgainstDisputeForTest(_proposalId, _users[_i], 1);
      }
    }
  }
}

contract EBODisputeEscalationForTest is EBODisputeEscalation, StorageHelper {}
