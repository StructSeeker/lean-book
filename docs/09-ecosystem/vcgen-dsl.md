# 38. Verification-condition generation and embedded DSLs

Lean's metaprogramming facilities make it possible to build domain-specific languages (DSLs), generate declarations, and connect program analysis to theorem proving. One especially useful architecture is verification-condition generation: translate a program and its specification into logical obligations, then ask Lean to check proofs of those obligations.

This chapter develops the architecture from first principles. It does not assume that every program verification task should be implemented as a tactic. The key design choice is where to place the semantic boundary between the object language, its interpreter or compiler, and the logic used to state correctness.

## 38.1 What is a DSL?

A domain-specific language is a language designed for a restricted class of problems. Examples include:

- arithmetic expressions;
- regular expressions;
- database queries;
- hardware descriptions;
- state-transition systems;
- imperative commands with assertions;
- symbolic formulas for optimization.

A DSL can be implemented as:

1. an **embedded DSL**, represented using Lean types and functions;
2. a **syntax extension**, using Lean's parser and macros;
3. a **deep embedding**, where syntax is represented as an inductive datatype and interpreted or compiled;
4. a **shallow embedding**, where DSL constructs directly denote Lean objects with the desired semantics.

These strategies can be combined. A custom syntax may elaborate into a deep syntax tree, which is then interpreted or verified using Lean theorems.

## 38.2 Shallow versus deep embeddings

A shallow arithmetic DSL might simply reuse Lean's natural numbers and operations:

```lean
def square (n : Nat) : Nat := n * n
```

There is no separate syntax tree for multiplication. Lean's own expressions are the representation.

A deep embedding makes the object language explicit:

```lean
inductive Arith where
  | lit : Nat → Arith
  | add : Arith → Arith → Arith
  | mul : Arith → Arith → Arith
  deriving Repr

 def Arith.eval : Arith → Nat
  | .lit n => n
  | .add a b => a.eval + b.eval
  | .mul a b => a.eval * b.eval
```

The deep embedding can be inspected, transformed, optimized, serialized, or interpreted in multiple ways. The cost is that one must define and reason about its semantics explicitly.

## 38.3 Denotational semantics for an object language

For an arithmetic expression, the evaluator defines its meaning:

\[
\llbracket e \rrbracket : \mathbb{N}.
\]

In Lean, `Arith.eval` is a function from syntax to values. The central correctness theorem for a compiler or optimizer is usually a semantic preservation statement:

```lean
theorem optimize_correct (e : Arith) :
    (optimize e).eval = e.eval := by
  -- proof by induction on e, using optimizer-specific lemmas
  sorry
```

The `sorry` is a placeholder indicating the proof obligation; it is not a completed verification. The theorem says that optimization preserves the denotation. It does not merely say that the optimized syntax is well-formed.

A DSL should have a clear semantics before one writes sophisticated tactics for it. Otherwise the automation may prove properties of an accidental or incomplete interpreter.

## 38.4 Hoare logic and verification conditions

For an imperative language, a common specification form is a Hoare triple:

\[
\{P\}\ c\ \{Q\}
\]

meaning: if precondition \(P\) holds before command \(c\), and execution terminates according to the chosen semantics, then postcondition \(Q\) holds afterward.

A weakest-precondition transformer computes the condition that must hold before a command to ensure a postcondition afterward:

\[
wp(c,Q).
\]

For assignment `x := e`, the usual rule is substitution:

\[
wp(x := e,Q) = Q[e/x].
\]

For sequential composition:

\[
wp(c_1;c_2,Q) = wp(c_1,wp(c_2,Q)).
\]

For a conditional:

\[
wp(\text{if } b \text{ then } c_1 \text{ else } c_2,Q)
= (b \to wp(c_1,Q)) \land (\neg b \to wp(c_2,Q)).
\]

A VC generator translates a program and desired postcondition into a proposition. The theorem prover then checks a proof of that proposition. The generator may be complicated, but its soundness theorem should establish that generated obligations imply the semantic correctness property.

## 38.5 A small command language

A simple imperative syntax can be represented as:

```lean
inductive Cmd where
  | skip
  | assign (name : String) (value : Nat)
  | seq (first second : Cmd)
  | assert (condition : Bool)
  deriving Repr
```

This language is intentionally tiny: it has no loops, procedures, or nondeterminism. A state can be represented by a function from variable names to natural numbers:

```lean
def State := String → Nat
```

The semantics of assignment updates the state function. The semantics of sequencing composes state transformations. An assertion either succeeds or fails, depending on the chosen semantics.

There are multiple reasonable semantic models:

- a partial evaluator that returns `Option State`;
- a relation `Exec : Cmd → State → State → Prop`;
- a fuel-bounded evaluator for potentially nonterminating commands;
- a small-step transition relation.

The choice matters. A total evaluator that silently returns a default state on failure can make verification theorems meaningless. Model failure and divergence explicitly.

