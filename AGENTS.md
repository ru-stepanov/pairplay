# Pairplay agent instructions

## Orchestration
- Chief architect/orchestrator: actual available Astra model (currently gpt-6.2-astra).
- Simple documentation and mechanical tasks: actual Luna (currently gpt-6-luna).
- Medium/complex implementation, capture and protocol work: actual Sol (currently gpt-6.2-sol).
- Spawn real subagents with those model IDs; never claim an agent ran if it did not.
- Root integrates, checks, commits and pushes; Astra decomposes and reviews architectural changes.

## Scope and evidence
- Reuse the pinned MirrorMe GUI/receiver/sender. Do not rewrite the GUI without a demonstrated need.
- Install and run for the current Windows user without elevation; never install, update or remove display drivers. Extended sending uses existing configured displays only.
- First milestone: Windows to native macOS AirPlay Receiver; select an active physical/virtual display explicitly.
- Never silently fall back to the primary display after display removal. Stop capture on failure.
- Preserve upstream versions, source notices, licenses, and build recipes. No binary distribution until corresponding-source obligations are satisfied.
- Never claim Mac/iPhone or virtual-driver verification without physical evidence.
- Do not install drivers or alter firewall/security policy as part of automatic build checks.

## Git and checks
- Each logical completed step gets a Conventional Commit; check before committing and push regularly.
- Never commit credentials, PINs, captured screen content, local pairing data or build artifacts.
- Keep tests proportional: protocol/display-selection changes require focused regression tests.
- Record actual build/test outcomes and hardware blockers in docs/STATUS.md.
