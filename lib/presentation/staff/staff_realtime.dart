import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Global realtime tick — emits a new value whenever any table the staff
/// app cares about changes. List/detail providers `ref.watch` this so they
/// refetch automatically (push-style realtime without rewriting queries).
///
/// Requires the tables to be members of the `supabase_realtime` publication
/// (migration 20261208000025_realtime_publication.sql).
final staffDbTickProvider = StreamProvider<int>((ref) async* {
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

  const tables = [
    'requests',
    'quotes',
    'quote_versions',
    'quote_items',
    'order_payments',
    'payment_proofs',
    'order_refunds',
    'order_contracts',
    'order_stages',
    'order_reviews',
    'order_review_notes',
    'order_change_requests',
    'deliveries',
    'conversations',
    'messages',
    'notifications',
    'complaints',
    'bookings',
    'staff_members',
    'staff_password_reset_requests',
  ];

  var channel = client.channel('staff-db-tick');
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
