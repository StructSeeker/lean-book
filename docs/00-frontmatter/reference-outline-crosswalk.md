# Crosswalk to the original reference outline

This book expands the uploaded document **Lean 4 — Comprehensive Professional Reference: Outline, Chapter Summaries, and Reader's Guide**. The original remains the coverage inventory; this crosswalk explains where its major topics live in the restructured textbook.

## Why the structure changed

The original document was deliberately lookup-first and assumed substantial prior knowledge of dependent type theory. The book keeps that audience and broad scope, but organizes exposition around the path from mathematical foundation to checked declaration:

1. the calculus and its logical features;
2. the kernel representation and validation algorithms;
3. the frontend that elaborates expressive source syntax into core expressions;
4. declarations, recursion, and pattern matching;
5. metaprogramming and proof engineering;
6. compilation, runtime, libraries, and Mathlib;
7. build, validation, tooling, and case studies.

This makes causal dependencies easier to follow while retaining the original coverage.

## Topic mapping

| Original outline | Current book location |
|---|---|
| Chapters 1–4: core theory, terms, universes, `Prop` | Part I — Foundations; Part II — Expressions and kernel checking |
| Chapter 5: inductive types | Part I — Foundations; Part IV — Inductive types and recursors |
| Chapter 6: recursion and induction principles | Part IV — Recursors, induction, pattern matching, structural recursion |
| Chapter 7: well-founded recursion | Part IV — Well-founded recursion and partial computation |
| Chapter 8: coinduction and lazy data | Part IV — Coinductive predicates and lazy programming |
| Chapter 9: definitional equality and reduction | Part II — Typing, conversion, and reduction; Kernel algorithms |
| Chapters 10–13: equality, rewriting, unification, dependent structures | Part II — Foundations; Part III — Metavariables; Part VI — Proof engineering |
| Chapters 14–20: tactics, tactic monad, decision procedures, typeclasses, quotients | Parts V and VI; Part I for quotient theory |
| Chapters 21–24: declarations, namespaces, compilation, axioms/trust | Parts IV, VII, and IX |
| Chapters 25–27: reduction, reflection, automation | Parts II and VI |
| Chapters 28–32: Init/Std, Mathlib, algebra, libraries, SMT | Part VIII — Mathlib; Part IX — advanced applications |
| Chapters 33–34: syntax, macros, elaborators, tactics | Parts III and V |
| Chapters 35–37: Lake, IDE/LSP, style | Part IX — Ecosystem and tooling |

## Coverage policy

The book does not preserve every claim in the original outline as fact. The outline is treated as a proposed structure and topic inventory. Version-sensitive or technically imprecise claims are corrected in [Errata and design corrections](errata-and-design-corrections.md), and the relevant chapters state their assumptions explicitly.

Examples:

- The kernel does not run the surface structural-termination checker; the frontend translates accepted recursion into supported core constructions before kernel validation.
- `Int` is not described as a quotient representation in the current core implementation.
- `native_decide`, `#eval`, `#reduce`, and kernel conversion are treated as distinct mechanisms.
- Coinductive predicates and lazy data encodings are not conflated with a general kernel primitive for coinductive data.
- Definitional proof irrelevance is distinguished from the large-elimination restriction and from theorem opacity.

## Reading strategy

Readers who want a quick lookup can use the original chapter crosswalk and the book's appendices. Readers who want a conceptual account should read the parts in order. Readers who want implementation details should follow the source landmarks in each chapter and use the exact `v4.37.1` source tag.
