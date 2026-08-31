import 'package:final_project_app/models/user_model.dart';
import 'package:final_project_app/screens/chat/chat_screen.dart';
import 'package:final_project_app/services/auth_service.dart';
import 'package:final_project_app/utils/app_theme.dart';
import 'package:final_project_app/utils/constants.dart';
import 'package:final_project_app/widgets/empty_state.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:zego_zimkit/zego_zimkit.dart';

/// Recent conversations, backed by the ZIMKit conversation list.
class ChatsTab extends StatefulWidget {
  final VoidCallback onFindPeople;

  const ChatsTab({super.key, required this.onFindPeople});

  @override
  State<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<ChatsTab> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
        actions: [
          IconButton(
            tooltip: 'New chat',
            onPressed: widget.onFindPeople,
            icon: const Icon(Icons.add_comment_outlined),
          ),
          const SizedBox(width: AppTheme.spaceS),
        ],
      ),
      body: Column(
        children: [
          if (!AppConstants.isZegoConfigured)
            const InfoBanner(
              icon: Icons.key_off_rounded,
              message: AppConstants.zegoNotConfigured,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.spaceM,
              AppTheme.spaceS,
              AppTheme.spaceM,
              AppTheme.spaceS,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search conversations',
                prefixIcon: const Icon(Icons.search_rounded, size: 22),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spaceM,
                  vertical: AppTheme.spaceS,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.primary,
                    width: 2,
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: _buildList()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: widget.onFindPeople,
        tooltip: 'Start a new chat',
        child: const Icon(Icons.edit_rounded),
      ),
    );
  }

  Widget _buildList() {
    if (!AppConstants.isZegoConfigured) {
      return EmptyState(
        icon: Icons.forum_outlined,
        title: 'Chat is not connected',
        message:
            'Add your Zego App ID and App Sign, then restart the app to start '
            'messaging.',
        actionLabel: 'Browse contacts',
        onAction: widget.onFindPeople,
      );
    }

    return ZIMKitConversationListView(
      filter: (context, conversations) {
        if (_query.isEmpty) return conversations;
        return conversations
            .where(
              (notifier) =>
                  notifier.value.name.toLowerCase().contains(_query) ||
                  notifier.value.id.toLowerCase().contains(_query),
            )
            .toList();
      },
      emptyBuilder: (context, _) => EmptyState(
        icon: Icons.forum_outlined,
        title: 'No conversations yet',
        message:
            'Pick someone from your contacts and send the first message to '
            'get started.',
        actionLabel: 'Find people',
        onAction: widget.onFindPeople,
      ),
      onPressed: (context, conversation, defaultAction) async {
        // Load the peer's profile so the chat header can show their photo and
        // presence instead of only the raw conversation id.
        final peer = await context.read<AuthService>().getUserData(
          conversation.id,
        );
        if (!context.mounted) return;

        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              peer:
                  peer ??
                  UserModel(
                    uid: conversation.id,
                    email: '',
                    name: conversation.name,
                    createdAt: DateTime.now(),
                  ),
            ),
          ),
        );
      },
    );
  }
}
