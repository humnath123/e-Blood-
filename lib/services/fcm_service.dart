import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/app_models.dart';
import 'eblood_api.dart';

/// Polls `/api/notifications` and surfaces unread notification counts across
/// the application without requiring native FCM platform binaries.
class FcmService extends ChangeNotifier {
  final EBloodApi api;
  Timer? _pollTimer;
  List<NotificationItem> _notifications = const [];
  bool _loading = false;

  FcmService(this.api);

  List<NotificationItem> get notifications => _notifications;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;
  bool get isLoading => _loading;

  void startPolling({Duration interval = const Duration(seconds: 45)}) {
    _pollTimer?.cancel();
    refresh();
    _pollTimer = Timer.periodic(interval, (_) => refresh());
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> refresh() async {
    if (!api.client.accessToken.isNotNullOrEmpty) return;
    _loading = true;
    notifyListeners();
    try {
      _notifications = await api.getNotifications();
    } catch (_) {
      // Non-fatal background refresh
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> markAsRead(int id) async {
    await api.markNotificationRead(id);
    _notifications = _notifications
        .map((n) => n.id == id
            ? NotificationItem(
                id: n.id,
                type: n.type,
                title: n.title,
                body: n.body,
                isRead: true,
                createdAt: n.createdAt,
              )
            : n)
        .toList();
    notifyListeners();
  }

  Future<void> markAllRead() async {
    await api.markAllNotificationsRead();
    _notifications = _notifications
        .map((n) => NotificationItem(
              id: n.id,
              type: n.type,
              title: n.title,
              body: n.body,
              isRead: true,
              createdAt: n.createdAt,
            ))
        .toList();
    notifyListeners();
  }

  Future<void> deleteNotification(int id) async {
    await api.deleteNotification(id);
    _notifications = _notifications.where((n) => n.id != id).toList();
    notifyListeners();
  }

  void clear() {
    stopPolling();
    _notifications = const [];
    notifyListeners();
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }
}

extension on String? {
  bool get isNotNullOrEmpty => this != null && this!.isNotEmpty;
}
