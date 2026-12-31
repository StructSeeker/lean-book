# Version history and migration notes

This history records the book's installments, not every Lean or Mathlib release change. The technical baseline for the current edition is Lean 4.37.1 and Mathlib4 v4.37.1; see [the version policy](../00-frontmatter/version-policy.md).

## 0.8.0 — 2026-12-31

- Completed the principal reference appendices: API navigation, monad/context quick reference, syntax and command reference, and Mathlib structure/tactic index.
- Added a debugging and diagnostics playbook organized by compiler/elaboration phase.
- Expanded the glossary and promoted the source-code reading index to a completed reference appendix.
- Clarified that API tables are navigation aids and that exact signatures and implementation details must be checked against the pinned release.
- Added a consolidated appendix section to the table of contents and updated the edition metadata.

## 0.7.0 — 2026-12-31

- Completed Part IX with chapters on modules, Lake, reproducible builds, serialized artifacts, validation, language-server integration, and embedded DSLs.
- Distinguished modules from namespaces and packages from libraries and executables.
- Explained Lake's target/facet model, incremental traces, dependency pinning, and executable configuration boundary.
- Distinguished `.olean`, `.ilean`, and executable artifacts; expanded the trust model for imports and serialized artifacts.
- Added independent-kernel and proof-validation discussion, including limitations of artifact checkers.
- Added frontend, LSP snapshot, Info Tree, widget, RPC, documentation, and embedding coverage.
- Added a design-oriented treatment of deep/shallow embeddings, operational semantics, Hoare logic, weakest preconditions, VC generation, reflection, and certificates.
- Added ecosystem and validation laboratory.

## 0.6.0 — 2026-12-31

- Completed Part VII with chapters on runtime representation, erasure, reference counting, uniqueness, concurrency, effects, and FFI.
- Explained the separation among kernel expressions, compiler IR, and runtime values.
- Added discussion of boxed/unboxed/tagged representations, proof erasure, reference-count optimization, and in-place updates under uniqueness.
- Distinguished tasks, threads, parallelism, concurrency, and asynchronous event handling; covered cancellation and task lifetime.
- Expanded `IO`, `EIO`, effect sequencing, resource management, `@[extern]`, `@[export]`, `unsafe`, and `@[implemented_by]`.
- Completed compiler and runtime laboratory.

## 0.5.0 — 2026-12-31

- Completed Part VI with chapters on proof terms and tactic execution, simplification and congruence, search and automation, and reflection and decision procedures.
- Added proof-automation laboratory comparing simplification, rewriting, search, arithmetic, and decision procedures.

## 0.4.0 — 2026-12-30

- Completed the first substantive pass over Lean metaprogramming and extensibility.

## 0.3.0 — 2026-12-30

- Added inductive types, recursors, dependent elimination, and recursion chapters.

## 0.2.0 — 2026-12-30

- Expanded kernel algorithms, elaboration, metavariables/unification, and Info Trees coverage.

## 0.1.0

- Initial repository skeleton and foundational material.

## Compatibility and migration discipline

When moving this book or its examples to another Lean release:

1. Update `lean-toolchain` and the Mathlib dependency together.
2. Regenerate the dependency manifest with the target Lake version.
3. Revisit metaprogramming API references and source paths.
4. Revisit tactic names, imports, attributes, and option names.
5. Rebuild examples and record which snippets were actually executed.
6. Separate source-level API changes from changes to kernel behavior or trust assumptions.

Do not infer compatibility merely because a file parses. A project can parse while depending on changed elaborator behavior, tactic APIs, compiler behavior, or library theorem names.
