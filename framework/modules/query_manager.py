"""
query_manager.py

Responsibilities:
    - Validating user queries
    - Optional chatbot restriction

Supports two modes (set in Config.QUERY_MODE):
    - OPEN:       any non-empty query is allowed.
    - RESTRICTED: query must pass additional rules (blocklist, length, etc.)
"""

from framework.config import Config


class QueryValidationError(Exception):
    """Raised when a user query fails validation."""
    pass


class QueryManager:
    """
    Gatekeeper for user input before it reaches PromptBuilder /
    InferenceEngine.
    """

    # Simple example blocklist for RESTRICTED mode. Extend as needed.
    BLOCKED_TERMS = []

    MIN_LENGTH = 1
    MAX_LENGTH = 4000

    def __init__(self, mode: str = None):
        self.mode = (mode or Config.QUERY_MODE).upper()

    def validate(self, user_input: str) -> str:
        """
        Validate and normalize a user query.

        Args:
            user_input: raw text from the user.

        Returns:
            The cleaned/stripped query string.

        Raises:
            QueryValidationError: if the query fails validation rules.
        """
        if user_input is None:
            raise QueryValidationError("Query cannot be None.")

        cleaned = user_input.strip()

        if len(cleaned) < self.MIN_LENGTH:
            raise QueryValidationError("Query is empty.")

        if len(cleaned) > self.MAX_LENGTH:
            raise QueryValidationError(
                f"Query exceeds maximum length of {self.MAX_LENGTH} characters."
            )

        if self.mode == "RESTRICTED":
            self._apply_restrictions(cleaned)

        return cleaned

    def _apply_restrictions(self, text: str):
        """Apply RESTRICTED-mode rules. Raises QueryValidationError on failure."""
        lowered = text.lower()
        for term in self.BLOCKED_TERMS:
            if term.lower() in lowered:
                raise QueryValidationError(
                    f"Query contains a blocked term: '{term}'."
                )
