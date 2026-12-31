# First experiments and validation workflow

These labs establish habits used throughout the book. They are intentionally small. The objective is to learn how to ask Lean questions and how to preserve a reproducible experiment.

## Lab 1 — Create a core-only project

Create a Lake project with the pinned Lean toolchain. Keep the first module free of Mathlib imports so that you can distinguish core behavior from library extensions.

```lean
import Lean

#check Nat
#check List
#check Eq
#check Lean.Expr
#check Lean.Environment
```

Run `lake build`. Record the exact toolchain version and the command output. If a declaration is unavailable, check whether it requires an import rather than assuming it is absent from Lean.

## Lab 2 — Inspect definitions

```lean
def twice (n : Nat) : Nat := n + n

#check twice
#print twice
#print Nat.add
```

Questions:

1. What is the type of `twice`?
2. Is its body visible to reduction?
3. What changes if you define an `opaque` constant instead?
4. What does `#reduce twice 4` show?
5. What does `#eval twice 4` show?

Do not infer that two evaluation commands have identical trust assumptions just because their displayed results match.

## Lab 3 — Inspect implicit arguments

```lean
universe u

def keep {α : Type u} (x : α) : α := x

#check keep
#check @keep
set_option pp.all true in
#check keep
```

Compare the pretty-printed types. Identify the explicit and implicit binders and the universe parameter.

## Lab 4 — Compare definitional equality and rewriting

```lean
def plusZero (n : Nat) : Nat := n + 0

example (n : Nat) : plusZero n = n + 0 := by
  rfl

example (n : Nat) : plusZero n = n := by
  simp [plusZero]
```

Explain why the two goals are not identical tasks. Determine which steps are conversion and which depend on rewrite theorems.

## Lab 5 — Audit assumptions

```lean
theorem identityProof (P : Prop) (h : P) : P := h

#print axioms identityProof
```

Extend the exercise with a theorem using classical reasoning. Compare the axiom reports and explain why an axiom dependency is not automatically a kernel bug.

## Lab 6 — Use Mathlib separately

In the Mathlib project, create a separate file:

```lean
import Mathlib

#check Monoid
#check Ring
#check Module
#check LinearMap

example (a b : ℤ) : a + b = b + a := by
  exact add_comm a b
```

Then replace the broad import with the narrowest useful import you can identify from generated documentation. This teaches the difference between a convenient exploratory import and a maintainable library dependency.

## Validation workflow for all book examples

1. Use the exact `lean-toolchain` committed by the book.
2. Run `lake update` and commit or preserve the manifest.
3. Run `lake build` on all example targets.
4. Keep core and Mathlib example targets distinct.
5. When an example fails, record the toolchain version and the exact diagnostic.
6. Do not silently “fix” an example by using a newer version unless the text says it is version-specific.
7. Where behavior is important, add a small expected-output or expected-failure note.

## Local environment limitation for edition 0.1

The environment used to assemble this release did not have `lean` or `lake` installed. This means the examples in this initial edition are not represented as having passed an automated Lean build. The project includes a reproducible test layout so that the next validation pass can run them on the pinned toolchain.
