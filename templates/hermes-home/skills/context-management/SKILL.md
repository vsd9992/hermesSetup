---
name: context-management
description: Review a Hermes conversation's context use, reduce unnecessary input, or plan a checkpoint and fresh-session handoff.
---

# Context management

Use the current session's window and usage from Hermes `/context`. Ask the owner to run it and share the relevant figures if they are unavailable. Label estimates. Account for the prompt, project records, tools and their results, history, and room for the answer.

Treat 16–32K tokens as a routine target. Around 32–48K, narrow reads and request shorter tool results. Around 48K, consider a checkpoint and fresh session if old history is displacing useful context. Around 64K, review whether keeping the current session still helps. These are workflow guidelines. Use the full window llama.cpp advertises when the task needs it.

For project work, start with the project index, status, and latest checkpoint. Follow pointers for the specific decision, requirement, or evidence needed. Keep detailed artifacts in the workspace and bring only relevant excerpts into chat. Avoid loading entire logs, transcripts, or unrelated historical checkpoints.

When a handoff is warranted, use the project-memory procedure to draft a checkpoint with the task ID, verified progress, evidence pointers, blockers, and next action. Verify the saved checkpoint before leaving the session. Start a fresh project chat with `Start-Hermes.ps1 -ProjectPath <path> -TaskId <id>`. Confirm recovery from the saved records before continuing work. Automatic checkpointing and compaction are unavailable in this setup.

For a request to assess usage or propose a handoff, report the observed usage, the recommended action, and the reason. Leave the session and records intact until the owner takes the action.