## 38.6 Soundness of VC generation

Suppose a command semantics is given by a relation:

\[
Exec(c,s,s').
\]

A Hoare triple can be defined as:

\[
Hoare(P,c,Q) := \forall s\ s',\ P(s) \to Exec(c,s,s') \to Q(s').
\]

A weakest-precondition function `wp : Cmd → (State → Prop) → State → Prop` should satisfy a soundness theorem of the shape:

\[
wp(c,Q)(s) \to (\forall s', Exec(c,s,s') \to Q(s')).
\]

The exact theorem depends on whether the language is deterministic, terminating, or allows stuck states. State these assumptions in the semantics, not merely in prose around the tactic.

A verified VC generator can be implemented in two broad ways:

1. generate a proposition and a proof term whose construction is justified by a correctness theorem;
2. generate a certificate checked by a small, independently specified checker.

The second architecture can keep the trusted checker small, but only if the certificate checker itself is sound and its inputs are validated.

## 38.7 Syntax and elaboration

A user-facing DSL can introduce syntax such as:

```lean
-- Illustrative syntax only; parser/elaborator declarations omitted.
program
  x := 4;
  assert x = 4
```

A macro can translate surface syntax into a deep AST. A command elaborator can inspect the AST, generate definitions, and create theorem obligations. A term elaborator can elaborate an expression in an expected type. A tactic can solve a goal after the VC has been generated.

Do not use macros for tasks that require semantic information unavailable at syntax-expansion time. Macros transform syntax; elaborators resolve names, infer types, and access the environment. Tactics operate on proof goals. Commands can add declarations and modify the environment.

## 38.8 Reflection and proof certificates

Reflection moves computation from the meta-level into a representation that can be reasoned about inside Lean. A typical architecture is:

1. reify a goal into a syntax tree;
2. compute a normalized form or certificate;
3. prove that the checker accepts the certificate only when the original proposition holds;
4. run the checker and use its proof to close the goal.

This architecture is preferable to trusting an external solver's “yes” answer. The external solver can propose a certificate, while a small Lean checker validates it.

For example, a solver for linear arithmetic may produce a combination of input inequalities. The proof checker verifies that the combination is valid and that the resulting contradiction follows. The expensive search can be untrusted; the certificate checker is part of the trusted proof path.

## 38.9 Object-language binding and capture

A deep embedding that includes variables must choose a representation for binding. Common choices include:

- named variables with explicit freshness conditions;
- de Bruijn indices;
- locally nameless representations;
- higher-order abstract syntax;
- intrinsically scoped syntax indexed by contexts.

The choice affects substitution, alpha-equivalence, weakening, and the complexity of semantic preservation proofs. A DSL that starts with arithmetic expressions can avoid binders, but adding `let`, lambda abstractions, or quantifiers makes binding design central.

Lean's own syntax and `Expr` representation provide useful examples, but an object language should not blindly reuse Lean's internal AST unless it intends to model Lean itself.

## 38.10 A recommended architecture

For a serious verified DSL, separate the components:

1. **Surface syntax:** parser and notation.
2. **Core AST:** a small, explicit object language.
3. **Static semantics:** typing, scoping, and well-formedness judgments.
4. **Dynamic semantics:** evaluator or operational relation.
5. **Specification language:** preconditions, postconditions, invariants.
6. **VC generator:** transforms program/specification into propositions or certificates.
7. **Checker:** proves generated obligations soundly.
8. **Automation:** discharges routine arithmetic and rewriting subgoals.
9. **Compiler/interpreter:** executes the program, with a semantic-preservation theorem connecting it to the model.

This separation makes it possible to replace the parser, solver, or compiler without changing the foundational semantics.

## 38.11 Exercises

1. Extend `Arith` with subtraction. Decide whether subtraction is truncated natural subtraction or integer subtraction and explain the consequences.
2. Define an optimizer that folds literal additions. Prove semantic preservation.
3. Define a state semantics for assignment and sequencing. State and prove the assignment weakest-precondition rule.
4. Add conditionals and derive their weakest-precondition rule.
5. Explain why a VC generator that omits a possible runtime failure is unsound for a language with partial operations.
6. Compare a proof-producing tactic with a tactic that calls an external solver and trusts its Boolean result.
7. Add variable binding to the DSL and compare named variables with de Bruijn indices.

## Further reading

- [Lean Reference: Syntax and Macros](https://lean-lang.org/doc/reference/latest/Notations-and-Macros/)
- [Lean Reference: Elaboration](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/)
- [Lean 4 metaprogramming book](https://leanprover.github.io/lean4-metaprogramming-book/)
- [Software Foundations: Hoare Logic](https://softwarefoundations.cis.upenn.edu/plf-current/Hoare.html)
- [Verified Software Toolchain and separation logic resources](https://vst.cs.princeton.edu/)
