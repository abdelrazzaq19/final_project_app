import 'package:final_project_app/models/user_model.dart';
import 'package:final_project_app/screens/chat/chat_screen.dart';
import 'package:final_project_app/services/settings_service.dart';
import 'package:final_project_app/utils/app_theme.dart';
import 'package:final_project_app/utils/constants.dart';
import 'package:final_project_app/widgets/custom_buttons.dart';
import 'package:final_project_app/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:zego_uikit/zego_uikit.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';

/// Another person's profile, with message and call shortcuts.
class UserProfileScreen extends StatelessWidget {
  final UserModel user;

  const UserProfileScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final settings = context.watch<SettingsService>();
    final isFavorite = settings.isFavorite(user.uid);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: isFavorite ? 'Remove from favourites' : 'Add to favourites',
            onPressed: () => settings.toggleFavorite(user.uid),
            icon: Icon(
              isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: isFavorite ? AppTheme.warning : null,
            ),
          ),
          const SizedBox(width: AppTheme.spaceS),
        ],
      ),
      body: ListView(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              vertical: AppTheme.spaceXL,
              horizontal: AppTheme.spaceL,
            ),
            decoration: BoxDecoration(
              gradient: AppTheme.brandGradient(brightness),
            ),
            child: Column(
              children: [
                UserAvatar(
                  name: user.name,
                  photoUrl: user.photoUrl,
                  size: 108,
                  isOnline: user.isOnline,
                  showPresence: true,
                ),
                const SizedBox(height: AppTheme.spaceM),
                Text(
                  user.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: AppTheme.spaceXS),
                Text(
                  user.isOnline
                      ? 'Online now'
                      : user.lastSeen != null
                      ? 'Last seen ${formatTimeStamp(user.lastSeen!)}'
                      : 'Offline',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.spaceL),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              CircleActionButton(
                icon: Icons.chat_bubble_rounded,
                label: 'Message',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ChatScreen(peer: user)),
                ),
              ),
              _CallButton(peer: user, isVideo: false),
              _CallButton(peer: user, isVideo: true),
            ],
          ),
          const SizedBox(height: AppTheme.spaceXL),
          if (user.bio != null && user.bio!.trim().isNotEmpty) ...[
            _InfoCard(
              icon: Icons.notes_rounded,
              title: 'About',
              value: user.bio!,
            ),
            const SizedBox(height: AppTheme.spaceS + 4),
          ],
          if (user.email.isNotEmpty) ...[
            _InfoCard(
              icon: Icons.email_outlined,
              title: 'Email',
              value: user.email,
              onCopy: () async {
                await Clipboard.setData(ClipboardData(text: user.email));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Email copied')),
                );
              },
            ),
            const SizedBox(height: AppTheme.spaceS + 4),
          ],
          _InfoCard(
            icon: Icons.event_available_rounded,
            title: 'Joined',
            value: formatFullTimeStamp(user.createdAt),
          ),
          const SizedBox(height: AppTheme.spaceXL),
          if (!AppConstants.isZegoConfigured)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.spaceM),
              child: Text(
                AppConstants.zegoNotConfigured,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ),
          const SizedBox(height: AppTheme.spaceXL),
        ],
      ),
    );
  }
}

class _CallButton extends StatelessWidget {
  final UserModel peer;
  final bool isVideo;

  const _CallButton({required this.peer, required this.isVideo});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled =
        AppConstants.isZegoConfigured &&
        (isVideo ? AppConstants.enableVideoCall : AppConstants.enableVoiceCall);

    if (!enabled) {
      return CircleActionButton(
        icon: isVideo ? Icons.videocam_rounded : Icons.call_rounded,
        label: isVideo ? 'Video' : 'Voice',
        onPressed: null,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: scheme.primary.withValues(alpha: 0.14),
          shape: const CircleBorder(),
          child: ZegoSendCallInvitationButton(
            isVideoCall: isVideo,
            invitees: [ZegoUIKitUser(id: peer.uid, name: peer.name)],
            resourceID: 'zego_call',
            buttonSize: const Size(56, 56),
            iconSize: const Size(56, 56),
            icon: ButtonIcon(
              icon: Icon(
                isVideo ? Icons.videocam_rounded : Icons.call_rounded,
                color: scheme.primary,
                size: 24,
              ),
              backgroundColor: Colors.transparent,
            ),
            onPressed: (code, message, _) {
              if (code.isNotEmpty && code != '0') return;
              logOutgoingCall(context, peer: peer, isVideo: isVideo);
            },
          ),
        ),
        const SizedBox(height: AppTheme.spaceS),
        Text(
          isVideo ? 'Video' : 'Voice',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback? onCopy;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.value,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppTheme.spaceM),
      padding: const EdgeInsets.all(AppTheme.spaceM),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: scheme.primary),
          const SizedBox(width: AppTheme.spaceM - 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 15, height: 1.4)),
              ],
            ),
          ),
          if (onCopy != null)
            IconButton(
              tooltip: 'Copy',
              onPressed: onCopy,
              icon: const Icon(Icons.copy_rounded, size: 18),
            ),
        ],
      ),
    );
  }
}
