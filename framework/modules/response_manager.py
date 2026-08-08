"""
response_manager.py

Responsibilities:
    - Cleaning raw model responses
    - Removing unwanted formatting
    - Returning clean text to ChatbotEngine

This module does not perform inference.
"""


class ResponseManager:
    """
    Cleans and prepares model-generated responses.
    """

    def clean(self, raw_response: str) -> str:
        """
        Clean the raw response returned by InferenceEngine.

        Args:
            raw_response: Generated model text.

        Returns:
            Clean response string.
        """

        # --------------------------------------------------------
        # SAFETY CHECK
        # --------------------------------------------------------

        if raw_response is None:
            return ""

        # In case something accidentally returns a non-string.
        if not isinstance(raw_response, str):
            raw_response = str(raw_response)

        # --------------------------------------------------------
        # BASIC CLEANING
        # --------------------------------------------------------

        text = raw_response.strip()

        # --------------------------------------------------------
        # REMOVE QWEN SPECIAL TOKENS
        # --------------------------------------------------------

        text = text.replace(
            "<|im_end|>",
            "",
        )

        text = text.replace(
            "<|im_start|>",
            "",
        )

        text = text.replace(
            "<|endoftext|>",
            "",
        )

        # --------------------------------------------------------
        # FINAL CLEAN
        # --------------------------------------------------------

        return text.strip()