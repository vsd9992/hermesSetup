---
name: project-memory
description: Resume substantial project work from a saved Markdown checkpoint, identify what remains, or draft a checkpoint for verified progress.
---

# Project memory

Use the workspace and project records supplied by the project launcher. If a project is named but its records are unavailable, ask for the explicit workspace or have the owner relaunch with `Start-Hermes.ps1 -ProjectPath <path>`. Add `-TaskId <id>` when the owner has selected one of several active tasks.

## Resume

1. Identify which active task matches the current request. When the request does not identify one, ask which task to use.
2. Read the selected task's latest checkpoint and next action in record order. Use project status and index links to locate supporting evidence as needed. Preserve the task ID and distinguish completed work, plans, and unresolved blockers.
3. Report the last recorded progress and next action at the level of detail the owner requested. A request to inspect or resume context alone calls for a report and then waiting for direction.

## Draft a checkpoint

When a milestone is verified or work is interrupted, draft a short checkpoint for the same task ID. Include the actual result, an evidence pointer if available, any blocker, and one next safe action. Label uncertain results explicitly. Keep the record in the project.

The current manager can draft a checkpoint. The owner can save it with `Project-Memory.ps1 -ProjectPath <path> -Action Checkpoint -TaskId <id> -Progress <text> -NextAction <text>`. For a new substantial task, supply `-Objective <text>` in place of `-TaskId`. Treat a draft as unsaved until the write is verified. The session todo tool tracks temporary work and does not write project checkpoints.
