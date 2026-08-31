import 'package:final_project_app/screens/home/tabs/calls_tab.dart';
import 'package:final_project_app/screens/home/tabs/chats_tab.dart';
import 'package:final_project_app/screens/home/tabs/contacts_tab.dart';
import 'package:final_project_app/screens/home/tabs/profile_tab.dart';
import 'package:flutter/material.dart';

/// Shell that holds the four main sections of the app.
///
/// The tabs are kept alive in an [IndexedStack] so switching between them does
/// not tear down and re-subscribe every Firestore stream.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  static const _destinations = <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.chat_bubble_outline_rounded),
      selectedIcon: Icon(Icons.chat_bubble_rounded),
      label: 'Chats',
    ),
    NavigationDestination(
      icon: Icon(Icons.people_outline_rounded),
      selectedIcon: Icon(Icons.people_rounded),
      label: 'Contacts',
    ),
    NavigationDestination(
      icon: Icon(Icons.call_outlined),
      selectedIcon: Icon(Icons.call_rounded),
      label: 'Calls',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline_rounded),
      selectedIcon: Icon(Icons.person_rounded),
      label: 'Profile',
    ),
  ];

  void _openContacts() => setState(() => _index = 1);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Backing out of a tab should return to Chats rather than close the app.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _index = 0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            ChatsTab(onFindPeople: _openContacts),
            const ContactsTab(),
            CallsTab(onFindPeople: _openContacts),
            const ProfileTab(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (value) => setState(() => _index = value),
          destinations: _destinations,
        ),
      ),
    );
  }
}
