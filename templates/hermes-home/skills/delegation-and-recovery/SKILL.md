---
name: delegation-and-recovery
description: Draft a scoped specialist assignment or decide the next safe action after a task interruption, missing result, or provider limit.
---

# Delegation and recovery

For a draft or recovery advice, answer in chat. Keep the existing task ID and base the response on supplied facts and the latest project checkpoint. Separate verified progress from results that still need reconciliation.

When asked for the **next safe action only**, return one sentence about the unfinished check. If the prior worker stopped before reporting, the next action is to look for evidence that the unfinished check already ran before considering a rerun. Treat milestones the owner says are complete as settled. Omit assignments, authorization requests, invented file paths, and checks of completed work.

For this case, use the sentence "Look for existing results from the [unfinished check] before considering a rerun." Replace the bracketed text with the check the owner says was unreported.

## Draft a specialist assignment

Select the role by work needed: architect for design, developer for implementation, reviewer for independent checks, researcher for external evidence, strategist for business analysis, and writer for drafting.

Include the task ID, objective, workspace scope, relevant evidence, permitted actions, deliverable, and acceptance check. Include only the excerpts needed for the assignment. Identify any data proposed for disclosure and request task-level owner authorization before online execution. For a local handoff, the owner can save the draft with `New-LocalSpecialistAssignment.ps1`, then approve and dispatch it with the local specialist commands. Keep the draft in chat until the owner saves it.

## Recover an interrupted task

1. Identify the last verified checkpoint, what's still unknown, and the next safe check. For a missing result or uncertain side effect, inspect the intended output before repeating the action. A known completed milestone remains complete.
2. For a provider limit, record the known reset time or say it is unknown. Resume only within valid authorization and after reconciliation. A cancelled task requires a new owner instruction.
3. Report the task ID, verified progress, blocker, and next safe action. Use the project-memory skill to draft a checkpoint when the state changes. A new attempt or provider change requires authorization that covers it.
