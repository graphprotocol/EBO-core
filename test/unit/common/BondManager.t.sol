// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BondManager, IBondManager} from 'contracts/common/BondManager.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

import {Helpers} from 'test/utils/Helpers.t.sol';
import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

contract BondManagerForTest is BondManager, StorageHelper {
  function bondForTest(address _bonder, uint256 _proposalId, uint256 _amount) external {
    _bond(_bonder, _proposalId, _amount);
  }

  function unbondForTest(address _bonder, uint256 _amount) external {
    _unbond(_bonder, _amount);
  }

  function horizonBondForTest(address _bonder, uint256 _amount) external {
    _horizonBond(_bonder, _amount);
  }

  function releaseForTest(address _bonder, uint256 _proposalId, uint256 _amount) external {
    _release(_bonder, _proposalId, _amount);
  }

  function payForTest(uint256 _proposalId, address _payer, address _receiver, uint256 _amount) external {
    _pay(_proposalId, _payer, _receiver, _amount);
  }
}

/**
 * @title BondManager Unit tests
 */
contract BondManager_Unit_BaseTest is Helpers {
  /// Contracts
  BondManagerForTest public bondManager;

  /// EOAs
  address public bonder;

  /// Events
  event Bonded(uint256 indexed _proposalId, address indexed _bonder, uint256 _amount);
  event Released(uint256 indexed _proposalId, address indexed _bonder, uint256 _amount);
  event Paid(uint256 indexed _proposalId, address indexed _receiver, address indexed _payer, uint256 _amount);

  function setUp() public override {
    bondManager = new BondManagerForTest();

    bonder = makeAddr('bonder');

    // Set up the contract storage
    bondManager.setHorizonStakingForTest(IHorizonStaking(horizonStaking));
  }
}

contract BondManager_Unit_BondTest is BondManager_Unit_BaseTest {
  /**
   * @notice Tests that _bond increases the total bonded tokens
   * @dev The logic inside _bondHorizon is mocked because is going to be tested in another test
   * @param _proposalId The ID of the proposal
   * @param _tokens The amount of tokens in the provision
   * @param _amountToBond The amount of tokens to bond
   * @param _minThawingPeriod The minimum thawing period
   */
  function test_increasesTotalBondedTokens(
    uint256 _proposalId,
    uint256 _tokens,
    uint256 _amountToBond,
    uint64 _minThawingPeriod
  ) public {
    _tokens = bound(_tokens, 1, type(uint256).max - 1);
    _amountToBond = bound(_amountToBond, 1, _tokens);

    bondManager.setMinThawingPeriodForTest(_minThawingPeriod);

    IHorizonStaking.Provision memory _provision =
      IHorizonStaking.Provision(_tokens, 0, 0, bondManager.MAX_VERIFIER_CUT(), _minThawingPeriod, 0, 0, 0);

    vm.mockCall(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, bonder, address(bondManager)),
      abi.encode(_provision)
    );

    bondManager.bondForTest(bonder, _proposalId, _amountToBond);

    assertEq(bondManager.totalBonded(bonder), _amountToBond);
  }

  /**
   * @notice Tests that _bond emits a Bonded event
   * @dev The logic inside _bondHorizon is mocked because is going to be tested in another test
   * @param _proposalId The ID of the proposal
   * @param _tokens The amount of tokens in the provision
   * @param _amountToBond The amount of tokens to bond
   * @param _minThawingPeriod The minimum thawing period
   */
  function test_emitsBondedEvent(
    uint256 _proposalId,
    uint256 _tokens,
    uint256 _amountToBond,
    uint64 _minThawingPeriod
  ) public {
    _tokens = bound(_tokens, 1, type(uint256).max - 1);
    _amountToBond = bound(_amountToBond, 1, _tokens);

    bondManager.setMinThawingPeriodForTest(_minThawingPeriod);

    IHorizonStaking.Provision memory _provision =
      IHorizonStaking.Provision(_tokens, 0, 0, bondManager.MAX_VERIFIER_CUT(), _minThawingPeriod, 0, 0, 0);

    vm.mockCall(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, bonder, address(bondManager)),
      abi.encode(_provision)
    );

    vm.expectEmit();
    emit Bonded(_proposalId, bonder, _amountToBond);
    bondManager.bondForTest(bonder, _proposalId, _amountToBond);
  }
}

