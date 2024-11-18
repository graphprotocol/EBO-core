// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {
  IAccessModule,
  IArbitrable,
  IEBOAccessModule,
  IHorizonAccountingExtension,
  IHorizonStaking,
  IOracle
} from 'interfaces/IEBOAccessModule.sol';

import {IModule, Module} from '@defi-wonderland/prophet-core/solidity/contracts/Module.sol';

contract EBOAccessModule is IEBOAccessModule, Module {
  /// @inheritdoc IEBOAccessModule
  IArbitrable public immutable ARBITRABLE;
  /// @inheritdoc IEBOAccessModule
  IHorizonStaking public horizonStaking;
  /// @inheritdoc IEBOAccessModule
  IHorizonAccountingExtension public horizonAccountingExtension;

  /**
   * @notice Constructor
   * @param _oracle The address of the Oracle
   * @param _arbitrable The address of the Arbitrable contract
   * @param _horizonAccountingExtension The address of the Horizon Accounting Extension contract
   */
  constructor(
    IOracle _oracle,
    IArbitrable _arbitrable,
    IHorizonAccountingExtension _horizonAccountingExtension
  ) Module(_oracle) {
    ARBITRABLE = _arbitrable;
    _setHorizonAccountingExtension(_horizonAccountingExtension);
  }

  /// @inheritdoc IAccessModule
  function decodeAccessControlParameters(bytes calldata _data)
    public
    pure
    returns (IAccessModule.AccessControlParameters memory _params)
  {
    _params = abi.decode(_data, (IAccessModule.AccessControlParameters));
  }

  /// @inheritdoc IAccessModule
  function hasAccess(bytes calldata _data) external view returns (bool _hasAccess) {
    IAccessModule.AccessControlParameters memory _params = decodeAccessControlParameters(_data);
    _hasAccess =
      horizonStaking.isAuthorized(_params.accessControl.user, address(horizonAccountingExtension), _params.sender);
  }

  /// @inheritdoc IEBOAccessModule
  function setHorizonAccountingExtension(IHorizonAccountingExtension _horizonAccountingExtension) external {
    ARBITRABLE.validateArbitrator(msg.sender);

    _setHorizonAccountingExtension(_horizonAccountingExtension);
  }

  /// @inheritdoc IModule
  function moduleName() external pure returns (string memory _moduleName) {
    _moduleName = 'EBOAccessModule';
  }

  /**
   * @notice Internal function to set the horizon accounting extension contract.
   * @dev It also updates the `horizonStaking` address.
   * @param _horizonAccountingExtension The new horizon accounting extension contract.
   */
  function _setHorizonAccountingExtension(IHorizonAccountingExtension _horizonAccountingExtension) internal {
    horizonAccountingExtension = _horizonAccountingExtension;

    // also update horizon staking address using the accounting extension view function
    horizonStaking = _horizonAccountingExtension.HORIZON_STAKING();

    emit HorizonAccountingExtensionSet(_horizonAccountingExtension);
  }
}
