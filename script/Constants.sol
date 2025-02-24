// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

// Chain IDs
string constant ETHEREUM_CHAIN_ID = '1';
string constant OPTIMISM_CHAIN_ID = '10';

// Arbitrum One
address constant ARBITRUM_MAINNET_GRAPH_TOKEN = 0x9623063377AD1B27544C965cCd7342f7EA7e88C7;
address constant ARBITRUM_MAINNET_HORIZON_STAKING = address(0x0);
address constant ARBITRUM_MAINNET_EPOCH_MANAGER = 0x5A843145c43d328B9bB7a4401d94918f131bB281;
address constant ARBITRUM_MAINNET_ARBITRATOR = address(0x100);
address constant ARBITRUM_MAINNET_COUNCIL = address(0x101);
uint256 constant ARBITRUM_MAINNET_START_EPOCH = 0;

// Arbitrum Sepolia
address constant ARBITRUM_SEPOLIA_GRAPH_TOKEN = 0x1A1af8B44fD59dd2bbEb456D1b7604c7bd340702;
address constant ARBITRUM_SEPOLIA_HORIZON_STAKING = 0x3F53F9f9a5d7F36dCC869f8D2F227499c411c0cf;
address constant ARBITRUM_SEPOLIA_EPOCH_MANAGER = 0x7975475801BEf845f10Ce7784DC69aB1e0344f11;
address constant ARBITRUM_SEPOLIA_ARBITRATOR = address(0x1);
address constant ARBITRUM_SEPOLIA_COUNCIL = address(0x2);
uint256 constant ARBITRUM_SEPOLIA_START_EPOCH = 0;

// Data
uint256 constant MIN_THAWING_PERIOD = 15 days;
uint256 constant ARBITRATOR_RESOLUTION_WINDOW = 7 days;
uint256 constant PROPOSAL_BOND_SIZE = 15e3 ether;
uint256 constant PLEDGE_BOND_SIZE = 15e3 ether;
uint256 constant PLEDGE_WINDOW = 2 days;
uint256 constant PLEDGE_REFRESH_WINDOW = 1 days;
uint256 constant PLEDGES_MARGIN = 1;
uint256 constant MAX_NUMBER_OF_PLEDGES = 4;
uint256 constant DISPUTE_WINDOW = 12 hours;
