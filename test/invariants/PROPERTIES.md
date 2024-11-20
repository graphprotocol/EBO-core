# Properties

## Principles
Precondition for proposing/disputing: stake(token) and provision on Horizon staking contract

Prophet modules in use (some modified from the example repo):
- request: eboRequestCreator -> eboRequestModule
- response: bondedResponseModule
- dispute: bondedDisputeEscalationModule (claimEscalationReward tries to slash, if revert oog (too many users), then has new fn `slash()` is called)
- resolution: arbitratorModule + ArbitratorContract (receive resolution, then calls resolveDispute and tries to finalize)
- finality: eboFinalityModule (emit event and check if request created via eboRequestCreator)
- AccessControl: every external function is gated, for Horizon operators (ie `caller` is either msg.sender or msg.sender is authorized as
operator for `caller`)

## Properties & Invariants

| Id  | Properties                                                                                                                            | Type | Tested |
| --- | ------------------------------------------------------------------------------------------------------------------------------------- | ---- | ------ |
| 1   | requester can always create a request                                                                                                 |      | [ ]    |
| 2   | there can only be one active request per chainId/epoch at a time                                                                      |      | [ ]    |
| 3   | a proposer can always propose an answer before the deadline, if no response has been submitted                                        |      | [ ]    |
| 4   | a proposer can always propose an answer before the deadline, if previous response is disputted and has staked                         |      | [ ]    |
| 5   | a proposer or a disputer can escalate max MAX_ESCALATION times, each time creating a new tying buffer                                 |      | [ ]    |
| 6   | a disputer can always dispute a response before the finalisation, if no previous dispute has been made                                |      | [ ]    |
| 7   | a disputer can only escalate the first disputed response                                                                              |      | [ ]    |
| 8   | a pledger can only pledge for the correct side for an active dispure or resolution, during the tying buffer or before the deadline    |      | [ ]    |
| 9   | an arbitrator can always settle a dispute if it has not been finalised yet                                                            |      | [ ]    |
| 10  | an answer can only be finalized after the deadline                                                                                    |      | [ ]    |
| 11  | bonded token can never be used on behalf of someone else, unless allowed by the Horizon staking contract                              |      | [ ]    |
| 12  | each bonded amount can only be tied to one requestId                                                                                  |      | [ ]    |
| 13  | each disputeId and responseId can only be tied to one requestId                                                                       |      | [ ]    |

## Handler coverage

EBORequestCreator
| Function                                                               | Handler |
| ---------------------------------------------------------------------- | ------- |
| createRequest(uint256,string)                                          | []      |
| addChain(string)                                                       | []      |
| removeChain(string)                                                    | []      |
| setRequestModuleData(address,IEBORequestModule.RequestParameters)      | []      |
| setResponseModuleData(address,IBondedResponseModule.RequestParameters) | []      |
| setDisputeModuleData(address,IBondEscalationModule.RequestParameters)  | []      |
| setResolutionModuleData(address,IArbitratorModule.RequestParameters)   | []      |
| setFinalityModuleData(address)                                         | []      |
| setEpochManager(IEpochManager)                                         | []      |

EBORequestModule
| Function                                    | Handler |
| ------------------------------------------- | ------- |
| createRequest(bytes32,bytes,address)        | onlyOracle      |
| addEBORequestCreator(IEBORequestCreator)    | []      |
| removeEBORequestCreator(IEBORequestCreator) | []      |

BondedResponseModule
| Function                                                    | Handler |
| ----------------------------------------------------------- | ------- |
| propose(IOracle.Request,IOracle.Response,address)           | onlyOracle      |
| finalizeRequest(IOracle.Request,IOracle.Response,address)   | onlyOracle      |
| releaseUnutilizedResponse(IOracle.Request,IOracle.Response) | []      |

BondEscalationModule
| Function                                                                        | Handler |
| ------------------------------------------------------------------------------- | ------- |
| disputeResponse(IOracle.Request,IOracle.Response,IOracle.Dispute)               | onlyOracle      |
| onDisputeStatusChange(bytes32,IOracle.Request,IOracle.Response,IOracle.Dispute) | onlyOracle      |
| pledgeForDispute(IOracle.Request, IOracle.Dispute)                              | []      |
| pledgeAgainstDispute(IOracle.Request, IOracle.Dispute)                          | []      |
| settleBondEscalation(IOracle.Request,IOracle.Response,IOracle.Dispute)          | []      |

