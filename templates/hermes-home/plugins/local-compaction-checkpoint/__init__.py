import hashlib
import json
import os
from pathlib import Path
from tempfile import NamedTemporaryFile

from agent.memory_provider import MemoryProvider, PRE_COMPRESS_CHECKPOINT_API_VERSION


class LocalCompactionCheckpoint(MemoryProvider):
    name = "local-compaction-checkpoint"
    pre_compress_checkpoint_api_version = PRE_COMPRESS_CHECKPOINT_API_VERSION

    def is_available(self):
        return True

    def initialize(self, session_id, **kwargs):
        self.directory = Path(kwargs["hermes_home"]).resolve() / "compaction-checkpoints"
        self.session_id = session_id

    def on_session_switch(self, new_session_id, **kwargs):
        self.session_id = new_session_id

    def get_tool_schemas(self):
        return []

    def on_pre_compress(self, messages, *, require_checkpoint=False):
        if not self.session_id or not messages:
            raise ValueError("A session ID and conversation evidence are required.")
        payload = json.dumps(
            {"session_id": self.session_id, "messages": messages},
            ensure_ascii=False, sort_keys=True, separators=(",", ":"),
        ).encode("utf-8")
        digest = hashlib.sha256(payload).hexdigest()
        self.directory.mkdir(parents=True, exist_ok=True)
        destination = self.directory / f"{digest}.json"
        temporary = None
        try:
            with NamedTemporaryFile(dir=self.directory, delete=False) as file:
                temporary = Path(file.name)
                file.write(payload)
                file.flush()
                os.fsync(file.fileno())
            if destination.exists():
                if destination.read_bytes() != payload:
                    raise OSError("The existing checkpoint does not match its evidence.")
            else:
                try:
                    temporary.rename(destination)
                except FileExistsError:
                    if destination.read_bytes() != payload:
                        raise
        finally:
            if temporary is not None:
                temporary.unlink(missing_ok=True)
        return (
            f"Local pre-compaction evidence saved with ID {digest}. "
            "Preserve the task ID, latest verified progress, unresolved work, and next action. "
            "Use the saved project Markdown as the source for durable task state."
        )


def register(ctx):
    ctx.register_memory_provider(LocalCompactionCheckpoint())
