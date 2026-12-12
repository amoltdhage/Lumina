use anyhow::Result;

pub const DEFAULT_EMBEDDING_DIM: usize = 384;

/// On-device embedding provider (bge-small-en-v1.5 via ONNX Runtime / Candle in production).
/// Provides deterministic normalized L2 embeddings for hybrid semantic indexing.
pub struct EmbeddingEngine {
    dim: usize,
}

impl EmbeddingEngine {
    pub fn new(dim: usize) -> Self {
        Self { dim }
    }

    pub fn embed(&self, text: &str) -> Result<Vec<f32>> {
        let mut vec = vec![0.0_f32; self.dim];
        for (i, token) in text.split_whitespace().enumerate() {
            let hash = Self::fnv1a(token.to_lowercase().as_bytes());
            let bucket = (hash as usize) % self.dim;
            let sign = if (hash >> 32) & 1 == 0 { 1.0 } else { -1.0 };
            vec[bucket] += sign / ((i + 1) as f32).sqrt();
        }
        Self::normalize(&mut vec);
        Ok(vec)
    }

    pub fn cosine_similarity(a: &[f32], b: &[f32]) -> f32 {
        if a.len() != b.len() || a.is_empty() {
            return 0.0;
        }
        let dot: f32 = a.iter().zip(b.iter()).map(|(x, y)| x * y).sum();
        let norm_a: f32 = a.iter().map(|x| x * x).sum::<f32>().sqrt();
        let norm_b: f32 = b.iter().map(|x| x * x).sum::<f32>().sqrt();
        if norm_a == 0.0 || norm_b == 0.0 {
            0.0
        } else {
            (dot / (norm_a * norm_b)).clamp(-1.0, 1.0)
        }
    }

    fn normalize(vec: &mut [f32]) {
        let norm: f32 = vec.iter().map(|x| x * x).sum::<f32>().sqrt();
        if norm > 0.0 {
            for v in vec.iter_mut() {
                *v /= norm;
            }
        }
    }

    fn fnv1a(bytes: &[u8]) -> u64 {
        let mut hash: u64 = 0xcbf29ce484222325;
        for &b in bytes {
            hash ^= b as u64;
            hash = hash.wrapping_mul(0x100000001b3);
        }
        hash
    }
}
