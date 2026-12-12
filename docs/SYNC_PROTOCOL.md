# CRDT Sync Protocol (Corpus Callosum)

## Data Model

Lumina models every `ThoughtNode`, `ThoughtEdge`, and `GraphBranch` as an Automerge CRDT document tracked per actor (`actor_id`) with Lamport/version clocks (`crdt_changes` table in `core/src/graph/schema.sql`).

## Transport Layers

1. **Local LAN (Bonjour / mDNS)**: Sub-10ms delta exchange between nearby iPhone, MacBook, and Apple Vision Pro devices.
2. **WebRTC Data Channels**: Peer-to-peer encrypted mesh when devices sit on separate networks.
3. **Encrypted Relay Fallback**: Zero-knowledge encrypted blob relay (`wss://relay.lumina.local/crdt`) when peers are not simultaneously online.

## Conflict Resolution

- **Structural & Edge Merges**: Commutative CRDT sets converge automatically with zero user prompt.
- **Concurrent Text Edits**: Highlighted visually in **Corpus Callosum** (`SyncView`) with side-by-side `Local` vs `Remote` preview and three deterministic strategies (`Auto-Merge CRDT`, `Keep Local`, `Accept Remote`).
