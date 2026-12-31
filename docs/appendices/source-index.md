# Source-code reading index

This appendix is an orientation map for reading Lean's implementation. It is not a claim that internal files or APIs are stable across releases.

## Source revision

The book's baseline is [`leanprover/lean4:v4.37.1`](https://github.com/leanprover/lean4/tree/v4.37.1). When reading source, switch to that tag rather than consulting `master` and assuming the result describes this edition.

## Kernel

| Source landmark | Study question |
|---|---|
| `src/kernel/expr.h` | How are core expression nodes represented in the C++ kernel? |
| `src/kernel/level.h` | How are universe levels represented? |
| `src/kernel/type_checker.h` | What is the public shape of the checker implementation? |
| `src/kernel/type_checker.cpp` | How are inference, checking, weak-head reduction, and conversion implemented? |
| `src/kernel/environment.h` | What global state is stored in the kernel environment? |
| `src/kernel/environment.cpp` | Where does declaration insertion trigger validation? |
| `src/kernel/inductive.cpp` | What checks and metadata are involved in inductive declarations? |
| `src/kernel/declaration.h` | What kinds of declarations can inhabit the environment? |

The kernel is written in C++. `Lean.Expr` is also exposed to Lean metaprograms; do not assume that the C++ implementation type and the Lean API wrapper are literally the same source-level type.

## Frontend and metaprogramming

Use the directory structure under `src/Lean/` as a map, not as an API contract. Search the pinned source for:
- `Lean.Expr` and `Lean.Level`;
- `Lean.Meta` operations for type inference, reduction, and definitional equality;
- metavariable declarations and assignment;
- `Lean.Elab.Term`;
- command elaboration and declaration processing;
- syntax quotations and macro expansion;
- Info Tree node types and recording functions;
- `TacticM` and proof-state manipulation.

## A source-reading protocol

For each implementation feature:

1. Start from the user-visible behavior documented in the Lean Language Reference.
2. Find the corresponding public API and its type signatures.
3. Follow callers to the implementation that performs the work.
4. Record invariants at module boundaries.
5. Separate logical rules from caching, heuristics, diagnostics, and performance optimizations.
6. Compare the same source path at the pinned tag and at `master` only when studying changes.
7. Add a regression test or small Lean experiment before relying on an implementation observation.

## What not to infer from source code

- A private helper is not automatically a supported public API.
- A fast path does not define the logical specification.
- A comment from `master` does not necessarily describe the pinned release.
- An implementation data structure does not by itself establish a mathematical property.
- A successful `#eval` does not prove that the kernel reduced the same code.
- An environment extension is not automatically part of the kernel's trusted logical core.

See [Primary sources](../references/primary-sources.md) and [Kernel algorithms](../02-kernel/kernel-algorithms.md).
