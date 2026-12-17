import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_state.dart';

/// Tells the viewer whether the figures on screen are trustworthy: signed out,
/// loading, failed sources (with retry) or the time of the last good sync.
class OverviewStatusBanner extends StatelessWidget {
  const OverviewStatusBanner({super.key, this.sources});

  /// Limits failure reporting to the sources a screen depends on.
  final Set<DataSource>? sources;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final failed = state.failedSources
        .where((s) => sources == null || sources!.contains(s))
        .toList();
    final denied = state.deniedSources
        .where((s) => sources == null || sources!.contains(s))
        .toList();

    final IconData icon;
    final String message;
    var color = AppColors.textSecondary;
    var retry = false;

    if (!state.isSignedIn) {
      icon = Icons.lock_outline_rounded;
      message = 'Sign in to load organization data.';
    } else if (state.isFetchingLive && state.lastSyncedAt == null) {
      icon = Icons.sync_rounded;
      message = 'Loading organization data…';
    } else if (!state.hasOrganization) {
      icon = Icons.error_outline_rounded;
      message = state.membershipError ??
          'This account has no organization access.';
      color = AppColors.danger;
      retry = true;
    } else if (failed.isNotEmpty) {
      icon = Icons.warning_amber_rounded;
      message = 'Could not load: ${failed.map((s) => s.label).join(', ')}. '
          'Figures that depend on them are missing or out of date.';
      color = AppColors.danger;
      retry = true;
    } else if (denied.isNotEmpty &&
        (sources != null && sources!.every((s) => denied.contains(s)))) {
      icon = Icons.lock_outline_rounded;
      message =
          'No access to ${denied.map((s) => s.label).join(', ')} for this role.';
      color = AppColors.textSecondary;
    } else if (state.lastSyncedAt != null) {
      return const SizedBox.shrink();
    } else {
      icon = Icons.sync_problem_rounded;
      message = 'Data has not been synced yet.';
      retry = true;
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: TextStyle(fontSize: 11, color: color)),
          ),
          if (retry)
            TextButton(
              onPressed: state.isFetchingLive
                  ? null
                  : () => state.fetchLiveData(force: true),
              child: Text(
                state.isFetchingLive ? 'Syncing…' : 'Retry',
                style: const TextStyle(fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }
}

/// A short list of real records, with an honest empty / unavailable state.
class OverviewRecordList extends StatelessWidget {
  const OverviewRecordList({
    super.key,
    required this.source,
    required this.rows,
    required this.emptyText,
    this.maxRows = 20,
  });

  final DataSource source;
  final List<OverviewRow> rows;
  final String emptyText;
  final int maxRows;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final Widget child;
    if (state.isDenied(source)) {
      child = _note('No access to ${source.label.toLowerCase()} for this role.');
    } else if (!state.has(source)) {
      child = _note(state.failedSources.contains(source)
          ? 'Could not load ${source.label.toLowerCase()}. Pull to retry.'
          : (state.isFetchingLive
              ? 'Loading ${source.label.toLowerCase()}…'
              : '${source.label} are not available.'));
    } else if (rows.isEmpty) {
      child = _note(emptyText);
    } else {
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final row in rows.take(maxRows))
            InkWell(
              onTap: row.onTap,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(row.title,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary)),
                          if (row.subtitle.isNotEmpty)
                            Text(row.subtitle,
                                style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    if (row.trailing.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(row.trailing,
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          if (rows.length > maxRows)
            _note('Showing $maxRows of ${rows.length}.'),
        ],
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  Widget _note(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(text,
            style: const TextStyle(
                fontSize: 12.5, color: AppColors.textSecondary)),
      );
}

class OverviewRow {
  const OverviewRow(
    this.title, {
    this.subtitle = '',
    this.trailing = '',
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String trailing;
  final VoidCallback? onTap;
}

/// For actions the mobile app cannot persist: say so instead of pretending.
void showNotSavedNotice(BuildContext context, String what) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        '$what is not saved: it is not available in this app yet. '
        'Please use the web console.',
      ),
    ),
  );
}

/// Reports the real outcome of a database write.
Future<void> reportSave(
  BuildContext context,
  Future<bool> write,
  String successMessage,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final state = context.read<AppState>();
  final ok = await write;
  messenger.showSnackBar(
    SnackBar(
      content: Text(ok
          ? successMessage
          : state.lastMutationError ?? 'The change was not saved.'),
      backgroundColor: ok ? const Color(0xFF075B43) : AppColors.danger,
    ),
  );
}
