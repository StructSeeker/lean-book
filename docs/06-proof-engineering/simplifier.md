# 24. Simplification and congruence

## 24.1 Simplification is normalization relative to a theory

The simplifier is one of Lean's most frequently used proof-producing engines. Its job is not to search for an arbitrary proof of an equality. It repeatedly applies a controlled collection of reductions and oriented rewrite rules, using congruence principles to reach a canonical or at least simpler expression.

The distinction is fundamental:

- `rw [h]` applies a specified equality or equivalence in a specified direction.
- `simp` runs a normalization procedure using the active simp set, local hypotheses, definitional reductions, and congruence.
- `rfl` asks whether the two sides are definitionally equal.

A simplification step is justified by proof evidence. The simplifier returns a proof relating the original expression to its simplified form; it is not permitted to replace a proposition with an unrelated one.

## 24.2 Why orientation matters

An equation \(l = r\) is not automatically a good rewrite rule in both directions. A simplifier needs a direction that tends toward a stable normal form.

For example, commutativity,

\[
a + b = b + a,
\]

does not provide an obvious global direction. Rewriting left-to-right may turn `a + b` into `b + a`; rewriting again can return to the original expression. Associativity has a similar issue unless a canonical bracketing convention is chosen.

By contrast, a theorem such as `Nat.add_zero : n + 0 = n` clearly removes structure. It is a natural simplification rule.

A useful heuristic for `[simp]` theorems is: the right-hand side should be structurally simpler, more canonical, or otherwise demonstrably less likely to trigger a rewrite cycle. The heuristic is not a complete termination proof; simp theorem design still requires care.

## 24.3 The three broad kinds of simplifier rules

The simplifier supports more than ordinary equation lemmas. The official reference distinguishes three broad kinds:

1. **Unfolding rules** tell the simplifier to unfold selected definitions.
2. **Equational rules** are theorems used as oriented rewrites.
3. **Simprocs** are metaprograms that compute a rewrite when a useful transformation is awkward or inefficient to express as a fixed equation.

A simproc is not a license to assert a result. It must return evidence for the proposed transformation. Simprocs are useful for arithmetic literals, specialized syntactic forms, and transformations whose applicability depends on inspecting an expression.

This classification explains why `simp` can do work that looks like computation while remaining proof-producing.

## 24.4 The simp set

A simp set is a database of rules and related configuration. The global default set contains declarations registered with `@[simp]`, while a call can add local rules or use a deliberately restricted set.

```lean
@[simp] theorem append_nil_right (xs : List α) :
    xs ++ [] = xs := by
  induction xs with
  | nil => rfl
  | cons x xs ih => simp [ih]

example (xs : List α) : xs ++ [] = xs := by
  simp

example (xs : List α) : xs ++ [] = xs := by
  simp only [append_nil_right]
```

Use `simp only [...]` when the proof should depend on a controlled list of rules. It is valuable for debugging and for preventing unrelated global simp lemmas from silently changing a proof's behavior.

The `simp?` tactic can suggest a reduced set of rules that reproduces a successful simplification. Treat the suggestion as proof-maintenance assistance, not as a semantic explanation of every rewrite that occurred.

## 24.5 Local hypotheses as rewrite rules

A hypothesis can be supplied to `simp`:

```lean
example (P Q : Prop) (h : P) : P ∧ Q ↔ Q := by
  simp [h]
```

The simplifier can use facts about propositions as well as equalities between data. It also performs propositional simplifications such as reducing conjunctions with `True`, disjunctions with `False`, and conditionals whose condition is known.

Be alert to the difference between adding a hypothesis to the simplifier and rewriting the goal with `rw`. `simp [h]` can use the hypothesis repeatedly wherever its pattern matches; `rw [h]` performs a directed rewrite at the first matching occurrence by default.

## 24.6 Bottom-up traversal and congruence

Simplification is generally bottom-up: subexpressions are simplified before their enclosing expression. This matters when a rewrite becomes possible only after a child is normalized.

For example, simplifying the condition of an `if` may expose a branch choice:

```lean
example (P : Prop) (h : P) (x y : α) : (if P then x else y) = x := by
  simp [h]
```

The simplifier does not blindly descend under every syntactic constructor. It uses congruence theorems to determine which subexpressions may be rewritten and what hypotheses are available in each position. Binders, dependent function applications, conditionals, and logical connectives require context-sensitive congruence.

The `@[congr]` attribute registers congruence lemmas. A congruence lemma states how equality or equivalence of selected arguments can be lifted through a surrounding function or constructor, potentially with side conditions. Incorrectly designed congruence lemmas can cause poor simplification behavior or make important rewrites unavailable.

## 24.7 `simp`, `simp_all`, `simpa`, and `dsimp`

These tactics are related but serve different jobs.

### `simp`

Simplifies the target (and selected expressions) using the active simp set.

```lean
example (n : Nat) : n + 0 = n := by
  simp
```

### `simp_all`

Simplifies hypotheses and the target, repeatedly propagating consequences until the local context reaches a stable state.

