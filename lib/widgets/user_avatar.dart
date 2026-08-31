import 'package:cached_network_image/cached_network_image.dart';
import 'package:final_project_app/utils/app_theme.dart';
import 'package:flutter/material.dart';

/// Circular avatar with an optional presence dot.
///
/// Falls back to the user's initials rather than a broken-image icon, so the
/// list still looks intentional when a photo fails to load or is missing.
class UserAvatar extends StatelessWidget {
  final String name;
  final String? photoUrl;
  final double size;
  final bool isOnline;
  final bool showPresence;

  const UserAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.size = 48,
    this.isOnline = false,
    this.showPresence = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dotSize = (size * 0.28).clamp(10.0, 16.0);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          ClipOval(
            child: SizedBox(
              width: size,
              height: size,
              child: photoUrl == null || photoUrl!.isEmpty
                  ? _initials(scheme)
                  : CachedNetworkImage(
                      imageUrl: photoUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => _initials(scheme),
                      errorWidget: (_, _, _) => _initials(scheme),
                    ),
            ),
          ),
          if (showPresence)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: dotSize,
                height: dotSize,
                decoration: BoxDecoration(
                  color: isOnline ? AppTheme.success : scheme.outline,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.surface, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _initials(ColorScheme scheme) {
    return Container(
      color: scheme.primaryContainer,
      alignment: Alignment.center,
      child: Text(
        _initialsOf(name),
        style: TextStyle(
          color: scheme.onPrimaryContainer,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.38,
        ),
      ),
    );
  }

  static String _initialsOf(String value) {
    final parts = value.trim().split(RegExp(r'\s+'))
      ..removeWhere((p) => p.isEmpty);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts[1].characters.first)
        .toUpperCase();
  }
}
