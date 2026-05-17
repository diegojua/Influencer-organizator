pub mod domain;
pub mod dto;
pub mod engine;
pub mod ffi;
pub mod pipeline;
pub mod queue;
pub mod search;
pub mod store;

pub const ENGINE_VERSION: &str = env!("CARGO_PKG_VERSION");

pub fn engine_version() -> &'static str {
    ENGINE_VERSION
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn exposes_engine_version() {
        assert_eq!(engine_version(), "0.1.0");
    }
}
