# How to read this book

The book is designed for advanced learners, but it does not assume that every reader wants the same depth in every subsystem. Each chapter uses a recurring structure:

1. **Problem and motivation** — what issue does the mechanism solve?
2. **Conceptual model** — what are the central objects and relationships?
3. **Formal account** — judgments, typing rules, equations, or invariants where useful.
4. **Lean surface** — how a user encounters the mechanism.
5. **Implementation view** — relevant APIs, data structures, and source-code landmarks.
6. **Experiments** — observations that can be reproduced.
7. **Failure modes** — common misunderstandings and diagnostic techniques.
8. **Further reading** — official reference, source, papers, and neighboring chapters.

Not every chapter will need all eight sections, but implementation-heavy chapters should not omit the boundary between conceptual specification and current implementation.

## Reading modes

### Sequential study

For a systematic first pass:

1. Read the foundations chapters to establish Lean's type-theoretic vocabulary.
2. Study the kernel chapters and become comfortable with `Expr`, universes, conversion, and declarations.
3. Study the source pipeline and elaboration.
4. Study recursion and pattern matching.
5. Study metaprogramming and proof automation.
6. Study the compiler/runtime and the Mathlib architecture.

### Reference lookup

Use the [table of contents](toc.md), [glossary](../appendices/glossary.md), and source index (when completed). Each chapter should state its prerequisites and link back to the foundational explanation rather than repeat it.

### Implementation archaeology

Choose a single feature and trace it through the implementation. For example, trace a `def` with pattern matching from parser syntax through equation compilation, declaration checking, environment insertion, compiler IR, and runtime execution. Record the relevant source files for the pinned release.

## Distinguish three kinds of statements

The book labels claims as:

- **Theory:** a mathematical or formal claim about a calculus or semantics.
- **Documented behavior:** a user-visible behavior promised by the language documentation.
- **Implementation note:** a description of how a particular Lean release realizes the behavior.

This distinction is essential. The implementation can change while the language behavior remains stable; conversely, a new release may deliberately change documented behavior.

## Suggested working environment

Use a pinned Lean toolchain and, when needed, a matching Mathlib release. Keep experiments in small files. Prefer `#check`, `#print`, `#print axioms`, `set_option pp.all true`, `set_option pp.universes true`, and tracing options over guessing what elaboration did. Keep core Lean examples separate from Mathlib examples.

Do not infer that a value has been kernel-checked just because an editor displays it. Identify which command produced the result and whether it created a declaration, executed code, or merely printed an observation.
