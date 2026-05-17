use crate::domain::{Asset, EntityId, Project};
use crate::domain::{AssetFingerprint, AssetKind, MediaMetadata, PipelineState};
use crate::search::{search_assets, SearchQuery, SearchResult};
use rusqlite::{params, Connection, OptionalExtension, Result as SqlResult};
use std::collections::HashMap;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

#[derive(Debug, Default)]
pub struct LibraryStore {
    projects: HashMap<EntityId, Project>,
    assets: HashMap<EntityId, Asset>,
}

impl LibraryStore {
    pub fn insert_project(&mut self, project: Project) {
        self.projects.insert(project.id.clone(), project);
    }

    pub fn insert_asset(&mut self, asset: Asset) {
        self.assets.insert(asset.id.clone(), asset);
    }

    pub fn project(&self, id: &str) -> Option<&Project> {
        self.projects.get(id)
    }

    pub fn asset(&self, id: &str) -> Option<&Asset> {
        self.assets.get(id)
    }

    pub fn search(&self, query: &SearchQuery) -> Vec<SearchResult> {
        search_assets(query, self.assets.values())
    }
}

#[derive(Debug)]
pub struct SqliteLibraryStore {
    conn: Connection,
}

impl SqliteLibraryStore {
    pub fn open(path: impl AsRef<std::path::Path>) -> SqlResult<Self> {
        let conn = Connection::open(path)?;
        let store = Self { conn };
        store.initialize()?;
        Ok(store)
    }

    pub fn in_memory() -> SqlResult<Self> {
        let conn = Connection::open_in_memory()?;
        let store = Self { conn };
        store.initialize()?;
        Ok(store)
    }

    fn initialize(&self) -> SqlResult<()> {
        self.conn.execute_batch(include_str!("../schema.sql"))
    }

    pub fn insert_project(&self, project: &Project) -> SqlResult<()> {
        self.conn.execute(
            r#"
            INSERT INTO projects (id, name, description, is_archived, created_at, updated_at)
            VALUES (?1, ?2, ?3, ?4, ?5, ?6)
            ON CONFLICT(id) DO UPDATE SET
                name = excluded.name,
                description = excluded.description,
                is_archived = excluded.is_archived,
                updated_at = excluded.updated_at
            "#,
            params![
                project.id,
                project.name,
                project.description,
                project.is_archived as i64,
                system_time_to_text(project.created_at),
                system_time_to_text(project.updated_at),
            ],
        )?;
        Ok(())
    }

    pub fn list_projects(&self) -> SqlResult<Vec<Project>> {
        let mut stmt = self.conn.prepare(
            "SELECT id, name, description, is_archived, created_at, updated_at FROM projects ORDER BY created_at ASC",
        )?;
        let projects = stmt
            .query_map([], |row| {
                Ok(Project {
                    id: row.get(0)?,
                    name: row.get(1)?,
                    description: row.get(2)?,
                    is_archived: row.get::<_, i64>(3)? != 0,
                    created_at: text_to_system_time(row.get::<_, String>(4)?),
                    updated_at: text_to_system_time(row.get::<_, String>(5)?),
                })
            })?
            .collect();
        projects
    }

    pub fn insert_asset(&mut self, asset: &Asset) -> SqlResult<()> {
        let tx = self.conn.transaction()?;
        tx.execute(
            r#"
            INSERT INTO assets (
                id, project_id, uri, title, kind, sha256, perceptual_hash, frame_signature,
                pipeline_state, created_at, modified_at, accessed_at
            )
            VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, ?11, ?12)
            ON CONFLICT(id) DO UPDATE SET
                project_id = excluded.project_id,
                uri = excluded.uri,
                title = excluded.title,
                kind = excluded.kind,
                sha256 = excluded.sha256,
                perceptual_hash = excluded.perceptual_hash,
                frame_signature = excluded.frame_signature,
                pipeline_state = excluded.pipeline_state,
                modified_at = excluded.modified_at,
                accessed_at = excluded.accessed_at
            "#,
            params![
                asset.id,
                asset.project_id,
                asset.uri,
                asset.title,
                asset_kind_to_text(&asset.kind),
                asset.fingerprint.sha256,
                asset.fingerprint.perceptual_hash,
                asset.fingerprint.frame_signature,
                pipeline_state_to_text(&asset.pipeline_state),
                system_time_to_text(asset.created_at),
                system_time_to_text(asset.modified_at),
                system_time_to_text(asset.accessed_at),
            ],
        )?;

