use crate::domain::{Asset, EntityId};

#[derive(Debug, Clone, PartialEq)]
pub struct SearchQuery {
    pub text: String,
    pub project_id: Option<EntityId>,
    pub limit: usize,
}

#[derive(Debug, Clone, PartialEq)]
pub struct SearchResult {
    pub asset_id: EntityId,
    pub score: f32,
    pub title: String,
}

pub fn search_assets<'a>(
    query: &SearchQuery,
    assets: impl IntoIterator<Item = &'a Asset>,
) -> Vec<SearchResult> {
    let normalized = query.text.trim().to_lowercase();
    if normalized.is_empty() {
        return Vec::new();
    }

    let mut results: Vec<SearchResult> = assets
        .into_iter()
        .filter(|asset| {
            query
                .project_id
                .as_ref()
                .map_or(true, |project_id| project_id == &asset.project_id)
        })
        .filter_map(|asset| {
            let haystack = asset.searchable_text();
            let score = score_match(&normalized, &haystack);
            (score > 0.0).then(|| SearchResult {
                asset_id: asset.id.clone(),
                score,
                title: asset.title.clone(),
            })
        })
        .collect();

    results.sort_by(|left, right| {
        right
            .score
            .total_cmp(&left.score)
            .then_with(|| left.title.cmp(&right.title))
    });
    results.truncate(query.limit);
    results
}

fn score_match(query: &str, haystack: &str) -> f32 {
    if haystack.contains(query) {
        return 1.0;
    }

    let tokens: Vec<&str> = query.split_whitespace().collect();
    if tokens.is_empty() {
        return 0.0;
    }

    let hits = tokens
        .iter()
        .filter(|token| haystack.contains(**token))
        .count();
    hits as f32 / tokens.len() as f32
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::domain::{Asset, AssetKind};

    #[test]
    fn searches_title_and_tags() {
        let mut asset = Asset::new(
            "asset-1".into(),
            "project-1".into(),
            "file:///clip.mp4".into(),
            "Neon gameplay vertical".into(),
            AssetKind::Video,
        );
        asset.tags.push("60fps".into());

        let query = SearchQuery {
            text: "gameplay 60fps".into(),
            project_id: Some("project-1".into()),
            limit: 10,
        };

        let results = search_assets(&query, [&asset]);
        assert_eq!(results[0].asset_id, "asset-1");
    }
}
