---
name: task-management
description: Decide when project work needs a durable task, reuse its task ID, and define scope, acceptance criteria, dependencies, blockers, and the next milestone.
---

# Task management

## Draft an update from facts the owner supplies

If the owner provides a task ID, progress, and a remaining action, write the draft immediately and stop. Use the given ID even in a fresh chat with no project records loaded. For this draft, you do not need to confirm the workspace, look up the task, call any tool, or ask for the ID again.

- Task: the ID from the request
- Progress: begin with "Owner reports" and state the result supplied by the owner
- Next action: the remaining action
- Save status: draft only

Use the lookup workflow below only when the owner asks about existing records or the draft requires a fact they did not supply. A session todo list cannot establish whether a durable project task exists.

## Work from existing records

Use the active task records supplied by the project launcher. Identify the matching task by ID, objective and workspace. If several records could match, ask which to use. Preserve the existing ID across sessions and attempts. If the records are missing and needed, request the relevant record or ask the owner to relaunch with the project path.

## Choose where to track it

- Use the session todo list for steps that can be completed in this chat.
- Draft a durable project task for substantial changes, work with dependencies or multiple milestones, delegated work, or anything that must survive a restart.
- Use the project-memory skill when the request is to recover or save a checkpoint. A todo item has no durable task ID. Only report a new durable ID after the checkpoint command returns it.

## Define the task

Keep the objective and approved scope specific. State an observable acceptance criterion, dependencies that change execution order, and the next safe action. Distinguish a proposed scope change from an approved one. Do not treat task creation as authority for online execution or external changes.

At a meaningful milestone, report verified progress, evidence, remaining work and blockers. If a dependency is missing, state what must change and which work can continue. If work was interrupted, reconcile the last recorded checkpoint with current evidence before retrying. Mark an outcome complete only after checking its acceptance criterion.

Attribute evidence accurately. An owner's report can be recorded as owner-reported progress. Claim independent verification only when you have checked the supporting evidence.

## Handoff format

For a new durable task draft, include the objective, scope, acceptance criterion and relevant dependencies. For a simple status question, give just the current status and next action.

The installed manager drafts these updates. Save them through the checkpoint command described by the project-memory skill. Keep dependency and acceptance details in the objective or progress text until the project defines structured fields.

When the owner confirms closure and has verified the specialist result against the acceptance criterion, provide a concise closure note. The owner can run `Project-Memory.ps1 -Action Close -ProjectPath <path> -TaskId <id> -ReviewedApprovalId <approval-id> -ClosureNotes <text>` to archive the task with its original ID. A verified review of a partial result alone does not complete the task.
