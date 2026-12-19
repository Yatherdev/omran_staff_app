import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// P-12 offline queue — pending staff RPC calls persisted locally.
///
/// Jobs are appended when a write fails without connectivity and replayed
/// in FIFO order via [flush]. Jobs are keyed by RPC name + params so a
/// retry after success doesn't double-apply.
class StaffOfflineQueue {
  StaffOfflineQueue._();

  static const _key = 'staff_offline_queue_v1';

  static Future<List<Map<String, dynamic>>> _read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      return [
        for (final j in jsonDecode(raw) as List) Map<String, dynamic>.from(j as Map),
      ];
    } catch (_) {
      return [];
    }
  }

  static Future<void> _write(List<Map<String, dynamic>> jobs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(jobs));
  }

  /// Enqueue an RPC to run later. [label] is a short Arabic description
  /// shown in the queue screen.
  static Future<void> enqueue({
    required String rpc,
    required Map<String, dynamic> params,
    required String label,
  }) async {
    final jobs = await _read();
    // نفس العملية بنفس المدخلات مش بتتكرر في الطابور.
    final key = jsonEncode(params);
    jobs.removeWhere((j) => j['rpc'] == rpc && jsonEncode(j['params']) == key);
    jobs.add({
      'rpc': rpc,
      'params': params,
      'label': label,
      'created_at': DateTime.now().toIso8601String(),
    });
    await _write(jobs);
  }

  static Future<List<Map<String, dynamic>>> pending() => _read();

  static Future<int> count() async => (await _read()).length;

  /// Replay every pending job. Returns (succeeded, failed).
  /// Failed jobs stay in the queue; successful ones are removed.
  static bool _flushing = false;

  static Future<(int, int)> flush() async {
    // مفيش تشغيل متزامن مرتين للطابور، عشان مايحصلش تكرار.
    if (_flushing) return (0, 0);
    _flushing = true;
    try {
      return await _drain();
    } finally {
      _flushing = false;
    }
  }

  static Future<(int, int)> _drain() async {
    final jobs = await _read();
    if (jobs.isEmpty) return (0, 0);
    final client = Supabase.instance.client;
    var ok = 0, failed = 0;
    final remaining = <Map<String, dynamic>>[];
    for (final job in jobs) {
      try {
        await client.rpc(job['rpc'] as String,
            params: Map<String, dynamic>.from(job['params'] as Map));
        ok++;
      } catch (e) {
        if (kDebugMode) debugPrint('offline queue job failed: $e');
        failed++;
        remaining.add(job);
      }
    }
    await _write(remaining);
    return (ok, failed);
  }

  static Future<void> removeAt(int index) async {
    final jobs = await _read();
    if (index >= 0 && index < jobs.length) {
      jobs.removeAt(index);
      await _write(jobs);
    }
  }
}
