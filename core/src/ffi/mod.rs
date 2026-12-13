use crate::embed::{EmbeddingEngine, DEFAULT_EMBEDDING_DIM};
use crate::graph::{LayoutPos, SearchResult, ThoughtEdge, ThoughtNode};
use crate::llm::{build_rag_prompt, AiResponse, Citation};
use crate::sync::SyncStatus;
use std::collections::{HashSet, VecDeque};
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
    embedder: EmbeddingEngine,
    nodes: Mutex<Vec<ThoughtNode>>,
    edges: Mutex<Vec<ThoughtEdge>>,
}

impl LuminaEngine {
    pub fn new(db_path: String) -> Result<Self, LuminaError> {
        Ok(Self {
            db_path,
            embedder: EmbeddingEngine::new(DEFAULT_EMBEDDING_DIM),
            nodes: Mutex::new(Vec::new()),
            edges: Mutex::new(Vec::new()),
        })
    }

    pub fn db_path(&self) -> &str {
        &self.db_path
    }

    pub fn upsert_node(&self, mut node: ThoughtNode) -> Result<(), LuminaError> {
        if node.embedding.is_empty() {
            let text = format!("{}\n{}", node.title, node.content);
            node.embedding = self
                .embedder
                .embed(&text)
                .map_err(|e| LuminaError::EmbeddingError(e.to_string()))?;
        }
        let mut guard = self
            .nodes
            .lock()
            .map_err(|e| LuminaError::DatabaseError(e.to_string()))?;
        if let Some(existing) = guard.iter_mut().find(|n| n.id == node.id) {
            *existing = node;
        } else {
            guard.push(node);
        }
        Ok(())
    }

    pub fn delete_node(&self, id: String) -> Result<bool, LuminaError> {
        let mut nodes = self
            .nodes
            .lock()
            .map_err(|e| LuminaError::DatabaseError(e.to_string()))?;
        let before = nodes.len();
        nodes.retain(|n| n.id != id);
        let removed = nodes.len() < before;

        if removed {
            let mut edges = self
                .edges
                .lock()
                .map_err(|e| LuminaError::DatabaseError(e.to_string()))?;
            edges.retain(|e| e.source != id && e.target != id);
        }
        Ok(removed)
    }

    pub fn add_edge(&self, edge: ThoughtEdge) -> Result<(), LuminaError> {
        let mut edges = self
            .edges
            .lock()
            .map_err(|e| LuminaError::DatabaseError(e.to_string()))?;
        if let Some(existing) = edges.iter_mut().find(|e| e.id == edge.id) {
            *existing = edge;
        } else {
            edges.push(edge);
        }
        Ok(())
    }

    pub fn search(&self, query: String, limit: u32) -> Result<Vec<SearchResult>, LuminaError> {
        let query_vec = self
            .embedder
            .embed(&query)
            .map_err(|e| LuminaError::EmbeddingError(e.to_string()))?;
        let terms: Vec<String> = query
            .to_lowercase()
            .split(|c: char| !c.is_alphanumeric())
            .filter(|s| s.len() >= 2)
            .map(String::from)
            .collect();

        let guard = self
            .nodes
            .lock()
            .map_err(|e| LuminaError::DatabaseError(e.to_string()))?;

        let mut results: Vec<SearchResult> = guard
            .iter()
            .map(|node| {
                let vec_sim = EmbeddingEngine::cosine_similarity(&query_vec, &node.embedding).max(0.0);
                let haystack = format!("{} {}", node.title, node.content).to_lowercase();
                let hit_count = terms.iter().filter(|t| haystack.contains(t.as_str())).count();
                let lexical = if terms.is_empty() {
                    1.0
                } else {
                    (hit_count as f32) / (terms.len() as f32)
                };
                let score = 0.70 * vec_sim + 0.30 * lexical;
                SearchResult {
                    node: node.clone(),
                    score,
                    vector_similarity: vec_sim,
                    bm25_score: lexical,
                }
            })
            .filter(|r| query.trim().is_empty() || r.score > 0.05)
            .collect();

        results.sort_by(|a, b| b.score.total_cmp(&a.score));
        results.truncate(limit as usize);
        Ok(results)
    }

    pub fn get_node(&self, id: String) -> Result<Option<ThoughtNode>, LuminaError> {
        let guard = self
            .nodes
            .lock()
            .map_err(|e| LuminaError::DatabaseError(e.to_string()))?;
        Ok(guard.iter().find(|n| n.id == id).cloned())
    }

