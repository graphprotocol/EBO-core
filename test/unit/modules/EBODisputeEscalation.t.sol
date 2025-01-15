// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EBODisputeEscalation, IEBODisputeEscalation} from 'contracts/modules/EBODisputeEscalation.sol';

import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

import {Helpers} from 'test/utils/Helpers.t.sol';

import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

/**
 * @title EBODisputeEscalation Unit tests
 */
contract EBODisputeEscalationTestSlash is Helpers {
  /// Contracts
  EBODisputeEscalationForTest public eboDisputeEscalation;

  /// Events
  event EscalationRewardClaimed(
    uint256 indexed _proposalId, address indexed _pledger, uint256 _reward, uint256 _released
  );
  event PledgedForDispute(uint256 indexed _proposalId, address indexed _pledger, uint256 _amount);
  event PledgedAgainstDispute(uint256 indexed _proposalId, address indexed _pledger, uint256 _amount);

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

  function test_WhenCalled(uint256 _proposalId, uint256 _usersToSlash, uint256 _maxUsersToSlash) external {
    // It should slash users
  }
}

contract EBODisputeEscalationForTest is EBODisputeEscalation, StorageHelper {}
