"""
main.py

Entry point for ChatBot Framework - Jazz.

This module supports two modes:

1. Terminal mode
   python -m framework.main

2. Flutter mode
   Flutter starts this Python process and communicates through
   stdin/stdout.

Communication format:

Flutter -> Python:
    normal text message

Python -> Flutter:
    Bot: response

Special commands:
    /new
    /chats
    /open <chat_id>
    /history
    /clear
    /delete <chat_id>
    /rename <chat_id>|<title>
    /reset
    /exit

The LLM itself remains completely local.
"""

import sys
import json
import traceback

from framework.config import Config
from framework.chatbot_engine import ChatbotEngine
from framework.modules.model_loader import ModelNotFoundError
from framework.modules.query_manager import QueryValidationError


# ================================================================
# UTF-8 CONFIGURATION
# ================================================================

def configure_utf8():
    """
    Force UTF-8 input/output.

    This is important on Windows because the default console
    encoding can be cp1252, which cannot print emojis or some
    Unicode characters.
    """

    if hasattr(sys.stdin, "reconfigure"):
        sys.stdin.reconfigure(
            encoding="utf-8",
            errors="replace",
        )

    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(
            encoding="utf-8",
            errors="replace",
            line_buffering=True,
        )

    if hasattr(sys.stderr, "reconfigure"):
        sys.stderr.reconfigure(
            encoding="utf-8",
            errors="replace",
            line_buffering=True,
        )


# ================================================================
# OUTPUT HELPERS
# ================================================================

def output(message: str):
    """
    Print a UTF-8 message immediately.

    flush=True is important because Flutter is reading stdout
    while this Python process is running.
    """

    print(message, flush=True)


def output_json(data):
    """
    Optional JSON output helper.

    Currently not required for normal chat messages, but useful
    for structured communication with Flutter later.
    """

    print(
        json.dumps(
            data,
            ensure_ascii=False,
        ),
        flush=True,
    )


# ================================================================
# CHATBOT COMMAND HANDLER
# ================================================================

class ChatbotApplication:
    """
    Application-level controller.

    Connects the terminal/Flutter commands to ChatbotEngine.
    """

    def __init__(self):

        Config.ensure_directories()

        self.engine = ChatbotEngine()

    # ============================================================
    # MESSAGE
    # ============================================================

    def send_message(self, message: str) -> str:
        """
        Send a normal user message to the chatbot engine.
        """

        return self.engine.handle_message(
            message
        )

    # ============================================================
    # NEW CHAT
    # ============================================================

    def new_chat(self):
        """
        Create a new empty conversation.
        """

        chat_id = self.engine.new_chat()

        return {
            "chat_id": chat_id,
            "title": self.engine.get_current_chat_title(),
        }

    # ============================================================
    # LIST CHATS
    # ============================================================

    def list_chats(self):
        """
        Return all saved conversations.
        """

        return self.engine.list_chats()

    # ============================================================
    # OPEN CHAT
    # ============================================================

    def open_chat(self, chat_id: str):
        """
        Switch to an existing conversation.
        """

        chat = self.engine.switch_chat(
            chat_id
        )

        return chat

    # ============================================================
    # CURRENT HISTORY
    # ============================================================

    def get_history(self):
        """
        Return messages from the active conversation.
        """

        return self.engine.get_history()

    # ============================================================
    # CLEAR CURRENT CHAT
    # ============================================================

    def clear_chat(self):
        """
        Clear messages from the current chat.

        The chat itself remains in the sidebar.
        """

        self.engine.reset()

    # ============================================================
    # DELETE CHAT
    # ============================================================

    def delete_chat(self, chat_id: str):
        """
        Permanently delete a conversation.
        """

        self.engine.delete_chat(
            chat_id
        )

    # ============================================================
    # RENAME CHAT
    # ============================================================

    def rename_chat(
        self,
        chat_id: str,
        title: str,
    ):
        """
        Rename a conversation.
        """

        self.engine.rename_chat(
            chat_id,
            title,
        )

    # ============================================================
    # SHUTDOWN
    # ============================================================

    def shutdown(self):

        try:
            self.engine.shutdown()

        except Exception as e:
            print(
                f"[Shutdown Error] {e}",
                file=sys.stderr,
                flush=True,
            )


# ================================================================
# COMMAND PROCESSOR
# ================================================================

