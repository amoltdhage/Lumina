# Design System: Bioluminescent Neural Aesthetic

## 1. Color Tokens (OLED-Native)

| Token | Dark (Void OLED) | Light (Neural Light) | Semantic Role |
|---|---|---|---|
| `Void` | `#000000` | `#F8FAFC` | Primary infinite canvas |
| `VoidElevated` | `#0A0A0F` | `#FFFFFF` | Card & sheet surfaces |
| `VoidHighlight` | `#141420` | `#EEF2FF` | Focused / hovered elements |
| `AxonBlue` | `#00D4FF → #0066FF` | `#0284C7 → #0052CC` | Primary CTA, Notes, Web, Semantic edges |
| `DendriteViolet` | `#A855F7 → #7C3AED` | `#9333EA → #6D28D9` | Synapse AI, Synthesis, Audio |
| `SynapseGold` | `#FDE047 → #F59E0B` | `#D97706 → #B45309` | PDFs, Concepts, Temporal scrubber |
| `MyelinGreen` | `#22C55E → #16A34A` | `#16A34A → #15803D` | Code nodes, Synced CRDT peers |
| `GlutamateRed` | `#EF4444 → #DC2626` | `#DC2626 → #B91C1C` | Conflicts, recording stop, destructive |
| `ThoughtPrimary` | `#F8FAFC` | `#0F172A` | Primary legible copy |
| `ThoughtSecondary` | `#94A3B8` | `#475569` | Excerpts, timestamps, peer latency |
| `ThoughtMuted` | `#64748B` | `#64748B` | Micro labels, ghost future nodes |

## 2. Node Anatomy

Every node across SwiftUI, SceneKit, RealityKit, and Flutter follows a consistent 4-layer visual language:
1. **Glow Aura**: Soft radial gradient matching `NodeKind` accent.
2. **Glass Shell**: Translucent spherical capsule with `glassStroke` border.
3. **Core Icon**: Semantic SF Symbol / glyph (`📄`, `</>`, `🎙`, `🌐`, `📝`, `✨`, `🧠`).
4. **Label Ring**: High-contrast title billboard.