        tx.execute(
            "DELETE FROM asset_tags WHERE asset_id = ?1",
            params![asset.id],
        )?;
        for tag in &asset.tags {
            let tag_id = format!("{}:{}", asset.project_id, tag.to_lowercase());
            tx.execute(
                "INSERT OR IGNORE INTO tags (id, project_id, name) VALUES (?1, ?2, ?3)",
                params![tag_id, asset.project_id, tag],
            )?;
            tx.execute(
                "INSERT OR IGNORE INTO asset_tags (asset_id, tag_id) VALUES (?1, ?2)",
                params![asset.id, tag_id],
            )?;
        }

        tx.execute(
            "DELETE FROM asset_fts WHERE asset_id = ?1",
            params![asset.id],
        )?;
        tx.execute(
            "INSERT INTO asset_fts (asset_id, title, tags, extracted_text) VALUES (?1, ?2, ?3, ?4)",
            params![
                asset.id,
                asset.title,
                asset.tags.join(" "),
                asset.extracted_text.join(" "),
            ],
        )?;

        tx.commit()
    }

    pub fn asset(&self, id: &str) -> SqlResult<Option<Asset>> {
        let mut stmt = self.conn.prepare(
            r#"
            SELECT id, project_id, uri, title, kind, sha256, perceptual_hash, frame_signature,
                   pipeline_state, created_at, modified_at, accessed_at
            FROM assets
            WHERE id = ?1
            "#,
        )?;

        stmt.query_row(params![id], |row| {
            let asset_id: String = row.get(0)?;
            Ok(Asset {
                id: asset_id.clone(),
                project_id: row.get(1)?,
                uri: row.get(2)?,
                title: row.get(3)?,
                kind: text_to_asset_kind(row.get::<_, String>(4)?),
                metadata: MediaMetadata::empty(),
                fingerprint: AssetFingerprint {
                    sha256: row.get(5)?,
                    perceptual_hash: row.get(6)?,
                    frame_signature: row.get(7)?,
                },
                tags: self.tags_for_asset(&asset_id)?,
                extracted_text: Vec::new(),
                pipeline_state: text_to_pipeline_state(row.get::<_, String>(8)?),
                created_at: text_to_system_time(row.get::<_, String>(9)?),
                modified_at: text_to_system_time(row.get::<_, String>(10)?),
                accessed_at: text_to_system_time(row.get::<_, String>(11)?),
            })
        })
        .optional()
    }

    pub fn list_assets(&self, project_id: &str) -> SqlResult<Vec<Asset>> {
        let mut stmt = self.conn.prepare(
            r#"
            SELECT id
            FROM assets
            WHERE project_id = ?1
            ORDER BY created_at ASC
            "#,
        )?;

        let asset_ids: Vec<String> = stmt
            .query_map(params![project_id], |row| row.get(0))?
            .collect::<SqlResult<Vec<_>>>()?;

        asset_ids
            .into_iter()
            .filter_map(|asset_id| self.asset(&asset_id).transpose())
            .collect()
    }

    pub fn search(&self, query: &SearchQuery) -> SqlResult<Vec<SearchResult>> {
        let normalized = query.text.trim();
        if normalized.is_empty() {
            return Ok(Vec::new());
        }

        let pattern = format!("%{}%", normalized.to_lowercase());
        let limit = query.limit as i64;

        let mut stmt = self.conn.prepare(
            r#"
            SELECT a.id, a.title,
                   CASE
                       WHEN lower(a.title) LIKE ?1 THEN 1.0
                       WHEN lower(COALESCE(group_concat(t.name, ' '), '')) LIKE ?1 THEN 0.8
                       WHEN lower(a.kind) LIKE ?1 THEN 0.6
                       ELSE 0.4
                   END AS score
            FROM assets a
            LEFT JOIN asset_tags at ON at.asset_id = a.id
            LEFT JOIN tags t ON t.id = at.tag_id
            WHERE (?2 IS NULL OR a.project_id = ?2)
            GROUP BY a.id
            HAVING lower(a.title) LIKE ?1
                OR lower(a.kind) LIKE ?1
                OR lower(COALESCE(group_concat(t.name, ' '), '')) LIKE ?1
            ORDER BY score DESC, a.title ASC
            LIMIT ?3
            "#,
        )?;

        let results = stmt
            .query_map(params![pattern, query.project_id, limit], |row| {
                Ok(SearchResult {
                    asset_id: row.get(0)?,
                    title: row.get(1)?,
                    score: row.get(2)?,
                })
            })?
            .collect();
        results
    }

    fn tags_for_asset(&self, asset_id: &str) -> SqlResult<Vec<String>> {
        let mut stmt = self.conn.prepare(
            r#"
            SELECT tags.name
            FROM tags
            INNER JOIN asset_tags ON asset_tags.tag_id = tags.id
            WHERE asset_tags.asset_id = ?1
            ORDER BY tags.name ASC
            "#,
        )?;

        let tags = stmt
            .query_map(params![asset_id], |row| row.get(0))?
            .collect();
        tags
    }
}

