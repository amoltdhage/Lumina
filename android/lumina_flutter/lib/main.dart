import 'package:flutter/material.dart';
import 'core/lumina_theme.dart';
import 'features/chat/chat_view.dart';
import 'features/graph_canvas/graph_view.dart';
import 'features/graph_canvas/graph_vm.dart';
import 'features/ingest/ingest_view.dart';
import 'features/search/search_view.dart';

void main() {
  runApp(const LuminaFlutterApp());
}

class LuminaFlutterApp extends StatelessWidget {
  const LuminaFlutterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lumina',
      debugShowCheckedModeBanner: false,
      theme: buildLuminaTheme(),
      home: const LuminaShell(),
    );
  }
}

class LuminaShell extends StatefulWidget {
  const LuminaShell({super.key});

  @override
  State<LuminaShell> createState() => _LuminaShellState();
}

class _LuminaShellState extends State<LuminaShell> {
  final GraphViewModel _graphVM = GraphViewModel();
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      GraphView(viewModel: _graphVM),
      const ChatView(),
      IngestView(viewModel: _graphVM),
      SearchView(viewModel: _graphVM),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        backgroundColor: LuminaColors.voidElevated,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.hub_outlined), label: 'Nexus'),
          NavigationDestination(icon: Icon(Icons.auto_awesome), label: 'Synapse'),
          NavigationDestination(icon: Icon(Icons.add_circle_outline), label: 'Capture'),
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
        ],
      ),
    );
  }
}
