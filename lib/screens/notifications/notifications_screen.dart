import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/eblood_api.dart';
import '../../services/fcm_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/widgets.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _category = 'ALL';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FcmService>().refresh();
    });
  }

  Future<void> _openPreferencesDialog() async {
    final api = context.read<EBloodApi>();
    bool emergency = true;
    bool camp = true;
    bool restock = true;
    bool email = true;

    try {
      final prefs = await api.getNotificationPreferences();
      if (prefs.isNotEmpty) {
        emergency = prefs['emergencyAlerts'] != false;
        camp = prefs['campUpdates'] != false;
        restock = prefs['shortageAlerts'] != false;
        email = prefs['emailNotifications'] != false;
      }
    } catch (_) {}

    if (!mounted) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Notification Channels'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: const Text('Emergency SOS & Broadcasts'),
                value: emergency,
                activeThumbColor: AppTheme.crimson,
                onChanged: (v) => setLocal(() => emergency = v),
              ),
              SwitchListTile(
                title: const Text('Blood Camp Updates'),
                value: camp,
                activeThumbColor: AppTheme.crimson,
                onChanged: (v) => setLocal(() => camp = v),
              ),
              SwitchListTile(
                title: const Text('Blood Stock & Restock Alerts'),
                value: restock,
                activeThumbColor: AppTheme.crimson,
                onChanged: (v) => setLocal(() => restock = v),
              ),
              SwitchListTile(
                title: const Text('Email Digests'),
                value: email,
                activeThumbColor: AppTheme.crimson,
                onChanged: (v) => setLocal(() => email = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      try {
        await api.updateNotificationPreferences({
          'emergencyAlerts': emergency,
          'campUpdates': camp,
          'shortageAlerts': restock,
          'emailNotifications': email,
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Notification preferences saved.')),
          );
        }
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final fcm = context.watch<FcmService>();
    final items = fcm.notifications;
    final categories = ['ALL', 'EMERGENCY', 'CAMP', 'TRANSPORT', 'SYSTEM'];
    final filtered = _category == 'ALL'
        ? items
        : items
            .where((n) => n.type.toUpperCase().contains(_category))
            .toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('Alerts & Feed (${fcm.unreadCount} unread)'),
        actions: [
          if (fcm.unreadCount > 0)
            IconButton(
              tooltip: 'Mark all read',
              onPressed: () => fcm.markAllRead(),
              icon: const Icon(Icons.done_all_rounded),
            ),
          IconButton(
            tooltip: 'Notification settings',
            onPressed: _openPreferencesDialog,
            icon: const Icon(Icons.tune_rounded),
          ),
          IconButton(
            onPressed: fcm.refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: isDark ? AppTheme.darkSurface : Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: categories.map((cat) {
                  final selected = cat == _category;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        cat,
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : (isDark ? Colors.white : AppTheme.navy),
                        ),
                      ),
                      selected: selected,
                      onSelected: (_) => setState(() => _category = cat),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: fcm.isLoading && items.isEmpty
                ? const AppLoadingView(shimmer: true)
                : filtered.isEmpty
                    ? const EmptyStateWidget(
                        icon: Icons.notifications_none_rounded,
                        title: 'No Alerts in This Category',
                        subtitle:
                            'Restock alerts, camp updates, and emergency blood requests appear here.',
                      )
                    : RefreshIndicator(
                        onRefresh: fcm.refresh,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final n = filtered[index];
                            return AnimatedStaggerEntrance(
                              index: index,
                              child: NotificationTile(
                                notification: n,
                                onMarkRead: () => fcm.markAsRead(n.id),
                                onDelete: () => fcm.deleteNotification(n.id),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