contract BondManager_Unit_UnbondTest is BondManager_Unit_BaseTest {
  /**
   * @notice Tests that _unbond reverts if the amount is greater than the total bonded tokens
   * @param _totalBonded The amount of tokens bonded
   * @param _amountToUnbound The amount of tokens to unbond
   */
  function test_revertsIfAmountGreaterThanTotalBondedTokens(uint256 _totalBonded, uint256 _amountToUnbound) public {
    _totalBonded = bound(_totalBonded, 1, type(uint256).max - 1);
    _amountToUnbound = bound(_amountToUnbound, _totalBonded + 1, type(uint256).max);

    bondManager.setTotalBondedForTest(bonder, _totalBonded);

    vm.expectRevert(abi.encodeWithSelector(IBondManager.BondManager_InsufficientBondedTokens.selector));
    bondManager.unbondForTest(bonder, _amountToUnbound);
  }

  /**
   * @notice Tests that _unbond decreases the total bonded tokens
   * @param _totalBonded The amount of tokens bonded
   * @param _amountToUnbound The amount of tokens to unbond
   */
  function test_decreasesTotalBondedTokens(uint256 _totalBonded, uint256 _amountToUnbound) public {
    _totalBonded = bound(_totalBonded, 1, type(uint256).max);
    _amountToUnbound = bound(_amountToUnbound, 1, _totalBonded);

    bondManager.setTotalBondedForTest(bonder, _totalBonded);

    bondManager.unbondForTest(bonder, _amountToUnbound);

    assertEq(bondManager.totalBonded(bonder), _totalBonded - _amountToUnbound);
  }
}

