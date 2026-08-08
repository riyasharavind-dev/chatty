import 'package:flutter/material.dart';

import '../services/local_python_service.dart';

class Sidebar extends StatefulWidget {
  final LocalPythonService python;

  final Function(String chatId)?
      onChatSelected;

  final VoidCallback? onNewChat;

  const Sidebar({
    super.key,
    required this.python,
    this.onChatSelected,
    this.onNewChat,
  });

  @override
  State<Sidebar> createState() =>
      _SidebarState();
}

class _SidebarState
    extends State<Sidebar> {

  // ==========================================================
  // DATA
  // ==========================================================

  List<Map<String, dynamic>> _chats =
      [];

  bool _loading = true;

  String? _selectedChatId;

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();

    _loadChats();
  }

  // ==========================================================
  // LOAD CHATS
  // ==========================================================

  Future<void> _loadChats() async {
    try {
      // IMPORTANT:
      //
      // Do NOT call widget.python.start()
      //
      // JazzHome starts the single shared
      // Python process.

      final chats =
          await widget.python.getChats();

      if (!mounted) {
        return;
      }

      setState(() {
        _chats = chats;
        _loading = false;
      });

      debugPrint(
        '[Sidebar] Loaded '
        '${chats.length} chats.',
      );
    } catch (e) {
      debugPrint(
        '[Sidebar] Load chats error: $e',
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _loading = false;
      });
    }
  }

  // ==========================================================
  // NEW CHAT
  // ==========================================================

  Future<void> _createNewChat() async {
    try {
      final chat =
          await widget.python.newChat();

      final chatId =
          chat['chat_id']?.toString();

      if (chatId == null ||
          chatId.isEmpty) {
        debugPrint(
          '[Sidebar] New chat returned no ID.',
        );

        return;
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _selectedChatId = chatId;
      });

      // Reload sidebar.
      await _loadChats();

      if (!mounted) {
        return;
      }

      // Tell JazzHome to open it.
      widget.onChatSelected?.call(
        chatId,
      );

      widget.onNewChat?.call();
    } catch (e) {
      debugPrint(
        '[Sidebar] New chat error: $e',
      );
    }
  }

  // ==========================================================
  // SELECT CHAT
  // ==========================================================

  void _selectChat(
    String chatId,
  ) {
    if (chatId.isEmpty) {
      return;
    }

    setState(() {
      _selectedChatId = chatId;
    });

    widget.onChatSelected?.call(
      chatId,
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    return Container(
      width: 250,

      decoration:
          const BoxDecoration(
        color: Color(0xFF141414),

        border: Border(
          right: BorderSide(
            color: Color(0xFF242424),
          ),
        ),
      ),

      child: Column(
        children: [
          _buildTop(),

          const Divider(
            color: Color(0xFF242424),
            height: 1,
          ),

          Expanded(
            child:
                _buildChatList(),
          ),

          _buildBottom(),
        ],
      ),
    );
  }

  // ==========================================================
  // TOP
  // ==========================================================

  Widget _buildTop() {
    return Padding(
      padding:
          const EdgeInsets.all(15),

      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 35,
                height: 35,

                decoration:
                    BoxDecoration(
                  color:
                      const Color(0xFF181818),

                  borderRadius:
                      BorderRadius.circular(11),

                  border: Border.all(
                    color:
                        const Color(0xFF303030),
                  ),
                ),

                child: const Icon(
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 20,
                ),
              ),

              const SizedBox(width: 10),

              const Text(
                'Jazz',

                style:
                    TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight:
                      FontWeight.w600,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,

            child:
                OutlinedButton.icon(
              onPressed:
                  _createNewChat,

              icon:
                  const Icon(
                Icons.add,
                size: 18,
              ),

              label:
                  const Text(
                'New Chat',
              ),

              style:
                  OutlinedButton.styleFrom(
                foregroundColor:
                    Colors.white,

                side:
                    const BorderSide(
                  color:
                      Color(0xFF303030),
                ),

                padding:
                    const EdgeInsets
                        .symmetric(
                  vertical: 13,
                ),

                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(
                    12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // CHAT LIST
  // ==========================================================

  Widget _buildChatList() {
    if (_loading) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,

          child:
              CircularProgressIndicator(
            strokeWidth: 2,
            color:
                Color(0xFFBFA7FF),
          ),
        ),
      );
    }

    if (_chats.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize:
              MainAxisSize.min,

          children: [
            Icon(
              Icons.chat_bubble_outline,
              color:
                  Colors.grey.shade700,
              size: 25,
            ),

            const SizedBox(height: 10),

            const Text(
              'No conversations yet',

              style:
                  TextStyle(
                color: Colors.grey,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 10,
      ),

      itemCount:
          _chats.length,

      itemBuilder:
          (context, index) {
        final chat =
            _chats[index];

        final id =
            chat['id']
                    ?.toString() ??
                '';

        final title =
            chat['title']
                    ?.toString() ??
                'New Chat';

        return _buildChatItem(
          id,
          title,
        );
      },
    );
  }

  // ==========================================================
  // CHAT ITEM
  // ==========================================================

  Widget _buildChatItem(
    String id,
    String title,
  ) {
    final selected =
        id == _selectedChatId;

    return Container(
      margin:
          const EdgeInsets.only(
        bottom: 2,
      ),

      decoration:
          BoxDecoration(
        color: selected
            ? const Color(0xFF242424)
            : Colors.transparent,

        borderRadius:
            BorderRadius.circular(8),
      ),

      child: Material(
        color: Colors.transparent,

        child: InkWell(
          borderRadius:
              BorderRadius.circular(8),

          onTap: () {
            _selectChat(id);
          },

          child: Padding(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 11,
            ),

            child: Row(
              children: [
                Icon(
                  Icons.chat_bubble_outline,

                  color: selected
                      ? Colors.white
                      : Colors.grey,

                  size: 17,
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    title,

                    maxLines: 1,

                    overflow:
                        TextOverflow.ellipsis,

                    style:
                        TextStyle(
                      color: selected
                          ? Colors.white
                          : Colors.white70,

                      fontSize: 14,

                      fontWeight: selected
                          ? FontWeight.w500
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // BOTTOM
  // ==========================================================

  Widget _buildBottom() {
    return Container(
      padding:
          const EdgeInsets.fromLTRB(
        12,
        8,
        12,
        14,
      ),

      decoration:
          const BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Color(0xFF242424),
          ),
        ),
      ),

      child: Column(
        children: [
          _bottomItem(
            Icons.settings_outlined,
            'Settings',
          ),

          _bottomItem(
            Icons.info_outline,
            'About',
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // BOTTOM ITEM
  // ==========================================================

  Widget _bottomItem(
    IconData icon,
    String title,
  ) {
    // IMPORTANT:
    //
    // Do not use ListTile here.
    //
    // This avoids:
    //
    // "ListTile background color or ink
    // splashes may be invisible."

    return Material(
      color: Colors.transparent,

      child: InkWell(
        borderRadius:
            BorderRadius.circular(8),

        onTap: () {},

        child: Padding(
          padding:
              const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 10,
          ),

          child: Row(
            children: [
              Icon(
                icon,
                color: Colors.grey,
                size: 19,
              ),

              const SizedBox(width: 12),

              Text(
                title,

                style:
                    const TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}