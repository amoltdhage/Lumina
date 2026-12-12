use anyhow::Result;
use automerge::Automerge;
use petgraph::graph::{DiGraph, NodeIndex};
use serde::{Deserialize, Serialize};
use sqlx::SqlitePool;
use std::collections::HashMap;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum NodeKind {
    Note,
    Pdf,
    Code,
    Audio,
    Web,
    Person,
    Concept,
    Synthesis,
}

#[derive(Debug, Clone, Default, Serialize, Deserialize)]
pub struct NodeMetadata {
    pub source_path: Option<String>,
    pub language: Option<String>,
    pub duration_ms: Option<u64>,
    pub tags: Vec<String>,
    pub author: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ThoughtNode {
    pub id: String,
    pub kind: NodeKind,
    pub title: String,
    pub content: String,
    pub embedding: Vec<f32>,
    pub metadata: NodeMetadata,
    pub created_at: i64,
    pub updated_at: i64,
    pub version: u64,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum EdgeKind {
    SemanticSimilarity,
    ExplicitLink,
    TemporalProximity,
    Citation,
    CoReference,
    Causal,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ThoughtEdge {
    pub id: String,
    pub source: String,
    pub target: String,
    pub kind: EdgeKind,
    pub weight: f32,
    pub created_at: i64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SearchResult {
    pub node: ThoughtNode,
    pub score: f32,
    pub vector_similarity: f32,
    pub bm25_score: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct LayoutPos {
    pub node_id: String,
    pub x: f32,
    pub y: f32,
    pub z: f32,
}

pub struct GraphEngine {
    pool: SqlitePool,
    graph: DiGraph<String, f32>,
    index_map: HashMap<String, NodeIndex>,
    crdt: Automerge,
    vector_dim: usize,
}

impl GraphEngine {
    pub async fn new(db_path: &str) -> Result<Self> {
        let pool = SqlitePool::connect(&format!("sqlite://{db_path}?mode=rwc")).await?;
        sqlx::query(include_str!("schema.sql")).execute(&pool).await?;

        Ok(Self {
            pool,
            graph: DiGraph::new(),
            index_map: HashMap::new(),
            crdt: Automerge::new(),
            vector_dim: 384,
        })
    }

    pub fn vector_dim(&self) -> usize {
        self.vector_dim
    }

    pub fn pool(&self) -> &SqlitePool {
        &self.pool
    }

    pub fn register_node_in_memory(&mut self, node_id: &str) -> NodeIndex {
        if let Some(&idx) = self.index_map.get(node_id) {
            idx
        } else {
            let idx = self.graph.add_node(node_id.to_string());
            self.index_map.insert(node_id.to_string(), idx);
            idx
        }
    }

    pub fn merge_crdt(&mut self, remote_bytes: &[u8]) -> Result<()> {
        let mut remote = Automerge::load(remote_bytes)?;
        self.crdt.merge(&mut remote)?;
        Ok(())
    }

    pub fn export_crdt(&mut self) -> Vec<u8> {
        self.crdt.save()
    }
}
