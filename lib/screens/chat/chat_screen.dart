import 'package:final_project_app/models/call_log.dart';
import 'package:final_project_app/models/user_model.dart';
import 'package:final_project_app/screens/profile/user_profile_screen.dart';
import 'package:final_project_app/services/auth_service.dart';
import 'package:final_project_app/services/call_log_service.dart';
import 'package:final_project_app/utils/app_theme.dart';
import 'package:final_project_app/utils/constants.dart';
import 'package:final_project_app/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:zego_uikit/zego_uikit.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_zimkit/zego_zimkit.dart';

/// One-to-one conversation.
///
/// The message list itself comes from ZIMKit; this screen supplies the app's
/// own header and wires the voice/video call buttons so a call started from a
/// chat is written to the call history.
class ChatScreen extends StatelessWidget {
  final UserModel peer;

  const ChatScreen({super.key, required this.peer});

  @override
  Widget build(BuildContext context) {
    if (!AppConstants.isZegoConfigured) {
      return Scaffold(
        appBar: AppBar(title: Text(peer.name)),
        body: const _NotConfigured(),
      );
    }

    return ZIMKitMessageListPage(
      conversationID: peer.uid,
      appBarBuilder: (context, defaultAppBar) => AppBar(
        titleSpacing: 0,
        title: _ChatTitle(peer: peer),
        actions: [
          if (AppConstants.enableVoiceCall)
            _CallAction(peer: peer, isVideo: false),
          if (AppConstants.enableVideoCall)
            _CallAction(peer: peer, isVideo: true),
          const SizedBox(width: AppTheme.spaceS),
        ],
      ),
    );
  }
}

class _ChatTitle extends StatelessWidget {
  final UserModel peer;

  const _ChatTitle({required this.peer});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => UserProfileScreen(user: peer)),
      ),
      child: Row(
        children: [
          UserAvatar(
            name: peer.name,
            photoUrl: peer.photoUrl,
            size: 38,
            isOnline: peer.isOnline,
            showPresence: true,
          ),
          const SizedBox(width: AppTheme.spaceS + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  peer.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  peer.isOnline
                      ? 'Online'
                      : peer.lastSeen != null
                      ? 'Last seen ${formatTimeStamp(peer.lastSeen!)}'
                      : 'Offline',
                  style: TextStyle(
                    fontSize: 12,
                    color: peer.isOnline
                        ? AppTheme.success
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CallAction extends StatelessWidget {
  final UserModel peer;
  final bool isVideo;

  const _CallAction({required this.peer, required this.isVideo});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ZegoSendCallInvitationButton(
      isVideoCall: isVideo,
      invitees: [ZegoUIKitUser(id: peer.uid, name: peer.name)],
      resourceID: 'zego_call',
      iconSize: const Size(38, 38),
      buttonSize: const Size(44, 44),
      icon: ButtonIcon(
        icon: Icon(
          isVideo ? Icons.videocam_rounded : Icons.call_rounded,
          color: scheme.onSurface,
          size: 22,
        ),
        backgroundColor: Colors.transparent,
      ),
      onPressed: (code, message, _) {
        // Only a successful invitation belongs in the history.
        if (code.isNotEmpty && code != '0') return;
        logOutgoingCall(context, peer: peer, isVideo: isVideo);
      },
    );
  }
}

/// Writes an outgoing call to the signed-in user's history.
void logOutgoingCall(
  BuildContext context, {
  required UserModel peer,
  required bool isVideo,
}) {
  final ownerId = context.read<AuthService>().currentUserId;
  if (ownerId == null) return;

  context.read<CallLogService>().record(
    ownerId: ownerId,
    peer: peer,
    type: isVideo ? CallType.video : CallType.voice,
  );
}

class _NotConfigured extends StatelessWidget {
  const _NotConfigured();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppTheme.spaceXL),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.key_off_rounded, size: 48, color: AppTheme.warning),
            const SizedBox(height: AppTheme.spaceM),
            Text(
              AppConstants.zegoNotConfigured,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
