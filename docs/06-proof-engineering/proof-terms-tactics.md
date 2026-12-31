# 23. Proof terms and tactic execution

## 23.1 The central contract

A Lean theorem is a declaration whose type is a proposition and whose value is a term inhabiting that proposition. A tactic script is not itself the theorem's evidence. It is a program run by the elaborator to construct an expression that is eventually checked by the kernel.

This gives a useful three-layer picture:

1. **The goal state** is the interactive representation of unfinished proof obligations.
2. **The tactic program** transforms that state, assigning metavariables and creating subgoals.
3. **The proof term** is the resulting expression. The kernel checks its type independently of the tactic's search strategy.

The separation matters. A tactic may be buggy, incomplete, nondeterministic, or expensive without making an invalid theorem acceptable to the kernel. Conversely, a tactic can produce a kernel-accepted proof that depends on axioms or trusted evaluation mechanisms whose assumptions still need auditing.

## 23.2 Propositions as types, proofs as terms

Under the propositions-as-types interpretation, proving `P` means constructing a term `p : P`. The Curry–Howard correspondence is not merely an analogy: Lean's kernel checks the same dependent typing judgment used for ordinary terms.

```lean
theorem and_comm_manual (P Q : Prop) : P ∧ Q → Q ∧ P :=
  fun h => And.intro h.right h.left
```

The lambda is implication introduction; `And.intro` is conjunction introduction; projections eliminate conjunction. The tactic version is a different route to an equivalent term:

```lean
theorem and_comm_tactic (P Q : Prop) : P ∧ Q → Q ∧ P := by
  intro h
  exact ⟨h.2, h.1⟩
```

The `by` block is elaborated in tactic mode. It does not change the theorem's logical type or relax kernel checking.

## 23.3 A goal is a metavariable with a local context

A simplified proof goal can be modeled as a metavariable declaration

\[
?m : \Pi (x_1 : A_1)\ldots(x_n : A_n),\, T
\]

together with a local context containing the variables and hypotheses currently available. In user-facing tactic state, Lean displays the local context and target:

```lean
example (P Q : Prop) (hP : P) : P ∧ Q → P := by
  intro h
  exact hP
```

After `intro h`, the goal is essentially `P`, with local context containing `hP : P` and `h : P ∧ Q`. The tactic `exact hP` assigns the goal metavariable to `hP`.

A proof state is therefore not a mutable list of propositions in isolation. It contains goals whose metavariables are associated with local contexts, and assignments must respect those contexts. This is why a term that mentions a local variable unavailable at a goal cannot simply be assigned to that goal.

Lean's internal metavariable context also stores assignments and postponed constraints. See [Metavariables and unification](../03-frontend/metavariables-unification.md).

## 23.4 Tactics as state transformations

At the conceptual level, a tactic consumes a goal state and either fails or returns a new state. A successful tactic may:

- assign the current goal;
- replace it with one or more subgoals;
- leave other goals untouched;
- add constraints or postpone work that the elaborator must solve later.

The tactic language composes these transformations. For example:

```lean
example (P Q : Prop) : P ∧ Q → Q ∧ P := by
  intro h
  constructor
  · exact h.2
  · exact h.1
```

`constructor` applies the introduction rule for the target's inductive constructor and creates one goal for each field. The bullets delimit which tactic sequence addresses which resulting goal.

A tactic script succeeds only when all goals required by the enclosing proof have been assigned. A tactic can temporarily leave goals open inside a larger sequence; the final proof cannot.

## 23.5 Primitive proof construction and common tactics

The most useful tactics can be understood by the shape of the term they try to construct.

### `exact`

`exact t` asks Lean to check that `t` has the target type, allowing the elaborator's ordinary type-directed elaboration and unification.

```lean
example (P : Prop) (h : P) : P := by
  exact h
```

It is a good endpoint because it states the intended proof term directly.

### `apply`

`apply f` tries to use a term whose result can unify with the target. Its premises become subgoals.

```lean
example (P Q : Prop) (h : P → Q) (hp : P) : Q := by
  apply h
  exact hp
```

`apply` is goal-directed: it works backward from the target. It can be sensitive to implicit arguments, dependent premises, and unification constraints.

### `refine`

`refine t` is like `exact`, except unresolved holes in `t` become goals:

```lean
example (P Q : Prop) (hp : P) (hq : Q) : P ∧ Q := by
  refine And.intro ?_ ?_
  · exact hp
  · exact hq
```

This makes the intended term shape explicit while delegating selected components.

### `constructor`, `cases`, and `induction`

