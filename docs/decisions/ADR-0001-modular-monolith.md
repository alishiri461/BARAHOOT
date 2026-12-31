# ADR-0001: Modular monolith

- Status: Accepted for initial foundation
- Context: Single-player offline Android game, small development team.
- Decision: One Godot project with explicit gameplay modules and stable contracts.
- Consequences: Lower deployment overhead; boundaries must be enforced in review. Revisit only when a concrete scaling or team requirement emerges.
