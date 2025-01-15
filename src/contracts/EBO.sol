// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IEBO} from 'interfaces/IEBO.sol';

import {EBOStorage} from 'contracts/common/EBOStorage.sol';

/**
 * @title EBO contract
 * @notice Contains all the EBO logic and delegates the calls to the respective modules
 */
abstract contract EBO is EBOStorage, IEBO {
  /**
   * @notice Perform a `delegatcall`
   * @param _typeHash The module typeHash identifier to delegate execution to
   */
  function _delegate(bytes32 _typeHash) internal {
    address _delegatee = modules[_typeHash];
    assembly {
      // Copy msg.data. We take full control of memory in this inline assembly
      // block because it will not return to Solidity code. We overwrite the
      // Solidity scratch pad at memory position 0.
      calldatacopy(0, 0, calldatasize())

      // Call the implementation.
      // out and outsize are 0 because we don't know the size yet.
      let result := delegatecall(gas(), _delegatee, 0, calldatasize(), 0, 0)

      // Copy the returned data.
      returndatacopy(0, 0, returndatasize())

      switch result
      // delegatecall returns 0 on error.
      case 0 { revert(0, returndatasize()) }
      default { return(0, returndatasize()) }
    }
  }
}
