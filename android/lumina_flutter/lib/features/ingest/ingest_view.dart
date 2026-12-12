import 'package:flutter/material.dart';
import '../../core/lumina_theme.dart';
import '../../core/rust_api.dart';
import '../graph_canvas/graph_vm.dart';

class IngestView extends StatefulWidget {
  final GraphViewModel viewModel;

  const IngestView({super.key, required this.viewModel});

  @override
  State<IngestView> createState() => _IngestViewState();
}

class _IngestViewState extends State<IngestView> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Capture Portal')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Quick Multi-Modal Capture',
                    style: TextStyle(color: LuminaColors.axonBlueStart, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(labelText: 'Node Title'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _bodyController,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Content / Transcript / Code'),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () {
                      final title = _titleController.text.trim();
                      final body = _bodyController.text.trim();
                      if (title.isEmpty) return;
                      widget.viewModel.addCapture(NodeKind.note, title, body.isEmpty ? title : body);
                      _titleController.clear();
                      _bodyController.clear();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Indexed "$title" into graph')),
                      );
                    },
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text('Embed & Link Node'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
