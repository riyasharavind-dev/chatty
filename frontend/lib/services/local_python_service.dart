import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Direct Flutter <-> Python communication.
///
/// Flutter
///    │
///    │ stdin
///    ▼
/// Python main.py
///    │
///    │ stdout
///    ▼
/// Flutter
///
/// Only ONE Python process is used.
class LocalPythonService {
  Process? _process;

  StreamSubscription<String>? _stdoutSubscription;
  StreamSubscription<String>? _stderrSubscription;

  final List<String> _lines = [];

  Completer<void>? _lineAvailable;

  Future<void>? _startingFuture;

  // ============================================================
  // COMMAND QUEUE
  // ============================================================

  /// Python has only one stdin/stdout channel.
  ///
  /// Therefore commands must execute one at a time.
  Future<void> _commandQueue = Future<void>.value();

  bool _isStopping = false;

  bool get isRunning => _process != null;

  // ============================================================
  // START PYTHON
  // ============================================================

  Future<void> start() async {
    // Already running.
    if (_process != null) {
      return;
    }

    // Another caller is already starting Python.
    if (_startingFuture != null) {
      await _startingFuture;
      return;
    }

    final completer = Completer<void>();

    _startingFuture = completer.future;

    try {
      // --------------------------------------------------------
      // PROJECT ROOT
      // --------------------------------------------------------

      final projectRoot =
          Directory.current.parent.path;

      print(
        '[Flutter] Project root: $projectRoot',
      );

      // --------------------------------------------------------
      // PYTHON PATH
      // --------------------------------------------------------

      final pythonPath = Platform.isWindows
          ? r'.\venv\Scripts\python.exe'
          : './venv/bin/python';

      print(
        '[Flutter] Starting Python framework...',
      );

      // --------------------------------------------------------
      // START PROCESS
      // --------------------------------------------------------

      final process = await Process.start(
        pythonPath,
        const [
          '-u',
          '-m',
          'framework.main',
        ],
        workingDirectory: projectRoot,
        runInShell: true,
        environment: {
          ...Platform.environment,

          // Force UTF-8.
          'PYTHONUTF8': '1',
          'PYTHONIOENCODING': 'utf-8',
        },
      );

      _process = process;

      print(
        '[Flutter] Python process started.',
      );

      // --------------------------------------------------------
      // STDOUT
      // --------------------------------------------------------

      _stdoutSubscription = process.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(
        (line) {
          print('[Python] $line');

          _lines.add(line);

          // Wake up anyone waiting for stdout.
          final waiter = _lineAvailable;

          _lineAvailable = null;

          if (waiter != null &&
              !waiter.isCompleted) {
            waiter.complete();
          }
        },
        onError: (error) {
          print(
            '[Python stdout error] $error',
          );
        },
        onDone: () {
          print(
            '[Python] stdout closed.',
          );

          final waiter = _lineAvailable;

          _lineAvailable = null;

          if (waiter != null &&
              !waiter.isCompleted) {
            waiter.complete();
          }
        },
      );

      // --------------------------------------------------------
      // STDERR
      // --------------------------------------------------------

      _stderrSubscription = process.stderr
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(
        (line) {
          print(
            '[Python ERROR] $line',
          );
        },
        onError: (error) {
          print(
            '[Python stderr error] $error',
          );
        },
      );

      // --------------------------------------------------------
      // PROCESS EXIT
      // --------------------------------------------------------

      process.exitCode.then(
        (code) {
          print(
            '[Python] Process exited with code: $code',
          );

          _process = null;

          final waiter = _lineAvailable;

          _lineAvailable = null;

          if (waiter != null &&
              !waiter.isCompleted) {
            waiter.complete();
          }
        },
      );

      if (!completer.isCompleted) {
        completer.complete();
      }
    } catch (e) {
      print(
        '[Flutter] Failed to start Python: $e',
      );

      _process = null;

      if (!completer.isCompleted) {
        completer.completeError(e);
      }

      rethrow;
    } finally {
      _startingFuture = null;
    }

    await completer.future;
  }

  // ============================================================
  // COMMAND SERIALIZER
  // ============================================================

  Future<T> _runCommand<T>(
    Future<T> Function() command,
  ) {
    final completer = Completer<T>();

    _commandQueue = _commandQueue.then(
      (_) async {
        try {
          final result = await command();

          if (!completer.isCompleted) {
            completer.complete(result);
          }
        } catch (e, stack) {
          if (!completer.isCompleted) {
            completer.completeError(
              e,
              stack,
            );
          }
        }
      },
    );

    return completer.future;
  }

  // ============================================================
  // WAIT FOR NEXT LINE
  // ============================================================

