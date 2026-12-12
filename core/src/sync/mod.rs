use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SyncStatus {
    pub connected_peers: u32,
    pub synced_count: u32,
    pub pending_count: u32,
    pub conflict_count: u32,
    pub last_sync_ms: i64,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum PeerTransport {
    WebRtcMesh,
    LocalLanBonjour,
    EncryptedRelay,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PeerDescriptor {
    pub peer_id: String,
    pub display_name: String,
    pub transport: PeerTransport,
    pub latency_ms: u32,
}
