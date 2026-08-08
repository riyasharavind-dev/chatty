# Local LLM Chatbot Framework

A simple chatbot that runs a local AI model on your computer.

The project uses:

- Python
- `llama-cpp-python`
- A GGUF language model
- Qwen2.5-3B-Instruct
- Optional GPU acceleration

> **Important:** GPU is NOT required.  
> The normal setup is CPU-only. NVIDIA GPU acceleration is an optional step.

---

# 1. How It Works

The basic flow is:

```text
You
 ↓
Chatbot Framework
 ↓
llama-cpp-python
 ↓
Qwen2.5-3B GGUF
 ↓
CPU
 ↓
Response
```

If the computer has a supported NVIDIA GPU, GPU acceleration can be added later:

```text
                 Qwen2.5-3B
                     ↓
              llama-cpp-python
                     ↓
              NVIDIA + CUDA
                     ↓
                  Response
```

---

# 2. Requirements

For the normal CPU setup, you need:

- Windows
- Python 3.12
- Internet connection
- About 3–4 GB free disk space
- No GPU required

---

# 3. Download the Project

Clone the repository:

```powershell
git clone https://github.com/riyasharavind-dev/chatbot-framework.git
```

Go into the project:

```powershell
cd chatbot-framework
```

Example:

```text
D:\Academic\Project\chatbot-framework
```

---

# 4. Create a Python Virtual Environment

Use Python 3.12:

```powershell
py -3.12 -m venv venv
```

Activate it:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\venv\Scripts\Activate.ps1
```

You should see:

```text
(venv) PS D:\Academic\Project\chatbot-framework>
```

Check Python:

```powershell
python --version
```

It should show Python 3.12.x.

---

# 5. Install the Required Packages

Upgrade pip:

```powershell
python -m pip install --upgrade pip
```

Install the project requirements:

```powershell
pip install -r requirements.txt
```

Install `llama-cpp-python`:

```powershell
pip install llama-cpp-python
```

Check that it works:

```powershell
python -c "from llama_cpp import Llama; print('llama-cpp-python OK')"
```

You should see:

```text
llama-cpp-python OK
```

---

# 6. Download the AI Model

The chatbot needs a language model.

This project uses:

**Qwen2.5-3B-Instruct Q4_K_M**

Install Hugging Face Hub:

```powershell
pip install -U huggingface_hub
```

Download the model:

```powershell
hf download Qwen/Qwen2.5-3B-Instruct-GGUF qwen2.5-3b-instruct-q4_k_m.gguf --local-dir models
```

The model is about 2.1 GB.

After downloading, rename it:

```powershell
Rename-Item ".\models\qwen2.5-3b-instruct-q4_k_m.gguf" "llm-model.gguf"
```

Check:

```powershell
Get-ChildItem .\models
```

You should have:

```text
models/
├── README.md
├── .cache/
└── llm-model.gguf
```

---

# 7. Connect the Model to the Framework

The original project contains placeholder LLM runtime code.

Replace the contents of:

```text
framework/modules/model_loader.py
```

with the model-loader code provided for this project.

Replace the contents of:

```text
framework/modules/inference_engine.py
```

with the inference-engine code provided for this project.

The model loader must use:

```python
n_gpu_layers=0
```

for the **normal CPU-only setup**.

This means:

```text
No GPU
   ↓
All model processing
   ↓
CPU + system RAM
```

Check the two files for syntax errors:

```powershell
python -m py_compile ".\framework\modules\model_loader.py"
```

```powershell
python -m py_compile ".\framework\modules\inference_engine.py"
```

If there is no output, the syntax check passed.

---

# 8. Run the Chatbot

Make sure the virtual environment is active:

```powershell
.\venv\Scripts\Activate.ps1
```

Run:

```powershell
python -m framework.main
```

You should see:

```text
Local LLM Chatbot Framework
Type 'exit' to quit, 'reset' to clear history.
```

Try:

```text
You: Hello
```

Then try:

```text
You: Explain artificial intelligence in simple words.
```

To exit:

```text
exit
```

---

# 9. Normal Setup — No GPU

This is the **recommended first setup for everyone**.

```text
Python 3.12
    ↓
llama-cpp-python
    ↓
Qwen2.5-3B GGUF
    ↓
CPU
    ↓
