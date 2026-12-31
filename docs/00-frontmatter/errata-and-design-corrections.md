# Errata and design corrections to the initial outline

The original outline is a valuable coverage inventory, but it should not be treated as a verified technical specification. This file records important corrections and refinements to incorporate into the book.

## 1. Kernel versus termination checking

**Correction:** Do not say that the kernel directly checks the surface `termination_by` or structural-recursion analysis. Lean's frontend establishes termination and elaborates recursive definitions into recursor-based core constructions; the kernel checks the resulting declaration. The official reference explicitly states that the kernel does not include a syntactic termination checker.

Source: [Inductive types](https://lean-lang.org/doc/reference/latest/The-Type-System/Inductive-Types/).

## 2. `native_decide`

**Correction:** Do not describe `native_decide` as though the kernel independently checks a Boolean certificate in the same way as `decide`. The current reference describes native evaluation as compiled evaluation that follows `@[implemented_by]` and `@[extern]` implementations, then asserts the result using a dedicated axiom. This creates a trust dependency on the compiler and relevant implementations. The dedicated axiom is visible through `#print axioms`; use and audit it deliberately.

Source: [Tactic API — `native_decide`](https://lean-lang.org/doc/api/Init/Tactics.html) and [Axioms](https://lean-lang.org/doc/reference/latest/Axioms/).

## 3. `Int` is not a quotient

**Correction:** Lean's `Int` is an inductive type with `Int.ofNat` and `Int.negSucc` constructors, specialized by the compiler/runtime. It is not represented as a quotient of pairs of naturals in the current core implementation.

Source: [Integers](https://lean-lang.org/doc/reference/latest/Basic-Types/Integers/).

## 4. `Prop` and universe cumulativity

**Refinement:** Avoid describing `Prop ≤ Type u` as though a proof can be used as computational data in `Type`. The sort hierarchy, impredicativity, proof irrelevance, and elimination restrictions are related but distinct. State the exact rule being used and distinguish formation/sort judgments from the large-elimination policy.

Source: [The Type System](https://lean-lang.org/doc/reference/latest/).

## 5. Theorem opacity

**Refinement:** `theorem` and `def` are similar at the level of declarations, but theorem headers are elaborated in a distinct way and theorems are irreducible by default. Do not collapse theorem opacity into proof irrelevance. The exact kernel treatment of theorem bodies can be version-sensitive; consult the baseline release notes and reference before making claims about a specific release.

Source: [Theorems](https://lean-lang.org/doc/reference/latest/Definitions/Theorems/).

## 6. Coinduction

**Refinement:** Do not equate coinductive predicates with a general kernel primitive for coinductive data types. Lean's coinductive predicate support and its lazy data encodings are separate topics. Treat them separately and verify feature availability against the pinned version.

## 7. Compilation and runtime

**Refinement:** Do not imply that kernel reduction, `#eval`, native compilation, and FFI execution have identical semantics or trust assumptions. The book gives each its own chapter and states the applicable boundary.

## 8. General policy

When a statement is both technical and version-sensitive, give the baseline version, cite its release documentation, and distinguish documented behavior from an implementation observation. The goal is not to preserve every sentence of the initial outline; it is to preserve its coverage while improving its correctness.
