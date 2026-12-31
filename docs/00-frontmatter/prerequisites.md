# Prerequisites

The intended reader has some background in programming-language theory and type theory. The book explains Lean-specific material, not basic lambda calculus from scratch.

## Expected background

You should be comfortable with:

- simply typed and polymorphic lambda calculi;
- dependent function types (`Π` types) and dependent pairs (`Σ` types);
- inductive definitions and elimination principles;
- operational semantics and substitution;
- static semantics, type checking, and definitional or judgmental equality;
- functional programming, pattern matching, recursion, and higher-order functions;
- basic logic, propositions-as-types, and proof terms.

Experience with Coq/Rocq, Agda, Idris, or another proof assistant is useful but not required.

## Useful prior reading

Readers may find these useful:

- *Type Theory and Formal Proof* by Nederpelt and Geuvers;
- *Programming Language Foundations* / *Software Foundations* for operational and type-system metatheory;
- *Types and Programming Languages* by Benjamin Pierce;
- the Calculus of Inductive Constructions literature;
- the Lean 4 theorem prover paper and the official Lean Language Reference.

## What is not assumed

The book does not assume familiarity with Lean tactics, Mathlib, the `Lean.Meta` API, the elaboration monads, or Lake. Those are introduced as needed.
