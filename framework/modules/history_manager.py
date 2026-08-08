"""
history_manager.py

Responsibilities:
- Managing multiple chat conversations
- Creating new chats
- Generating simple human-readable chat titles
- Loading chats
- Saving chats
- Switching between chats
- Clearing chats
- Deleting chats
- Formatting history for PromptBuilder

Storage:

framework/
└── data/
    └── chats/
        ├── <internal-id>/
        │   └── chat.json
        ├── <internal-id>/
        │   └── chat.json
        └── ...

No database.
No external dependencies.
"""

import json
import os
import re
import uuid
from datetime import datetime

from framework.config import Config


class HistoryManager:
    """
    Manages persistent multi-chat conversation history.

    Each conversation is stored independently:

        data/chats/<chat_id>/chat.json

    The user sees the human-readable title, while the
    internal UUID is used for storage.
    """

    # ============================================================
    # INITIALIZATION
    # ============================================================

    def __init__(self, chat_id: str = None):
        """
        Args:
            chat_id:
                Existing chat ID to open.

                If None:
                - Open the most recently updated chat.
                - If no chats exist, create a new chat.
        """

        self.chats_dir = os.path.join(
            Config.DATA_DIR,
            "chats"
        )

        os.makedirs(
            self.chats_dir,
            exist_ok=True
        )

        # --------------------------------------------------------
        # Migrate old history.json if it exists
        # --------------------------------------------------------

        self._migrate_old_history()

        # --------------------------------------------------------
        # Select active chat
        # --------------------------------------------------------

        if chat_id and self.chat_exists(chat_id):
            self.active_chat_id = chat_id

        else:
            chats = self.list_chats()

            if chats:
                # Most recently updated chat
                self.active_chat_id = chats[0]["id"]

            else:
                self.active_chat_id = self.create_chat()

    # ============================================================
    # PATH HELPERS
    # ============================================================

    def _chat_directory(self, chat_id: str) -> str:
        """
        Return the directory belonging to a chat.
        """

        return os.path.join(
            self.chats_dir,
            chat_id
        )

    def _chat_file(self, chat_id: str) -> str:
        """
        Return the chat.json path.
        """

        return os.path.join(
            self._chat_directory(chat_id),
            "chat.json"
        )

    # ============================================================
    # TIME
    # ============================================================

    @staticmethod
    def _now() -> str:
        """
        Return current local time in ISO format.
        """

        return datetime.now().isoformat(
            timespec="seconds"
        )

    # ============================================================
    # TITLE GENERATION
    # ============================================================

    @staticmethod
    def generate_title(message: str) -> str:
        """
        Generate a simple human-readable title from the
        first user message.

        This does NOT call the LLM.

        Examples:

            "what is python"
                -> "What Is Python"

            "how does rag work?"
                -> "RAG Discussion"

            "help me fix this flutter error"
                -> "Flutter Error Fix"
        """

        text = message.strip()

        if not text:
            return "New Chat"

        # --------------------------------------------------------
        # Remove excessive whitespace
        # --------------------------------------------------------

        text = re.sub(
            r"\s+",
            " ",
            text
        )

        # --------------------------------------------------------
        # Remove common question punctuation
        # --------------------------------------------------------

        cleaned = text.strip(
            " \t\n\r?!.,:;"
        )

        lower = cleaned.lower()

        # --------------------------------------------------------
        # Specific useful titles
        # --------------------------------------------------------

        if "rag" in lower:
            return "RAG Discussion"

        if "python" in lower:
            if "error" in lower or "fix" in lower:
                return "Python Error Fix"

            if "learn" in lower or "teach" in lower:
                return "Learning Python"

            return "Python Basics"

        if "flutter" in lower:
            if "error" in lower or "fix" in lower:
                return "Flutter Error Fix"

            return "Flutter Development"

        if "llm" in lower:
            return "LLM Discussion"

        if "machine learning" in lower:
            return "Machine Learning"

        if "ai" in lower or "artificial intelligence" in lower:
            return "AI Discussion"

        if "javascript" in lower:
            return "JavaScript Discussion"

        if "java" in lower:
            return "Java Discussion"

        if "c++" in lower:
            return "C++ Discussion"

        if "database" in lower or "sql" in lower:
            return "Database Discussion"

        # --------------------------------------------------------
        # Short messages
        # --------------------------------------------------------

        words = cleaned.split()

        if len(words) <= 5:
            return cleaned[:40].capitalize()

        # --------------------------------------------------------
        # Generic title
        # --------------------------------------------------------

        title_words = words[:6]

        title = " ".join(title_words)

        if len(title) > 42:
            title = title[:42].rstrip()

        return title.capitalize()

    # ============================================================
    # CREATE CHAT
    # ============================================================

    def create_chat(self, first_message: str = None) -> str:
        """
        Create a new empty chat.

        If first_message is provided, its content is used
        to generate the initial title.
        """

        chat_id = uuid.uuid4().hex[:12]

        now = self._now()

        if first_message:
            title = self.generate_title(
                first_message
            )
        else:
            title = "New Chat"

        chat = {
            "id": chat_id,
            "title": title,
            "created_at": now,
            "updated_at": now,
            "messages": []
        }

        chat_directory = self._chat_directory(
            chat_id
        )

        os.makedirs(
            chat_directory,
            exist_ok=True
        )

        self._write_chat(
            chat_id,
            chat
        )

        return chat_id

    # ============================================================
    # WRITE CHAT
    # ============================================================

    def _write_chat(
        self,
        chat_id: str,
        data: dict
    ):
        """
        Persist one chat to disk.
        """

        path = self._chat_file(
            chat_id
        )

        os.makedirs(
            os.path.dirname(path),
            exist_ok=True
        )

        with open(
            path,
            "w",
            encoding="utf-8"
        ) as file:

            json.dump(
                data,
                file,
                indent=2,
                ensure_ascii=False
            )

    # ============================================================
    # LOAD CHAT
    # ============================================================

    def load_chat(
        self,
        chat_id: str = None
    ) -> dict:
        """
        Load a complete chat.

        If chat_id is omitted, load the active chat.
        """

        chat_id = (
            chat_id
            or self.active_chat_id
        )

        path = self._chat_file(
            chat_id
        )

        try:

            with open(
                path,
                "r",
                encoding="utf-8"
            ) as file:

                data = json.load(file)

        except (
            json.JSONDecodeError,
            FileNotFoundError
        ):

            return {
                "id": chat_id,
                "title": "New Chat",
                "created_at": self._now(),
                "updated_at": self._now(),
                "messages": []
            }

        # Safety checks
        if "messages" not in data:
            data["messages"] = []

        if "title" not in data:
            data["title"] = "New Chat"

        return data

    # ============================================================
    # SAVE CHAT
    # ============================================================

    def save_chat(
        self,
        data: dict
    ):
        """
        Save a complete chat object.
        """

        chat_id = data["id"]

        data["updated_at"] = self._now()

        self._write_chat(
            chat_id,
            data
        )

    # ============================================================
    # ACTIVE CHAT
    # ============================================================

    def get_active_chat(self) -> dict:
        """
        Return the currently active chat.
        """

        return self.load_chat(
            self.active_chat_id
        )

    # ============================================================
    # SWITCH CHAT
    # ============================================================

    def switch_chat(
        self,
        chat_id: str
    ) -> dict:
        """
        Switch to another existing chat.
        """

        if not self.chat_exists(chat_id):
            raise ValueError(
                f"Chat '{chat_id}' does not exist."
            )

        self.active_chat_id = chat_id

        return self.load_chat(
            chat_id
        )

    # ============================================================
    # CHAT EXISTS
    # ============================================================

    def chat_exists(
        self,
        chat_id: str
    ) -> bool:
        """
        Return True if a chat exists.
        """

        return os.path.isfile(
            self._chat_file(chat_id)
        )

    # ============================================================
    # LIST CHATS
    # ============================================================

    def list_chats(self) -> list:
        """
        Return all chats.

        Sorted by most recently updated first.

        Only metadata is returned, not the complete messages.
        """

        chats = []

        if not os.path.isdir(
            self.chats_dir
        ):
            return chats

        for folder_name in os.listdir(
            self.chats_dir
        ):

            folder_path = os.path.join(
                self.chats_dir,
                folder_name
            )

            if not os.path.isdir(
                folder_path
            ):
                continue

            chat_file = os.path.join(
                folder_path,
                "chat.json"
            )

            if not os.path.isfile(
                chat_file
            ):
                continue

            try:

                with open(
                    chat_file,
                    "r",
                    encoding="utf-8"
                ) as file:

                    chat = json.load(file)

                chats.append({
                    "id": chat.get(
                        "id",
                        folder_name
                    ),
                    "title": chat.get(
                        "title",
                        "New Chat"
                    ),
                    "created_at": chat.get(
                        "created_at",
                        ""
                    ),
                    "updated_at": chat.get(
                        "updated_at",
                        ""
                    )
                })

            except (
                json.JSONDecodeError,
                OSError
            ):

                continue

        # --------------------------------------------------------
        # Newest first
        # --------------------------------------------------------

        chats.sort(
            key=lambda item: item.get(
                "updated_at",
                ""
            ),
            reverse=True
        )

        return chats

    # ============================================================
    # SAVE TURN
    # ============================================================

    def save_turn(
        self,
        role: str,
        content: str
    ):
        """
        Append one message to the active chat.

        Args:
            role:
                "user" or "assistant"

            content:
                Message content.
        """

        chat = self.get_active_chat()

        # --------------------------------------------------------
        # First user message determines the title
        # --------------------------------------------------------

        if (
            role == "user"
            and len(chat["messages"]) == 0
        ):

            chat["title"] = self.generate_title(
                content
            )

        chat["messages"].append({
            "role": role,
            "content": content
        })

        chat["updated_at"] = self._now()

        self.save_chat(
            chat
        )

    # ============================================================
    # LOAD MESSAGE HISTORY
    # ============================================================

    def load(self) -> list:
        """
        Return messages from the active chat.

        This maintains compatibility with the old
        HistoryManager interface.
        """

        chat = self.get_active_chat()

        return chat.get(
            "messages",
            []
        )

    # ============================================================
    # FORMAT FOR PROMPT
    # ============================================================

    def format_for_prompt(
        self,
        max_turns: int = None
    ) -> list:
        """
        Return recent messages formatted for PromptBuilder.

        Compatible with the previous implementation.
        """

        limit = (
            max_turns
            if max_turns is not None
            else Config.MAX_HISTORY_TURNS
        )

        history = self.load()

        if limit <= 0:
            return []

        return history[-limit:]

    # ============================================================
    # CLEAR CURRENT CHAT
    # ============================================================

    def clear(self):
        """
        Clear messages from the active chat.

        The chat itself remains in the sidebar.
        """

        chat = self.get_active_chat()

        chat["messages"] = []

        chat["title"] = "New Chat"

        chat["updated_at"] = self._now()

        self.save_chat(
            chat
        )

    # ============================================================
    # DELETE CHAT
    # ============================================================

    def delete_chat(
        self,
        chat_id: str
    ):
        """
        Permanently delete a chat and its messages.
        """

        chat_directory = self._chat_directory(
            chat_id
        )

        if not os.path.isdir(
            chat_directory
        ):
            return

        # Delete chat.json
        chat_file = self._chat_file(
            chat_id
        )

        if os.path.isfile(chat_file):
            os.remove(chat_file)

        # Remove directory if empty
        try:
            os.rmdir(
                chat_directory
            )
        except OSError:
            pass

        # --------------------------------------------------------
        # If active chat was deleted,
        # open another chat or create one.
        # --------------------------------------------------------

        if self.active_chat_id == chat_id:

            chats = self.list_chats()

            if chats:

                self.active_chat_id = chats[0]["id"]

            else:

                self.active_chat_id = self.create_chat()

    # ============================================================
    # RENAME CHAT
    # ============================================================

    def rename_chat(
        self,
        chat_id: str,
        new_title: str
    ):
        """
        Manually rename a chat.
        """

        new_title = new_title.strip()

        if not new_title:
            return

        chat = self.load_chat(
            chat_id
        )

        chat["title"] = new_title

        self.save_chat(
            chat
        )

    # ============================================================
    # MIGRATE OLD HISTORY
    # ============================================================

    def _migrate_old_history(self):
        """
        Migrate the old single history.json into the
        new multi-chat system.

        This runs only when:

            framework/data/history.json

        contains messages and the new chats directory
        does not already contain chats.

        The old file is preserved.
        """

        old_history_path = getattr(
            Config,
            "HISTORY_FILE",
            None
        )

        if not old_history_path:
            return

        if not os.path.isfile(
            old_history_path
        ):
            return

        # If chats already exist, migration is unnecessary.
        existing_chats = [
            name
            for name in os.listdir(
                self.chats_dir
            )
            if os.path.isdir(
                os.path.join(
                    self.chats_dir,
                    name
                )
            )
        ]

        if existing_chats:
            return

        try:

            with open(
                old_history_path,
                "r",
                encoding="utf-8-sig"
            ) as file:

                old_history = json.load(
                    file
                )

        except (
            json.JSONDecodeError,
            FileNotFoundError
        ):

            return

        if not isinstance(
            old_history,
            list
        ):
            return

        if not old_history:
            return

        # --------------------------------------------------------
        # Find first user message for title
        # --------------------------------------------------------

        first_user_message = None

        for message in old_history:

            if (
                isinstance(message, dict)
                and message.get("role") == "user"
            ):

                first_user_message = message.get(
                    "content",
                    ""
                )

                break

        chat_id = self.create_chat(
            first_user_message
        )

        chat = self.load_chat(
            chat_id
        )

        # Make sure messages are valid.
        chat["messages"] = [
            message
            for message in old_history
            if (
                isinstance(message, dict)
                and message.get("role") in (
                    "user",
                    "assistant"
                )
            )
        ]

        if chat["messages"]:
            chat["title"] = self.generate_title(
                chat["messages"][0]["content"]
            )

        chat["updated_at"] = self._now()

        self._write_chat(
            chat_id,
            chat
        )