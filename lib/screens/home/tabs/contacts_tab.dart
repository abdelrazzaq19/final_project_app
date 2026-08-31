import 'package:final_project_app/models/user_model.dart';
import 'package:final_project_app/screens/chat/chat_screen.dart';
import 'package:final_project_app/screens/profile/user_profile_screen.dart';
import 'package:final_project_app/services/auth_service.dart';
import 'package:final_project_app/services/settings_service.dart';
import 'package:final_project_app/utils/app_theme.dart';
import 'package:final_project_app/widgets/custom_text_field.dart';
import 'package:final_project_app/widgets/empty_state.dart';
import 'package:final_project_app/widgets/user_tile.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

enum _ContactFilter { all, online, favorites }

/// Directory of everyone registered in the app.
///
/// Search and filtering run on the already-streamed list, so results appear as
/// the user types without an extra query per keystroke.
class ContactsTab extends StatefulWidget {
  const ContactsTab({super.key});

  @override
  State<ContactsTab> createState() => _ContactsTabState();
}

class _ContactsTabState extends State<ContactsTab> {
  final _searchController = TextEditingController();
  String _query = '';
  _ContactFilter _filter = _ContactFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final settings = context.watch<SettingsService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Contacts')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.spaceM,
              AppTheme.spaceS,
              AppTheme.spaceM,
              AppTheme.spaceS,
            ),
            child: SearchTextField(
              controller: _searchController,
              hintText: 'Search by name or email',
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spaceM,
              ),
              children: [
                for (final filter in _ContactFilter.values) ...[
                  ChoiceChip(
                    label: Text(_labelFor(filter)),
                    selected: _filter == filter,
                    onSelected: (_) => setState(() => _filter = filter),
                  ),
                  const SizedBox(width: AppTheme.spaceS),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppTheme.spaceS),
          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: authService.getAllUsers(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Could not load contacts',
                    message: '${snapshot.error}',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final users = _applyFilters(snapshot.data!, settings);

                if (users.isEmpty) {
                  return EmptyState(
                    icon: _query.isEmpty
                        ? Icons.people_outline_rounded
                        : Icons.search_off_rounded,
                    title: _query.isEmpty
                        ? 'No contacts yet'
                        : 'No matches for "$_query"',
                    message: _query.isEmpty
                        ? 'Contacts appear here as other people sign up.'
                        : 'Try a different name or email address.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: AppTheme.spaceXL),
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];
                    return UserTile(
                      user: user,
                      isFavorite: settings.isFavorite(user.uid),
                      onTap: () => _openChat(user),
                      onLongPress: () => _showQuickActions(user, settings),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: settings.isFavorite(user.uid)
                                ? 'Remove from favourites'
                                : 'Add to favourites',
                            onPressed: () => settings.toggleFavorite(user.uid),
                            icon: Icon(
                              settings.isFavorite(user.uid)
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: settings.isFavorite(user.uid)
                                  ? AppTheme.warning
                                  : null,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Message',
                            onPressed: () => _openChat(user),
                            icon: const Icon(Icons.chat_bubble_outline_rounded),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _labelFor(_ContactFilter filter) => switch (filter) {
    _ContactFilter.all => 'All',
    _ContactFilter.online => 'Online',
    _ContactFilter.favorites => 'Favourites',
  };

  List<UserModel> _applyFilters(
    List<UserModel> users,
    SettingsService settings,
  ) {
    var result = users;

    if (_query.isNotEmpty) {
      result = result
          .where(
            (user) =>
                user.name.toLowerCase().contains(_query) ||
                user.email.toLowerCase().contains(_query),
          )
          .toList();
    }

    result = switch (_filter) {
      _ContactFilter.all => result,
      _ContactFilter.online => result.where((u) => u.isOnline).toList(),
      _ContactFilter.favorites =>
        result.where((u) => settings.isFavorite(u.uid)).toList(),
    };

    // Favourites first, then people who are online, then alphabetically.
    result.sort((a, b) {
      final favDelta =
          (settings.isFavorite(b.uid) ? 1 : 0) -
          (settings.isFavorite(a.uid) ? 1 : 0);
      if (favDelta != 0) return favDelta;
      final onlineDelta = (b.isOnline ? 1 : 0) - (a.isOnline ? 1 : 0);
      if (onlineDelta != 0) return onlineDelta;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return result;
  }

  void _openChat(UserModel user) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => ChatScreen(peer: user)));
  }

  void _showQuickActions(UserModel user, SettingsService settings) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.person_outline_rounded),
              title: const Text('View profile'),
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => UserProfileScreen(user: user),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.chat_bubble_outline_rounded),
              title: const Text('Send message'),
              onTap: () {
                Navigator.pop(sheetContext);
                _openChat(user);
              },
            ),
            ListTile(
              leading: Icon(
                settings.isFavorite(user.uid)
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
              ),
              title: Text(
                settings.isFavorite(user.uid)
                    ? 'Remove from favourites'
                    : 'Add to favourites',
              ),
              onTap: () {
                settings.toggleFavorite(user.uid);
                Navigator.pop(sheetContext);
              },
            ),
          ],
        ),
      ),
    );
  }
}
