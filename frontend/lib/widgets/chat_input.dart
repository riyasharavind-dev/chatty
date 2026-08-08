import 'package:flutter/material.dart';

class ChatInput extends StatefulWidget {
  final Function(String message) onSend;

  const ChatInput({
    super.key,
    required this.onSend,
  });

  @override
  State<ChatInput> createState() => _ChatInputState();
}

class _ChatInputState extends State<ChatInput> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final message = _controller.text.trim();

    if (message.isEmpty) {
      return;
    }

    widget.onSend(message);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        70,
        15,
        70,
        25,
      ),
      color: const Color(0xFF0F1115),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              minLines: 1,
              maxLines: 5,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
              ),
              onSubmitted: (_) {
                _send();
              },
              decoration: InputDecoration(
                hintText: 'Message Jazz...',
                hintStyle: const TextStyle(
                  color: Color(0xFF6F737D),
                ),
                filled: true,
                fillColor: const Color(0xFF181B21),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 15,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: Color(0xFF252932),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: Color(0xFF6C63FF),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 10),

          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: const Color(0xFF6C63FF),
              borderRadius: BorderRadius.circular(15),
            ),
            child: IconButton(
              onPressed: _send,
              tooltip: 'Send',
              icon: const Icon(
                Icons.arrow_upward_rounded,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}