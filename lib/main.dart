import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens/assets_screen.dart';
import 'screens/register_screen.dart';
import 'screens/schedule_screen.dart';

void main() => runApp(const AssetRegisterApp());

class AssetRegisterApp extends StatelessWidget {
  const AssetRegisterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fixed assets',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1F4E79)),
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final AppState state = AppState();
  int index = 0;

  static const _tabs = ['assets', 'register', 'schedule'];

  @override
  void initState() {
    super.initState();
    // A link like #register opens the app on that tab.
    final tab = _tabs.indexOf(Uri.base.fragment);
    if (tab >= 0) index = tab;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fixed asset register')),
      body: IndexedStack(
        index: index,
        children: [
          AssetsScreen(state: state),
          RegisterScreen(state: state),
          ScheduleScreen(state: state),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Assets',
          ),
          NavigationDestination(
            icon: Icon(Icons.table_chart_outlined),
            selectedIcon: Icon(Icons.table_chart),
            label: 'Register',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: 'Schedule',
          ),
        ],
      ),
    );
  }
}
