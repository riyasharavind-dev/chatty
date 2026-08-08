import 'package:flutter/material.dart';

import 'screens/chat_screen.dart';
import 'services/local_python_service.dart';
import 'widgets/sidebar.dart';

class JazzApp extends StatelessWidget {
  const JazzApp({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Jazz',

      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor:
            const Color(0xFF0F1115),
        fontFamily: 'Arial',

        colorScheme: ColorScheme.fromSeed(
          seedColor:
              const Color(0xFF6C63FF),
          brightness: Brightness.dark,
        ),

        useMaterial3: true,
      ),

      home: const JazzHome(),
    );
  }
}

// ============================================================
// JAZZ HOME
// ============================================================

class JazzHome extends StatefulWidget {
  const JazzHome({
    super.key,
  });

  @override
  State<JazzHome> createState() =>
      _JazzHomeState();
}

class _JazzHomeState
    extends State<JazzHome> {

  // ==========================================================
  // ONE PYTHON SERVICE
  // ==========================================================

  late final LocalPythonService _python;

  // ==========================================================
  // STARTUP
  // ==========================================================

  bool _pythonReady = false;

  // ==========================================================
  // SELECTED CHAT
  // ==========================================================

  String? _selectedChatId;

  int _screenVersion = 0;

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();

    _python =
        LocalPythonService();

    _initialize();
  }

  // ==========================================================
  // INITIALIZE
  // ==========================================================

  Future<void> _initialize() async {
    try {
      debugPrint(
        '[JazzHome] Starting Python...',
      );

      await _python.start();

      debugPrint(
        '[JazzHome] Python started successfully.',
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _pythonReady = true;
      });
    } catch (e) {
      debugPrint(
        '[JazzHome] Python startup error: $e',
      );
    }
  }

  // ==========================================================
  // OPEN CHAT
  // ==========================================================

  void _openChat(
    String chatId,
  ) {
    if (chatId.trim().isEmpty) {
      return;
    }

    debugPrint(
      '[JazzHome] Opening chat: $chatId',
    );

    setState(() {
      _selectedChatId =
          chatId;

      _screenVersion++;
    });
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    // --------------------------------------------------------
    // PYTHON STARTING
    // --------------------------------------------------------

    if (!_pythonReady) {
      return const Scaffold(
        backgroundColor:
            Color(0xFF0F1115),

        body: Center(
          child: SizedBox(
            width: 24,
            height: 24,

            child:
                CircularProgressIndicator(
              strokeWidth: 2,

              color:
                  Color(0xFFBFA7FF),
            ),
          ),
        ),
      );
    }

    // --------------------------------------------------------
    // MAIN UI
    // --------------------------------------------------------

    return Scaffold(
      backgroundColor:
          const Color(0xFF0F1115),

      body: Row(
        children: [

          // ==================================================
          // SIDEBAR
          // ==================================================

          Sidebar(
            python: _python,

            onChatSelected:
                _openChat,

            onNewChat: () {},
          ),

          // ==================================================
          // CHAT
          // ==================================================

          Expanded(
            child: ChatScreen(
              key: ValueKey(
                'chat-$_selectedChatId-$_screenVersion',
              ),

              python: _python,

              chatId:
                  _selectedChatId,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    debugPrint(
      '[JazzHome] Stopping Python...',
    );

    _python.stop();

    super.dispose();
  }
}