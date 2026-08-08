"""
config.py

Single source of truth for framework configuration.

Responsibilities:
    - Model path
    - Data paths
    - Context length
    - Inference parameters
    - CPU/GPU settings
    - Prompt settings
    - History settings
    - Query settings
    - Feature flags

Other modules should read configuration values from this class
instead of hardcoding them.
"""

import os


class Config:
    """
    Static configuration container for the ChatBot Framework.
    """

    # ============================================================
    # PATHS
    # ============================================================

    # Project root:
    #
    # ChatBot-FrameWork-Jazz-main/
    # ├── framework/
    # ├── models/
    # ├── venv/
    # └── frontend/
    #
    BASE_DIR = os.path.dirname(
        os.path.dirname(
            os.path.abspath(__file__)
        )
    )

    # ------------------------------------------------------------
    # Models
    # ------------------------------------------------------------

    MODELS_DIR = os.path.join(
        BASE_DIR,
        "models",
    )

    MODEL_FILENAME = "llm-model.gguf"

    MODEL_PATH = os.path.join(
        MODELS_DIR,
        MODEL_FILENAME,
    )

    # ------------------------------------------------------------
    # Framework data
    # ------------------------------------------------------------

    DATA_DIR = os.path.join(
        os.path.dirname(
            os.path.abspath(__file__)
        ),
        "data",
    )

    HISTORY_FILE = os.path.join(
        DATA_DIR,
        "history.json",
    )

    # ============================================================
    # MODEL / INFERENCE SETTINGS
    # ============================================================

    # Context window of the model.
    CONTEXT_LENGTH = 4096

    # Controls randomness.
    #
    # Lower = more deterministic
    # Higher = more creative
    TEMPERATURE = 0.7

    # Maximum number of tokens generated per response.
    MAX_TOKENS = 256

    # Nucleus sampling.
    TOP_P = 0.95

    # Top-K sampling.
    TOP_K = 40

    # ------------------------------------------------------------
    # CPU SETTINGS
    # ------------------------------------------------------------

    # Number of CPU threads used by llama.cpp.
    #
    # os.cpu_count() gets the number of available CPU threads.
    N_THREADS = os.cpu_count() or 4

    # ------------------------------------------------------------
    # GPU SETTINGS
    # ------------------------------------------------------------

    # Number of model layers to offload to GPU.
    #
    # CURRENT SETUP:
    # CPU ONLY
    #
    # 0 = CPU-only
    #
    # Later, if GPU acceleration is properly configured,
    # this can be increased.
    N_GPU_LAYERS = 0

    # ============================================================
    # PROMPT SETTINGS
    # ============================================================

    # Default system instruction for the chatbot.
    SYSTEM_PROMPT = (
        "You are a helpful local AI assistant. "
        "Answer clearly, accurately, and concisely. "
        "Do not invent information when you are unsure."
    )

    # Number of previous conversation turns included
    # when constructing the prompt.
    MAX_HISTORY_TURNS = 10

    # ============================================================
    # QUERY SETTINGS
    # ============================================================

    # OPEN:
    #     Accept normal user queries.
    #
    # RESTRICTED:
    #     QueryManager applies additional validation rules.
    #
    QUERY_MODE = "OPEN"

    # ============================================================
    # FEATURE FLAGS
    # ============================================================

    # Web search is currently disabled because this project
    # is designed to work completely offline.
    ENABLE_WEB_SEARCH = False

    # Conversation history.
    ENABLE_HISTORY = True

    # Debug logging.
    DEBUG = True

    # ============================================================
    # DIRECTORY SETUP
    # ============================================================

    @classmethod
    def ensure_directories(cls):
        """
        Create required directories if they don't exist.
        """

        os.makedirs(
            cls.MODELS_DIR,
            exist_ok=True,
        )

        os.makedirs(
            cls.DATA_DIR,
            exist_ok=True,
        )

    # ============================================================
    # CONFIGURATION VALIDATION
    # ============================================================

    @classmethod
    def validate(cls):
        """
        Validate the basic framework configuration.

        Returns:
            True if configuration is valid.

        Raises:
            ValueError if an invalid configuration is found.
        """

        if cls.CONTEXT_LENGTH <= 0:
            raise ValueError(
                "CONTEXT_LENGTH must be greater than 0."
            )

        if cls.MAX_TOKENS <= 0:
            raise ValueError(
                "MAX_TOKENS must be greater than 0."
            )

        if cls.N_THREADS <= 0:
            raise ValueError(
                "N_THREADS must be greater than 0."
            )

        if cls.N_GPU_LAYERS < 0:
            raise ValueError(
                "N_GPU_LAYERS cannot be negative."
            )

        if not 0.0 <= cls.TOP_P <= 1.0:
            raise ValueError(
                "TOP_P must be between 0 and 1."
            )

        if cls.TEMPERATURE < 0:
            raise ValueError(
                "TEMPERATURE cannot be negative."
            )

        if cls.QUERY_MODE not in (
            "OPEN",
            "RESTRICTED",
        ):
            raise ValueError(
                "QUERY_MODE must be 'OPEN' or 'RESTRICTED'."
            )

        return True


# ================================================================
# INITIALIZE CONFIGURATION
# ================================================================

Config.ensure_directories()
Config.validate()