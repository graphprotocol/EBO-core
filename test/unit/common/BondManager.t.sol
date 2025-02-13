// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BondManager, IBondManager} from 'contracts/common/BondManager.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

import {Helpers} from 'test/utils/Helpers.t.sol';
import {StorageHelper} from 'test/utils/StorageHelper.t.sol';

/**
 * @title BondManager Unit tests
 */
contract BondManagerUnit is Helpers {
  /// Contracts
  BondManagerForTest public bondManager;

  /// EOAs
  address public bonder;

  /// Variables
  IHorizonStaking.Provision internal _provisionData;

  function setUp() public override {
    bondManager = new BondManagerForTest();

    bonder = makeAddr('bonder');

    // Set up the contract storage
    bondManager.setHorizonStakingForTest(IHorizonStaking(horizonStaking));
  }

  /**
   * @notice Tests that _unbond reverts if the amount is greater than the total bonded tokens
   * @param _usersBondSize The amount of tokens bonded by the user
   * @param _amountToUnbound The amount of tokens to unbond
   */
  function test_UnbondRevertWhen_AmountIsGreaterThanUsersBondSize(
    uint256 _usersBondSize,
    uint256 _amountToUnbound
  ) external {
    _usersBondSize = bound(_usersBondSize, 1, type(uint256).max - 1);
    _amountToUnbound = bound(_amountToUnbound, _usersBondSize + 1, type(uint256).max);

    bondManager.setUsersBondSizeForTest(bonder, _usersBondSize);

    vm.expectRevert(abi.encodeWithSelector(IBondManager.BondManager_InsufficientBondedTokens.selector));
    bondManager.unbond(bonder, _amountToUnbound);
  }

  /**
   * @notice Tests that _unbond decreases the total bonded tokens
   * @param _usersBondSize The amount of tokens bonded
   * @param _amountToUnbound The amount of tokens to unbond
   */
  function test_UnbondWhenCalled(uint256 _usersBondSize, uint256 _amountToUnbound) external {
    _usersBondSize = bound(_usersBondSize, 1, type(uint256).max);
    _amountToUnbound = bound(_amountToUnbound, 1, _usersBondSize);

    bondManager.setUsersBondSizeForTest(bonder, _usersBondSize);

    bondManager.unbond(bonder, _amountToUnbound);

    assertEq(bondManager.usersBondSize(bonder), _usersBondSize - _amountToUnbound);
  }

  /**
   * @notice Tests that _bond reverts if the maxVerifierCut is invalid
   * @param _maxVerifierCut The max verifier cut
   */
  function test_BondRevertWhen_MaxVerifierCutIsInvalid(uint32 _maxVerifierCut) external {
    _maxVerifierCut = uint32(bound(_maxVerifierCut, 1, bondManager.MAX_VERIFIER_CUT()));

    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, bonder, address(bondManager)),
      abi.encode(_provisionData)
    );

    vm.expectRevert(abi.encodeWithSelector(IBondManager.BondManager_InvalidMaxVerifierCut.selector));
    bondManager.bond(bonder, 1);
  }

  /**
   * @notice Tests that _bond reverts if the thawingPeriod is invalid
   * @param _thawingPeriod The thawing period
   * @param _minThawingPeriod The minimum thawing period
   */
  function test_BondRevertWhen_ThawingPeriodIsInvalid(uint64 _thawingPeriod, uint64 _minThawingPeriod) external {
    _minThawingPeriod = uint64(bound(_minThawingPeriod, 1, type(uint64).max));
    _thawingPeriod = uint64(bound(_thawingPeriod, 0, _minThawingPeriod - 1));

    _provisionData = IHorizonStaking.Provision(0, 0, 0, bondManager.MAX_VERIFIER_CUT(), _thawingPeriod, 0, 0, 0);

    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, bonder, address(bondManager)),
      abi.encode(_provisionData)
    );

    bondManager.setParametersForTest(0, 0, _minThawingPeriod, 0, 0, 0, 0, 0, 0);

    vm.expectRevert(abi.encodeWithSelector(IBondManager.BondManager_InvalidThawingPeriod.selector));
    bondManager.bond(bonder, 1);
  }

  /**
   * @notice Tests that _bond reverts if the amount is greater than the available tokens
   * @param _tokens The amount of tokens in the provision
   * @param _tokensThawing The amount of tokens thawing in the provision
   * @param _amountToBond The amount of tokens to bond
   */
  function test_BondRevertWhen_AmountIsGreaterThanAvailable(
    uint256 _tokens,
    uint256 _tokensThawing,
    uint256 _amountToBond
  ) external {
    _tokens = bound(_tokens, 1, type(uint256).max - 1);
    _tokensThawing = bound(_tokensThawing, 0, _tokens - 1);
    _amountToBond = bound(_amountToBond, _tokens - _tokensThawing + 1, type(uint256).max);

    _provisionData = IHorizonStaking.Provision(_tokens, _tokensThawing, 0, bondManager.MAX_VERIFIER_CUT(), 0, 0, 0, 0);

    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, bonder, address(bondManager)),
      abi.encode(_provisionData)
    );

    vm.expectRevert(abi.encodeWithSelector(IBondManager.BondManager_InsufficientTokens.selector));
    bondManager.bond(bonder, _amountToBond);
  }

  /**
   * @notice Tests that _bond reverts if the total bonded tokens is greater than the available tokens
   * @param _tokens The amount of tokens in the provision
   * @param _tokensThawing The amount of tokens thawing in the provision
   * @param _amountToBond The amount of tokens to bond
   * @param _usersBondSize The amount of tokens bonded
   */
  function test_BondRevertWhen_UsersBondSizeIsGreaterThanAvailable(
    uint256 _tokens,
    uint256 _tokensThawing,
    uint256 _amountToBond,
    uint256 _usersBondSize
  ) external {
    _tokens = bound(_tokens, 1, type(uint128).max - 1);
    _tokensThawing = bound(_tokensThawing, 0, _tokens - 1);
    _amountToBond = bound(_amountToBond, 1, _tokens - _tokensThawing);
    _usersBondSize = bound(_usersBondSize, _tokens - _tokensThawing, type(uint128).max);

    _provisionData = IHorizonStaking.Provision(_tokens, _tokensThawing, 0, bondManager.MAX_VERIFIER_CUT(), 0, 0, 0, 0);

    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, bonder, address(bondManager)),
      abi.encode(_provisionData)
    );

    bondManager.setUsersBondSizeForTest(bonder, _usersBondSize);

    vm.expectRevert(abi.encodeWithSelector(IBondManager.BondManager_InsufficientBondedTokens.selector));
    bondManager.bond(bonder, _amountToBond);
  }

  /**
   * @notice Tests that _bond increases the total bonded tokens
   * @param _tokens The amount of tokens in the provision
   * @param _tokensThawing The amount of tokens thawing in the provision
   * @param _amountToBond The amount of tokens to bond
   */
  function test_BondWhenCalled(uint256 _tokens, uint256 _tokensThawing, uint256 _amountToBond) external {
    _tokens = bound(_tokens, 1, type(uint256).max - 1);
    _tokensThawing = bound(_tokensThawing, 0, _tokens - 1);
    _amountToBond = bound(_amountToBond, 1, _tokens - _tokensThawing);

    _provisionData = IHorizonStaking.Provision(_tokens, _tokensThawing, 0, bondManager.MAX_VERIFIER_CUT(), 0, 0, 0, 0);

    _mockAndExpect(
      horizonStaking,
      abi.encodeWithSelector(IHorizonStaking.getProvision.selector, bonder, address(bondManager)),
      abi.encode(_provisionData)
    );

    bondManager.bond(bonder, _amountToBond);

    assertEq(bondManager.usersBondSize(bonder), _amountToBond);
  }
}

contract BondManagerForTest is BondManager, StorageHelper {
  function unbond(address _bonder, uint256 _amount) external {
    _unbond(_bonder, _amount);
  }

  function bond(address _bonder, uint256 _amount) external {
    _bond(_bonder, _amount);
  }
}
