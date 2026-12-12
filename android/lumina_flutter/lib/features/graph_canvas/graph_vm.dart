import 'package:flutter/foundation.dart';
import '../../core/rust_api.dart';

class GraphViewModel extends ChangeNotifier {
  final RustLuminaApi api;
  late List<ThoughtNodeModel> nodes;
  ThoughtNodeModel? focusedNode;

  GraphViewModel({RustLuminaApi? api}) : api = api ?? RustLuminaApi() {
    nodes = this.api.loadSeedNodes();
  }

  void focus(ThoughtNodeModel? node) {
    focusedNode = node;
    notifyListeners();
  }

  void addCapture(NodeKind kind, String title, String excerpt) {
    nodes = [
      ThoughtNodeModel(
        id: 'n-${DateTime.now().millisecondsSinceEpoch}',
        kind: kind,
        title: title,
        excerpt: excerpt,
      ),
      ...nodes,
    ];
    notifyListeners();
  }
}
