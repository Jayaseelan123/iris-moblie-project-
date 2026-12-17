import 'package:flutter/material.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../design_system/iris_lite_ui.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';

class LiteNotificationsScreen extends StatefulWidget {
  const LiteNotificationsScreen({super.key, required this.persona});

  final LitePersona persona;

  @override
  State<LiteNotificationsScreen> createState() =>
      _LiteNotificationsScreenState();
}

class _LiteNotificationsScreenState extends State<LiteNotificationsScreen> {
  final _api = LiteApi();
  bool _loading = true;
  bool _updating = false;
  String? _error;
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await _api.notifications();
      if (!mounted) return;
      final filtered = widget.persona.canAccessFinance
          ? rows
          : rows.where((n) {
              final text =
                  '${n['type'] ?? ''} ${n['category'] ?? ''} ${n['module'] ?? ''} ${n['title'] ?? ''}'
                      .toLowerCase();
              return !text.contains('bill') &&
                  !text.contains('finance') &&
                  !text.contains('invoice') &&
                  !text.contains('payment') &&
                  !text.contains('receipt');
            }).toList();
      setState(() {
        _items = filtered;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppFailure.fromAny(e).message;
      });
    }
  }

  Future<void> _markRead(int index, Map<String, dynamic> item) async {
    if (_updating) return;
    final id = item['id']?.toString();
    setState(() => _updating = true);
    try {
      await _api.updateNotifications({
        if (id != null && id.isNotEmpty) 'id': id,
        'read': true,
        'is_read': true,
      });
      if (!mounted) return;
      setState(() {
        _items = [
          for (var i = 0; i < _items.length; i++)
            if (i == index)
              {..._items[i], 'read': true, 'is_read': true}
            else
              _items[i],
        ];
        _updating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _updating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppFailure.fromAny(e).userMessage)),
      );
    }
  }

  Future<void> _markAllRead() async {
    if (_updating) return;
    setState(() => _updating = true);
    try {
      await _api.updateNotifications({'markAllRead': true, 'read': true});
      if (!mounted) return;
      setState(() {
        _items = [
          for (final item in _items) {...item, 'read': true, 'is_read': true},
        ];
        _updating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _updating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppFailure.fromAny(e).userMessage)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasUnread = _items.any(
      (n) => n['read'] != true && n['is_read'] != true && n['isRead'] != true,
    );
    return LiteScaffold(
      persona: widget.persona,
      title: 'Notifications',
      onRefresh: _load,
      actions: [
        if (hasUnread)
          TextButton(
            onPressed: _updating ? null : _markAllRead,
            child: const Text('Mark all read'),
          ),
      ],
      body: _loading
          ? const LiteStateView.loading()
          : _error != null
          ? LiteStateView.error(_error!, onRetry: _load)
          : _items.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: const [
                IrisPageHeader(
                  title: 'Notifications',
                  description: 'Alerts and updates for your workspace.',
                ),
                SizedBox(height: 16),
                IrisEmptyState(
                  message: 'No notifications.',
                  icon: Icons.notifications_none_outlined,
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppTokens.md),
              itemCount: _items.length + 1,
              separatorBuilder: (_, index) =>
                  SizedBox(height: index == 0 ? 14 : 8),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return IrisPageHeader(
                    title: 'Notifications',
                    description: 'Alerts and updates for your workspace.',
                    actions: [
                      if (hasUnread)
                        IrisSecondaryButton(
                          label: 'Mark all read',
                          icon: Icons.done_all,
                          onPressed: _updating ? null : _markAllRead,
                        ),
                    ],
                  );
                }
                final itemIndex = index - 1;
                final n = _items[itemIndex];
                final title = '${n['title'] ?? n['subject'] ?? 'Notification'}';
                final body =
                    '${n['body'] ?? n['message'] ?? n['content'] ?? ''}';
                final read =
                    n['read'] == true ||
                    n['is_read'] == true ||
                    n['isRead'] == true;
                return IrisModuleCard(
                  onTap: read || _updating
                      ? null
                      : () => _markRead(itemIndex, n),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      read
                          ? Icons.notifications_none_outlined
                          : Icons.notifications_active_outlined,
                      color: read ? AppColors.textMuted : AppColors.primary,
                    ),
                    title: Text(
                      title,
                      style: TextStyle(
                        fontWeight: read ? FontWeight.w500 : FontWeight.w700,
                      ),
                    ),
                    subtitle: body.trim().isEmpty ? null : Text(body),
                    trailing: read
                        ? IrisStatusBadge(
                            label: 'Read',
                            tone: IrisBadgeTone.neutral,
                          )
                        : IconButton(
                            tooltip: 'Mark as read',
                            icon: const Icon(Icons.done_all, size: 18),
                            onPressed: _updating
                                ? null
                                : () => _markRead(itemIndex, n),
                          ),
                  ),
                );
              },
            ),
    );
  }
}
