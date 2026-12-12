pub mod embed;
pub mod ffi;
pub mod graph;
pub mod ingest;
pub mod llm;
pub mod sync;

pub use ffi::{LuminaEngine, LuminaError, engine_version};
pub use graph::{EdgeKind, LayoutPos, NodeKind, NodeMetadata, SearchResult, ThoughtEdge, ThoughtNode};
pub use llm::{AiResponse, Citation};
pub use sync::SyncStatus;

uniffi::include_scaffolding!("lumina");
