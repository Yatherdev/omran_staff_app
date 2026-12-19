import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'staff_feedback.dart';
import 'staff_scaffold.dart';
import 'staff_toast.dart';

/// Shared async-state wrapper — kills the ~70 copies of the
/// `value.when(loading/error/data)` → StaffScaffold boilerplate.
///
/// Two flavours:
/// - [StaffAsyncScaffold]: full screen (app bar + body) for providers
///   watched at screen level.
/// - [StaffAsync]: inline widget for providers watched inside a body.

/// No-op close handler shared by every screen that isn't pushed.
void staffNoop() {}

/// Default close: pop if possible, else nothing.
VoidCallback staffClose(BuildContext context) =>
    () => Navigator.of(context).maybePop();

class StaffAsyncScaffold<T> extends StatelessWidget {
  const StaffAsyncScaffold({
    super.key,
    required this.value,
    required this.title,
    required this.children,
    this.subtitle,
    this.subtitleOf,
    this.titleOf,
    this.onClose,
    this.onRetry,
    this.onRefresh,
    this.loadingRows = 5,
    this.width = StaffContentWidth.list,
    this.errorMessage = 'حصل خطأ',
  });

  final AsyncValue<T> value;
  final String title;

  /// Static subtitle (loading/error states).
  final String? subtitle;

  /// Data-driven subtitle — wins over [subtitle] in the data state.
  final String? Function(T data)? subtitleOf;

  /// Data-driven title — wins over [title] in the data state.
  final String? Function(T data)? titleOf;

  /// Body children for the data state.
  final List<Widget> Function(T data) children;
  final VoidCallback? onClose;
  final VoidCallback? onRetry;

  /// Pull-to-refresh handler. Falls back to [onRetry] (which almost
  /// always invalidates the same provider) when not provided.
  final Future<void> Function()? onRefresh;
  final int loadingRows;
  final StaffContentWidth width;
  final String errorMessage;

  Future<void> Function()? get _refresh {
    final r = onRefresh;
    if (r != null) return r;
    final retry = onRetry;
    if (retry == null) return null;
    return () async => retry();
  }

  @override
  Widget build(BuildContext context) {
    Widget scaffold(Widget body,
            {String? title, String? sub}) =>
        StaffScaffold(
          appBar: StaffAppBar(
            title: title ?? this.title,
            subtitle: sub,
            onClose: onClose ?? staffNoop,
          ),
          body: body,
        );

    return value.when(
      loading: () => scaffold(
        StaffBody(children: [StaffLoadingTable(rows: loadingRows)]),
        sub: subtitle,
      ),
      error: (e, _) => scaffold(
        StaffBody(children: [
          StaffErrorState(
            // رسالة الخريطة العربية، مش «حصل خطأ» ثابت.
            message: staffErrorMessage(e),
            onRetry: onRetry ?? staffNoop,
          ),
        ]),
        sub: subtitle,
      ),
      data: (d) => scaffold(
        StaffBody(width: width, onRefresh: _refresh, children: children(d)),
        title: titleOf?.call(d),
        sub: subtitleOf?.call(d) ?? subtitle,
      ),
    );
  }
}

/// Body-level async switch — same states without the app bar, for
/// providers watched inside an existing [StaffBody].
class StaffAsyncBody<T> extends StatelessWidget {
  const StaffAsyncBody({
    super.key,
    required this.value,
    required this.children,
    this.onRetry,
    this.onRefresh,
    this.loadingRows = 5,
    this.width = StaffContentWidth.list,
    this.errorMessage = 'حصل خطأ',
  });

  final AsyncValue<T> value;
  final List<Widget> Function(T data) children;
  final VoidCallback? onRetry;

  /// Pull-to-refresh handler. Falls back to [onRetry] when not provided.
  final Future<void> Function()? onRefresh;
  final int loadingRows;
  final StaffContentWidth width;
  final String errorMessage;

  @override
  Widget build(BuildContext context) {
    Future<void> Function()? refresh = onRefresh;
    final retry = onRetry;
    refresh ??= retry == null ? null : () async => retry();
    return value.when(
      loading: () => StaffBody(
        children: [StaffLoadingTable(rows: loadingRows)],
      ),
      error: (e, _) => StaffBody(children: [
        StaffErrorState(
          message: staffErrorMessage(e),
          onRetry: onRetry ?? staffNoop,
        ),
      ]),
      data: (d) => StaffBody(
        width: width,
        onRefresh: refresh,
        children: children(d),
      ),
    );
  }
}

/// Inline async switch for a single widget slot inside a body.
class StaffAsync<T> extends StatelessWidget {
  const StaffAsync({
    super.key,
    required this.value,
    required this.builder,
    this.loading,
    this.error,
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final Widget? loading;
  final Widget? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => loading ?? const StaffLoadingTable(rows: 3),
      error: (e, _) =>
          error ?? StaffErrorState(message: 'حصل خطأ', onRetry: onRetry ?? staffNoop),
      data: builder,
    );
  }
}
