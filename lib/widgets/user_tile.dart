import 'package:final_project_app/models/user_model.dart';
import 'package:final_project_app/utils/app_theme.dart';
import 'package:final_project_app/utils/constants.dart';
import 'package:final_project_app/widgets/user_avatar.dart';
import 'package:flutter/material.dart';

class UserTile extends StatelessWidget {
  final UserModel user;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget? trailing;
  final bool showOnlineStatus;
  final bool showLastSeen;
  final bool isFavorite;

  const UserTile({
    super.key,
    required this.user,
    required this.onTap,
    this.onLongPress,
    this.trailing,
    this.showOnlineStatus = true,
    this.showLastSeen = true,
    this.isFavorite = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceM,
        vertical: AppTheme.spaceXS,
      ),
      child: Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spaceM,
              vertical: AppTheme.spaceS + 4,
            ),
            child: Row(
              children: [
                UserAvatar(
                  name: user.name,
                  photoUrl: user.photoUrl,
                  size: 50,
                  isOnline: user.isOnline,
                  showPresence: showOnlineStatus,
                ),
                const SizedBox(width: AppTheme.spaceM - 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              user.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (isFavorite) ...[
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: AppTheme.warning,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _subtitle(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: user.isOnline && showOnlineStatus
                              ? AppTheme.success
                              : scheme.onSurfaceVariant,
                          fontWeight: user.isOnline && showOnlineStatus
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTheme.spaceS),
                trailing ??
                    Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _subtitle() {
    if (user.bio != null && user.bio!.trim().isNotEmpty) return user.bio!;
    if (showOnlineStatus && user.isOnline) return 'Online';
    if (showLastSeen && user.lastSeen != null) {
      return 'Last seen ${formatTimeStamp(user.lastSeen!)}';
    }
    return user.email;
  }
}
