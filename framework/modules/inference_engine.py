"""
inference_engine.py

Runs inference using the already-loaded llama-cpp-python model.
"""

from framework.config import Config


class InferenceEngine:

    def __init__(self, model):
        self._model = model

    def generate(self, messages: list) -> str:
        """
        Generate one response using the model's native chat template.

        messages format:

        [
            {
                "role": "system",
                "content": "..."
            },
            {
                "role": "user",
                "content": "..."
            }
        ]
        """

        if not messages:
            return ""

        response = self._model.create_chat_completion(
            messages=messages,
            max_tokens=Config.MAX_TOKENS,
            temperature=Config.TEMPERATURE,
            top_p=Config.TOP_P,
            top_k=Config.TOP_K,
            stop=[
                "<|im_end|>",
                "<|endoftext|>",
            ],
        )

        text = response["choices"][0]["message"]["content"]

        if not isinstance(text, str):
            text = str(text)

        return text.strip()