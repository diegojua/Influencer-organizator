use crate::domain::{Asset, Project};
use crate::dto::{
    asset_from_input, project_from_input, CreateProjectInput, ListAssetsInput, RegisterAssetInput,
    SearchAssetsInput,
};
use crate::search::SearchResult;
use crate::store::SqliteLibraryStore;
use std::path::Path;

#[derive(Debug)]
pub struct CoreEngine {
    store: SqliteLibraryStore,
}

impl CoreEngine {
    pub fn open(path: impl AsRef<Path>) -> Result<Self, String> {
        let store = SqliteLibraryStore::open(path).map_err(|error| error.to_string())?;
        Ok(Self { store })
    }

    pub fn in_memory() -> Result<Self, String> {
        let store = SqliteLibraryStore::in_memory().map_err(|error| error.to_string())?;
        Ok(Self { store })
    }

    pub fn create_project(&mut self, input: CreateProjectInput) -> Result<Project, String> {
        let project = project_from_input(input);
        self.store
            .insert_project(&project)
            .map_err(|error| error.to_string())?;
        Ok(project)
    }

    pub fn list_projects(&self) -> Result<Vec<Project>, String> {
        self.store
            .list_projects()
            .map_err(|error| error.to_string())
    }

    pub fn register_asset(&mut self, input: RegisterAssetInput) -> Result<Asset, String> {
        let asset = asset_from_input(input);
        self.store
            .insert_asset(&asset)
            .map_err(|error| error.to_string())?;
        Ok(asset)
    }

    pub fn list_assets(&self, input: ListAssetsInput) -> Result<Vec<Asset>, String> {
        self.store
            .list_assets(&input.project_id)
            .map_err(|error| error.to_string())
    }

    pub fn search_assets(&self, input: SearchAssetsInput) -> Result<Vec<SearchResult>, String> {
        self.store
            .search(&input.into())
            .map_err(|error| error.to_string())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn runs_persistent_vertical_flow() {
        let mut engine = CoreEngine::in_memory().unwrap();
        let project = engine
            .create_project(CreateProjectInput {
                name: "Canal principal".into(),
                description: None,
            })
            .unwrap();

        let asset = engine
            .register_asset(RegisterAssetInput {
                project_id: project.id.clone(),
                uri: "file:///clip.mp4".into(),
                kind: crate::dto::AssetKindDto::Video,
                title: "Gameplay vertical".into(),
                tags: vec!["gameplay".into()],
            })
            .unwrap();

        let assets = engine
            .list_assets(ListAssetsInput {
                project_id: project.id.clone(),
            })
            .unwrap();
        assert_eq!(assets[0].id, asset.id);

        let results = engine
            .search_assets(SearchAssetsInput {
                query: "gameplay".into(),
                project_id: Some(project.id),
                limit: 10,
            })
            .unwrap();
        assert_eq!(results[0].asset_id, asset.id);
    }
}
