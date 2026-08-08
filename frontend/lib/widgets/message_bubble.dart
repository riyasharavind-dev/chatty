import 'dart:async';

import 'package:flutter/material.dart';

class MessageBubble extends StatefulWidget {
  final String message;
  final bool isUser;
  final bool animate;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isUser,
    this.animate = false,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  String _displayedText = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    if (widget.animate && !widget.isUser) {
      _startTypingAnimation();
    } else {
      _displayedText = widget.message;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTypingAnimation() {
    _displayedText = '';

    int index = 0;

    _timer = Timer.periodic(
      const Duration(milliseconds: 18),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (index >= widget.message.length) {
          timer.cancel();
          return;
        }

        setState(() {
          // Add a few characters at a time for smoother animation.
          final nextIndex =
              (index + 2).clamp(0, widget.message.length);

          _displayedText = widget.message.substring(
            0,
            nextIndex,
          );

          index = nextIndex;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isUser = widget.isUser;

    return Align(
      alignment:
          isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(
          maxWidth: 720,
        ),
        margin: EdgeInsets.only(
          left: isUser ? 80 : 20,
          right: isUser ? 20 : 80,
          bottom: 18,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: isUser
              ? const Color(0xFF2B2B2B)
              : const Color(0xFF171717),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(
              isUser ? 18 : 5,
            ),
            bottomRight: Radius.circular(
              isUser ? 5 : 18,
            ),
          ),
          border: Border.all(
            color: Colors.white.withOpacity(0.06),
          ),
        ),
        child: Text(
          _displayedText,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15.5,
            height: 1.55,
          ),
        ),
      ),
    );
  }
}