fn asset_kind_to_text(kind: &AssetKind) -> &'static str {
    match kind {
        AssetKind::Video => "video",
        AssetKind::Image => "image",
        AssetKind::Audio => "audio",
        AssetKind::Overlay => "overlay",
        AssetKind::Document => "document",
        AssetKind::Unknown => "unknown",
    }
}

fn text_to_asset_kind(value: String) -> AssetKind {
    match value.as_str() {
        "video" => AssetKind::Video,
        "image" => AssetKind::Image,
        "audio" => AssetKind::Audio,
        "overlay" => AssetKind::Overlay,
        "document" => AssetKind::Document,
        _ => AssetKind::Unknown,
    }
}

fn pipeline_state_to_text(state: &PipelineState) -> String {
    match state {
        PipelineState::Imported => "imported".into(),
        PipelineState::Indexed => "indexed".into(),
        PipelineState::MetadataReady => "metadata_ready".into(),
        PipelineState::Thumbnailed => "thumbnailed".into(),
        PipelineState::AiProcessed => "ai_processed".into(),
        PipelineState::SearchIndexed => "search_indexed".into(),
        PipelineState::Failed {
            stage,
            error,
            retry_count,
        } => format!("failed|{stage}|{error}|{retry_count}"),
    }
}

fn text_to_pipeline_state(value: String) -> PipelineState {
    match value.as_str() {
        "imported" => PipelineState::Imported,
        "indexed" => PipelineState::Indexed,
        "metadata_ready" => PipelineState::MetadataReady,
        "thumbnailed" => PipelineState::Thumbnailed,
        "ai_processed" => PipelineState::AiProcessed,
        "search_indexed" => PipelineState::SearchIndexed,
        failed if failed.starts_with("failed|") => {
            let mut parts = failed.splitn(4, '|');
            let _ = parts.next();
            PipelineState::Failed {
                stage: parts.next().unwrap_or_default().into(),
                error: parts.next().unwrap_or_default().into(),
                retry_count: parts
                    .next()
                    .and_then(|value| value.parse().ok())
                    .unwrap_or(0),
            }
        }
        _ => PipelineState::Imported,
    }
}

fn system_time_to_text(value: SystemTime) -> String {
    value
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_millis()
        .to_string()
}

fn text_to_system_time(value: String) -> SystemTime {
    let millis = value.parse::<u64>().unwrap_or_default();
    UNIX_EPOCH + Duration::from_millis(millis)
}

#[cfg(test)]
mod sqlite_tests {
    use super::*;
    use crate::domain::AssetKind;

    #[test]
    fn persists_projects_and_assets() {
        let mut store = SqliteLibraryStore::in_memory().unwrap();
        let project = Project::new("project-1".into(), "Canal principal".into(), None);
        store.insert_project(&project).unwrap();

        let mut asset = Asset::new(
            "asset-1".into(),
            "project-1".into(),
            "file:///clip.mp4".into(),
            "Gameplay vertical".into(),
            AssetKind::Video,
        );
        asset.tags = vec!["gameplay".into(), "vertical".into()];
        asset.pipeline_state = PipelineState::SearchIndexed;
        store.insert_asset(&asset).unwrap();

        let projects = store.list_projects().unwrap();
        assert_eq!(projects.len(), 1);
        assert_eq!(projects[0].name, "Canal principal");

        let saved = store.asset("asset-1").unwrap().unwrap();
        assert_eq!(saved.title, "Gameplay vertical");
        assert_eq!(saved.kind, AssetKind::Video);
        assert_eq!(saved.pipeline_state, PipelineState::SearchIndexed);
        assert_eq!(saved.tags, vec!["gameplay", "vertical"]);
    }

    #[test]
    fn searches_persisted_assets() {
        let mut store = SqliteLibraryStore::in_memory().unwrap();
        let project = Project::new("project-1".into(), "Canal principal".into(), None);
        store.insert_project(&project).unwrap();

        let mut asset = Asset::new(
            "asset-1".into(),
            "project-1".into(),
            "file:///overlay.png".into(),
            "Overlay corte rapido".into(),
            AssetKind::Overlay,
        );
        asset.tags = vec!["caption".into(), "reels".into()];
        store.insert_asset(&asset).unwrap();

        let results = store
            .search(&SearchQuery {
                text: "caption".into(),
                project_id: Some("project-1".into()),
                limit: 10,
            })
            .unwrap();

        assert_eq!(results.len(), 1);
        assert_eq!(results[0].asset_id, "asset-1");
    }
}