def process_command(
    app: ChatbotApplication,
    command: str,
):
    """
    Process framework commands.

    Returns:

        ("response", text)

    or:

        ("exit", None)

    or:

        ("handled", None)
    """

    command = command.strip()

    # ------------------------------------------------------------
    # EXIT
    # ------------------------------------------------------------

    if command.lower() in (
        "exit",
        "quit",
        "/exit",
        "/quit",
    ):
        return (
            "exit",
            None,
        )

    # ------------------------------------------------------------
    # NEW CHAT
    # ------------------------------------------------------------

    if command == "/new":

        result = app.new_chat()

        output(
            "SYSTEM:NEW_CHAT:"
            + json.dumps(
                result,
                ensure_ascii=False,
            )
        )

        return (
            "handled",
            None,
        )

    # ------------------------------------------------------------
    # LIST CHATS
    # ------------------------------------------------------------

    if command == "/chats":

        chats = app.list_chats()

        output(
            "SYSTEM:CHATS:"
            + json.dumps(
                chats,
                ensure_ascii=False,
            )
        )

        return (
            "handled",
            None,
        )

    # ------------------------------------------------------------
    # CURRENT HISTORY
    # ------------------------------------------------------------

    if command == "/history":

        history = app.get_history()

        output(
            "SYSTEM:HISTORY:"
            + json.dumps(
                history,
                ensure_ascii=False,
            )
        )

        return (
            "handled",
            None,
        )

    # ------------------------------------------------------------
    # CLEAR CURRENT CHAT
    # ------------------------------------------------------------

    if command in (
        "/clear",
        "/reset",
    ):

        app.clear_chat()

        output(
            "SYSTEM:CLEARED"
        )

        return (
            "handled",
            None,
        )

    # ------------------------------------------------------------
    # OPEN CHAT
    # ------------------------------------------------------------

    if command.startswith("/open "):

        chat_id = command[
            len("/open "):
        ].strip()

        if not chat_id:

            output(
                "SYSTEM:ERROR:Chat ID is required."
            )

            return (
                "handled",
                None,
            )

        try:

            chat = app.open_chat(
                chat_id
            )

            output(
                "SYSTEM:OPENED:"
                + json.dumps(
                    chat,
                    ensure_ascii=False,
                )
            )

        except Exception as e:

            output(
                "SYSTEM:ERROR:"
                + str(e)
            )

        return (
            "handled",
            None,
        )

    # ------------------------------------------------------------
    # DELETE CHAT
    # ------------------------------------------------------------

    if command.startswith("/delete "):

        chat_id = command[
            len("/delete "):
        ].strip()

        if not chat_id:

            output(
                "SYSTEM:ERROR:Chat ID is required."
            )

            return (
                "handled",
                None,
            )

        try:

            app.delete_chat(
                chat_id
            )

            output(
                "SYSTEM:DELETED:"
                + chat_id
            )

        except Exception as e:

            output(
                "SYSTEM:ERROR:"
                + str(e)
            )

        return (
            "handled",
            None,
        )

    # ------------------------------------------------------------
    # RENAME CHAT
    #
    # Format:
    #
    # /rename chat_id|New title
    # ------------------------------------------------------------

    if command.startswith("/rename "):

        value = command[
            len("/rename "):
        ].strip()

        if "|" not in value:

            output(
                "SYSTEM:ERROR:"
                "Use /rename chat_id|title"
            )

            return (
                "handled",
                None,
            )

        chat_id, title = value.split(
            "|",
            1,
        )

        chat_id = chat_id.strip()
        title = title.strip()

        if not chat_id or not title:

            output(
                "SYSTEM:ERROR:"
                "Chat ID and title are required."
            )

            return (
                "handled",
                None,
            )

        try:

            app.rename_chat(
                chat_id,
                title,
            )

            output(
                "SYSTEM:RENAMED:"
                + json.dumps(
                    {
                        "chat_id": chat_id,
                        "title": title,
                    },
                    ensure_ascii=False,
                )
            )

        except Exception as e:

            output(
                "SYSTEM:ERROR:"
                + str(e)
            )

        return (
            "handled",
            None,
        )

    # ------------------------------------------------------------
    # NORMAL MESSAGE
    # ------------------------------------------------------------

    return (
        "message",
        command,
    )


# ================================================================
# MAIN LOOP
# ================================================================

def run():
    """
    Start the chatbot application and continuously read input.
    """

    configure_utf8()

    output(
        "Local LLM Chatbot Framework"
    )

    output(
        "Type 'exit' to quit, "
        "'reset' to clear history."
    )

    output("")

    app = None

    # ------------------------------------------------------------
    # START ENGINE
    # ------------------------------------------------------------

    try:

        app = ChatbotApplication()

    except ModelNotFoundError as e:

        output(
            f"[Startup Error] {e}"
        )

        return

    except Exception as e:

        output(
            f"[Startup Error] {e}"
        )

        traceback.print_exc(
            file=sys.stderr
        )

        return

    # ------------------------------------------------------------
    # MAIN INPUT LOOP
    # ------------------------------------------------------------

    try:

        while True:

            try:

                user_input = input(
                    "You: "
                )

            except EOFError:

                break

            except KeyboardInterrupt:

                output(
                    "\nInterrupted."
                )

                break

            user_input = user_input.strip()

            # ----------------------------------------------------
            # IGNORE EMPTY INPUT
            # ----------------------------------------------------

            if not user_input:

                continue

            # ----------------------------------------------------
            # COMMAND / MESSAGE
            # ----------------------------------------------------

            command_type, value = (
                process_command(
                    app,
                    user_input,
                )
            )

            # ----------------------------------------------------
            # EXIT
            # ----------------------------------------------------

            if command_type == "exit":

                output(
                    "Goodbye."
                )

                break

            # ----------------------------------------------------
            # COMMAND ALREADY HANDLED
            # ----------------------------------------------------

            if command_type == "handled":

                continue

            # ----------------------------------------------------
            # NORMAL CHAT MESSAGE
            # ----------------------------------------------------

            if command_type == "message":

                try:

                    reply = (
                        app.send_message(
                            value
                        )
                    )

                    output(
                        f"Bot: {reply}"
                    )

                    output("")

                except QueryValidationError as e:

                    output(
                        f"[Invalid query] {e}"
                    )

                    output("")

                except Exception as e:

                    # Send errors to stderr so Flutter can
                    # distinguish them from normal responses.

                    print(
                        f"[Chat Error] {e}",
                        file=sys.stderr,
                        flush=True,
                    )

                    output(
                        "Bot: Sorry, "
                        "something went wrong while "
                        "processing your message."
                    )

                    output("")

    finally:

        if app is not None:

            app.shutdown()


# ================================================================
# ENTRY POINT
# ================================================================

if __name__ == "__main__":
    run()