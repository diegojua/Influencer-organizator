use std::time::SystemTime;

pub type EntityId = String;

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum AssetKind {
    Video,
    Image,
    Audio,
    Overlay,
    Document,
    Unknown,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum PipelineState {
    Imported,
    Indexed,
    MetadataReady,
    Thumbnailed,
    AiProcessed,
    SearchIndexed,
    Failed {
        stage: String,
        error: String,
        retry_count: u8,
    },
}

#[derive(Debug, Clone, PartialEq)]
pub struct MediaMetadata {
    pub width: Option<u32>,
    pub height: Option<u32>,
    pub duration_ms: Option<u64>,
    pub codec: Option<String>,
    pub fps: Option<f32>,
    pub bitrate: Option<u64>,
}

impl MediaMetadata {
    pub fn empty() -> Self {
        Self {
            width: None,
            height: None,
            duration_ms: None,
            codec: None,
            fps: None,
            bitrate: None,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AssetFingerprint {
    pub sha256: Option<String>,
    pub perceptual_hash: Option<String>,
    pub frame_signature: Option<String>,
}

impl AssetFingerprint {
    pub fn empty() -> Self {
        Self {
            sha256: None,
            perceptual_hash: None,
            frame_signature: None,
        }
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct Asset {
    pub id: EntityId,
    pub project_id: EntityId,
    pub uri: String,
    pub title: String,
    pub kind: AssetKind,
    pub metadata: MediaMetadata,
    pub fingerprint: AssetFingerprint,
    pub tags: Vec<String>,
    pub extracted_text: Vec<String>,
    pub pipeline_state: PipelineState,
    pub created_at: SystemTime,
    pub modified_at: SystemTime,
    pub accessed_at: SystemTime,
}

impl Asset {
    pub fn new(
        id: EntityId,
        project_id: EntityId,
        uri: String,
        title: String,
        kind: AssetKind,
    ) -> Self {
        let now = SystemTime::now();
        Self {
            id,
            project_id,
            uri,
            title,
            kind,
            metadata: MediaMetadata::empty(),
            fingerprint: AssetFingerprint::empty(),
            tags: Vec::new(),
            extracted_text: Vec::new(),
            pipeline_state: PipelineState::Imported,
            created_at: now,
            modified_at: now,
            accessed_at: now,
        }
    }

    pub fn searchable_text(&self) -> String {
        let mut parts = vec![self.title.clone(), format!("{:?}", self.kind)];
        parts.extend(self.tags.iter().cloned());
        parts.extend(self.extracted_text.iter().cloned());
        parts.join(" ").to_lowercase()
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Project {
    pub id: EntityId,
    pub name: String,
    pub description: Option<String>,
    pub is_archived: bool,
    pub created_at: SystemTime,
    pub updated_at: SystemTime,
}

impl Project {
    pub fn new(id: EntityId, name: String, description: Option<String>) -> Self {
        let now = SystemTime::now();
        Self {
            id,
            name,
            description,
            is_archived: false,
            created_at: now,
            updated_at: now,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Collection {
    pub id: EntityId,
    pub project_id: EntityId,
    pub name: String,
    pub asset_ids: Vec<EntityId>,
}
