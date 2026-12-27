import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Realtime ticks — each provider watches a group of tables and emits a new
/// value whenever one of them changes. List/detail providers `ref.watch` the
/// tick that matches their data, so a payment proof doesn't refresh the
/// production board and a chat message doesn't reload the money screens.
///
/// Requires the tables to be members of the `supabase_realtime` publication
/// (migration 20261208000025_realtime_publication.sql).
StreamProvider<int> _channelTick(String name, List<String> tables) {
  return StreamProvider<int>((ref) async* {
    final client = Supabase.instance.client;
    final ctrl = StreamController<int>();
    var n = 0;

    Timer? debounce;

    void bump(PostgresChangePayload _) {
      debounce?.cancel();
      debounce = Timer(const Duration(milliseconds: 400), () {
        if (!ctrl.isClosed) ctrl.add(++n);
      });
    }

    var channel = client.channel(name);
    for (final t in tables) {
      channel = channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: t,
        callback: bump,
      );
    }
    channel.subscribe();
    ref.onDispose(() {
      debounce?.cancel();
      ctrl.close();
      client.removeChannel(channel);
    });

    // Seed value so watchers get an initial AsyncData immediately.
    yield 0;
    yield* ctrl.stream;
  });
}

/// الطلبات والمراحل والمراجعات والتنبيهات والشات اللي بيتغيّر معاها.
final staffOrdersTickProvider = _channelTick('staff-orders-tick', const [
  'requests',
  'quotes',
  'quote_versions',
  'quote_items',
  'order_stages',
  'order_reviews',
  'order_review_notes',
  'order_review_note_replies',
  'order_change_requests',
  'deliveries',
  'bookings',
  'complaints',
  'notifications',
  // المهام: إغلاق مهمة لازم يطردها من شاشة المهام عند أي حد فاتحها،
  // وده اللي بيحرّك staffOrdersTickProvider على كل الأجهزة.
  'tasks',
]);

/// الفلوس: الدفعات وإثباتاتها والاسترداد والعقود.
final staffMoneyTickProvider = _channelTick('staff-money-tick', const [
  'order_payments',
  'payment_proofs',
  'order_refunds',
  'order_contracts',
]);

/// المحادثات والرسايل.
final staffChatTickProvider = _channelTick('staff-chat-tick', const [
  'conversations',
  'messages',
]);

/// الفريق وطلبات تغيير كلمة السر.
final staffTeamTickProvider = _channelTick('staff-team-tick', const [
  'staff_members',
  'staff_password_reset_requests',
]);
