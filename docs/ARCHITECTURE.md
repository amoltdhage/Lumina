# Lumina Architecture

## System Overview

Lumina separates domain computation from spatial rendering so that every platform renders natively while sharing one knowledge graph, vector index, RAG synthesizer, and CRDT state machine.

```
┌─────────────────────────────────────────────────────────────┐
│                      Lumina Core                            │
│  Rust (`core/`, uniffi)  +  Swift 6 (`LuminaKit`)           │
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
   │  iOS 17  │        │ visionOS │        │ Android  │
   │ SceneKit │        │RealityKit│        │ Flutter  │
   │  + Metal │        │  Spatial │        │ Custom3D │
   └──────────┘        └──────────┘        └──────────┘
```

## Five Signature Screens

1. **The Neural Nexus** (`GraphCanvas`): 120fps 2.5D SceneKit / native visionOS RealityKit spatial graph with Metal `force_directed_layout` compute physics and focus detail panels.
2. **Synapse Chat** (`ChatView`): On-device RAG conversation with model picker (`Gemma 2B`, `Phi-3 Mini`, `Qwen 2.5`), clickable citation cards, and one-tap synthesis node creation.
3. **Capture Portal** (`CaptureView`): Multi-modal ingestion (`PDFKit` / `pdfium`, `AudioEngine` / `whisper.cpp`, code AST, markdown notes) with animated core ring progress.
4. **Temporal Lobe** (`TemporalLobeView`): Haptic timeline scrubber showing active vs ghost future nodes, evolution playback, and Git-like knowledge branching.
5. **Corpus Callosum** (`SyncView`): Live CRDT peer mesh topology (`iPhone`, `MacBook`, `Vision Pro`) with WebRTC/LAN status and visual conflict resolution.
