// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import '../Setup.t.sol';
import {HandlerParent} from '../handlers/HandlerParent.t.sol';
import {IOracle} from '@defi-wonderland/prophet-core/solidity/contracts/Oracle.sol';

contract PropertySanityCheck is HandlerParent {
  /// @custom:property-id 0
  /// @custom:property Check if eboRequestCreator has the correct properties, including the ones set after its initial deployment
  function property_sanityCheck() external {
    assertEq(address(eboRequestCreator.ORACLE()), address(oracle), 'prop-0: wrong oracle address');

    assertEq(address(eboRequestCreator.ARBITRABLE()), address(arbitrable), 'prop-0: wrong arbitrable address');

    assertEq(eboRequestCreator.START_EPOCH(), START_EPOCH, 'prop-0: wrong start epoch');

    assertEq(address(eboRequestCreator.epochManager()), address(epochManager), 'prop-0: wrong epoch manager address');

    IOracle.Request memory initialRequestStored = eboRequestCreator.getRequestData();

    assertEq(
      initialRequestStored.requestModule, address(eboRequestModule), 'prop-0: wrong request module in initialRequest'
    );

    assertEq(
      initialRequestStored.responseModule,
      address(bondedResponseModule),
      'prop-0: wrong response module in initialRequest'
    );

    assertEq(
      initialRequestStored.disputeModule, address(bondEscalationModule), 'prop-0: wrong disputeModule in initialRequest'
    );

    assertEq(
      initialRequestStored.resolutionModule,
      address(arbitratorModule),
      'prop-0: wrong resolutionModule in initialRequest'
    );

    assertEq(
      initialRequestStored.finalityModule, address(eboFinalityModule), 'prop-0: wrong finalityModule in initialRequest'
    );

    assertEq(initialRequestStored.requester, address(eboRequestCreator), 'prop-0: wrong requester in initialRequest');

    assertEq(
      initialRequestStored.requestModuleData,
      abi.encode(
        IEBORequestModule.RequestParameters({
          epoch: START_EPOCH,
          chainId: 'mainnet',
          accountingExtension: IAccountingExtension(address(horizonAccountingExtension)),
          paymentAmount: PAYMENT_AMOUNT
        })
      ),
      'prop-0: wrong requestModuleData in initialRequest'
    );

    assertEq(
      initialRequestStored.responseModuleData,
      abi.encode(
        IBondedResponseModule.RequestParameters({
          accountingExtension: IAccountingExtension(address(horizonAccountingExtension)),
          bondToken: GRT,
          bondSize: RESPONSE_BOND_SIZE,
          deadline: RESPONSE_DEADLINE,
          disputeWindow: RESPONSE_DISPUTE_WINDOW
        })
      ),
      'prop-0: wrong responseModuleData module data in initialRequest'
    );

    assertEq(
      initialRequestStored.disputeModuleData,
      abi.encode(
        IBondEscalationModule.RequestParameters({
          accountingExtension: IBondEscalationAccounting(address(horizonAccountingExtension)),
          bondToken: GRT,
          bondSize: DISPUTE_BOND_SIZE,
          maxNumberOfEscalations: MAX_NB_ESCALATION,
          bondEscalationDeadline: DISPUTE_DEADLINE,
          tyingBuffer: TYING_BUFFER,
          disputeWindow: DISPUTE_DISPUTE_WINDOW
        })
      ),
      'prop-0: wrong disputeModuleData in initialRequest'
    );

    assertEq(
      initialRequestStored.resolutionModuleData,
      abi.encode(IArbitratorModule.RequestParameters({arbitrator: address(councilArbitrator)})),
      'prop-0: wrong resolutionModuleData in initialRequest'
    );

    assertEq(initialRequestStored.finalityModuleData, bytes(''), 'prop-0: wrong finality module data in initialRequest');

    assertEq(initialRequestStored.nonce, 0, 'prop-0: wrong nonce in initialRequest');
  }
}
