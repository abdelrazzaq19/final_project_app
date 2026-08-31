import 'package:final_project_app/models/call_log.dart';
import 'package:final_project_app/models/user_model.dart';
import 'package:final_project_app/screens/profile/user_profile_screen.dart';
import 'package:final_project_app/services/auth_service.dart';
import 'package:final_project_app/services/call_log_service.dart';
import 'package:final_project_app/utils/app_theme.dart';
import 'package:final_project_app/utils/constants.dart';
import 'package:final_project_app/widgets/empty_state.dart';
import 'package:final_project_app/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Call history with one-tap redial.
class CallsTab extends StatelessWidget {
  final VoidCallback onFindPeople;

  const CallsTab({super.key, required this.onFindPeople});

  @override
  Widget build(BuildContext context) {
    final ownerId = context.read<AuthService>().currentUserId;
    final callLogService = context.read<CallLogService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calls'),
        actions: [
          if (ownerId != null)
            IconButton(
              tooltip: 'Clear history',
              onPressed: () => _confirmClear(context, callLogService, ownerId),
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
          const SizedBox(width: AppTheme.spaceS),
        ],
      ),
      body: ownerId == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<List<CallLog>>(
              stream: callLogService.historyFor(ownerId),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Could not load call history',
                    message: '${snapshot.error}',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final logs = snapshot.data!;
                if (logs.isEmpty) {
                  return EmptyState(
                    icon: Icons.call_outlined,
                    title: 'No calls yet',
                    message:
                        'Voice and video calls you make will be listed here '
                        'so you can call back with one tap.',
                    actionLabel: 'Find people',
                    onAction: onFindPeople,
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppTheme.spaceS,
                  ),
                  itemCount: logs.length,
                  separatorBuilder: (_, _) => const Divider(indent: 82),
                  itemBuilder: (context, index) =>
                      _CallLogTile(log: logs[index]),
                );
              },
            ),
    );
  }

  Future<void> _confirmClear(
    BuildContext context,
    CallLogService service,
    String ownerId,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear call history?'),
        content: const Text(
          'Every entry in your call history will be permanently removed. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await service.clearAll(ownerId);
      messenger.showSnackBar(
        const SnackBar(content: Text('Call history cleared')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }
}

class _CallLogTile extends StatelessWidget {
  final CallLog log;

  const _CallLogTile({required this.log});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final (icon, color) = switch (log.outcome) {
      CallOutcome.missed => (Icons.call_missed_rounded, AppTheme.danger),
      CallOutcome.incoming => (Icons.call_received_rounded, AppTheme.success),
      CallOutcome.outgoing => (
        Icons.call_made_rounded,
        scheme.onSurfaceVariant,
      ),
    };

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceM,
        vertical: AppTheme.spaceXS,
      ),
      leading: UserAvatar(
        name: log.peerName,
        photoUrl: log.peerPhotoUrl,
        size: 48,
      ),
      title: Text(
        log.peerName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: log.isMissed ? AppTheme.danger : null,
        ),
      ),
      subtitle: Row(
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: AppTheme.spaceXS + 2),
          Expanded(
            child: Text(
              _subtitle(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
      trailing: Icon(
        log.isVideo ? Icons.videocam_outlined : Icons.call_outlined,
        color: scheme.primary,
      ),
      onTap: () => _openPeer(context),
    );
  }

  String _subtitle() {
    final when = formatTimeStamp(log.startedAt);
    if (log.duration > Duration.zero) {
      return '$when · ${formatDuration(log.duration)}';
    }
    return when;
  }

  Future<void> _openPeer(BuildContext context) async {
    final navigator = Navigator.of(context);
    final peer = await context.read<AuthService>().getUserData(log.peerId);

    navigator.push(
      MaterialPageRoute(
        builder: (_) => UserProfileScreen(
          user:
              peer ??
              UserModel(
                uid: log.peerId,
                email: '',
                name: log.peerName,
                photoUrl: log.peerPhotoUrl,
                createdAt: log.startedAt,
              ),
        ),
      ),
    );
  }
}
