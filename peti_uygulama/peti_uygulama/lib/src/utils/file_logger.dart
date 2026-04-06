
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class FileLogger {
  static final FileLogger _instance = FileLogger._internal();

  factory FileLogger() {
    return _instance;
  }

  FileLogger._internal();

  Future<File> get _logFile async {
    final directory = await getApplicationDocumentsDirectory();
    final path = directory.path;
    return File('$path/app_logs.txt');
  }

  Future<void> logError(String source, Object error, StackTrace? stackTrace) async {
    try {
      final file = await _logFile;
      final timestamp = DateTime.now().toIso8601String();
      
      final logMessage = StringBuffer();
      logMessage.writeln('[$timestamp] Error in $source:');
      logMessage.writeln('Exception: $error');
      if (stackTrace != null) {
        logMessage.writeln('StackTrace:');
        logMessage.writeln(stackTrace.toString());
      }
      logMessage.writeln('--------------------------------------------------');

      await file.writeAsString(
        logMessage.toString(),
        mode: FileMode.append,
      );
      
      print('Logged error to: ${file.path}');
    } catch (e) {
      print('Failed to write log to file: $e');
    }
  }

  Future<String> getLogPath() async {
    final file = await _logFile;
    return file.path;
  }
  
  Future<void> clearLogs() async {
    try {
      final file = await _logFile;
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      print('Failed to clear logs: $e');
    }
  }
}
