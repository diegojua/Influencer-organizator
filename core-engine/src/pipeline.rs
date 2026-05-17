use crate::domain::PipelineState;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PipelineStage {
    Index,
    ExtractMetadata,
    GenerateThumbnail,
    RunAi,
    IndexSearch,
}

pub fn next_stage(state: &PipelineState) -> Option<PipelineStage> {
    match state {
        PipelineState::Imported => Some(PipelineStage::Index),
        PipelineState::Indexed => Some(PipelineStage::ExtractMetadata),
        PipelineState::MetadataReady => Some(PipelineStage::GenerateThumbnail),
        PipelineState::Thumbnailed => Some(PipelineStage::RunAi),
        PipelineState::AiProcessed => Some(PipelineStage::IndexSearch),
        PipelineState::SearchIndexed | PipelineState::Failed { .. } => None,
    }
}

pub fn complete_stage(stage: PipelineStage) -> PipelineState {
    match stage {
        PipelineStage::Index => PipelineState::Indexed,
        PipelineStage::ExtractMetadata => PipelineState::MetadataReady,
        PipelineStage::GenerateThumbnail => PipelineState::Thumbnailed,
        PipelineStage::RunAi => PipelineState::AiProcessed,
        PipelineStage::IndexSearch => PipelineState::SearchIndexed,
    }
}

pub fn fail_stage(
    stage: PipelineStage,
    error: impl Into<String>,
    retry_count: u8,
) -> PipelineState {
    PipelineState::Failed {
        stage: format!("{stage:?}"),
        error: error.into(),
        retry_count,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn walks_pipeline_in_order() {
        let stage = next_stage(&PipelineState::Imported).unwrap();
        assert_eq!(stage, PipelineStage::Index);
        assert_eq!(complete_stage(stage), PipelineState::Indexed);
    }
}