CouncilArbitrator
| Function                                                  | Handler |
| --------------------------------------------------------- | ------- |
| resolve(IOracle.Request,IOracle.Response,IOracle.Dispute) | onlyArbitratorModule      |
| arbitrateDispute(bytes32,IOracle.DisputeStatus)           | []      |

EBOFinalityModule
| Function                                                  | Handler |
| --------------------------------------------------------- | ------- |
| finalizeRequest(IOracle.Request,IOracle.Response,address) | onlyOracle      |
| amendEpoch(uint256,string[],uint256[])                    | []      |
| addEBORequestCreator(IEBORequestCreator)                  | []      |
| removeEBORequestCreator(IEBORequestCreator)               | []      |

HorizonAccountingExtension
| Function                                                                       | Handler |
| ------------------------------------------------------------------------------ | ------- |
| approveModule(address)                                                         | []      |
| revokeModule(address)                                                          | []      |
| pledge(address,IOracle.Request,IOracle.Dispute,IERC20,uint256)                 | []      |
| onSettleBondEscalation(IOracle.Request,IOracle.Dispute,IERC20,uint256,uint256) | []      |
| claimEscalationReward(bytes32,address)                                         | []      |
| pay(bytes32,address,address,IERC20,uint256)                                    | onlyAllowedModule      |
| bond(address,bytes32,IERC20,uint256)                                           | onlyAllowedModule      |
| bond(address,bytes32,IERC20,uint256,address)                                   | onlyAllowedModule      |
| release(address,bytes32,IERC20,uint256)                                        | onlyAllowedModule      |
| slash(bytes32,uint256,uint256)                                                 | []      |
| setMaxUsersToCheck(uint128)                                                    | []      |

Arbitrable
| Function                    | Handler |
| --------------------------- | ------- |
| setArbitrator(address)      | []      |
| setPendingCouncil(address)  | []      |
| confirmCouncil()            | []      |

Oracle
| Function                                                             | Handler |
| -------------------------------------------------------------------- | ------- |
| createRequest(Request,bytes32) external returns (bytes32)            | []      |
| createRequests(Request[],bytes32[]) external returns (bytes32[])     | []      |
| listRequestIds(uint256,uint256) external view returns (bytes32[])    | []      |
| proposeResponse(Request,Response) external returns (bytes32)         | []      |
| disputeResponse(Request,Response,Dispute) external returns (bytes32) | []      |
| escalateDispute(Request,Response,Dispute) external                   | []      |
| resolveDispute(Request,Response,Dispute) external                    | []      |
| finalize(Request,Response) external                                  | []      |




- Requester
    - Can always create a request
    - only one chainId/epoch can be requested at a time (a tuple can have second request if finalized without answer)

- Proposer
    - Can always send answer before the deadline if enough token to bound in Horizon staking contract AND if any previous response is disputed OR no response at all
    - Can escalate MAX ESCALATION times
    - Every escalation creates a new tying buffer for further escalation (even if past deadline)

- Disputer
    - Can always dispute if before finalisation/during dispute window, if enough token to bound in Horizon staking and not previously disputed
    - only first disputed response is escalated (others go to resolution)
    - Can escalate MAX ESCALATION times
    - every escalation creates a new tying buffer for further escalation (even if past deadline)

- Pledgers:
    - can pledge on any active dispute or resolution, during tying buffer/before deadline, if it’s that side’s turn
    - Can only pledge one pledge at a time (you can only surpass other team by one pledge at a time), first to tie then to out-pledge (always 2 ties by side)

- Protocol
    - finalise only after deadline
    - no possible way for a given actor to use another one’s bonded token (no bonding or pledging/claiming on behalf of someone else if not allowed in the Horison staking contract)
    - bonded amount only accessible by one requestId
    - disputeId and responseId can only be tied to a given requestId
    - arbitrator: can always settled a dispute if not finalised (can be a no resolution)


- disputer

wins → his money + proposer bonded amt
loose loose all
no resolution his money (when no pledging or max escalation on both side or other resolution module logic if only dispute module)

- pledger
wins → their money + enemy
no resolution -> their money

**winning determined by *pledgers* (b, c)**

bonded dispute goes to resolution if: escalateDispute or tie
