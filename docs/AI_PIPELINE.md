# On-Device AI & Hybrid Retrieval Pipeline

## 1. Ingestion & Chunking

- **PDF**: `PDFKit` (iOS/macOS) or `pdfium` (Rust core) extracts text and page ranges (`p.12–14`), then chunks with overlap (`core/src/ingest/mod.rs`).
- **Audio**: `whisper.cpp` local transcription converts voice memos into timestamped `ThoughtNode` transcripts.
- **Code**: Language-aware tokenization (`Swift`, `Rust`, `Metal`, `Dart`) preserves symbol boundaries.

## 2. Embeddings & Hybrid Search

- **384-dim L2-Normalized Vectors**: `bge-small-en-v1.5` compatible embedding vectors (`LocalEmbedder.swift` / `core/src/embed/mod.rs`).
- **Hybrid Scoring**:

$$\text{Score} = 0.70 \times \text{CosineSimilarity} + 0.30 \times \text{NormalizedBM25}$$

## 3. Grounded Local RAG

Retrieved top-$k$ nodes are formatted into a citation-aware prompt for `llama.cpp` Metal (`Gemma 2B` / `Phi-3 Mini` / `Qwen 2.5`), attaching clickable `Citation` cards that jump straight to source nodes in the Neural Nexus or save answers back as `.synthesis` nodes.
