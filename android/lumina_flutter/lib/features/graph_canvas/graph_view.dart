import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/lumina_theme.dart';
import '../../core/rust_api.dart';
import 'graph_vm.dart';

class GraphView extends StatelessWidget {
  final GraphViewModel viewModel;

  const GraphView({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: viewModel,
      builder: (context, _) {
        final nodes = viewModel.nodes;
        final focused = viewModel.focusedNode;

        return Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                color: LuminaColors.voidCanvas,
                gradient: RadialGradient(
                  colors: [
                    Color(0x2400D4FF),
                    Color(0x14A855F7),
                    LuminaColors.voidCanvas,
                  ],
                  radius: 0.9,
                ),
              ),
              child: CustomPaint(
                painter: _NeuralGraphPainter(nodes: nodes, focused: focused),
                size: Size.infinite,
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: LuminaColors.voidElevated.withValues(alpha: 0.86),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: LuminaColors.glassStroke),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.hub, color: LuminaColors.axonBlueStart, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Neural Nexus · ${nodes.length} nodes',
                            style: const TextStyle(
                              color: LuminaColors.thoughtPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            viewModel.api.isNativeLoaded ? 'RUST FFI' : 'FFI READY',
                            style: const TextStyle(
                              color: LuminaColors.myelinGreenStart,
                              fontSize: 11,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: nodes.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final node = nodes[index];
                          final isSelected = focused?.id == node.id;
                          return ChoiceChip(
                            label: Text(node.title),
                            selected: isSelected,
                            selectedColor: LuminaColors.axonBlueEnd,
                            backgroundColor: LuminaColors.voidElevated,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : LuminaColors.thoughtSecondary,
                              fontSize: 12,
                            ),
                            onSelected: (_) => viewModel.focus(isSelected ? null : node),
                          );
                        },
                      ),
                    ),
                    const Spacer(),
                    if (focused != null)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    focused.title,
                                    style: const TextStyle(
                                      color: LuminaColors.thoughtPrimary,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    onPressed: () => viewModel.focus(null),
                                    icon: const Icon(Icons.close, color: LuminaColors.thoughtSecondary),
                                  ),
                                ],
                              ),
                              Text(
                                focused.excerpt,
                                style: const TextStyle(color: LuminaColors.thoughtSecondary),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _NeuralGraphPainter extends CustomPainter {
  final List<ThoughtNodeModel> nodes;
  final ThoughtNodeModel? focused;

  _NeuralGraphPainter({required this.nodes, required this.focused});

  @override
  void paint(Canvas canvas, Size size) {
    if (nodes.isEmpty) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.28;

    final positions = <Offset>[];
    for (var i = 0; i < nodes.length; i++) {
      final angle = (i / nodes.length) * math.pi * 2;
      positions.add(Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      ));
    }

    final edgePaint = Paint()
      ..color = LuminaColors.axonBlueStart.withValues(alpha: 0.35)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < positions.length; i++) {
      final next = positions[(i + 1) % positions.length];
      canvas.drawLine(positions[i], next, edgePaint);
      canvas.drawLine(positions[i], center, edgePaint..color = LuminaColors.dendriteVioletStart.withValues(alpha: 0.2));
    }

    for (var i = 0; i < positions.length; i++) {
      final isFocused = focused?.id == nodes[i].id;
      final nodeColor = _colorForKind(nodes[i].kind);
      final auraPaint = Paint()..color = nodeColor.withValues(alpha: isFocused ? 0.42 : 0.2);
      final corePaint = Paint()..color = nodeColor;
      canvas.drawCircle(positions[i], isFocused ? 24 : 16, auraPaint);
      canvas.drawCircle(positions[i], isFocused ? 13 : 9, corePaint);
    }
  }

  Color _colorForKind(NodeKind kind) {
    switch (kind) {
      case NodeKind.note:
      case NodeKind.web:
        return LuminaColors.axonBlueStart;
      case NodeKind.pdf:
      case NodeKind.concept:
        return LuminaColors.synapseGoldEnd;
      case NodeKind.code:
        return LuminaColors.myelinGreenStart;
      case NodeKind.audio:
      case NodeKind.synthesis:
        return LuminaColors.dendriteVioletStart;
    }
  }

  @override
  bool shouldRepaint(covariant _NeuralGraphPainter oldDelegate) => true;
}
