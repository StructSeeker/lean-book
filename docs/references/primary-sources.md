# Primary sources

These are the primary references for the book. Always select documentation and source revisions matching the pinned toolchain when making version-sensitive claims.

## Official Lean documentation

- [Lean Language Reference](https://lean-lang.org/doc/reference/latest/)
- [Elaboration and Compilation](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/)
- [External Kernels](https://lean-lang.org/doc/reference/latest/External-Kernels/)
- [Release notes](https://lean-lang.org/doc/reference/latest/releases/)
- [Lean 4 source repository](https://github.com/leanprover/lean4)
- [Lean 4.37.1 source tree](https://github.com/leanprover/lean4/tree/v4.37.1)
- [Source-code reading index](../appendices/source-index.md)
- [Lean 4.37.1 release](https://lean-lang.org/doc/reference/latest/releases/v4.37.1/)

## Mathlib

- [Mathlib4 repository](https://github.com/leanprover-community/mathlib4)
- [Mathlib generated documentation](https://leanprover-community.github.io/mathlib4_docs/)
- [Mathlib tactic documentation](https://leanprover-community.github.io/mathlib4_docs/tactics.html)
- [Mathlib contributor guide](https://github.com/leanprover-community/mathlib4/blob/master/CONTRIBUTING.md)
- [Reservoir package registry](https://reservoir.lean-lang.org/)

## Implementation and formal assurance

- [Lean 4 metaprogramming book](https://github.com/leanprover-community/lean4-metaprogramming-book)
- [Lean4Lean](https://github.com/digama0/lean4lean)
- [The Lean 4 theorem prover and programming language (PDF)](https://lean-lang.org/papers/lean4.pdf)
- [Lean bootstrap documentation](https://github.com/leanprover/lean4/blob/master/doc/dev/bootstrap.md)

## Citation discipline

For a formal or implementation claim, prefer the official reference, release notes, or pinned source code. For Mathlib API claims, link to generated docs and the corresponding repository source. Blog posts and tutorials are useful for exposition but should not be the sole support for claims about the kernel or trusted computing base.

- [Lean Language Reference: Inductive Types](https://lean-lang.org/doc/reference/latest/The-Type-System/Inductive-Types/)
- [Lean Language Reference: Recursive Definitions](https://lean-lang.org/doc/reference/latest/Definitions/Recursive-Definitions/)
- [Theorem Proving in Lean 4: Induction and Recursion](https://lean-lang.org/theorem_proving_in_lean4/Induction-and-Recursion/)
- [Lean Language Reference: Lazy Computations](https://lean-lang.org/doc/reference/latest/Basic-Types/Lazy-Computations/)

- [Lean API: `MetaM`](https://lean-lang.org/doc/api/Lean/Meta/Basic.html)
- [Lean API: `TermElabM`](https://lean-lang.org/doc/api/Lean/Elab/Term/TermElabM.html)
- [Lean API: `TacticM`](https://lean-lang.org/doc/api/Lean/Elab/Tactic/Basic.html)
- [Lean API: `Environment`](https://lean-lang.org/doc/api/Lean/Environment.html)
- [Lean API: `EnvExtension`](https://lean-lang.org/doc/api/Lean/EnvExtension.html)
- [Lean API: Deriving handlers](https://lean-lang.org/doc/api/Lean/Elab/Deriving/Basic.html)
- [Metaprogramming in Lean 4](https://leanprover-community.github.io/lean4-metaprogramming-book/)

## Compiler and runtime

- [Lean Reference: Run-Time Code](https://lean-lang.org/doc/reference/latest/Run-Time-Code/)
- [Lean Reference: Reference Counting](https://lean-lang.org/doc/reference/latest/Run-Time-Code/Reference-Counting/)
- [Lean Reference: Foreign Function Interface](https://lean-lang.org/doc/reference/latest/Run-Time-Code/Foreign-Function-Interface/)
- [Lean Reference: Tasks and Threads](https://lean-lang.org/doc/reference/latest/IO/Tasks-and-Threads/)
- [Lean Reference: Asynchronous Programming](https://lean-lang.org/doc/reference/latest/IO/Async/)
- [Lean 4.37.1 FFI examples](https://github.com/leanprover/lean4/tree/v4.37.1/src/lake/examples/ffi)
- [Lean 4.37.1 reverse FFI examples](https://github.com/leanprover/lean4/tree/v4.37.1/src/lake/examples/reverse-ffi)
- [Lean 4.37.1 runtime headers](https://github.com/leanprover/lean4/tree/v4.37.1/src/include/lean)
- Ullrich and de Moura, [Counting Immutable Beans: Reference Counting Optimized for Purely Functional Programming](https://doi.org/10.1145/3341718.3341724)

## Build system, validation, and ecosystem

- [Lean Reference: Lake](https://lean-lang.org/doc/reference/latest/Build-Tools-and-Distribution/Lake/)
- [Lean Reference: Validating a Lean Proof](https://lean-lang.org/doc/reference/latest/ValidatingProofs/)
- [Lean Reference: External Kernels](https://lean-lang.org/doc/reference/latest/External-Kernels/)
- [Lean 4.37.1 Lake source](https://github.com/leanprover/lean4/tree/v4.37.1/src/lake)
- [Lean 4.37.1 language server source](https://github.com/leanprover/lean4/tree/v4.37.1/src/Lean/Server)
- [Lean 4.37.1 widget examples](https://github.com/leanprover/lean4/tree/v4.37.1/doc/examples)
- [doc-gen4](https://github.com/leanprover/doc-gen4)
- [Software Foundations: Hoare Logic](https://softwarefoundations.cis.upenn.edu/plf-current/Hoare.html)
