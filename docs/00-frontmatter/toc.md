# Table of contents

Status key: **Written** = substantive chapter present in the current edition; **Written** = included in the book architecture but not yet written to a complete standard.

## Front matter

- [Introduction](introduction.md) — **Written**
- [How to read this book](how-to-read.md) — **Written**
- [Prerequisites](prerequisites.md) — **Written**
- [Version and compatibility policy](version-policy.md) — **Written**
- [Terminology](terminology.md) — **Written**
- [Errata and design corrections](errata-and-design-corrections.md) — **Written**
- [Crosswalk to the original reference outline](reference-outline-crosswalk.md) — **Written**

## Part I — Foundations: the calculus Lean uses

- [Part overview](../01-foundations/README.md) — **Written**
- [1. Type theory and the shape of Lean's core](../01-foundations/type-theory.md) — **Written**
- [2. Universes, `Prop`, and proof irrelevance](../01-foundations/universes-prop.md) — **Written**
- [3. Inductive families, equality, and quotients](../01-foundations/inductives-equality.md) — **Written**
- [4. Computability, classical axioms, and propositions](../01-foundations/computability.md) — **Written**

## Part II — The kernel and core representation

- [Part overview](../02-kernel/README.md) — **Written**
- [5. The core expression language](../02-kernel/expressions.md) — **Written**
- [6. Typing, conversion, and reduction](../02-kernel/typechecking-reduction.md) — **Written**
- [7. Declarations, environments, and the trusted boundary](../02-kernel/environment-trust.md) — **Written**
- [8. Kernel algorithms and performance](../02-kernel/kernel-algorithms.md) — **Written**

## Part III — The frontend: from source to expressions

- [Part overview](../03-frontend/README.md) — **Written**
- [9. The processing pipeline](../03-frontend/pipeline.md) — **Written**
- [10. Syntax trees, parsers, and macros](../03-frontend/syntax-macros.md) — **Written**
- [11. Elaboration as type-directed constraint solving](../03-frontend/elaboration.md) — **Written**
- [12. Metavariables and unification](../03-frontend/metavariables-unification.md) — **Written**
- [13. Typeclass synthesis and coercions](../03-frontend/typeclasses-coercions.md) — **Written**
- [14. Info Trees, diagnostics, and editor feedback](../03-frontend/info-trees.md) — **Written**

## Part IV — Declarations, pattern matching, and recursion

- [Part overview](../04-declarations/README.md) — **Written**
- [15. Definitions, equations, and recursion](../04-declarations/definitions-recursion.md) — **Written**
- *Foundational supplement:* [Inductive types](../04-declarations/inductive-types.md) — **Written**
- *Foundational supplement:* [Recursors and induction principles](../04-declarations/recursors-induction.md) — **Written**
- [16. Pattern-match compilation and dependent elimination](../04-declarations/pattern-matching.md) — **Written**
- [17. Well-founded recursion and partial computation](../04-declarations/well-founded.md) — **Written**
- [18. Coinductive predicates and lazy programming](../04-declarations/coinduction-laziness.md) — **Written**

## Part V — Metaprogramming and extensibility

- [Part overview](../05-metaprogramming/README.md) — **Written**
- [19. The metaprogramming monad architecture](../05-metaprogramming/monad-architecture.md) — **Written**
- [20. Building tactics and term elaborators](../05-metaprogramming/tactics-elaborators.md) — **Written**
- [21. Commands, attributes, and environment extensions](../05-metaprogramming/environment-extensions.md) — **Written**
- [22. Deriving handlers and syntax extensions](../05-metaprogramming/deriving-syntax.md) — **Written**

## Part VI — Proof engineering and automation

- [Part overview](../06-proof-engineering/README.md) — **Written**
- [23. Proof terms and tactic execution](../06-proof-engineering/proof-terms-tactics.md) — **Written**
- [24. Simplification and congruence](../06-proof-engineering/simplifier.md) — **Written**
- [25. Search and automation: Aesop, Grind, and friends](../06-proof-engineering/automation.md) — **Written**
- [26. Reflection and decision procedures](../06-proof-engineering/reflection.md) — **Written**

## Part VII — Compiler and runtime

- [Part overview](../07-compiler-runtime/README.md) — **Written**
- [27. From declarations to executable code](../07-compiler-runtime/compiler-runtime.md) — **Written**
- [28. Erasure, representation, memory, and concurrency](../07-compiler-runtime/runtime-details.md) — **Written**
- [29. FFI and effects](../07-compiler-runtime/ffi-effects.md) — **Written**

## Part VIII — Mathlib as a mathematical software system

- [Part overview](../08-mathlib/README.md) — **Written**
- [30. Mathlib architecture and contribution model](../08-mathlib/architecture.md) — **Written**
- [31. Typeclass-based mathematical structures](../08-mathlib/algebraic-hierarchy.md) — **Written**
- [32. Bundled morphisms, notation, and API design](../08-mathlib/bundled-morphisms-api.md) — **Written**
- [33. Mathlib proof engineering and automation](../08-mathlib/proof-engineering.md) — **Written**
- [34. Analysis, topology, and category theory as case studies](../08-mathlib/case-studies.md) — **Written**

## Part IX — Ecosystem, build, validation, and advanced applications

- [Part overview](../09-ecosystem/README.md) — **Written**
- [35. Modules, Lake, and reproducible builds](../09-ecosystem/modules-lake.md) — **Written**
- [36. OLean files, exports, and independent kernels](../09-ecosystem/validation.md) — **Written**
- [37. Lean as a library, LSP, and documentation](../09-ecosystem/lean-as-library.md) — **Written**
- [38. Verification-condition generation and embedded DSLs](../09-ecosystem/vcgen-dsl.md) — **Written**

## Laboratories

- [Laboratory overview](../10-laboratories/README.md) — **Written**
- [First experiments and validation workflow](../10-laboratories/first-labs.md) — **Written**
- [Inspecting expressions and declarations](../10-laboratories/inspect-expr.md) — **Written**
- [A miniature elaborator](../10-laboratories/mini-elaborator.md) — **Written**
- [A tactic from `MetaM` to `TacticM`](../10-laboratories/mini-tactic.md) — **Written**
- [An environment extension](../10-laboratories/environment-extension.md) — **Written**
- [Compiler and runtime experiments](../10-laboratories/compiler-lab.md) — **Written**
- [Ecosystem and validation experiments](../10-laboratories/ecosystem-lab.md) — **Written**

## Appendices

- [API index](../appendices/api-index.md) — **Written**
- [Monads and contexts quick reference](../appendices/monads.md) — **Written**
- [Syntax and command reference](../appendices/syntax-reference.md) — **Written**
- [Mathlib structure and tactic index](../appendices/mathlib-index.md) — **Written**
- [Glossary](../appendices/glossary.md) — **Written**
- [Source-code reading index](../appendices/source-index.md) — **Written**
- [Debugging and diagnostics playbook](../appendices/debugging-playbook.md) — **Written**
- [Version history and migration notes](../appendices/version-history.md) — **Written**

## External references

- [Primary documentation and papers](../references/primary-sources.md) — **Written**
- [Further reading](../references/further-reading.md) — **Written**
