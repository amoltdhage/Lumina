use crate::graph::NodeKind;
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Citation {
    pub node_id: String,
    pub title: String,
    pub kind: NodeKind,
    pub excerpt: String,
    pub relevance: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AiResponse {
    pub answer: String,
    pub citations: Vec<Citation>,
    pub confidence: f32,
}

/// Prompt builder for on-device llama.cpp Metal inference (Gemma 2B / Phi-3).
pub fn build_rag_prompt(question: &str, context_snippets: &[(String, String)]) -> String {
    let mut prompt = String::from(
        "You are Lumina, an on-device local knowledge graph assistant. Answer concisely and cite node IDs in brackets.\n\nContext:\n",
    );
    for (id, body) in context_snippets {
        prompt.push_str(&format!("[{id}] {body}\n"));
    }
    prompt.push_str(&format!("\nQuestion: {question}\nAnswer:"));
    prompt
}
