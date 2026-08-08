"""
prompt_builder.py

Builds structured chat messages for the local LLM.

The model's native chat template is applied by llama-cpp-python.
"""

from framework.config import Config


class PromptBuilder:

    def __init__(self, system_prompt: str | None = None):

        self.system_prompt = (
            system_prompt
            if system_prompt is not None
            else Config.SYSTEM_PROMPT
        )

    def build_prompt(
        self,
        history: list,
        user_input: str,
        web_context: str | None = None,
    ) -> list:

        messages = []

        # --------------------------------------------------------
        # SYSTEM
        # --------------------------------------------------------

        system_content = self.system_prompt.strip()

        if web_context:
            system_content += (
                "\n\nAdditional context:\n"
                + web_context.strip()
            )

        messages.append(
            {
                "role": "system",
                "content": system_content,
            }
        )

        # --------------------------------------------------------
        # HISTORY
        # --------------------------------------------------------

        for turn in history:

            role = turn.get("role")

            content = turn.get("content", "")

            if role not in ("user", "assistant"):
                continue

            if not content:
                continue

            messages.append(
                {
                    "role": role,
                    "content": str(content).strip(),
                }
            )

        # --------------------------------------------------------
        # CURRENT USER MESSAGE
        # --------------------------------------------------------

        messages.append(
            {
                "role": "user",
                "content": user_input.strip(),
            }
        )

        return messages