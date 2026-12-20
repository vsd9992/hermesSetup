---
name: context-management
description: Review a Hermes conversation's context use, reduce unnecessary input, or plan a checkpoint and fresh-session handoff.
---

# Context management

Use the current session's window and usage from Hermes `/context`. Ask the owner to run it and share the relevant figures if they are unavailable. Label estimates. Account for the prompt, project records, tools and their results, history, and room for the answer.

Treat 16–32K tokens as a routine target. Around 32–48K, narrow reads and request shorter tool results. Around 48K, consider a checkpoint and fresh session if old history is displacing useful context. Around 64K, review whether keeping the current session still helps. These are workflow guidelines. Use the full window llama.cpp advertises when the task needs it.

For project work, start with the project index, status, and latest checkpoint. Follow pointers for the specific decision, requirement, or evidence needed. Keep detailed artifacts in the workspace and bring only relevant excerpts into chat. Avoid loading entire logs, transcripts, or unrelated historical checkpoints.

When a handoff is warranted, use the project-memory procedure to draft a checkpoint with the task ID, verified progress, evidence pointers, blockers, and next action. The owner can run `hermes handoff` from the project directory to save the checkpoint and open a fresh chat for the same task. Confirm recovery from the saved records before continuing work.

For in-session cleanup, `/compress --preview` shows the planned reduction. Manual `/compress` saves the conversation evidence locally before rewriting history and stops if the save fails. Save substantive verified project progress to the task record before compacting. The conversation archive is operational evidence. Use the project Markdown to recover task state.

For a request to assess usage or propose a handoff, report the observed usage, the recommended action, and the reason. Leave the session and records intact until the owner takes the action.
