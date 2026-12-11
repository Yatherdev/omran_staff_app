import 'dart:io';

/// TEMP boot diagnostics: file logging survives logcat throttling.
/// Tries several app-writable locations since Directory.systemTemp is
/// unreliable on Android.
void bootLog(String m) {
  final line = '${DateTime.now().toIso8601String()} $m\n';
  for (final dir in [
    '/data/user/0/com.example.omran_staff/cache',
    '/data/data/com.example.omran_staff/cache',
  ]) {
    try {
      File('$dir/omran_boot.log')
          .writeAsStringSync(line, mode: FileMode.append, flush: true);
      return;
    } catch (_) {}
  }
}