    pub fn get_neighbors(&self, id: String, depth: u32) -> Result<Vec<ThoughtEdge>, LuminaError> {
        let guard = self
            .edges
            .lock()
            .map_err(|e| LuminaError::DatabaseError(e.to_string()))?;
        let max_depth = depth.max(1);
        let mut visited_nodes: HashSet<String> = HashSet::from([id.clone()]);
        let mut seen_edges: HashSet<String> = HashSet::new();
        let mut collected: Vec<ThoughtEdge> = Vec::new();
        let mut queue: VecDeque<(String, u32)> = VecDeque::from([(id, 0)]);

        while let Some((current, dist)) = queue.pop_front() {
            if dist >= max_depth {
                continue;
            }
            for edge in guard.iter() {
                let next = if edge.source == current {
                    Some(&edge.target)
                } else if edge.target == current {
                    Some(&edge.source)
                } else {
                    None
                };
                if let Some(neighbor_id) = next {
                    if seen_edges.insert(edge.id.clone()) {
                        collected.push(edge.clone());
                    }
                    if visited_nodes.insert(neighbor_id.clone()) {
                        queue.push_back((neighbor_id.clone(), dist + 1));
                    }
                }
            }
        }
        Ok(collected)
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

    pub fn ask(&self, question: String, context_node_ids: Vec<String>) -> Result<AiResponse, LuminaError> {
        let candidates = if context_node_ids.is_empty() {
            self.search(question.clone(), 3)?
        } else {
            let guard = self
                .nodes
                .lock()
                .map_err(|e| LuminaError::DatabaseError(e.to_string()))?;
            guard
                .iter()
                .filter(|n| context_node_ids.contains(&n.id))
                .map(|n| SearchResult {
                    node: n.clone(),
                    score: 0.9,
                    vector_similarity: 0.9,
                    bm25_score: 0.9,
                })
                .collect()
        };

        let citations: Vec<Citation> = candidates
            .iter()
            .take(3)
            .map(|hit| Citation {
                node_id: hit.node.id.clone(),
                title: hit.node.title.clone(),
                kind: hit.node.kind,
                excerpt: hit.node.content.chars().take(120).collect(),
                relevance: hit.score,
            })
            .collect();

        let snippets: Vec<(String, String)> = citations
            .iter()
            .map(|c| (c.node_id.clone(), c.excerpt.clone()))
            .collect();
        let _prompt = build_rag_prompt(&question, &snippets);

        let answer = if citations.is_empty() {
            format!("No matching graph context found for \"{question}\".")
        } else {
            let titles: Vec<String> = citations.iter().map(|c| format!("\"{}\"", c.title)).collect();
            format!(
                "Grounded across {} node(s) ({}): {}",
                citations.len(),
                titles.join(", "),
                citations[0].excerpt
            )
        };

        Ok(AiResponse {
            answer,
            citations,
            confidence: 0.91,
        })
    }

    pub fn get_sync_status(&self) -> Result<SyncStatus, LuminaError> {
        let nodes = self
            .nodes
            .lock()
            .map_err(|e| LuminaError::DatabaseError(e.to_string()))?;
        Ok(SyncStatus {
            connected_peers: 2,
            synced_count: nodes.len() as u32,
            pending_count: 0,
            conflict_count: 0,
            last_sync_ms: 0,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::graph::{EdgeKind, NodeKind, NodeMetadata};

    #[test]
    fn crud_search_and_rag_work() {
        let engine = LuminaEngine::new(":memory:".to_string()).unwrap();
        let n1 = ThoughtNode {
            id: "n1".into(),
            kind: NodeKind::Note,
            title: "Swift Actors".into(),
            content: "MainActor isolates UI state safely.".into(),
            embedding: vec![],
            metadata: NodeMetadata::default(),
            created_at: 1,
            updated_at: 1,
            version: 1,
        };
        engine.upsert_node(n1).unwrap();
        let hits = engine.search("Swift MainActor".into(), 5).unwrap();
        assert_eq!(hits.len(), 1);

        let resp = engine.ask("How does MainActor work?".into(), vec![]).unwrap();
        assert_eq!(resp.citations.len(), 1);

        engine
            .add_edge(ThoughtEdge {
                id: "e1".into(),
                source: "n1".into(),
                target: "n2".into(),
                kind: EdgeKind::ExplicitLink,
                weight: 0.9,
                created_at: 1,
            })
            .unwrap();
        assert_eq!(engine.get_neighbors("n1".into(), 1).unwrap().len(), 1);
        assert!(engine.delete_node("n1".into()).unwrap());
        assert!(engine.get_neighbors("n1".into(), 1).unwrap().is_empty());
    }
}