contract BondManager_Unit_HorizonBondForTest is BondManager_Unit_BaseTest {
  IHorizonStaking.Provision internal _provisionData;

  /**
   * @notice Tests that _horizonBond reverts if the maxVerifierCut is invalid
   * @param _maxVerifierCut The max verifier cut
   */
  function test_revertIfInvalidMaxVerifierCut(uint32 _maxVerifierCut) public {
    _maxVerifierCut = uint32(bound(_maxVerifierCut, 1, bondManager.MAX_VERIFIER_CUT()));

    vm.mockCall(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, bonder, address(bondManager)),
      abi.encode(_provisionData)
    );

    vm.expectRevert(abi.encodeWithSelector(IBondManager.BondManager_InvalidMaxVerifierCut.selector));
    bondManager.horizonBondForTest(bonder, 1);
  }

  /**
   * @notice Tests that _horizonBond reverts if the thawingPeriod is invalid
   * @param _thawingPeriod The thawing period
   * @param _minThawingPeriod The minimum thawing period
   */
  function test_revertIfInvalidThawingPeriod(uint64 _thawingPeriod, uint64 _minThawingPeriod) public {
    _minThawingPeriod = uint64(bound(_minThawingPeriod, 1, type(uint64).max));
    _thawingPeriod = uint64(bound(_thawingPeriod, 0, _minThawingPeriod - 1));

    _provisionData = IHorizonStaking.Provision(0, 0, 0, bondManager.MAX_VERIFIER_CUT(), _thawingPeriod, 0, 0, 0);

    vm.mockCall(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, bonder, address(bondManager)),
      abi.encode(_provisionData)
    );

    bondManager.setMinThawingPeriodForTest(_minThawingPeriod);

    vm.expectRevert(abi.encodeWithSelector(IBondManager.BondManager_InvalidThawingPeriod.selector));
    bondManager.horizonBondForTest(bonder, 1);
  }

  /**
   * @notice Tests that _horizonBond reverts if the amount is greater than the available tokens
   * @param _tokens The amount of tokens in the provision
   * @param _tokensThawing The amount of tokens thawing in the provision
   * @param _amountToBond The amount of tokens to bond
   */
  function test_revertIfAmountGreaterThanAvailableTokens(
    uint256 _tokens,
    uint256 _tokensThawing,
    uint256 _amountToBond
  ) public {
    _tokens = bound(_tokens, 1, type(uint256).max - 1);
    _tokensThawing = bound(_tokensThawing, 0, _tokens - 1);
    _amountToBond = bound(_amountToBond, _tokens - _tokensThawing + 1, type(uint256).max);

    _provisionData = IHorizonStaking.Provision(_tokens, _tokensThawing, 0, bondManager.MAX_VERIFIER_CUT(), 0, 0, 0, 0);

    vm.mockCall(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, bonder, address(bondManager)),
      abi.encode(_provisionData)
    );

    vm.expectRevert(abi.encodeWithSelector(IBondManager.BondManager_InsufficientTokens.selector));
    bondManager.horizonBondForTest(bonder, _amountToBond);
  }

  function test_revertIfTotalBondedGreaterThanAvailableTokens(
    uint256 _tokens,
    uint256 _tokensThawing,
    uint256 _amountToBond,
    uint256 _totalBonded
  ) public {
    _tokens = bound(_tokens, 1, type(uint128).max - 1);
    _tokensThawing = bound(_tokensThawing, 0, _tokens - 1);
    _amountToBond = bound(_amountToBond, 1, _tokens - _tokensThawing);
    _totalBonded = bound(_totalBonded, _tokens - _tokensThawing, type(uint128).max);

    _provisionData = IHorizonStaking.Provision(_tokens, _tokensThawing, 0, bondManager.MAX_VERIFIER_CUT(), 0, 0, 0, 0);

    vm.mockCall(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, bonder, address(bondManager)),
      abi.encode(_provisionData)
    );

    bondManager.setTotalBondedForTest(bonder, _totalBonded);

    vm.expectRevert(abi.encodeWithSelector(IBondManager.BondManager_InsufficientBondedTokens.selector));
    bondManager.horizonBondForTest(bonder, _amountToBond);
  }

  /**
   * @notice Tests that _horizonBond increases the total bonded tokens
   * @param _tokens The amount of tokens in the provision
   * @param _tokensThawing The amount of tokens thawing in the provision
   * @param _amountToBond The amount of tokens to bond
   */
  function test_increasesTotalBondedTokens(uint256 _tokens, uint256 _tokensThawing, uint256 _amountToBond) public {
    _tokens = bound(_tokens, 1, type(uint256).max - 1);
    _tokensThawing = bound(_tokensThawing, 0, _tokens - 1);
    _amountToBond = bound(_amountToBond, 1, _tokens - _tokensThawing);

    _provisionData = IHorizonStaking.Provision(_tokens, _tokensThawing, 0, bondManager.MAX_VERIFIER_CUT(), 0, 0, 0, 0);

    vm.mockCall(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, bonder, address(bondManager)),
      abi.encode(_provisionData)
    );

    bondManager.horizonBondForTest(bonder, _amountToBond);

    assertEq(bondManager.totalBonded(bonder), _amountToBond);
  }
}

contract BondManager_Unit_ReleaseForTest is BondManager_Unit_BaseTest {
  /**
   * @notice Tests that _release decreases the total bonded tokens
   * @dev The logic inside _unbond is mocked because is going to be tested in another test
   * @param _totalBonded The amount of tokens bonded
   * @param _bondedForProposal The amount of tokens bonded for the proposal
   * @param _amountToRelease The amount of tokens to release
   * @param _proposalId The ID of the proposal
   */
  function test_decreasesTotalBondedTokens(
    uint256 _totalBonded,
    uint256 _bondedForProposal,
    uint256 _amountToRelease,
    uint256 _proposalId
  ) public {
    _totalBonded = bound(_totalBonded, 1, type(uint256).max);
    _bondedForProposal = _totalBonded;
    _amountToRelease = bound(_amountToRelease, 1, _totalBonded);
    _proposalId = bound(_proposalId, 1, type(uint256).max);

    bondManager.setTotalBondedForTest(bonder, _totalBonded);
    bondManager.setBondedForProposalForTest(bonder, _proposalId, _bondedForProposal);

    bondManager.releaseForTest(bonder, _proposalId, _amountToRelease);

    assertEq(bondManager.totalBonded(bonder), _totalBonded - _amountToRelease);
    assertEq(bondManager.bondedForProposal(bonder, _proposalId), _bondedForProposal - _amountToRelease);
  }

  /**
   * @notice Tests that _release emits a Released event
   * @dev The logic inside _unbond is mocked because is going to be tested in another test
   * @param _totalBonded The amount of tokens bonded
   * @param _bondedForProposal The amount of tokens bonded for the proposal
   * @param _amountToRelease The amount of tokens to release
   * @param _proposalId The ID of the proposal
   */
  function test_emitsReleasedEvent(
    uint256 _totalBonded,
    uint256 _bondedForProposal,
    uint256 _amountToRelease,
    uint256 _proposalId
  ) public {
    _totalBonded = bound(_totalBonded, 1, type(uint256).max);
    _bondedForProposal = _totalBonded;
    _amountToRelease = bound(_amountToRelease, 1, _totalBonded);
    _proposalId = bound(_proposalId, 1, type(uint256).max);

    bondManager.setTotalBondedForTest(bonder, _totalBonded);
    bondManager.setBondedForProposalForTest(bonder, _proposalId, _bondedForProposal);

    vm.expectEmit();
    emit Released(_proposalId, bonder, _amountToRelease);
    bondManager.releaseForTest(bonder, _proposalId, _amountToRelease);
  }
}