  Future<String?> _nextLine({
    Duration timeout =
        const Duration(minutes: 5),
  }) async {
    final deadline =
        DateTime.now().add(timeout);

    while (true) {
      // Already received.
      if (_lines.isNotEmpty) {
        return _lines.removeAt(0);
      }

      // Python stopped.
      if (_process == null) {
        return null;
      }

      final remaining =
          deadline.difference(
        DateTime.now(),
      );

      if (remaining.isNegative) {
        return null;
      }

      final waiter = Completer<void>();

      _lineAvailable = waiter;

      try {
        await waiter.future.timeout(
          remaining,
        );
      } on TimeoutException {
        return null;
      } finally {
        if (identical(
          _lineAvailable,
          waiter,
        )) {
          _lineAvailable = null;
        }
      }
    }
  }

  // ============================================================
  // WAIT FOR PREFIX
  // ============================================================

  /// IMPORTANT:
  ///
  /// Python's input("You: ") does NOT print a newline.
  ///
  /// Therefore Python can produce:
  ///
  ///     You: Bot: Hello!
  ///
  /// instead of:
  ///
  ///     Bot: Hello!
  ///
  /// Same for:
  ///
  ///     You: SYSTEM:CHATS:{...}
  ///
  /// So we search for the prefix ANYWHERE in the line.
  ///
  Future<String?> _waitForPrefix(
    String prefix, {
    Duration timeout =
        const Duration(minutes: 5),
  }) async {
    while (true) {
      final line = await _nextLine(
        timeout: timeout,
      );

      if (line == null) {
        return null;
      }

      // --------------------------------------------------------
      // FIX:
      // Search anywhere in the line.
      // --------------------------------------------------------

      final index = line.indexOf(prefix);

      if (index != -1) {
        return line.substring(index);
      }

      // Ignore unrelated startup/output lines.
    }
  }

  // ============================================================
  // SEND NORMAL CHAT MESSAGE
  // ============================================================

  Future<String> sendMessage(
    String message,
  ) {
    return _runCommand<String>(
      () async {
        await start();

        if (_process == null) {
          return 'Could not start the Python framework.';
        }

        final text = message.trim();

        if (text.isEmpty) {
          return '';
        }

        print(
          '[Flutter → Python] $text',
        );

        // ------------------------------------------------------
        // SEND
        // ------------------------------------------------------

        _process!.stdin.writeln(text);

        await _process!.stdin.flush();

        // ------------------------------------------------------
        // WAIT FOR BOT
        // ------------------------------------------------------

        final line = await _waitForPrefix(
          'Bot:',
        );

        if (line == null) {
          return 'Python framework did not return a response.';
        }

        // line is now guaranteed to start with Bot:
        final response = line
            .substring('Bot:'.length)
            .trim();

        print(
          '[Python → Flutter] $response',
        );

        return response;
      },
    );
  }

  // ============================================================
  // NEW CHAT
  // ============================================================

  Future<Map<String, dynamic>> newChat() {
    return _runCommand<
        Map<String, dynamic>>(
      () async {
        await start();

        if (_process == null) {
          return {};
        }

        print(
          '[Flutter → Python] /new',
        );

        _process!.stdin.writeln('/new');

        await _process!.stdin.flush();

        final line = await _waitForPrefix(
          'SYSTEM:NEW_CHAT:',
        );

        if (line == null) {
          return {};
        }

        try {
          final jsonText = line.substring(
            'SYSTEM:NEW_CHAT:'.length,
          );

          final decoded =
              jsonDecode(jsonText);

          if (decoded is Map) {
            return Map<String, dynamic>.from(
              decoded,
            );
          }
        } catch (e) {
          print(
            '[Flutter] New chat JSON error: $e',
          );
        }

        return {};
      },
    );
  }

  // ============================================================
  // GET ALL CHATS
  // ============================================================

  Future<List<Map<String, dynamic>>>
      getChats() {
    return _runCommand<
        List<Map<String, dynamic>>>(
      () async {
        await start();

        if (_process == null) {
          return [];
        }

        print(
          '[Flutter → Python] /chats',
        );

        _process!.stdin.writeln('/chats');

        await _process!.stdin.flush();

        final line = await _waitForPrefix(
          'SYSTEM:CHATS:',
        );

        if (line == null) {
          print(
            '[Flutter] No SYSTEM:CHATS response.',
          );

          return [];
        }

        try {
          final jsonText = line.substring(
            'SYSTEM:CHATS:'.length,
          );

          final decoded =
              jsonDecode(jsonText);

          if (decoded is List) {
            return decoded
                .whereType<Map>()
                .map(
                  (item) =>
                      Map<String, dynamic>.from(
                    item,
                  ),
                )
                .toList();
          }
        } catch (e) {
          print(
            '[Flutter] Chats JSON error: $e',
          );
        }

        return [];
      },
    );
  }

