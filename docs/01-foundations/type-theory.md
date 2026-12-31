# 1. Type theory and the shape of Lean's core

## 1.1 Judgments, not just syntax

The central judgment of a typed language is typically written

\[
\Gamma \vdash t : A,
\]

meaning that in context \(\Gamma\), term \(t\) has type \(A\). A context is a sequence of assumptions or variable declarations. In dependent type theory, later types may refer to earlier variables, so a context is ordered and substitution must respect dependencies.

A second judgment is conversion (definitional equality):

\[
\Gamma \vdash A \equiv B.
\]

Conversion permits a term checked against one type to be used at a definitionally equal type. This is not an ordinary proposition that the user must prove. It is part of the type-checking relation.

This distinction already predicts much of Lean's architecture. The kernel must decide whether a proposed expression is well typed and whether relevant types are definitionally equal. The elaborator has a different task: it guesses omitted terms, solves constraints, and produces an expression for the kernel to check.

## 1.2 The dependent function type

The dependent function type is usually written \(\Pi (x : A), B(x)\). It is both a generalization of an ordinary function type and the type of universal quantification.

```lean
universe u

variable {A : Type u}
variable (B : A → Type u)

#check (fun (x : A) => x)       -- identity function
#check (∀ x : A, B x)           -- dependent function type
#check (A → A)                  -- non-dependent function type
```

The notation `A → C` abbreviates a non-dependent function type, equivalent to `∀ (_ : A), C`. A term of a Pi type is introduced by a lambda and eliminated by application. In the dependent case, the result type records which argument was supplied.

The Curry–Howard correspondence is visible here, but should not be oversimplified. A proposition is a type in `Prop`; a proof is a term inhabiting it. Not every type is a proposition, and not every function is a proof.

## 1.3 Dependent pairs

The dependent pair type \(\Sigma (x : A), B(x)\) packages a witness `x` with a value of type `B x`. In Lean, `Sigma` is computational: the first and second components are data. By contrast, `Exists` lives in `Prop` and is intended as a logical assertion.

```lean
universe u v

variable {A : Type u}
variable (B : A → Type v)

#check Sigma B
#check Exists
```

A useful practical distinction is:

- use `Sigma` when a witness must be available as data;
- use `Exists` when the witness is only part of a proposition.

The same distinction appears in `Prod` versus `And`, and in `Subtype` versus `Exists`.

## 1.4 Inductive types and eliminators

An inductive type is introduced by constructors. Its elimination principle is not an unrelated theorem: it is the structural recursion/induction principle generated from the declaration.

For example, the constructors of natural numbers are `Nat.zero` and `Nat.succ`. The recursor expresses primitive recursion. Informally, to define a value for every natural number, supply a base value and a step that knows the result at the predecessor.

The kernel does not need a special proof-language rule for each surface `induction` tactic. The tactic builds an application of an eliminator; the resulting term is checked like any other term.

## 1.5 Computation and conversion

The most important computation principles include beta reduction (applying a lambda), zeta reduction (unfolding a local `let`), iota reduction (reducing a match/recursor on a constructor), and delta reduction (unfolding a transparent definition). Lean's conversion algorithm combines such reductions under a controlled strategy; it is not simply “normalize both terms completely and compare strings.”

For example:

```lean
def double (n : Nat) : Nat := n + n

example : double 3 = 6 := by
  rfl
```

This works because the kernel can reduce the left-hand side sufficiently to recognize the equality. The exact performance of reduction is an implementation issue; the fact that a conversion check is allowed is a type-theoretic issue.

## 1.6 Lean is related to CIC, not a slogan

It is common to describe Lean as “CIC with extensions.” This is a useful orientation, not a full formal specification. Lean has particular choices about universe levels, `Prop`, proof irrelevance, inductive declarations, quotient types, and computation. When studying a metatheoretic property, specify which calculus and which version is under discussion.

The kernel language is smaller than Lean's surface language. Features such as implicit arguments, notation, tactics, and much of pattern matching are elaborated into core expressions and declarations.

## 1.7 Questions to keep asking

For every construct, ask:

1. Is this a primitive form in `Expr`, or surface syntax?
2. Does it introduce a declaration, produce a term, or execute a command?
3. Which information is inferred by elaboration?
4. Which reduction or conversion rule makes it type-check?
5. What exactly does the kernel validate?

These questions form the methodological backbone of the book.

## Further reading

- [The Lean Language Reference — Type System](https://lean-lang.org/doc/reference/latest/)
- [The Lean 4 theorem prover and programming language](https://lean-lang.org/papers/lean4.pdf)
- [Core expressions and external-kernel format](https://lean-lang.org/doc/reference/latest/External-Kernels/)
