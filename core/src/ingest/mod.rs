use anyhow::Result;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum IngestStage {
    Extracting,
    Chunking,
    Embedding,
    GraphInsert,
    CrdtSync,
}

pub fn chunk_text(input: &str, max_chars: usize, overlap: usize) -> Result<Vec<String>> {
    if input.trim().is_empty() || max_chars == 0 {
        return Ok(Vec::new());
    }
    let chars: Vec<char> = input.chars().collect();
    let mut chunks = Vec::new();
    let step = max_chars.saturating_sub(overlap).max(1);
    let mut idx = 0;
    while idx < chars.len() {
        let end = (idx + max_chars).min(chars.len());
        let chunk: String = chars[idx..end].iter().collect();
        chunks.push(chunk.trim().to_string());
        if end == chars.len() {
            break;
        }
        idx += step;
    }
    Ok(chunks)
}
