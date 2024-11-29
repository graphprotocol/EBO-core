// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IERC20} from '@openzeppelin/contracts/token/ERC20/IERC20.sol';
import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

contract MockHorizonStaking {
  IERC20 public immutable GRT;
  mapping(address => mapping(address => IHorizonStaking.Provision)) public provisions;
  mapping(address => uint256) public stakes;

  constructor(IERC20 _grt) {
    GRT = _grt;
  }

  function getProvision(
    address _serviceProvider,
    address _verifier
  ) external view returns (IHorizonStaking.Provision memory) {
    return provisions[_serviceProvider][_verifier];
  }

  function provision(
    address _serviceProvider,
    address _verifier,
    uint256 _tokens,
    uint32 _maxVerifierCut,
    uint64 _thawingPeriod
  ) external {
    IHorizonStaking.Provision storage prov = provisions[_serviceProvider][_verifier];

    provisions[_serviceProvider][_verifier] = IHorizonStaking.Provision({
      tokens: prov.tokens + _tokens,
      tokensThawing: 0,
      sharesThawing: 0,
      maxVerifierCut: _maxVerifierCut,
      thawingPeriod: _thawingPeriod,
      createdAt: uint64(block.timestamp),
      maxVerifierCutPending: 0,
      thawingPeriodPending: 0
    });

    stakes[_serviceProvider] -= _tokens;
  }

  function thaw(address _serviceProvider, address _verifier, uint256 tokens) external {
    provisions[_serviceProvider][_verifier].tokensThawing += tokens;
  }

  function stake(uint256 _amount) external {
    stakes[msg.sender] += _amount;
    GRT.transferFrom(msg.sender, address(this), _amount);
  }

  function slash(address _serviceProvider, uint256 _tokens, uint256 _tokensVerifier, address _verifier) external {
    provisions[_serviceProvider][_verifier].tokensThawing -= _tokens;
    GRT.transfer(_verifier, _tokensVerifier);
  }
}
