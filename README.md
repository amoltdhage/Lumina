# Lumina — Spatial Knowledge Graph & AI Second Brain

[![Rust CI](https://github.com/amoltdhage/Lumina/actions/workflows/rust-ci.yml/badge.svg)](https://github.com/amoltdhage/Lumina/actions/workflows/rust-ci.yml)
[![iOS & visionOS CI](https://github.com/amoltdhage/Lumina/actions/workflows/ios-ci.yml/badge.svg)](https://github.com/amoltdhage/Lumina/actions/workflows/ios-ci.yml)
[![Flutter CI](https://github.com/amoltdhage/Lumina/actions/workflows/flutter-ci.yml/badge.svg)](https://github.com/amoltdhage/Lumina/actions/workflows/flutter-ci.yml)

**A spatial, local-first, AI-native knowledge graph that turns scattered notes, PDFs, voice memos, and source code into an interactive 3D neural network — running on-device across iOS, visionOS, and Flutter.**

---

## Key Capabilities

| Domain | Implementation |
|---|---|
| **On-Device Storage & Graph** | Native **SQLite3** (`WAL` mode, FTS5 full-text index, Float32 embedding BLOBs) in `LuminaKit` + Rust `petgraph` / `sqlite-vec` core (`core/`) |
| **Hybrid Vector Search** | **Accelerate (`vDSP_dotpr`)** 384-dim cosine similarity (`0.70`) + BM25 lexical ranking (`0.30`) across titles, bodies, and tags |
| **Local RAG & Citations** | Grounded synthesis with model-specific prompt templates (`Gemma 2B`, `Phi-3 Mini`, `Qwen 2.5`), inline `[1]`, `[2]` citations, and one-tap **Save as Note** |
| **Multi-Modal Capture** | **Capture Portal** for `PDFKit` PDF extraction, `AudioEngine` voice memos, code AST indexing, and markdown notes with automatic semantic edge linking |
| **Temporal Time Travel** | **Temporal Lobe** haptic scrubber showing active vs ghost future nodes, evolution playback, and Git-like knowledge branching |
| **CRDT & LAN Peer Sync** | **Corpus Callosum** Lamport `VectorClock` CRDT deltas, side-by-side conflict resolution, and live **Bonjour (`_lumina._tcp`)** LAN peer discovery via `Network.framework` |
| **Spatial 3D & Metal GPU** | **iOS** 120Hz `SceneKit` (starfield, neighbor focus dimming, camera fly-to) + `GraphLayout.metal` compute shader; **visionOS** native `RealityKit` `GraphVolume` |
| **Cross-Platform Client** | Flutter interactive 3D yaw/pitch/zoom orbit canvas with curved Bezier edges and FFI bindings (`android/lumina_flutter`) |

---

## Bioluminescent Neural Design System

Lumina uses an OLED-native palette engineered for spatial depth and WCAG legibility (`Void OLED` dark default, `Neural Light`, and `System` modes):

| Token | Void OLED | Neural Light | Semantic Role |
|---|---|---|---|
| `Void` | `#000000` | `#F8FAFC` | Infinite spatial canvas |
| `VoidElevated` | `#0A0A0F` | `#FFFFFF` | Glassmorphic card & sheet surfaces |
| `VoidHighlight` | `#141420` | `#EEF2FF` | Focused nodes & active chips |
| `AxonBlue` | `#00D4FF → #0066FF` | `#0284C7 → #0052CC` | Primary CTAs, Notes, Web clips, Semantic links |
| `DendriteViolet` | `#A855F7 → #7C3AED` | `#9333EA → #6D28D9` | Synapse RAG, Synthesis nodes, Audio |
| `SynapseGold` | `#FDE047 → #F59E0B` | `#D97706 → #B45309` | PDFs, Concepts, Temporal scrubber |
| `MyelinGreen` | `#22C55E → #16A34A` | `#16A34A → #15803D` | Code nodes, Synced CRDT peers, Causal links |
| `GlutamateRed` | `#EF4444 → #DC2626` | `#DC2626 → #B91C1C` | CRDT conflicts, Delete actions, Recording stop |

See [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) for typography and 4-layer node anatomy details.

---

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                   Lumina Core (Swift 6 + Rust)              │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐       │
│  │  Graph   │ │ Embedding│ │   RAG    │ │  CRDT    │       │
│  │ SQLite3  │ │   vDSP   │ │ Prompt + │ │  Vector  │       │
│  │ + FTS5   │ │  384-dim │ │Citations │ │  Clock   │       │
│  └──────────┘ └──────────┘ └──────────┘ └──────────┘       │
└─────────────────────────────────────────────────────────────┘
                              │
          ┌───────────────────┼───────────────────┐
          ▼                   ▼                   ▼
   ┌──────────┐        ┌──────────┐        ┌──────────┐
   │  iOS 17  │        │ visionOS │        │ Android  │
   │ SceneKit │        │RealityKit│        │ Flutter  │
   │ + Metal  │        │  Volume  │        │ 3D Orbit │
   └──────────┘        └──────────┘        └──────────┘
```

- **Architecture & Data Flow**: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- **CRDT Sync Protocol**: [docs/SYNC_PROTOCOL.md](docs/SYNC_PROTOCOL.md)
- **On-Device AI & Hybrid Search**: [docs/AI_PIPELINE.md](docs/AI_PIPELINE.md)
- **Bioluminescent Design System**: [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md)

---

## How to Use the App

### 1. Spatial Onboarding & Seeded Second Brain
- On first launch, a 3-screen **Bioluminescent Onboarding** walkthrough introduces the Spatial Nexus, Local RAG Citations, and Time Travel / CRDT Mesh (replayable anytime from **Settings → Replay Spatial Onboarding**).
- `LuminaStore` automatically seeds a 10-node cross-domain knowledge graph (Swift 6 Concurrency, Rust Sendable, Metal Shaders, Automerge CRDT, WWDC24, Whisper Standup, `sqlite-vec`, Local RAG) persisted in on-device **SQLite3 (`LuminaVault/lumina_graph.sqlite`)**.

### 2. The Neural Nexus (`GraphCanvas`)
- **Orbit, Zoom & Tap**: Drag to orbit the 3D SceneKit graph; pinch to zoom; tap any node to glide the camera, illuminate connected neighbors, and open the **Focused Node Panel**.
- **Full CRUD & Manual Linking**: Tap **Open** to read, **Edit** title/content/tags, or **Delete** a node; tap **Link** to create explicit synapses; tap **Ask AI** to send the node into Synapse Chat.
- **Filter & Search**: Filter visible node types (`Note`, `PDF`, `Code`, `Audio`, `Web`, `Concept`, `Synthesis`) or open **Hybrid Search** (`magnifyingglass`) to inspect Vector vs BM25 scores.

### 3. Synapse Chat (`ChatView`)
- Switch active local models (`Gemma 2B`, `Phi-3 Mini`, `Qwen 2.5`) from the top-right pill.
- Ask questions across your graph to receive streaming synthesis with clickable **Citation Cards** (`Open in Graph` / `Create Link`) and one-tap **Save as Note** to persist new `.synthesis` nodes back into your graph.

### 4. Capture Portal (`CaptureView`)
- Import real PDFs via the system file picker (`PDFKit` text + page range extraction), record voice memos (`AudioRecorder`), index code files, or compose notes/web clips.
- Watch the animated circular pipeline ring progress through extraction, chunking, 384-dim embedding, semantic neighbor linking, and CRDT clock increment.

### 5. Temporal Lobe (`TemporalLobeView`)
- Scrub horizontally across time with haptic feedback to inspect active nodes vs dimmed **Ghost (Future)** nodes, tap **Play Evolution** to animate knowledge growth, or fork an alternate timeline with **Branch Graph**.

### 6. Corpus Callosum (`SyncView`)
- Inspect the live peer mesh (`iPhone 15 Pro`, `MacBook Pro M3`, `Apple Vision Pro`) and Lamport Vector Clock counter.
- Toggle **Scan LAN** to browse `_lumina._tcp` Bonjour services via `Network.framework`, or resolve concurrent edit conflicts side-by-side (`Preview Both`, `Auto-Merge CRDT`, `Keep Local`, `Accept Remote`).

---

## Repository Structure

```text
Lumina/
├── Package.swift                  # Swift 6 LuminaKit package (SQLite3, Accelerate, RAG, CRDT)
├── Sources/LuminaKit/             # Core models, SQLiteGraphStore, LocalEmbedder, HybridSearch, ForceLayout
├── Tests/LuminaKitTests/          # 9 Swift Testing unit tests across search, layout, SQLite, CRDT, RAG
├── core/                          # Shared Rust core crate (uniffi UDL, petgraph, sqlite-vec schema, FFI)
├── ios/
│   ├── Lumina.xcodeproj           # Targets: Lumina (iOS 17+), LuminaVision (visionOS 2+), LuminaTests
│   ├── Lumina/                    # App, Core (MetalCompute/RustBridge/Audio), 5 Screens + Onboarding + DesignSystem
│   └── LuminaTests/               # App integration smoke tests
├── android/lumina_flutter/        # Cross-platform Flutter client (interactive 3D orbit canvas + FFI bridge)
├── docs/                          # ARCHITECTURE.md, SYNC_PROTOCOL.md, AI_PIPELINE.md, DESIGN_SYSTEM.md
└── .github/workflows/             # rust-ci.yml, ios-ci.yml, flutter-ci.yml
```

---

## Getting Started & Verification

### Requirements
- **iOS / visionOS**: Xcode 16+ (Swift 6), iOS 17.0+ / visionOS 2.0+
- **Flutter**: Flutter 3.19+ / Dart 3.3+
- **Rust Core (optional for UniFFI binary compilation)**: Rust 1.78+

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
Or open `ios/Lumina.xcodeproj` in Xcode, select **Lumina → iPhone Simulator**, and press **⌘R**.

### 3. Build visionOS App (`LuminaVision`)
```bash
cd ios
xcodebuild build \
  -project Lumina.xcodeproj \
  -scheme LuminaVision \
  -destination 'generic/platform=visionOS Simulator' \
  CODE_SIGNING_ALLOWED=NO
```

### 4. Flutter Client & Rust Core
```bash
# Flutter static analysis & widget tests
cd android/lumina_flutter && flutter pub get && flutter analyze && flutter test

# Rust workspace (requires rustc / cargo 1.78+)
cargo test --workspace
```

---

## License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.
