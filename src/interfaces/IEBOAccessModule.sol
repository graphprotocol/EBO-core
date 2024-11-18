// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IOracle} from '@defi-wonderland/prophet-core/solidity/interfaces/IOracle.sol';
import {IAccessModule} from '@defi-wonderland/prophet-core/solidity/interfaces/modules/access/IAccessModule.sol';

import {IHorizonAccountingExtension} from 'interfaces/IHorizonAccountingExtension.sol';

import {IHorizonStaking} from 'interfaces/external/IHorizonStaking.sol';

import {IArbitrable} from 'interfaces/IArbitrable.sol';

interface IEBOAccessModule is IAccessModule {
  /*///////////////////////////////////////////////////////////////
                            EVENTS
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Emitted when the Horizon Accounting Extension contract is set
   * @param _horizonAccountingExtension The new Horizon Accounting Extension contract
   */
  event HorizonAccountingExtensionSet(IHorizonAccountingExtension indexed _horizonAccountingExtension);

  /*///////////////////////////////////////////////////////////////
                            VARIABLES
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice The Arbitrable contract
   * @return _arbitrable The Arbitrable contract
   */
  function ARBITRABLE() external view returns (IArbitrable _arbitrable);

  /**
   * @notice The Horizon Accounting Extension contract
   * @return _horizonAccountingExtension The Horizon Accounting Extension contract
   */
  function horizonAccountingExtension() external view returns (IHorizonAccountingExtension _horizonAccountingExtension);

  /**
   * @notice The Horizon Staking contract
   * @return _horizonStaking The Horizon Staking contract
   */
  function horizonStaking() external view returns (IHorizonStaking _horizonStaking);

  /*///////////////////////////////////////////////////////////////
                            LOGIC
  //////////////////////////////////////////////////////////////*/

  /**
   * @notice Sets the Horizon Accounting Extension contract
   * @param _horizonAccountingExtension The new Horizon Accounting Extension contract
   */
  function setHorizonAccountingExtension(IHorizonAccountingExtension _horizonAccountingExtension) external;
}
