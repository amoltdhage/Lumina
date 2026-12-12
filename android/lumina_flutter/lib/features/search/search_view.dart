import 'package:flutter/material.dart';
import '../../core/lumina_theme.dart';
import '../graph_canvas/graph_vm.dart';

class SearchView extends StatefulWidget {
  final GraphViewModel viewModel;

  const SearchView({super.key, required this.viewModel});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final matches = widget.viewModel.nodes.where((n) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return n.title.toLowerCase().contains(q) || n.excerpt.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Hybrid Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Vector + BM25 search...',
                filled: true,
                fillColor: LuminaColors.voidElevated,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: matches.length,
              itemBuilder: (context, idx) {
                final node = matches[idx];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(node.title, style: const TextStyle(color: LuminaColors.thoughtPrimary)),
                    subtitle: Text(node.excerpt, style: const TextStyle(color: LuminaColors.thoughtSecondary)),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: LuminaColors.axonBlueStart),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