  // ============================================================
  // OPEN CHAT
  // ============================================================

  Future<Map<String, dynamic>>
      openChat(
    String chatId,
  ) {
    return _runCommand<
        Map<String, dynamic>>(
      () async {
        await start();

        if (_process == null) {
          return {};
        }

        final id = chatId.trim();

        if (id.isEmpty) {
          return {};
        }

        print(
          '[Flutter → Python] /open $id',
        );

        _process!.stdin.writeln(
          '/open $id',
        );

        await _process!.stdin.flush();

        final line = await _waitForPrefix(
          'SYSTEM:OPENED:',
        );

        if (line == null) {
          return {};
        }

        try {
          final jsonText = line.substring(
            'SYSTEM:OPENED:'.length,
          );

          final decoded =
              jsonDecode(jsonText);

          if (decoded is Map) {
            return Map<String, dynamic>.from(
              decoded,
            );
          }
        } catch (e) {
          print(
            '[Flutter] Open chat JSON error: $e',
          );
        }

        return {};
      },
    );
  }

  // ============================================================
  // GET CURRENT HISTORY
  // ============================================================

  Future<List<Map<String, dynamic>>>
      getHistory() {
    return _runCommand<
        List<Map<String, dynamic>>>(
      () async {
        await start();

        if (_process == null) {
          return [];
        }

        print(
          '[Flutter → Python] /history',
        );

        _process!.stdin.writeln('/history');

        await _process!.stdin.flush();

        final line = await _waitForPrefix(
          'SYSTEM:HISTORY:',
        );

        if (line == null) {
          return [];
        }

        try {
          final jsonText = line.substring(
            'SYSTEM:HISTORY:'.length,
          );

          final decoded =
              jsonDecode(jsonText);

          if (decoded is List) {
            return decoded
                .whereType<Map>()
                .map(
                  (item) =>
                      Map<String, dynamic>.from(
                    item,
                  ),
                )
                .toList();
          }
        } catch (e) {
          print(
            '[Flutter] History JSON error: $e',
          );
        }

        return [];
      },
    );
  }

  // ============================================================
  // CLEAR CHAT
  // ============================================================

  Future<bool> clearChat() {
    return _runCommand<bool>(
      () async {
        await start();

        if (_process == null) {
          return false;
        }

        print(
          '[Flutter → Python] /clear',
        );

        _process!.stdin.writeln('/clear');

        await _process!.stdin.flush();

        final line = await _waitForPrefix(
          'SYSTEM:CLEARED',
        );

        return line != null;
      },
    );
  }

  // ============================================================
  // DELETE CHAT
  // ============================================================

  Future<bool> deleteChat(
    String chatId,
  ) {
    return _runCommand<bool>(
      () async {
        await start();

        if (_process == null) {
          return false;
        }

        final id = chatId.trim();

        if (id.isEmpty) {
          return false;
        }

        print(
          '[Flutter → Python] /delete $id',
        );

        _process!.stdin.writeln(
          '/delete $id',
        );

        await _process!.stdin.flush();

        final line = await _waitForPrefix(
          'SYSTEM:DELETED:',
        );

        return line != null;
      },
    );
  }

  // ============================================================
  // RENAME CHAT
  // ============================================================

  Future<bool> renameChat(
    String chatId,
    String title,
  ) {
    return _runCommand<bool>(
      () async {
        await start();

        if (_process == null) {
          return false;
        }

        final id = chatId.trim();
        final cleanTitle = title.trim();

        if (id.isEmpty ||
            cleanTitle.isEmpty) {
          return false;
        }

        print(
          '[Flutter → Python] '
          '/rename $id|$cleanTitle',
        );

        _process!.stdin.writeln(
          '/rename $id|$cleanTitle',
        );

        await _process!.stdin.flush();

        final line = await _waitForPrefix(
          'SYSTEM:RENAMED:',
        );

        return line != null;
      },
    );
  }

  // ============================================================
  // STOP
  // ============================================================

  Future<void> stop() async {
    if (_isStopping) {
      return;
    }

    _isStopping = true;

    print(
      '[Flutter] Stopping Python framework...',
    );

    try {
      if (_process != null) {
        _process!.stdin.writeln('/exit');

        await _process!.stdin.flush();

        await Future.delayed(
          const Duration(
            milliseconds: 300,
          ),
        );
      }
    } catch (_) {}

    await _stdoutSubscription?.cancel();
    await _stderrSubscription?.cancel();

    try {
      _process?.kill();
    } catch (_) {}

    _process = null;

    _stdoutSubscription = null;
    _stderrSubscription = null;

    _lines.clear();

    _lineAvailable = null;

    _startingFuture = null;

    _isStopping = false;
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  Future<void> dispose() async {
    await stop();
  }
}