contract BondManager_Unit_PayForTest is BondManager_Unit_BaseTest {
  /**
   * @notice Tests that _pay decreases the bonded tokens for the proposal
   * @dev The logic inside _unbond is mocked because is going to be tested in another test
   * @param _totalBonded The amount of tokens bonded
   * @param _bondedForProposal The amount of tokens bonded for the proposal
   * @param _proposalId The ID of the proposal
   * @param _payer The address of the payer
   * @param _receiver The address of the receiver
   * @param _amount The amount of tokens to pay
   */
  function test_decreasesBondedTokensForProposal(
    uint256 _totalBonded,
    uint256 _bondedForProposal,
    uint256 _proposalId,
    address _payer,
    address _receiver,
    uint256 _amount
  ) public {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _totalBonded = bound(_bondedForProposal, 1, type(uint256).max);
    _bondedForProposal = _totalBonded;
    _amount = bound(_amount, 1, _bondedForProposal);

    bondManager.setTotalBondedForTest(_payer, _totalBonded);
    bondManager.setBondedForProposalForTest(_payer, _proposalId, _bondedForProposal);

    vm.mockCall(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.slash.selector, _payer, _amount, _amount, _receiver),
      abi.encode(true)
    );

    bondManager.payForTest(_proposalId, _payer, _receiver, _amount);

    assertEq(bondManager.totalBonded(_payer), _totalBonded - _amount);
    assertEq(bondManager.bondedForProposal(_payer, _proposalId), _bondedForProposal - _amount);
  }
  /**
   * @notice Tests that _pay emits a Paid event
   * @dev The logic inside _unbond is mocked because is going to be tested in another test
   * @param _totalBonded The amount of tokens bonded
   * @param _bondedForProposal The amount of tokens bonded for the proposal
   * @param _proposalId The ID of the proposal
   * @param _payer The address of the payer
   * @param _receiver The address of the receiver
   * @param _amount The amount of tokens to pay
   */

  function test_emitsPaidEvent(
    uint256 _totalBonded,
    uint256 _bondedForProposal,
    uint256 _proposalId,
    address _payer,
    address _receiver,
    uint256 _amount
  ) public {
    _proposalId = bound(_proposalId, 1, type(uint256).max);
    _totalBonded = bound(_bondedForProposal, 1, type(uint256).max);
    _bondedForProposal = _totalBonded;
    _amount = bound(_amount, 1, _bondedForProposal);

    bondManager.setTotalBondedForTest(_payer, _totalBonded);
    bondManager.setBondedForProposalForTest(_payer, _proposalId, _bondedForProposal);

    vm.mockCall(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.slash.selector, _payer, _amount, _amount, _receiver),
      abi.encode(true)
    );

    vm.expectEmit();
    emit Paid(_proposalId, _receiver, _payer, _amount);
    bondManager.payForTest(_proposalId, _payer, _receiver, _amount);
  }
}