```lean
example (P Q : Prop) (h₁ : P) (h₂ : P → Q) : Q := by
  simp_all
```

It can close goals that ordinary `simp` leaves open because simplifying one hypothesis may simplify another. It can also be more expensive; use it when context-wide simplification is actually wanted.

### `simpa`

`simpa` simplifies both the target and the type of a supplied proof, then attempts to close the resulting goal.

```lean
example (n : Nat) : n + 0 = n := by
  have h : n = n := rfl
  simpa using h
```

This is especially useful when a lemma is mathematically the right result but is stated with a syntactically different, simplifiable type.

### `dsimp`

`dsimp` performs definitional simplification rather than general theorem rewriting. It unfolds/reduces according to its configuration but does not use the ordinary simp theorem database in the same way. It is useful when one wants computation and definitional equality without invoking a large rewrite theory.

## 24.8 Simplification versus rewriting

Consider the operational contrast:

```lean
example (a b : Nat) : a + b = b + a := by
  rw [Nat.add_comm]

example (a : Nat) : a + 0 = a := by
  simp
```

`rw` applies a named theorem in a chosen direction. By default, it rewrites the first matching occurrence; `nth_rewrite` and location syntax provide more control. `simp` recursively normalizes using a database and can apply many rules.

This is why `simp` is often appropriate for routine canonicalization, while `rw` is appropriate when the mathematical move itself is important. If a proof becomes mysterious, replace broad `simp` with `simp only [...]` or a sequence of explicit rewrites to expose the reasoning.

## 24.9 The `conv` tactic

The `conv` tactic gives focused access to a subexpression. It is useful when a rewrite should happen at a particular location and ordinary `rw` location syntax is not sufficiently expressive.

```lean
example (a b c : Nat) : (a + b) + c = (b + a) + c := by
  conv_lhs =>
    arg 1
    rw [Nat.add_comm]
```

A conversion block is a focused rewriting context. It is not a separate proof system: the resulting transformation still needs to be justified by Lean's proof machinery.

## 24.10 Designing robust simp lemmas

Before adding `[simp]`, ask:

- Is the orientation terminating in the surrounding rewrite system?
- Does the right-hand side reduce complexity or move toward a canonical representation?
- Does it overlap with an existing rule in a way that causes loops or unpredictable normal forms?
- Is the theorem suitable globally, or should it be used locally with `simp [lemma]`?
- Does it rewrite under binders or dependent positions in a way that needs a congruence theorem?

Avoid registering both directions of a nontrivial equivalence. Avoid making simp choose between incomparable normal forms. For algebraic identities, a dedicated normalizer such as `ring` is often a better fit than an indiscriminate collection of `[simp]` equations.

## 24.11 Debugging simplification

A practical debugging sequence:

1. Run `simp?` to obtain a candidate minimal rule set.
2. Replace `simp` with `simp only [...]` to isolate the relevant rules.
3. Use `trace.Meta.Tactic.simp.rewrite` or the relevant simp tracing options supported by the pinned release to inspect rewrites.
4. Check whether the expected lemma is actually in the active simp set.
5. Check whether the expression is blocked by a metavariable, binder, dependent argument, or missing congruence theorem.
6. Determine whether the desired result is definitional (`rfl`/`dsimp`) or theorem-based (`simp`/`rw`).

Tracing option names are version-sensitive; consult the tactic reference for the exact release rather than copying a tracing option from a different Lean version.

## 24.12 Performance and abstraction

A large simp set can make apparently tiny proof steps expensive. Repeated simplification inside recursive tactics can multiply the cost. Avoid using `simp_all` reflexively in every branch of a large induction, and avoid broad unfolding that exposes implementation details of abstractions.

A well-designed API supplies a small number of stable `[simp]` theorems that describe the intended computational interface. Users should not need to unfold internal representation merely to normalize routine expressions.

## 24.13 Experiments

1. Compare `rw [Nat.add_comm]` with `simp [Nat.add_comm]` on a goal with several occurrences.
2. Replace `simp` by `simp only [Nat.add_zero]` and see which parts of a goal remain.
3. Try `simp_all` on a context where one hypothesis simplifies another.
4. Use `dsimp` and `simp` on an expression whose reduction requires a theorem.
5. Define a deliberately badly oriented simp lemma in a scratch file and observe why rewrite orientation matters. Do not import it into a shared project.

## Further reading

- [Lean Reference: The Simplifier](https://lean-lang.org/doc/reference/latest/The-Simplifier/)
- [Rewrite Rules](https://lean-lang.org/doc/reference/latest/The-Simplifier/Rewrite-Rules/)
- [Simp Sets](https://lean-lang.org/doc/reference/latest/The-Simplifier/Simp-sets/)
- [Simplification versus Rewriting](https://lean-lang.org/doc/reference/latest/The-Simplifier/Simplification-vs-Rewriting/)
- [Lean source, pinned to v4.37.1](https://github.com/leanprover/lean4/tree/v4.37.1)