Chatbot
```

You do **not** need:

- NVIDIA GPU
- CUDA
- `nvidia-smi`
- NVIDIA drivers
- CUDA Toolkit

If the chatbot works with CPU inference, the basic project is complete.

---

# 10. Optional: NVIDIA GPU Acceleration

Only follow this section if the computer has an NVIDIA GPU.

GPU acceleration can make the chatbot faster.

## 10.1 Check the NVIDIA GPU

Run:

```powershell
nvidia-smi
```

If an NVIDIA GPU is shown, you can continue.

## 10.2 Install CUDA

Install a compatible NVIDIA CUDA Toolkit for the GPU and driver.

Check it with:

```powershell
nvcc --version
```

## 10.3 Install the CUDA version of llama-cpp-python

For a CUDA 13.2 compatible wheel:

```powershell
pip install llama-cpp-python --extra-index-url https://abetlen.github.io/llama-cpp-python/whl/cu132
```

Test CUDA support:

```powershell
python -c "from llama_cpp import llama_cpp; print('CUDA:', llama_cpp.llama_supports_gpu_offload())"
```

You want:

```text
CUDA: True
```

## 10.4 Enable GPU Layers

Open:

```text
framework/modules/model_loader.py
```

Change:

```python
n_gpu_layers=0
```

to an appropriate value for the GPU.

For the RTX 3050 Ti 4 GB used during testing, we used:

```python
n_gpu_layers=20
```

Do not automatically use `20` on every GPU.

More GPU VRAM can generally allow more layers to be offloaded.

---

# 11. CPU vs NVIDIA Setup

| Setup | CUDA | GPU | `n_gpu_layers` |
|------------|-----|------------|------:|
| Normal CPU | No | Not required | `0` |
| NVIDIA GPU | Yes | NVIDIA | Depends on VRAM |

The **model, chatbot framework, and basic commands stay the same**.

Only the hardware acceleration setup changes.

---

# 12. Project Structure

After setup, the important files are:

```text
chatbot-framework/
│
├── framework/
│   ├── modules/
│   │   ├── model_loader.py
│   │   └── inference_engine.py
│   ├── config.py
│   ├── chatbot_engine.py
│   └── main.py
│
├── models/
│   └── llm-model.gguf
│
├── venv/
├── requirements.txt
└── README.md
```

---

# 13. Running the Project Later

After everything is installed, you do not need to install everything again.

Open PowerShell:

```powershell
cd D:\Academic\Project\chatbot-framework
```

Activate the environment:

```powershell
.\venv\Scripts\Activate.ps1
```

Run:

```powershell
python -m framework.main
```

That's it.

---

# 14. Common Problems

## PowerShell says scripts are disabled

Run:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```

Then:

```powershell
.\venv\Scripts\Activate.ps1
```

## Python is the wrong version

Check:

```powershell
python --version
```

Use Python 3.12.

Create the environment with:

```powershell
py -3.12 -m venv venv
```

## Model not found

Make sure this file exists:

```text
models\llm-model.gguf
```

Check:

```powershell
Get-ChildItem .\models
```

## CUDA error

If you are following the normal CPU setup, you do not need CUDA.

Only NVIDIA users need to troubleshoot CUDA.

---

# 15. Quick Start

For a computer with **no GPU**, the main steps are:

```powershell
git clone https://github.com/riyasharavind-dev/chatbot-framework.git
cd chatbot-framework
py -3.12 -m venv venv
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install -r requirements.txt
pip install llama-cpp-python
pip install -U huggingface_hub
hf download Qwen/Qwen2.5-3B-Instruct-GGUF qwen2.5-3b-instruct-q4_k_m.gguf --local-dir models
Rename-Item ".\models\qwen2.5-3b-instruct-q4_k_m.gguf" "llm-model.gguf"
python -m framework.main
```

Before running the final command, make sure `model_loader.py` is configured with:

```python
n_gpu_layers=0
```

---

# 16. Current Tested NVIDIA Setup

The project was also successfully tested on:

- AMD Ryzen 7 5800H
- 16 GB RAM
- NVIDIA RTX 3050 Ti Laptop GPU
- 4 GB VRAM
- Python 3.12.10
- CUDA 13.3
- Qwen2.5-3B-Instruct Q4_K_M

With NVIDIA GPU acceleration enabled, the test system successfully detected the RTX 3050 Ti and offloaded model layers to the GPU.

This NVIDIA configuration is **optional**. The normal project setup does not require an NVIDIA GPU.

---

# 17. Goal of This Project

The main goal is to make a local chatbot that is:

- Simple to install
- Easy to understand
- Able to run without an internet-based AI API
- Able to run on CPU
- Optionally able to use GPU acceleration
- Based on an open local GGUF model

**Start with the CPU setup first.**

If the chatbot works, then optionally configure GPU acceleration.
