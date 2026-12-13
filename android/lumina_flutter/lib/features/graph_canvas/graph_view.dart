import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/lumina_theme.dart';
import '../../core/rust_api.dart';
import 'graph_vm.dart';

class GraphView extends StatefulWidget {
  final GraphViewModel viewModel;

  const GraphView({super.key, required this.viewModel});

  @override
  State<GraphView> createState() => _GraphViewState();
}

class _GraphViewState extends State<GraphView> {
  double _yaw = 0.45;
  double _pitch = 0.32;
  double _zoom = 1.0;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final nodes = widget.viewModel.nodes;
        final focused = widget.viewModel.focusedNode;

        return Stack(
          children: [
            GestureDetector(
              onScaleUpdate: (details) {
                setState(() {
                  _yaw += details.focalPointDelta.dx * 0.009;
                  _pitch = (_pitch + details.focalPointDelta.dy * 0.009).clamp(-1.2, 1.2);
                  if (details.scale != 1.0) {
                    _zoom = (_zoom * (1 + (details.scale - 1) * 0.08)).clamp(0.65, 1.9);
                  }
                });
              },
              child: Container(
                decoration: const BoxDecoration(
                  color: LuminaColors.voidCanvas,
                  gradient: RadialGradient(
                    colors: [
                      Color(0x2800D4FF),
                      Color(0x16A855F7),
                      LuminaColors.voidCanvas,
                    ],
                    radius: 0.9,
                  ),
                ),
                child: CustomPaint(
                  painter: _Neural3DGraphPainter(
                    nodes: nodes,
                    focused: focused,
                    yaw: _yaw,
                    pitch: _pitch,
                    zoom: _zoom,
                  ),
                  size: Size.infinite,
                ),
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
                            widget.viewModel.api.isNativeLoaded ? 'RUST FFI' : '3D ORBIT · FFI',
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
                            onSelected: (_) => widget.viewModel.focus(isSelected ? null : node),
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
                                  Expanded(
                                    child: Text(
                                      focused.title,
                                      style: const TextStyle(
                                        color: LuminaColors.thoughtPrimary,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => widget.viewModel.focus(null),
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

class _ProjectedPoint {
  final int index;
  final Offset offset;
  final double depth;
  final double scale;

  const _ProjectedPoint(this.index, this.offset, this.depth, this.scale);
}

class _Neural3DGraphPainter extends CustomPainter {
  final List<ThoughtNodeModel> nodes;
  final ThoughtNodeModel? focused;
  final double yaw;
  final double pitch;
  final double zoom;

  _Neural3DGraphPainter({
    required this.nodes,
    required this.focused,
    required this.yaw,
    required this.pitch,
    required this.zoom,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (nodes.isEmpty) return;
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = math.min(size.width, size.height) * 0.28 * zoom;

    final cosY = math.cos(yaw);
    final sinY = math.sin(yaw);
    final cosP = math.cos(pitch);
    final sinP = math.sin(pitch);

    final projected = <_ProjectedPoint>[];
    for (var i = 0; i < nodes.length; i++) {
      final phi = math.acos(1 - 2 * ((i + 0.5) / nodes.length));
      final theta = math.pi * (1 + math.sqrt(5)) * (i + 0.5);
      final x0 = math.sin(phi) * math.cos(theta);
      final y0 = math.cos(phi) * 0.8;
      final z0 = math.sin(phi) * math.sin(theta);

      // Rotate around Y (yaw) then X (pitch)
      final x1 = x0 * cosY - z0 * sinY;
      final z1 = x0 * sinY + z0 * cosY;
      final y2 = y0 * cosP - z1 * sinP;
      final z2 = y0 * sinP + z1 * cosP;

      final perspective = 3.2 / (3.2 - z2);
      final screen = Offset(
        center.dx + x1 * baseRadius * perspective,
        center.dy + y2 * baseRadius * perspective,
      );
      projected.add(_ProjectedPoint(i, screen, z2, perspective));
    }

    // Draw curved Bezier synapse edges
    for (var i = 0; i < projected.length; i++) {
      final a = projected[i];
      final b = projected[(i + 1) % projected.length];
      final path = Path()
        ..moveTo(a.offset.dx, a.offset.dy)
        ..quadraticBezierTo(
          (a.offset.dx + b.offset.dx) / 2,
          (a.offset.dy + b.offset.dy) / 2 - 18,
          b.offset.dx,
          b.offset.dy,
        );
      final edgePaint = Paint()
        ..color = LuminaColors.axonBlueStart.withValues(alpha: 0.36)
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke;
      canvas.drawPath(path, edgePaint);

      final cross = projected[(i + 2) % projected.length];
      canvas.drawLine(
        a.offset,
        cross.offset,
        Paint()
          ..color = LuminaColors.dendriteVioletStart.withValues(alpha: 0.22)
          ..strokeWidth = 1.0,
      );
    }

    // Painter's algorithm depth sort (back-to-front)
    final sorted = List<_ProjectedPoint>.from(projected)..sort((a, b) => a.depth.compareTo(b.depth));
    for (final pt in sorted) {
      final node = nodes[pt.index];
      final isFocused = focused?.id == node.id;
      final nodeColor = _colorForKind(node.kind);
      final radius = (isFocused ? 14.0 : 9.5) * pt.scale;

      canvas.drawCircle(
        pt.offset,
        radius * 1.9,
        Paint()..color = nodeColor.withValues(alpha: isFocused ? 0.45 : 0.20),
      );
      canvas.drawCircle(pt.offset, radius, Paint()..color = nodeColor);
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
  bool shouldRepaint(covariant _Neural3DGraphPainter oldDelegate) => true;
}
