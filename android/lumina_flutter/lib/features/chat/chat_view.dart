import 'package:flutter/material.dart';
import '../../core/lumina_theme.dart';

class ChatView extends StatefulWidget {
  const ChatView({super.key});

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final _controller = TextEditingController();
  final List<(bool, String)> _messages = [
    (false, 'Ask Lumina across your local SQLite + vector graph. Every response cites source nodes.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Synapse Chat')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, idx) {
                final (isUser, text) = _messages[idx];
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isUser ? LuminaColors.axonBlueEnd : LuminaColors.voidElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: LuminaColors.glassStroke),
                    ),
                    child: Text(text, style: const TextStyle(color: LuminaColors.thoughtPrimary)),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: 'Ask your second brain...',
                      filled: true,
                      fillColor: LuminaColors.voidElevated,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: () {
                    final q = _controller.text.trim();
                    if (q.isEmpty) return;
                    setState(() {
                      _messages.add((true, q));
                      _messages.add((false, 'Local RAG ($q): Grounded against Swift 6 Concurrency & Rust Sendable nodes.'));
                      _controller.clear();
                    });
                  },
                  icon: const Icon(Icons.arrow_upward),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
