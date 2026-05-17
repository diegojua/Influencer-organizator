use crate::domain::EntityId;
use crate::pipeline::PipelineStage;
use std::collections::VecDeque;
use std::time::SystemTime;

#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub enum JobPriority {
    Background = 0,
    Normal = 1,
    UserRequested = 2,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum JobStatus {
    Queued,
    Running,
    Completed,
    Failed,
    Cancelled,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PipelineJob {
    pub id: EntityId,
    pub asset_id: EntityId,
    pub stage: PipelineStage,
    pub priority: JobPriority,
    pub status: JobStatus,
    pub created_at: SystemTime,
    pub error: Option<String>,
}

impl PipelineJob {
    pub fn new(
        id: EntityId,
        asset_id: EntityId,
        stage: PipelineStage,
        priority: JobPriority,
    ) -> Self {
        Self {
            id,
            asset_id,
            stage,
            priority,
            status: JobStatus::Queued,
            created_at: SystemTime::now(),
            error: None,
        }
    }
}

#[derive(Debug, Default)]
pub struct InMemoryJobQueue {
    jobs: VecDeque<PipelineJob>,
}

impl InMemoryJobQueue {
    pub fn enqueue(&mut self, job: PipelineJob) {
        let index = self
            .jobs
            .iter()
            .position(|existing| existing.priority < job.priority)
            .unwrap_or(self.jobs.len());
        self.jobs.insert(index, job);
    }

    pub fn next(&mut self) -> Option<PipelineJob> {
        self.jobs.pop_front().map(|mut job| {
            job.status = JobStatus::Running;
            job
        })
    }

    pub fn len(&self) -> usize {
        self.jobs.len()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn user_requested_jobs_jump_ahead() {
        let mut queue = InMemoryJobQueue::default();
        queue.enqueue(PipelineJob::new(
            "a".into(),
            "asset".into(),
            PipelineStage::Index,
            JobPriority::Background,
        ));
        queue.enqueue(PipelineJob::new(
            "b".into(),
            "asset".into(),
            PipelineStage::RunAi,
            JobPriority::UserRequested,
        ));
        assert_eq!(queue.next().unwrap().id, "b");
    }
}
