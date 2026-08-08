"""
model_loader.py

Loads and manages the local GGUF language model
using llama-cpp-python.

Responsibilities:
    - Check whether the GGUF model exists
    - Load the GGUF model
    - Return the loaded model
    - Unload the model

Inference is handled separately by InferenceEngine.
"""

import os

from llama_cpp import Llama

from framework.config import Config


class ModelNotFoundError(Exception):
    """
    Raised when the expected GGUF model file
    cannot be found.
    """

    pass


class ModelLoader:
    """
    Handles the lifecycle of the local GGUF model.
    """

    def __init__(self):
        self._model = None

    # ============================================================
    # CHECK MODEL
    # ============================================================

    def model_exists(self) -> bool:
        """
        Check whether the configured GGUF model exists.

        Returns:
            True  -> model exists
            False -> model does not exist
        """

        return os.path.isfile(Config.MODEL_PATH)

    # ============================================================
    # LOAD MODEL
    # ============================================================

    def load(self):
        """
        Load the local GGUF model using llama-cpp-python.

        Returns:
            Llama:
                Loaded llama-cpp-python model instance.

        Raises:
            ModelNotFoundError:
                If the configured GGUF model does not exist.
        """

        # --------------------------------------------------------
        # Check whether model exists
        # --------------------------------------------------------

        if not self.model_exists():
            raise ModelNotFoundError(
                f"No model found at '{Config.MODEL_PATH}'. "
                f"Place a GGUF model there and name it "
                f"'{Config.MODEL_FILENAME}'."
            )

        # --------------------------------------------------------
        # Don't load the model twice
        # --------------------------------------------------------

        if self._model is not None:
            return self._model

        # --------------------------------------------------------
        # Loading messages
        # --------------------------------------------------------

        print(
            "Loading local GGUF model...",
            flush=True,
        )

        print(
            f"Model: {Config.MODEL_PATH}",
            flush=True,
        )

        # --------------------------------------------------------
        # Load GGUF model
        # --------------------------------------------------------

        try:
            self._model = Llama(
                model_path=Config.MODEL_PATH,

                # Context window
                n_ctx=Config.CONTEXT_LENGTH,

                # CPU threads
                n_threads=Config.N_THREADS,

                # GPU layers
                #
                # For CPU:
                #     N_GPU_LAYERS = 0
                #
                # For GPU later:
                #     increase this value
                #
                n_gpu_layers=Config.N_GPU_LAYERS,

                # Don't print llama.cpp internal logs.
                verbose=False,
            )

        except Exception as e:

            # Make sure a partially-created model
            # isn't kept in memory.
            self._model = None

            raise RuntimeError(
                f"Failed to load GGUF model: {e}"
            ) from e

        # --------------------------------------------------------
        # Model loaded successfully
        # --------------------------------------------------------

        print(
            "Model loaded successfully.",
            flush=True,
        )

        return self._model

    # ============================================================
    # GET MODEL
    # ============================================================

    def get_model(self):
        """
        Return the currently loaded model.

        If the model has not been loaded yet,
        it will be loaded automatically.
        """

        if self._model is None:
            return self.load()

        return self._model

    # ============================================================
    # UNLOAD MODEL
    # ============================================================

    def unload(self):
        """
        Release the model reference.

        Python/llama.cpp will release the underlying resources
        when the object is garbage collected.
        """

        if self._model is not None:
            self._model = None

        print(
            "Local GGUF model unloaded.",
            flush=True,
        )