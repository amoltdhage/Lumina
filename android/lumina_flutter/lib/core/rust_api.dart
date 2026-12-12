import 'dart:ffi' as ffi;
import 'dart:io';

/// FFI bindings entrypoint for the shared Rust `liblumina.so` / `liblumina.dylib` core.
/// Falls back to an in-memory graph engine when native library is not yet bundled.
class RustLuminaApi {
  ffi.DynamicLibrary? _lib;

  RustLuminaApi() {
    try {
      if (Platform.isAndroid) {
        _lib = ffi.DynamicLibrary.open('liblumina.so');
      } else if (Platform.isIOS || Platform.isMacOS) {
        _lib = ffi.DynamicLibrary.process();
      }
    } catch (_) {
      _lib = null;
    }
  }

  bool get isNativeLoaded => _lib != null;

  List<ThoughtNodeModel> loadSeedNodes() {
    return const [
      ThoughtNodeModel(
        id: 'n-swift',
        title: 'Swift 6 Concurrency Guide',
        kind: NodeKind.pdf,
        excerpt: '@MainActor isolation, nonisolated async, and Sendable safety.',
      ),
      ThoughtNodeModel(
        id: 'n-rust',
        title: 'Rust Sendable Deep Dive',
        kind: NodeKind.code,
        excerpt: 'Compile-time Send + Sync bounds across uniffi FFI.',
      ),
      ThoughtNodeModel(
        id: 'n-comp',
        title: 'Concurrency Comparison',
        kind: NodeKind.note,
        excerpt: 'Swift isolates at runtime; Rust verifies statically at compile time.',
      ),
      ThoughtNodeModel(
        id: 'n-metal',
        title: 'Metal Force-Directed Shader',
        kind: NodeKind.code,
        excerpt: '120fps Coulomb repulsion & Hooke attraction kernel.',
      ),
      ThoughtNodeModel(
        id: 'n-crdt',
        title: 'Automerge CRDT Mesh',
        kind: NodeKind.concept,
        excerpt: 'Conflict-free multi-device WebRTC + LAN sync.',
      ),
    ];
  }
}

enum NodeKind { note, pdf, code, audio, web, concept, synthesis }

class ThoughtNodeModel {
  final String id;
  final NodeKind kind;
  final String title;
  final String excerpt;

  const ThoughtNodeModel({
    required this.id,
    required this.kind,
    required this.title,
    required this.excerpt,
  });
}
