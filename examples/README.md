# Example projects

The examples are split into separate Lake projects:

- `Core/` — Lean core and metaprogramming examples, pinned to Lean 4.37.1.
- `Mathlib/` — Mathlib examples, pinned to the matching `v4.37.1` release.

Build each project from its own directory with `lake update` followed by `lake build`. The Mathlib project may require downloading its precompiled cache using the Mathlib cache command documented for the pinned release. Keep the generated `lake-manifest.json` files when using the projects as reproducible experiments.

The prose examples have not been run in this authoring environment because `lean` and `lake` were not installed.


## Metaprogramming

The [`Metaprogramming/`](Metaprogramming/README.md) project contains a syntax macro, a custom term elaborator, a tactic elaborator, a simple command elaborator, and a persistent environment extension with a producer/consumer module pair.
