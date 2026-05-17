# CreatorOS PRD

## Vision

CreatorOS is a semantic memory system for creators. It turns local media chaos into a searchable, project-aware library that works offline and keeps private content on-device.

## Problem

Mobile creators generate 50-200 assets per day. Native galleries are not project-aware, do not understand media intent, and become painful at scale. Creators lose time finding clips, screenshots, overlays, memes, references, and client material.

## Users

- Solo creators managing multiple channels
- Editors collecting references and reusable assets
- Small creator teams organizing client-specific media
- Power users with large local libraries

## Core Jobs

- Import media into creator projects
- Find assets by text, tag, metadata, and future semantic meaning
- Identify duplicates and near-duplicates
- Preserve privacy with local processing
- Keep the app responsive with very large libraries

## MVP Requirements

- Create, rename, archive, and list projects
- Register image, video, audio, overlay, document, and unknown assets
- Track pipeline state from import through search indexing
- Store manual tags and favorites
- Search by title, tags, kind, and extracted text
- Expose a stable FFI-ready Rust API
- Provide a Flutter shell with home, project, search, and asset cards

## Non-Goals For MVP

- Cloud sync
- Paid billing
- Production TFLite model execution
- Real native thumbnail extraction
- Multi-user collaboration

## Success Metrics

- Import 1,000 assets in under 60 seconds on target devices
- Search 10,000 assets in under 150ms p95
- Smooth scrolling grid at 60fps on mid-range phones
- Crash-free sessions above 99.9%
- Beta creator NPS above 50

