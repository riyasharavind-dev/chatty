"""
chatbot_engine.py

Main orchestrator for the local chatbot framework.

Responsibilities:
- Connect framework modules
- Process user messages
- Manage active chat
- Manage multiple conversations
- Preserve chat history
- Generate responses

Flow:

Validate Query
    ↓
Load Current Chat History
    ↓
Build Prompt
    ↓
Generate Response
    ↓
Clean Response
    ↓
Save User + Assistant Messages
    ↓
Return Response
"""

from framework.config import Config

from framework.modules.model_loader import ModelLoader
from framework.modules.inference_engine import InferenceEngine
from framework.modules.prompt_builder import PromptBuilder
from framework.modules.history_manager import HistoryManager
from framework.modules.query_manager import (
    QueryManager,
    QueryValidationError,
)
from framework.modules.response_manager import ResponseManager


class ChatbotEngine:
    """
    Coordinates the chatbot framework.

    The engine itself does not contain model logic.
    It simply connects the modules together.
    """

    # ============================================================
    # INITIALIZATION
    # ============================================================

    def __init__(self, chat_id=None):

        Config.ensure_directories()

        # --------------------------------------------------------
        # MODEL
        # --------------------------------------------------------

        self.model_loader = ModelLoader()

        self.model = self.model_loader.load()

        self.inference_engine = InferenceEngine(
            self.model
        )

        # --------------------------------------------------------
        # PROMPT
        # --------------------------------------------------------

        self.prompt_builder = PromptBuilder()

        # --------------------------------------------------------
        # HISTORY / CHATS
        # --------------------------------------------------------

        self.history_manager = HistoryManager(
            chat_id=chat_id
        )

        # --------------------------------------------------------
        # QUERY
        # --------------------------------------------------------

        self.query_manager = QueryManager()

        # --------------------------------------------------------
        # RESPONSE
        # --------------------------------------------------------

        self.response_manager = ResponseManager()

    # ============================================================
    # CURRENT CHAT
    # ============================================================

    def get_current_chat(self) -> dict:
        """
        Return the currently active chat.
        """

        return self.history_manager.get_active_chat()

    # ============================================================
    # CURRENT CHAT ID
    # ============================================================

    def get_current_chat_id(self) -> str:
        """
        Return the ID of the currently active chat.
        """

        return self.history_manager.active_chat_id

    # ============================================================
    # CURRENT CHAT TITLE
    # ============================================================

    def get_current_chat_title(self) -> str:
        """
        Return the title of the currently active chat.
        """

        chat = self.get_current_chat()

        return chat.get(
            "title",
            "New Chat"
        )

    # ============================================================
    # HANDLE MESSAGE
    # ============================================================

    def handle_message(
        self,
        user_input: str
    ) -> str:
        """
        Process one user message.

        Flow:

        User input
            ↓
        Validate
            ↓
        Load current history
            ↓
        Build prompt
            ↓
        LLM inference
            ↓
        Clean response
            ↓
        Save conversation
            ↓
        Return response

        Raises:
            QueryValidationError
        """

        # --------------------------------------------------------
        # 1. VALIDATE QUERY
        # --------------------------------------------------------

        query = self.query_manager.validate(
            user_input
        )

        # --------------------------------------------------------
        # 2. LOAD CURRENT CHAT HISTORY
        # --------------------------------------------------------

        if Config.ENABLE_HISTORY:

            history = (
                self.history_manager
                .format_for_prompt()
            )

        else:

            history = []

        # --------------------------------------------------------
        # 3. BUILD PROMPT
        # --------------------------------------------------------

        prompt = self.prompt_builder.build_prompt(
            history=history,
            user_input=query,
            web_context=None,
        )

        # --------------------------------------------------------
        # 4. GENERATE RESPONSE
        # --------------------------------------------------------

        raw_response = (
            self.inference_engine
            .generate(prompt)
        )

        # --------------------------------------------------------
        # 5. CLEAN RESPONSE
        # --------------------------------------------------------

        clean_response = (
            self.response_manager
            .clean(raw_response)
        )

        # --------------------------------------------------------
        # 6. SAVE HISTORY
        # --------------------------------------------------------

        if Config.ENABLE_HISTORY:

            self.history_manager.save_turn(
                "user",
                query
            )

            self.history_manager.save_turn(
                "assistant",
                clean_response
            )

        # --------------------------------------------------------
        # 7. RETURN RESPONSE
        # --------------------------------------------------------

        return clean_response

    # ============================================================
    # CREATE NEW CHAT
    # ============================================================

    def new_chat(self) -> str:
        """
        Create a completely new conversation.

        Returns:
            New chat ID.
        """

        chat_id = (
            self.history_manager
            .create_chat()
        )

        self.history_manager.active_chat_id = (
            chat_id
        )

        return chat_id

    # ============================================================
    # SWITCH CHAT
    # ============================================================

    def switch_chat(
        self,
        chat_id: str
    ) -> dict:
        """
        Switch the active conversation.

        Returns:
            The selected chat object.
        """

        return (
            self.history_manager
            .switch_chat(chat_id)
        )

    # ============================================================
    # LIST CHATS
    # ============================================================

    def list_chats(self) -> list:
        """
        Return all saved chats.

        Used later by the Flutter sidebar.
        """

        return (
            self.history_manager
            .list_chats()
        )

    # ============================================================
    # DELETE CHAT
    # ============================================================

    def delete_chat(
        self,
        chat_id: str
    ):
        """
        Delete a conversation permanently.
        """

        self.history_manager.delete_chat(
            chat_id
        )

    # ============================================================
    # CLEAR CURRENT CHAT
    # ============================================================

    def reset(self):
        """
        Clear messages from the current chat.

        The chat itself remains.
        """

        self.history_manager.clear()

    # ============================================================
    # GET CURRENT HISTORY
    # ============================================================

    def get_history(self) -> list:
        """
        Return messages belonging to the current chat.

        Used later by Flutter when opening a chat.
        """

        return self.history_manager.load()

    # ============================================================
    # RENAME CHAT
    # ============================================================

    def rename_chat(
        self,
        chat_id: str,
        title: str
    ):
        """
        Rename an existing chat.
        """

        self.history_manager.rename_chat(
            chat_id,
            title
        )

    # ============================================================
    # SHUTDOWN
    # ============================================================

    def shutdown(self):
        """
        Release the local model.
        """

        self.model_loader.unload()