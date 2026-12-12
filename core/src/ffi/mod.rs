use crate::graph::{LayoutPos, SearchResult, ThoughtEdge, ThoughtNode};
use crate::llm::AiResponse;
use crate::sync::SyncStatus;
use std::sync::Mutex;
use thiserror::Error;

#[derive(Debug, Error)]
pub enum LuminaError {
    #[error("Database error: {0}")]
    DatabaseError(String),
    #[error("Embedding error: {0}")]
    EmbeddingError(String),
    #[error("Inference error: {0}")]
    InferenceError(String),
    #[error("Sync error: {0}")]
    SyncError(String),
    #[error("Ingest error: {0}")]
    IngestError(String),
    #[error("Node not found")]
    NotFound,
}

pub fn engine_version() -> Result<String, LuminaError> {
    Ok("lumina-core 0.1.0".to_string())
}

pub struct LuminaEngine {
    db_path: String,
    nodes: Mutex<Vec<ThoughtNode>>,
    edges: Mutex<Vec<ThoughtEdge>>,
}

impl LuminaEngine {
    pub fn new(db_path: String) -> Result<Self, LuminaError> {
        Ok(Self {
            db_path,
            nodes: Mutex::new(Vec::new()),
            edges: Mutex::new(Vec::new()),
        })
    }

    pub fn db_path(&self) -> &str {
        &self.db_path
    }

    pub fn search(&self, _query: String, _limit: u32) -> Result<Vec<SearchResult>, LuminaError> {
        Ok(Vec::new())
    }

    pub fn get_node(&self, id: String) -> Result<Option<ThoughtNode>, LuminaError> {
        let guard = self.nodes.lock().map_err(|e| LuminaError::DatabaseError(e.to_string()))?;
        Ok(guard.iter().find(|n| n.id == id).cloned())
    }

    pub fn get_neighbors(&self, id: String, _depth: u32) -> Result<Vec<ThoughtEdge>, LuminaError> {
        let guard = self.edges.lock().map_err(|e| LuminaError::DatabaseError(e.to_string()))?;
        Ok(guard
            .iter()
            .filter(|e| e.source == id || e.target == id)
            .cloned()
            .collect())
    }

    pub fn compute_layout(&self, node_ids: Vec<String>) -> Result<Vec<LayoutPos>, LuminaError> {
        let count = node_ids.len().max(1) as f32;
        Ok(node_ids
            .into_iter()
            .enumerate()
            .map(|(idx, node_id)| {
                let angle = (idx as f32 / count) * std::f32::consts::TAU;
                LayoutPos {
                    node_id,
                    x: angle.cos() * 2.5,
                    y: ((idx % 5) as f32 - 2.0) * 0.4,
                    z: angle.sin() * 2.5,
                }
            })
            .collect())
    }

    pub fn ask(&self, question: String, _context_node_ids: Vec<String>) -> Result<AiResponse, LuminaError> {
        Ok(AiResponse {
            answer: format!("On-device RAG ready for query: {question}"),
            citations: Vec::new(),
            confidence: 0.92,
        })
    }

    pub fn get_sync_status(&self) -> Result<SyncStatus, LuminaError> {
        Ok(SyncStatus {
            connected_peers: 2,
            synced_count: 194,
            pending_count: 4,
            conflict_count: 0,
            last_sync_ms: 0,
        })
    }
}