`constructor` applies a constructor of the target inductive type. `cases` performs elimination on a hypothesis, splitting according to its constructors. `induction` performs induction and creates an induction hypothesis where the recursor provides one.

```lean
example (n : Nat) : n = n := by
  induction n with
  | zero => rfl
  | succ n ih => exact congrArg Nat.succ ih
```

The distinction between `cases` and `induction` is logical, not cosmetic: induction uses a recursor whose minor premises include induction hypotheses. For the generated recursor account, see [Recursors and induction principles](../04-declarations/recursors-induction.md).

## 23.6 Sequencing, branching, and goal focus

Tactic combinators are control-flow constructs over proof states.

- `t₁; t₂` runs `t₂` on each goal produced by `t₁`.
- `t₁ <;> t₂` is a common spelling of the same all-goals pattern.
- `first | t₁ | t₂` tries alternatives in order, accepting the first successful branch.
- `all_goals t` explicitly applies `t` to every remaining goal.
- `case name => ...` focuses a goal carrying the corresponding case label.
- Bullets (`·`) make goal ownership visually explicit.

```lean
example (P Q R : Prop) (h : P ∧ Q) : (P ∧ Q) ∧ P := by
  constructor
  · exact h
  · exact h.1
```

Avoid relying on accidental goal order in long scripts. Named cases and bullets document the proof structure and are more robust under changes to the tactic that generated the goals.

## 23.7 Backtracking is not logical nondeterminism

Tactic alternatives can backtrack over tactic-state changes. This is a programming-language control feature: a failed branch can be discarded and another attempted. It does not mean the proposition has multiple incompatible truth values.

Backtracking also has limits. Some effects, diagnostics, tracing, or external operations may not behave like a purely persistent state update. Tactic authors should understand the relevant monad and exception semantics rather than assume every effect is rolled back. See [Tactic and elaborator monads](../05-metaprogramming/monad-architecture.md).

## 23.8 Proof terms, opacity, and inspection

The kernel checks the expression stored in a declaration. The tactic script is not normally retained as the logical proof object. To inspect declarations:

```lean
theorem identity_prop (P : Prop) : P → P := by
  intro h
  exact h

#print identity_prop
#check identity_prop
```

Pretty-printing options can expose more of the generated term, although elaborated terms may be large and contain implementation details. The exact pretty-printer output is not a stable serialization format.

Theorems are opaque to ordinary reduction after declaration, while definitions are generally reducible according to their transparency settings. This is a performance and abstraction boundary, not a distinction between “checked” and “unchecked” proofs. See [Definitions and declarations](../04-declarations/definitions-recursion.md).

## 23.9 The trust boundary

A tactic's correctness has two separate questions:

1. Did the tactic construct a term accepted by the kernel?
2. What axioms or trusted mechanisms does that term depend on?

The first is kernel type checking. The second is dependency auditing. Use:

```lean
#print axioms identity_prop
```

for a declaration's axiom dependencies. A proof may be kernel-checked and still depend on `Classical.choice`, `propext`, `Quot.sound`, or an explicitly introduced axiom. `native_decide` has a special evaluation-related trust story discussed in Chapter 26.

## 23.10 Common misconceptions

- **“The tactic proves the theorem.”** More precisely, the tactic program constructs a candidate proof term; the kernel checks it.
- **“No visible subgoals means no assumptions.”** Hidden axioms and imported declarations can still be dependencies.
- **“`apply` and `exact` are interchangeable.”** `exact` supplies a complete term; `apply` may generate premise goals.
- **“`cases` is induction.”** It is elimination by cases; induction additionally supplies induction hypotheses.
- **“A successful tactic means the proof is computationally transparent.”** Theorem opacity and proof irrelevance affect reduction and runtime behavior.

## 23.11 Experiments

1. Replace `exact h` with `assumption` and compare the resulting proof.
2. Use `apply And.intro` and compare it with `constructor`.
3. Add `trace_state` between `intro` and `exact` to inspect the local context and target.
4. Use `#print` and `#print axioms` on a theorem proved with `by decide`.
5. Create a deliberately failing branch under `first | ... | ...` and observe backtracking.

## Further reading

- [Lean Reference: Tactic Proofs](https://lean-lang.org/doc/reference/latest/Tactic-Proofs/)
- [Lean Reference: Tactic Reference](https://lean-lang.org/doc/reference/latest/Tactic-Proofs/Tactic-Reference/)
- [Lean source, pinned to v4.37.1](https://github.com/leanprover/lean4/tree/v4.37.1)
- [Metavariables and unification](../03-frontend/metavariables-unification.md)
