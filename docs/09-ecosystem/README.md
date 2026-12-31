# Part IX — Ecosystem, build, validation, and advanced applications

This part treats Lean as a complete software system rather than only a language and kernel. It follows modules through Lake's build graph, explains the serialized artifacts consumed by importers, examines the validation and trust story, and studies the interfaces used by editors and host applications. It concludes with verification-condition generation and embedded DSL design.

The recurring distinction is between **logical validity**, **artifact integrity**, **build reproducibility**, and **runtime correctness**. These are related assurance goals, but none implies all the others.

## Chapters

- [35. Modules, Lake, and reproducible builds](modules-lake.md) — module identity, imports, packages, libraries, executables, build targets and facets, incremental traces, dependency pinning, and supply-chain considerations.
- [36. OLean files, exports, and independent kernels](validation.md) — `.olean` and `.ilean`, kernel guarantees, axioms, serialized artifacts, `lean4checker`, independent kernels, and validation workflows.
- [37. Lean as a library, LSP, and documentation](lean-as-library.md) — frontend pipeline, snapshots, LSP, Info Trees, infoview, widgets, RPC, doc-gen4, and embedding choices.
- [38. Verification-condition generation and embedded DSLs](vcgen-dsl.md) — deep and shallow embeddings, semantics, Hoare logic, weakest preconditions, VC generation, reflection, and proof certificates.

## Reading strategy

Read Chapter 35 before attempting to understand how a real Lean project is built. Chapter 36 then explains what the build artifacts mean and what is, and is not, validated. Chapter 37 is for readers building editor integrations or host applications. Chapter 38 is a design-oriented culmination: it combines inductive syntax, semantics, metaprogramming, and proof engineering into a reusable architecture for verified tools.

For implementation-sensitive details, prefer the Lean 4.37.1 source tree and matching toolchain documentation. The online reference may describe a later release.
