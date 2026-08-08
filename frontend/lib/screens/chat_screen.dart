import 'package:flutter/material.dart';

import '../services/local_python_service.dart';

class ChatScreen extends StatefulWidget {
  final LocalPythonService python;
  final String? chatId;

  const ChatScreen({
    super.key,
    required this.python,
    this.chatId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  // ==========================================================
  // CONTROLLERS
  // ==========================================================

  final TextEditingController _controller =
      TextEditingController();

  final ScrollController _scrollController =
      ScrollController();

  // ==========================================================
  // CHAT DATA
  // ==========================================================

  final List<Map<String, dynamic>> _messages = [];

  String? _currentChatId;

  String _chatTitle = 'New Chat';

  // ==========================================================
  // STATE
  // ==========================================================

  bool _loading = true;

  bool _thinking = false;

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();

    _initializeChat();
  }

  // ==========================================================
  // WHEN CHAT ID CHANGES
  // ==========================================================

  @override
  void didUpdateWidget(
    covariant ChatScreen oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.chatId != widget.chatId) {
      _initializeChat();
    }
  }

  // ==========================================================
  // INITIALIZE CHAT
  // ==========================================================

  Future<void> _initializeChat() async {
    if (!mounted) {
      return;
    }

    setState(() {
      _loading = true;
      _thinking = false;
      _messages.clear();
      _currentChatId = null;
      _chatTitle = 'New Chat';
    });

    try {
      // IMPORTANT:
      //
      // Do NOT call:
      //
      // await widget.python.start();
      //
      // JazzHome owns the single Python process.

      // ------------------------------------------------------
      // EXISTING CHAT
      // ------------------------------------------------------

      if (widget.chatId != null &&
          widget.chatId!.trim().isNotEmpty) {
        await _openSelectedChat(
          widget.chatId!,
        );
      }

      // ------------------------------------------------------
      // NO SELECTED CHAT
      // ------------------------------------------------------

      else {
        await _loadLatestChat();
      }
    } catch (e) {
      debugPrint(
        '[ChatScreen] Initialization error: $e',
      );
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _loading = false;
    });

