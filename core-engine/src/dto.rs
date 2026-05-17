use crate::domain::{Asset, AssetKind, EntityId, PipelineState, Project};
use crate::search::{SearchQuery, SearchResult};
use serde::{Deserialize, Serialize};
use std::sync::atomic::{AtomicU64, Ordering};
use std::time::{SystemTime, UNIX_EPOCH};

static NEXT_ID_SUFFIX: AtomicU64 = AtomicU64::new(1);

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ProjectDto {
    pub id: EntityId,
    pub name: String,
    pub description: Option<String>,
    pub is_archived: bool,
    pub created_at_ms: u128,
    pub updated_at_ms: u128,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AssetDto {
    pub id: EntityId,
    pub project_id: EntityId,
    pub uri: String,
    pub title: String,
    pub kind: AssetKindDto,
    pub tags: Vec<String>,
    pub pipeline_state: PipelineStateDto,
    pub created_at_ms: u128,
    pub modified_at_ms: u128,
    pub accessed_at_ms: u128,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum AssetKindDto {
    Video,
    Image,
    Audio,
    Overlay,
    Document,
    Unknown,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum PipelineStateDto {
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

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SearchResultDto {
    pub asset_id: EntityId,
    pub score: f32,
    pub title: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct CreateProjectInput {
    pub name: String,
    pub description: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct RegisterAssetInput {
    pub project_id: EntityId,
    pub uri: String,
    pub kind: AssetKindDto,
    pub title: String,
    #[serde(default)]
    pub tags: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ListAssetsInput {
    pub project_id: EntityId,
}

#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SearchAssetsInput {
    pub query: String,
    pub project_id: Option<EntityId>,
    #[serde(default = "default_search_limit")]
    pub limit: usize,
}

#[derive(Debug, Clone, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct CommandResponse<T>
where
    T: Serialize,
{
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub data: Option<T>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<String>,
}

impl<T> CommandResponse<T>
where
    T: Serialize,
{
    pub fn ok(data: T) -> Self {
        Self {
            ok: true,
            data: Some(data),
            error: None,
        }
    }

    pub fn error(error: impl Into<String>) -> Self {
        Self {
            ok: false,
            data: None,
            error: Some(error.into()),
        }
    }
}

impl From<&Project> for ProjectDto {
    fn from(project: &Project) -> Self {
        Self {
            id: project.id.clone(),
            name: project.name.clone(),
            description: project.description.clone(),
            is_archived: project.is_archived,
            created_at_ms: system_time_ms(project.created_at),
            updated_at_ms: system_time_ms(project.updated_at),
        }
    }
}

impl From<&Asset> for AssetDto {
    fn from(asset: &Asset) -> Self {
        Self {
            id: asset.id.clone(),
            project_id: asset.project_id.clone(),
            uri: asset.uri.clone(),
            title: asset.title.clone(),
            kind: (&asset.kind).into(),
            tags: asset.tags.clone(),
            pipeline_state: (&asset.pipeline_state).into(),
            created_at_ms: system_time_ms(asset.created_at),
            modified_at_ms: system_time_ms(asset.modified_at),
            accessed_at_ms: system_time_ms(asset.accessed_at),
        }
    }
}

impl From<&SearchResult> for SearchResultDto {
    fn from(result: &SearchResult) -> Self {
        Self {
            asset_id: result.asset_id.clone(),
            score: result.score,
            title: result.title.clone(),
        }
    }
}

impl From<&AssetKind> for AssetKindDto {
    fn from(kind: &AssetKind) -> Self {
        match kind {
            AssetKind::Video => Self::Video,
            AssetKind::Image => Self::Image,
            AssetKind::Audio => Self::Audio,
            AssetKind::Overlay => Self::Overlay,
            AssetKind::Document => Self::Document,
            AssetKind::Unknown => Self::Unknown,
        }
    }
}

impl From<AssetKindDto> for AssetKind {
    fn from(kind: AssetKindDto) -> Self {
        match kind {
            AssetKindDto::Video => Self::Video,
            AssetKindDto::Image => Self::Image,
            AssetKindDto::Audio => Self::Audio,
            AssetKindDto::Overlay => Self::Overlay,
            AssetKindDto::Document => Self::Document,
            AssetKindDto::Unknown => Self::Unknown,
        }
    }
}

impl From<&PipelineState> for PipelineStateDto {
    fn from(state: &PipelineState) -> Self {
        match state {
            PipelineState::Imported => Self::Imported,
            PipelineState::Indexed => Self::Indexed,
            PipelineState::MetadataReady => Self::MetadataReady,
            PipelineState::Thumbnailed => Self::Thumbnailed,
            PipelineState::AiProcessed => Self::AiProcessed,
            PipelineState::SearchIndexed => Self::SearchIndexed,
            PipelineState::Failed {
                stage,
                error,
                retry_count,
            } => Self::Failed {
                stage: stage.clone(),
                error: error.clone(),
                retry_count: *retry_count,
            },
        }
    }
}

pub fn project_from_input(input: CreateProjectInput) -> Project {
    Project::new(make_id("project"), input.name, input.description)
}

pub fn asset_from_input(input: RegisterAssetInput) -> Asset {
    let mut asset = Asset::new(
        make_id("asset"),
        input.project_id,
        input.uri,
        input.title,
        input.kind.into(),
    );
    asset.tags = input.tags;
    asset
}

impl From<SearchAssetsInput> for SearchQuery {
    fn from(input: SearchAssetsInput) -> Self {
        Self {
            text: input.query,
            project_id: input.project_id,
            limit: input.limit,
        }
    }
}

fn make_id(prefix: &str) -> EntityId {
    let now = system_time_ms(SystemTime::now());
    let suffix = NEXT_ID_SUFFIX.fetch_add(1, Ordering::Relaxed);
    format!("{prefix}-{now}-{suffix}")
}

fn system_time_ms(value: SystemTime) -> u128 {
    value
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_millis()
}

fn default_search_limit() -> usize {
    50
}
