# Laboratory: comparing proof automation

This laboratory belongs to the Mathlib example project under `examples/Mathlib/`. It is designed to make the boundaries between tactics observable rather than to encourage indiscriminate tactic stacking.

## Setup

From this directory, run:

```sh
lake update
lake env lean ProofAutomation.lean
```

The project pins Lean 4.37.1 and Mathlib4 `v4.37.1`. These commands are instructions for a local environment; the authoring environment for this book has not compiled this file, so the snippets below should be treated as release-targeted examples, not a claim of successful local compilation.

## 1. Explicit proof versus Aesop

```lean
import Mathlib

example (P Q : Prop) (hp : P) (hpq : P → Q) : Q := by
  exact hpq hp

example (P Q : Prop) (hp : P) (hpq : P → Q) : Q := by
  aesop
```

The first proof records the exact reasoning step. The second asks a search procedure to find it. Prefer the first when it is just as clear.

## 2. Simplification versus a directed rewrite

```lean
example (n : Nat) : n + 0 = n := by
  simp

example (a b : Nat) : a + b = b + a := by
  rw [Nat.add_comm]
```

The first goal is a canonical simplification. The second asks for a specific mathematical transformation.

## 3. Arithmetic fragments

```lean
example (a b : Nat) (h : a ≤ b) : a + 5 ≤ b + 5 := by
  omega

example (x y : ℤ) :
    (x + y) * (x + y) = x*x + 2*x*y + y*y := by
  ring

example : (12345 : Nat) * 67890 = 838102050 := by
  norm_num
```

Try changing the `omega` example to include a product of two variables. The failure illustrates the boundary between linear Presburger arithmetic and nonlinear arithmetic.

## 4. `decide` and native evaluation

```lean
theorem small_decision : (7 : Nat) < 8 := by
  decide

#print axioms small_decision

theorem native_decision : (List.range 10000).length = 10000 := by
  native_decide

#print axioms native_decision
```

Compare the dependency reports. The purpose is not to treat `native_decide` as forbidden, but to make its evaluation trust boundary explicit.

## 5. Grind and accumulated facts

```lean
example (a b c : Nat)
    (hab : a = b) (hbc : b = c) : a = c := by
  grind
```

Compare with `exact hab.trans hbc`. Then add a conditional or an additional equality and observe when Grind's cooperating procedures become useful.

## 6. Suggested investigation

For each tactic, record:

- the mathematical fragment it is intended to handle;
- whether it is primarily a normalizer, search procedure, or decision procedure;
- what proof evidence it produces or what trust boundary it introduces;
- how the failure mode differs from a false theorem;
- whether the tactic's behavior depends on imported Mathlib extensions.

Do not benchmark only wall-clock time. Also inspect proof dependencies, generated terms when practical, and the stability of the proof under small changes to the context.
