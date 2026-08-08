# Jazz Frontend

A modern desktop chat interface built with Flutter for the **Jazz Local AI Chatbot Framework**.

Jazz provides a ChatGPT-style conversational UI that communicates with a local Python AI framework running a GGUF language model.

> 🚧 This project is actively under development.

---

## ✨ Current Features

### 💬 Chat Interface

- Clean dark-mode desktop chat interface
- Send messages to the local AI
- Display user and assistant messages
- Real-time communication between Flutter and Python
- Automatic response rendering

### 🗂️ Chat History

Jazz supports persistent conversations instead of treating every session as a temporary chat.

Current functionality includes:

- Create a new chat
- View previous conversations
- Open an existing conversation
- Preserve messages inside each chat
- Continue an existing conversation
- Automatically update the chat list

### 🏷️ Automatic Chat Titles

New conversations initially appear as:

```text
New Chat