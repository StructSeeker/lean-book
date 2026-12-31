# Understanding Lean 4

## An advanced textbook and implementation reference

**Edition 1.0.0 · English · Lean 4.37.1 · Mathlib4 v4.37.1**

This project is for readers who already have a working understanding of programming languages and dependent type theory and want to understand Lean 4 as a whole system: its type theory, kernel, frontend, metaprogramming architecture, compiler, libraries, Mathlib, and tooling.

The book combines three modes:

1. **Conceptual textbook:** why a mechanism exists, the problem it solves, and how it fits into Lean's architecture.
2. **Technical reference:** precise terminology, interfaces, invariants, and cross-links.
3. **Implementation guide:** source landmarks, worked traces, and experiments against a pinned release.

The original reference outline remains the coverage inventory. See [the crosswalk](00-frontmatter/reference-outline-crosswalk.md).

## Complete edition: 1.0.0

This edition completes the full planned manuscript, including the previously unfinished foundations chapter, the Mathlib case studies, and the inspection laboratory. It also consolidates the reference appendices:

- API navigation by subsystem and metaprogramming layer;
- a monad/context quick reference distinguishing `CoreM`, `MetaM`, `TermElabM`, `TacticM`, and `CommandElabM`;
- syntax, declaration, tactic, attribute, and command-line reference tables;
- Mathlib hierarchy, bundled morphism, tactic, and theorem-discovery indexes;
- a phase-oriented debugging playbook and expanded glossary;
- completed source-code reading and version-history appendices.

The preceding installments completed the core architecture and ecosystem chapters. Edition 1.0.0 closes the remaining planned manuscript gaps. All chapters are present; example compilation remains a separate validation task.

## Current metaprogramming chapters

- [Metaprogramming monad architecture](05-metaprogramming/monad-architecture.md)
- [Tactics and term elaborators](05-metaprogramming/tactics-elaborators.md)
- [Commands, attributes, and environment extensions](05-metaprogramming/environment-extensions.md)
- [Deriving handlers and syntax extensions](05-metaprogramming/deriving-syntax.md)

## Current declaration chapters

- [Definitions, equations, and recursion](04-declarations/definitions-recursion.md)
- [Inductive types](04-declarations/inductive-types.md) — foundational supplement
- [Recursors and induction principles](04-declarations/recursors-induction.md) — foundational supplement
- [Pattern-match compilation](04-declarations/pattern-matching.md)
- [Well-founded recursion and partial computation](04-declarations/well-founded.md)
- [Coinductive predicates and lazy programming](04-declarations/coinduction-laziness.md)

## Read in this order

1. [Introduction](00-frontmatter/introduction.md)
2. [How to read this book](00-frontmatter/how-to-read.md)
3. [Table of contents](00-frontmatter/toc.md)
4. [Foundations](01-foundations/README.md)
5. [Kernel](02-kernel/README.md)
6. [Frontend](03-frontend/README.md)

The rest of the book covers declarations and recursion, metaprogramming, proof engineering, compilation/runtime, Mathlib, ecosystem/tooling, and laboratories.

## Buildable examples

The `examples/` directory contains separate Lean core and Mathlib projects. Both target Lean 4.37.1; the Mathlib project pins the matching `v4.37.1` dependency.

The authoring environment used for this edition did not have Lean/Lake installed. Therefore the book does **not** claim that the example projects or all snippets have been compiled in this session. The manuscript is complete, but the code corpus is not certified as release-tested. Run the documented checks locally before treating the examples as a release-tested corpus.

## Version policy

See [VERSION.md](VERSION.md) and [the version policy](00-frontmatter/version-policy.md). Version-sensitive statements are pinned to Lean 4.37.1 unless a section explicitly says otherwise.

## Contributions and corrections

Prefer small, reviewable changes. A technical correction should identify:
- the affected claim and chapter;
- the Lean version to which the correction applies;
- an official reference, source path, or reproducible experiment;
- whether the correction changes the logical account, an API detail, or an implementation observation.

## Local documentation preview

With `uv` installed, run `uv sync` and then `uv run mkdocs serve` from the repository root.
Open `http://127.0.0.1:8000` in your browser. The MkDocs Material site uses MathJax to render
the TeX formulas in this book.


## Current proof-engineering chapters

- [Proof terms and tactic execution](06-proof-engineering/proof-terms-tactics.md)
- [Simplification and congruence](06-proof-engineering/simplifier.md)
- [Search and automation](06-proof-engineering/automation.md)
- [Reflection and decision procedures](06-proof-engineering/reflection.md)

A new [proof-automation laboratory](10-laboratories/proof-automation.md) and a corresponding Mathlib example file are included.


## Current compiler/runtime chapters

- [From declarations to executable code](07-compiler-runtime/compiler-runtime.md)
- [Erasure, representation, memory, and concurrency](07-compiler-runtime/runtime-details.md)
- [FFI and effects](07-compiler-runtime/ffi-effects.md)
- [Compiler and runtime laboratory](10-laboratories/compiler-lab.md)


## Current ecosystem chapters

- [Modules, Lake, and reproducible builds](09-ecosystem/modules-lake.md)
- [OLean files, exports, and independent kernels](09-ecosystem/validation.md)
- [Lean as a library, LSP, and documentation](09-ecosystem/lean-as-library.md)
- [Verification-condition generation and embedded DSLs](09-ecosystem/vcgen-dsl.md)
- [Ecosystem and validation laboratory](10-laboratories/ecosystem-lab.md)


## Reference appendices

- [API index](appendices/api-index.md)
- [Monads and contexts](appendices/monads.md)
- [Syntax and command reference](appendices/syntax-reference.md)
- [Mathlib structure and tactic index](appendices/mathlib-index.md)
- [Debugging and diagnostics playbook](appendices/debugging-playbook.md)
- [Glossary](appendices/glossary.md)
- [Source-code reading index](appendices/source-index.md)
- [Version history and migration notes](appendices/version-history.md)
