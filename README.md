# Lumina — Spatial Knowledge Graph & AI Second Brain

[![Rust CI](https://github.com/amoltdhage/Lumina/actions/workflows/rust-ci.yml/badge.svg)](https://github.com/amoltdhage/Lumina/actions/workflows/rust-ci.yml)
[![iOS & visionOS CI](https://github.com/amoltdhage/Lumina/actions/workflows/ios-ci.yml/badge.svg)](https://github.com/amoltdhage/Lumina/actions/workflows/ios-ci.yml)
[![Flutter CI](https://github.com/amoltdhage/Lumina/actions/workflows/flutter-ci.yml/badge.svg)](https://github.com/amoltdhage/Lumina/actions/workflows/flutter-ci.yml)

**The first spatial, local-first, AI-native knowledge graph that lives in your pocket and expands into your space.**

---

## Capabilities

| Domain | Implementation |
|---|---|
| **Graph Engine** | Petgraph + SQLite (`sqlite-vec` 384-dim embeddings) + `LuminaKit` Swift 6 engine |
| **Vector Search** | Hybrid Cosine ANN (`0.70`) + BM25 (`0.30`) ranking |
| **Local AI** | `llama.cpp` Metal integration contract (`Gemma 2B`, `Phi-3 Mini`, `Qwen 2.5`) + RAG with verifiable citations |
| **Ingestion** | Multi-modal Capture Portal: PDF (`PDFKit` / `pdfium`), Audio (`whisper.cpp`), Code (`tree-sitter`), Web & Notes |
| **CRDT Sync** | Automerge CRDT topology (`Corpus Callosum`) over WebRTC / LAN with conflict diffing |
| **Spatial UI** | Native visionOS (`RealityKit` `GraphVolume`) + iOS (`SceneKit` 120fps + `GraphLayout.metal` compute shader) |
| **Cross-Platform** | Shared Rust `uniffi` core → Swift (`iOS` / `visionOS`) + Flutter (`Android` `dart:ffi`) |

---

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                   Lumina Core (Rust + Swift 6)              │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐       │
│  │  Graph   │ │ Embedding│ │   LLM    │ │  Sync    │       │
│  │ (Petgraph│ │(bge-small│ │(llama.cpp│ │(Automerge│       │
│  │ + vec)   │ │  384-d)  │ │  Metal)  │ │  +WebRTC)│       │
│  └──────────┘ └──────────┘ └──────────┘ └──────────┘       │
└─────────────────────────────────────────────────────────────┘
                              │
          ┌───────────────────┼───────────────────┐
          ▼                   ▼                   ▼
   ┌──────────┐        ┌──────────┐        ┌──────────┐
   │  iOS     │        │ visionOS │        │ Android  │
   │ (Swift)  │        │ (Swift)  │        │(Flutter) │
   │ SceneKit │        │RealityKit│        │Custom3D  │
   └──────────┘        └──────────┘        └──────────┘
```

See detailed design docs in [`docs/`](docs/):
- [Architecture](docs/ARCHITECTURE.md)
- [Sync Protocol](docs/SYNC_PROTOCOL.md)
- [AI Pipeline](docs/AI_PIPELINE.md)
- [Design System: Bioluminescent Neural Aesthetic](docs/DESIGN_SYSTEM.md)

---

## Five Signature Screens

1. **The Neural Nexus** — Interactive 3D/2.5D bioluminescent knowledge graph with 120Hz force-directed physics, node filtering, manual linking, and spatial focus panels.
2. **Synapse Chat** — Local RAG chat with selectable on-device models, streaming synthesis, clickable source citations, and "Save as Note" graph back-linking.
3. **Capture Portal** — Multi-modal ingestion for PDFs (`PDFKit`), voice memos (`AudioRecorder`), source code, and notes with animated pipeline stage tracking.
4. **Temporal Lobe** — Haptic timeline scrubber showing active vs ghost future nodes, evolution playback, and Git-like knowledge branching.
5. **Corpus Callosum** — Live CRDT peer mesh topology (`iPhone`, `MacBook`, `Apple Vision Pro`) with side-by-side conflict resolution.

---

## Quick Start & Verification

### 1. Run SwiftPM Core Tests (`LuminaKit`)
```bash
swift test --parallel
```

### 2. Build iOS App (`Lumina`)
```bash
cd ios
xcodebuild build \
  -project Lumina.xcodeproj \
  -scheme Lumina \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO
```

### 3. Build visionOS App (`LuminaVision`)
```bash
cd ios
xcodebuild build \
  -project Lumina.xcodeproj \
  -scheme LuminaVision \
  -destination 'generic/platform=visionOS Simulator' \
  CODE_SIGNING_ALLOWED=NO
```

### 4. Rust Core & Flutter
```bash
# Rust workspace (requires Rust 1.78+)
cargo test --workspace

# Flutter client
cd android/lumina_flutter && flutter pub get && flutter test
```

---

## License

MIT — Build your own second brain.
