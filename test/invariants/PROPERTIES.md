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

**winning determined by *pledger*s (b, c)**

bonded dispute goes to resolution if: escalateDispute or tie

## Properties & Invariants

| Id | Properties                                        | Type       |
|----|---------------------------------------------------|------------|

## Handler coverage