    _scrollToBottom();
  }

  // ==========================================================
  // OPEN SELECTED CHAT
  // ==========================================================

  Future<void> _openSelectedChat(
    String chatId,
  ) async {
    debugPrint(
      '[ChatScreen] Opening chat: $chatId',
    );

    try {
      final chat =
          await widget.python.openChat(
        chatId,
      );

      if (chat.isEmpty) {
        debugPrint(
          '[ChatScreen] Chat returned empty.',
        );

        return;
      }

      final id =
          chat['id']?.toString();

      final title =
          chat['title']?.toString();

      final messages =
          chat['messages'];

      final loadedMessages =
          <Map<String, dynamic>>[];

      if (messages is List) {
        for (final message in messages) {
          if (message is Map) {
            loadedMessages.add(
              Map<String, dynamic>.from(
                message,
              ),
            );
          }
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _messages
          ..clear()
          ..addAll(loadedMessages);

        _currentChatId =
            id ?? chatId;

        _chatTitle =
            title ?? 'New Chat';
      });

      debugPrint(
        '[ChatScreen] Loaded '
        '${_messages.length} messages.',
      );
    } catch (e) {
      debugPrint(
        '[ChatScreen] Open chat error: $e',
      );
    }
  }

  // ==========================================================
  // LOAD LATEST CHAT
  // ==========================================================

  Future<void> _loadLatestChat() async {
    try {
      final chats =
          await widget.python.getChats();

      if (chats.isEmpty) {
        if (!mounted) {
          return;
        }

        setState(() {
          _messages.clear();
          _currentChatId = null;
          _chatTitle = 'New Chat';
        });

        return;
      }

      // Backend returns latest first.
      final latestChat =
          chats.first;

      final id =
          latestChat['id']?.toString();

      if (id == null ||
          id.isEmpty) {
        return;
      }

      await _openSelectedChat(id);
    } catch (e) {
      debugPrint(
        '[ChatScreen] Load latest chat error: $e',
      );
    }
  }

  // ==========================================================
  // SEND MESSAGE
  // ==========================================================

  Future<void> _sendMessage() async {
    final text =
        _controller.text.trim();

    if (text.isEmpty) {
      return;
    }

    if (_thinking) {
      return;
    }

    // --------------------------------------------------------
    // CLEAR INPUT
    // --------------------------------------------------------

    _controller.clear();

    // --------------------------------------------------------
    // SHOW USER MESSAGE
    // --------------------------------------------------------

    setState(() {
      _messages.add({
        'role': 'user',
        'content': text,
      });

      _thinking = true;
    });

    _scrollToBottom();

    debugPrint(
      '[ChatScreen] Sending: $text',
    );

    try {
      // ------------------------------------------------------
      // SEND TO PYTHON
      // ------------------------------------------------------

      final response =
          await widget.python.sendMessage(
        text,
      );

      if (!mounted) {
        return;
      }

      // ------------------------------------------------------
      // ADD ASSISTANT RESPONSE
      // ------------------------------------------------------

      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': response,
        });

        _thinking = false;
      });

      debugPrint(
        '[ChatScreen] Response received.',
      );

      // ------------------------------------------------------
      // REFRESH CHAT TITLE
      // ------------------------------------------------------

      await _refreshChatInfo();

      _scrollToBottom();
    } catch (e) {
      debugPrint(
        '[ChatScreen] Send message error: $e',
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _thinking = false;

        _messages.add({
          'role': 'assistant',
          'content':
              'Sorry, something went wrong while processing your message.',
        });
      });

      _scrollToBottom();
    }
  }

  // ==========================================================
  // REFRESH CHAT INFORMATION
  // ==========================================================

  Future<void> _refreshChatInfo() async {
    try {
      final chats =
          await widget.python.getChats();

      if (chats.isEmpty) {
        return;
      }

      Map<String, dynamic>? currentChat;

      // ------------------------------------------------------
      // FIND CURRENT CHAT
      // ------------------------------------------------------

      if (_currentChatId != null) {
        for (final chat in chats) {
          final id =
              chat['id']?.toString();

          if (id == _currentChatId) {
            currentChat = chat;
            break;
          }
        }
      }

      // ------------------------------------------------------
      // FALLBACK
      // ------------------------------------------------------

      currentChat ??= chats.first;

      final newId =
          currentChat['id']?.toString();

      final newTitle =
          currentChat['title']?.toString();

      if (!mounted) {
        return;
      }

      setState(() {
        if (newId != null &&
            newId.isNotEmpty) {
          _currentChatId = newId;
        }

        if (newTitle != null &&
            newTitle.isNotEmpty) {
          _chatTitle = newTitle;
        }
      });

      debugPrint(
        '[ChatScreen] Title: $_chatTitle',
      );
    } catch (e) {
      debugPrint(
        '[ChatScreen] Refresh chat error: $e',
      );
    }
  }

  // ==========================================================
  // SCROLL
  // ==========================================================

  void _scrollToBottom() {
    WidgetsBinding.instance
        .addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration:
            const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    return Container(
      color: const Color(0xFF0F0F0F),

      child: Column(
        children: [
          _buildHeader(),

          Expanded(
            child: _loading
                ? _buildLoading()
                : _buildMessages(),
          ),

          _buildInput(),
        ],
      ),
    );
  }

  // ==========================================================
  // LOADING
  // ==========================================================

  Widget _buildLoading() {
    return const Center(
      child: SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: Color(0xFFBFA7FF),
        ),
      ),
    );
  }

  // ==========================================================
  // HEADER
  // ==========================================================

  Widget _buildHeader() {
    return Container(
      height: 64,

      padding:
          const EdgeInsets.symmetric(
        horizontal: 24,
      ),

      decoration:
          const BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Color(0xFF242424),
          ),
        ),
      ),

      child: Row(
        children: [
          const Icon(
            Icons.auto_awesome,
            color: Colors.white,
            size: 21,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              _chatTitle,
              maxLines: 1,
              overflow:
                  TextOverflow.ellipsis,

              style:
                  const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight:
                    FontWeight.w600,
              ),
            ),
          ),

          Container(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 7,
            ),

            decoration:
                BoxDecoration(
              color:
                  const Color(0xFF171717),
              borderRadius:
                  BorderRadius.circular(18),

              border: Border.all(
                color:
                    const Color(0xFF292929),
              ),
            ),

            child: Row(
              mainAxisSize:
                  MainAxisSize.min,

              children: [
                Container(
                  width: 7,
                  height: 7,

                  decoration:
                      const BoxDecoration(
                    color:
                        Color(0xFF45D483),
                    shape:
                        BoxShape.circle,
                  ),
                ),

                const SizedBox(width: 7),

                const Text(
                  'Local',
                  style:
                      TextStyle(
                    color:
                        Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // MESSAGES
  // ==========================================================

  Widget _buildMessages() {
    if (_messages.isEmpty &&
        !_thinking) {
      return _buildEmptyState();
    }

    return ListView.builder(
      controller:
          _scrollController,

      padding:
          const EdgeInsets.fromLTRB(
        32,
        28,
        32,
        24,
      ),

      itemCount:
          _messages.length +
              (_thinking ? 1 : 0),

      itemBuilder:
          (context, index) {
        if (_thinking &&
            index ==
                _messages.length) {
          return _buildThinking();
        }

        final message =
            _messages[index];

        final role =
            message['role']
                    ?.toString() ??
                'user';

        final content =
            message['content']
                    ?.toString() ??
                '';

        final isUser =
            role == 'user';

        return _buildMessage(
          content,
          isUser,
        );
      },
    );
  }

  // ==========================================================
  // EMPTY STATE
  // ==========================================================

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize:
            MainAxisSize.min,

        children: [
          Container(
            width: 58,
            height: 58,

            decoration:
                BoxDecoration(
              color:
                  const Color(0xFF171717),

              borderRadius:
                  BorderRadius.circular(18),

              border: Border.all(
                color:
                    const Color(0xFF292929),
              ),
            ),

            child: const Icon(
              Icons.auto_awesome,
              color: Colors.white,
              size: 27,
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'Start a conversation',

            style:
                TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight:
                  FontWeight.w500,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Ask anything to your local AI.',

            style:
                TextStyle(
              color: Colors.grey,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // MESSAGE BUBBLE
  // ==========================================================

  Widget _buildMessage(
    String text,
    bool isUser,
  ) {
    return Align(
      alignment: isUser
          ? Alignment.centerRight
          : Alignment.centerLeft,

      child: Container(
        constraints:
            const BoxConstraints(
          maxWidth: 720,
        ),

        margin:
            const EdgeInsets.only(
          bottom: 18,
        ),

        padding:
            const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 13,
        ),

        decoration:
            BoxDecoration(
          color: isUser
              ? const Color(0xFF2A2A2A)
              : const Color(0xFF191919),

          borderRadius:
              BorderRadius.circular(16),

          border: isUser
              ? null
              : Border.all(
                  color:
                      const Color(0xFF242424),
                ),
        ),

        child: SelectableText(
          text,

          style:
              const TextStyle(
            color: Colors.white,
            fontSize: 15,
            height: 1.55,
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // JAZZ THINKING
  // ==========================================================

  Widget _buildThinking() {
    return Align(
      alignment:
          Alignment.centerLeft,

      child: Container(
        margin:
            const EdgeInsets.only(
          bottom: 18,
        ),

        padding:
            const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),

        decoration:
            BoxDecoration(
          color:
              const Color(0xFF191919),

          borderRadius:
              BorderRadius.circular(14),

          border: Border.all(
            color:
                const Color(0xFF252525),
          ),
        ),

        child: Row(
          mainAxisSize:
              MainAxisSize.min,

          children: [
            const _ThinkingDots(),

            const SizedBox(width: 10),

            const Text(
              'Jazz is thinking...',

              style:
                  TextStyle(
                color: Colors.grey,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // INPUT
  // ==========================================================

  Widget _buildInput() {
    return Container(
      padding:
          const EdgeInsets.fromLTRB(
        24,
        10,
        24,
        20,
      ),

      child: ConstrainedBox(
        constraints:
            const BoxConstraints(
          maxWidth: 900,
        ),

        child: Container(
          padding:
              const EdgeInsets.only(
            left: 17,
            right: 7,
          ),

          decoration:
              BoxDecoration(
            color:
                const Color(0xFF1C1C1C),

            borderRadius:
                BorderRadius.circular(18),

            border: Border.all(
              color:
                  const Color(0xFF2A2A2A),
            ),
          ),

          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller:
                      _controller,

                  enabled:
                      !_thinking,

                  minLines: 1,
                  maxLines: 5,

                  textInputAction:
                      TextInputAction.send,

                  style:
                      const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                  ),

                  decoration:
                      const InputDecoration(
                    hintText:
                        'Message Jazz...',

                    hintStyle:
                        TextStyle(
                      color:
                          Color(0xFF777777),
                    ),

                    border:
                        InputBorder.none,

                    contentPadding:
                        EdgeInsets.symmetric(
                      vertical: 15,
                    ),
                  ),

                  onSubmitted: (_) {
                    _sendMessage();
                  },
                ),
              ),

              const SizedBox(width: 6),

              Container(
                width: 40,
                height: 40,

                decoration:
                    BoxDecoration(
                  color: _thinking
                      ? const Color(0xFF303030)
                      : Colors.white,

                  shape:
                      BoxShape.circle,
                ),

                child: IconButton(
                  padding:
                      EdgeInsets.zero,

                  onPressed:
                      _thinking
                          ? null
                          : _sendMessage,

                  icon: Icon(
                    Icons.arrow_upward,
                    size: 20,

                    color: _thinking
                        ? Colors.grey
                        : Colors.black,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();

    super.dispose();
  }
}

// ============================================================
// THINKING DOTS
// ============================================================

class _ThinkingDots
    extends StatefulWidget {
  const _ThinkingDots();

  @override
  State<_ThinkingDots> createState() =>
      _ThinkingDotsState();
}

class _ThinkingDotsState
    extends State<_ThinkingDots>
    with SingleTickerProviderStateMixin {

  late final AnimationController
      _controller;

  @override
  void initState() {
    super.initState();

    _controller =
        AnimationController(
      vsync: this,

      duration:
          const Duration(
        milliseconds: 1200,
      ),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();

    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return AnimatedBuilder(
      animation: _controller,

      builder:
          (context, child) {
        final value =
            _controller.value;

        return Row(
          mainAxisSize:
              MainAxisSize.min,

          children: [
            _dot(value, 0.0),

            const SizedBox(width: 3),

            _dot(value, 0.2),

            const SizedBox(width: 3),

            _dot(value, 0.4),
          ],
        );
      },
    );
  }

  Widget _dot(
    double value,
    double delay,
  ) {
    double progress =
        (value - delay) % 1.0;

    double opacity;

    if (progress < 0.5) {
      opacity =
          0.35 + (progress * 1.3);
    } else {
      opacity =
          1.0 -
              ((progress - 0.5) * 1.3);
    }

    opacity =
        opacity.clamp(0.25, 1.0);

    return Opacity(
      opacity: opacity,

      child: Container(
        width: 5,
        height: 5,

        decoration:
            const BoxDecoration(
          color:
              Color(0xFFBFA7FF),
          shape:
              BoxShape.circle,
        ),
      ),
    );
  }
}