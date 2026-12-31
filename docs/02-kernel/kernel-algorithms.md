# 8. Kernel algorithms: type inference, conversion, and validation

> **Edition status:** Substantive chapter added in 0.2.0.  
> **Baseline:** Lean 4.37.1. The mathematical account is intended to be stable; implementation observations are version-scoped.

## 8.1 The question the kernel answers

The kernel is not asked to understand all of Lean. It is asked a much narrower question:

> Given a core expression, a type, and the declarations already admitted to the environment, does the expression inhabit that type according to Lean's core theory?

This question is deliberately downstream of parsing, notation, macro expansion, name resolution, implicit-argument insertion, typeclass search, coercion insertion, and tactic execution. Those activities may be complicated, heuristic, extensible, or search-oriented. The kernel receives the result of that work in a small core language and checks it.

Two operations are central:

1. **Type inference/checking:** establish a judgment of the form
   \[
   \Gamma \vdash e : A.
   \]
2. **Definitional equality (conversion):** decide, according to the kernel's conversion rules, whether two types can be treated as the same:
   \[
   \Gamma \vdash A \equiv B.
   \]

The second operation is needed by the first. For example, an application is valid only if its argument's inferred type is definitionally equal to the function's domain type. Lean's kernel therefore does not consist of a type checker plus a completely unrelated equality checker: conversion is an essential subroutine of typing.

The official reference describes the kernel as a small type checker for core type theory. It explicitly excludes unification and syntactic termination checking from the kernel's responsibilities. See [Elaboration and Compilation — The Kernel](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/).

## 8.2 The inputs are contextual, not isolated trees

A kernel expression cannot always be understood by looking at its tree alone. Its interpretation depends on several surrounding objects:

| Object | What it contributes |
|---|---|
| `Expr` | The term or type being checked. |
| `Level` | Universe-level expressions attached to sorts and polymorphic constants. |
| `LocalContext` | The declarations corresponding to free local variables. |
| `Environment` | Global constants, inductive declarations, constructors, recursors, and their types. |
| Transparency/checking mode | The permitted unfolding behavior for definitions in the relevant operation. |

The kernel's input is not an arbitrary elaborator state. In particular, unresolved expression metavariables are not valid final kernel terms. A term containing an `Expr.mvar` represents unfinished elaboration work; the elaborator must resolve it before a declaration can be accepted as an ordinary checked declaration.

Free variables and bound variables are also different. A bound variable is represented with an index relative to enclosing binders. A free variable is an identifier whose declaration is found in the local context. The latter is useful while checking a binder body, but it is not a globally meaningful name.

## 8.3 A schematic account of type inference

The following is a conceptual account of the main cases. It is not a transcription of Lean's C++ implementation, and it intentionally omits caching, diagnostics, implementation-specific fast paths, and some primitive cases.

### Sorts

A sort is classified by its universe level. In Lean's notation, `Prop` is `Sort 0`, while `Type u` is `Sort (u + 1)`. The sort former itself lives one universe level higher:

\[
\frac{\ }{\Gamma \vdash \mathrm{Sort}(u) : \mathrm{Sort}(\mathrm{succ}(u))}.
\]

`Prop` has special formation behavior as an impredicative universe of propositions. Do not infer the sort of every dependent function type by applying the ordinary `max` rule without accounting for this special case; see [Universes, `Prop`, and proof irrelevance](../01-foundations/universes-prop.md).

### Constants

For a constant `c` with universe parameters \(\bar u\), the checker looks up `c` in the environment, checks that the universe instantiation has the right shape, and instantiates the declaration's type at those levels.

A constant expression is therefore not just a string name. Its identity is a resolved global name, and its universe arguments are part of the expression.

### Local variables

A free variable is looked up in the local context. Its type is the type recorded by its local declaration. A bound variable is interpreted through the binder stack and must not escape its scope.

### Function application

Suppose the expression is `f a`.

1. Infer the type of `f`.
2. Reduce that type at the head until its function shape is exposed.
3. Require a dependent function type, written `∀ x : A, B`.
4. Check `a` against `A`.
5. Return `B` with `a` substituted for `x`.

The fifth step matters: Lean's functions are dependent. The codomain may mention the argument, so the result type is not generally a constant codomain.

In pseudocode:

```text
infer (f a):
    T ← infer f
    T ← whnf T
    match T with
    | forallE x A B =>
        check a A
        return instantiate(B, a)
    | _ =>
        reject: function position does not have a Pi type
```

This is a schematic explanation, not Lean source code.

### Lambda abstraction

To infer the type of `fun x : A => body`, the checker first validates that `A` is a type, extends the local context with `x : A`, and infers the body's type `B`. The result is the dependent function type `∀ x : A, B`.

The binder is not merely a pretty-printed variable name. The core representation records binding structure so substitution and alpha-equivalence can be handled without relying on source-level names.

### Dependent function types

For `∀ x : A, B`, the checker validates that `A` and `B` are types in their respective contexts. The sort of the resulting Pi type is determined by Lean's universe rules, including the impredicative behavior of `Prop`.

This case is one reason a simple “functions are arrows” account is inadequate. In general, `B` may depend on `x`; ordinary function types are the special case in which it does not.

### Let expressions

A `let` expression carries a declared type, a value, and a body. The checker validates the declared type and value, extends the local context with the let-bound declaration, and checks the body in that extended context. The let-bound value may be unfolded by zeta reduction.

### Projections and literals

Structure projections are represented explicitly in core expressions. A projection is checked against the relevant structure declaration and its parameters. Literals also have dedicated core representations and are assigned the corresponding primitive type; they are not necessarily represented as a long constructor application during checking.

### What the kernel rejects

A final checked declaration cannot contain an unresolved elaborator metavariable. Nor can a dangling bound variable be accepted as though it were a local variable. The distinction is important for metaprogrammers: the fact that a value has Lean's programming-language type `Expr` does not establish that it is a well-typed kernel expression.

## 8.4 Checking against an expected type

Type inference computes a type from an expression. Checking compares an expression against a type already supplied by the surrounding context.

A standard account of checking is:

1. infer the expression's type;
2. compare the inferred type and expected type by kernel conversion;
3. accept exactly when the conversion check succeeds.

The implementation may share work between inference and checking and may use specialized paths. The conceptual distinction remains useful.

This is also the point at which definitional equality becomes operationally important. An argument whose inferred type is not syntactically identical to a parameter type may still be accepted if the two types are definitionally equal.

## 8.5 Weak-head reduction: expose what the next rule needs

A naive checker could fully normalize every type before comparing it. That would often do far more work than necessary.

Instead, many type-checking decisions need only the *head* of an expression. Weak-head reduction (WHNF) unfolds or computes enough to reveal the outermost constructor, without recursively normalizing every subexpression.

For example, if the checker must know whether a function's type is a Pi type, it need not normalize every argument appearing inside that Pi type. It needs only to expose the outermost Pi constructor.

Keep these concepts separate:

- **WHNF:** reduce enough to expose the head form.
- **Normalization:** reduce recursively throughout a term according to a chosen strategy.
- **Definitional equality:** compare terms according to conversion, possibly reducing them as needed.
- **Theorem-driven simplification:** apply a selected set of propositional rewrite rules; this is not kernel conversion.

The metaprogramming API exposes reduction operations, but their exact behavior depends on transparency mode and API choice. A metaprogram should not treat every function named `reduce` as the same operation.

## 8.6 Definitional equality is an algorithmic relation, not textual identity

The central purpose of conversion is to identify terms that the core theory regards as computationally or definitionally the same. The familiar reduction families include:

- **Beta reduction:** applying a lambda substitutes its argument into the body.
- **Zeta reduction:** unfolding a local `let`.
- **Delta reduction:** unfolding a definition when allowed by the relevant transparency policy.
- **Iota reduction:** reducing a recursor when its major premise is a constructor.
- **Projection reduction:** reducing a projection from a known constructor.
- **Eta behavior:** Lean's core theory includes definitional eta equality for functions and products.
- **Primitive computation:** selected primitive forms, including supported literal computation, have kernel rules.
- **Quotient computation and proof irrelevance:** Lean's core theory includes additional rules beyond the unextended Calculus of Constructions.

These rules are not an instruction to fully normalize both terms before comparing them. A conversion procedure can compare structure, expose head constructors on demand, and stop once equality is established or a mismatch is found.

For the baseline, consult the [official kernel description](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/) and the type-checker implementation in the Lean 4.37.1 source tree.

## 8.7 Proof irrelevance is part of conversion, not an ordinary rewrite lemma

Lean's theory treats proofs of the same proposition as definitionally irrelevant. This is a special feature of the core theory, not a theorem that must be found by the simplifier.

If `P : Prop` and `p q : P`, the kernel's proof-irrelevance rule permits them to be treated as definitionally equal. This does **not** mean the proposition `P` is true, nor that proofs of different propositions are interchangeable. It means that when both terms inhabit the same proposition, their proof objects do not distinguish them for definitional equality.

The rule simplifies equality reasoning for structures with proof-valued fields. It does not remove the large-elimination restriction for propositions: a proof of an existential proposition is not generally a computational witness that can be extracted into `Type`.

See [Universes, `Prop`, and proof irrelevance](../01-foundations/universes-prop.md) and [Inductive families, equality, and quotients](../01-foundations/inductives-equality.md).

## 8.8 The kernel's conversion checker is not the elaborator's unifier

This is one of the most consequential architectural distinctions in Lean.

| Kernel conversion | Elaboration-time unification |
|---|---|
| Compares completed core expressions. | Attempts to solve equations involving unknowns. |
| Does not assign ordinary term metavariables. | May assign term and universe metavariables. |
| Validates a type-theoretic conversion claim. | Coordinates conversion with elaboration constraints. |
| Has no need to interpret surface notation. | Works with terms created from surface syntax and expected types. |

The elaborator may call definitional-equality procedures while solving constraints, and those procedures may be allowed to assign metavariables. That does not turn the kernel into a unifier. The kernel validates the completed term after the elaboration problem has been solved.

See [Metavariables and unification](../03-frontend/metavariables-unification.md).

## 8.9 Inductive declarations are validated as declarations

Checking an inductive type is more than checking a constructor expression. The kernel validates the declaration's shape and the conditions under which its generated recursors are sound. These checks include universe and parameter consistency and positivity conditions on recursive occurrences.

The recursors then provide the core eliminators used by ordinary pattern matching and induction. The kernel does not need a high-level pattern-matching language as a primitive.

A key design principle follows:

> Surface recursion and pattern matching are convenient programs; recursors are the core logical interface.

The elaborator translates accepted source definitions into recursor-based core declarations or into other explicitly supported forms. The kernel checks the result. For the exact pipeline, see [The processing pipeline](../03-frontend/pipeline.md) and the official [inductive type reference](https://lean-lang.org/doc/reference/latest/The-Type-System/Inductive-Types/).

## 8.10 Why this is efficient enough to use

A production checker must do more than implement the rules correctly. It must make repeated checking feasible for large developments.

The implementation uses engineering techniques such as sharing and caching, avoids needless full normalization, and has specialized paths for common expression forms. These optimizations are not extra logical axioms. They are implementation strategies that must preserve the specified checking result.

A useful performance diagnosis asks:

1. Is the expression large because elaboration generated a huge term?
2. Is conversion repeatedly unfolding a definition that should be opaque or abstract?
3. Is a proof relying on expensive computation during kernel reduction?
4. Is repeated type inference or conversion doing work that could be shared?
5. Is the expensive operation actually elaboration-time unification rather than kernel checking?

A tactic can be slow even if the final kernel check is cheap. Conversely, a compact proof term can be expensive to check if its conversion behavior forces substantial computation.

## 8.11 Reading the implementation

For Lean 4.37.1, begin with the pinned source tree and inspect these areas:

| Area | Source landmark | Question to ask |
|---|---|---|
| Expression representation | `src/kernel/expr.h`, `src/lean/Lean/Expr.lean` | What are the constructors and binder conventions? |
| Universe levels | `src/kernel/level.h` and corresponding Lean API | How are level expressions represented and compared? |
| Type checking | `src/kernel/type_checker.cpp` | How are types inferred and conversion checks dispatched? |
| Environment insertion | `src/kernel/environment.cpp` | Where are declarations checked before admission? |
| Inductive validation | `src/kernel/inductive.cpp` | Which declaration conditions are enforced? |
| Metaprogramming API | `src/lean/Lean/Meta/` | Which operations are exposed to elaborators and tactics? |

Use the **v4.37.1 tag**, not `master`, when making edition-specific claims. Internal function names and file organization may change in later releases.

## 8.12 Experiments

The following are source-inspection exercises. They are written to be small and should be checked with the book's pinned toolchain before being used in a publication build.

```lean
import Lean

def twice (n : Nat) : Nat := n + n

#check twice
#print twice

set_option pp.all true in
#check (fun (n : Nat) => twice n)

#reduce twice 4
#eval twice 4
```

Questions:

1. Which expression does the pretty-printer show for `twice`?
2. Which operation is responsible for the result of `#reduce`?
3. Why should `#eval` not be used as evidence that the kernel's conversion checker follows exactly the same execution path?
4. Which part of the declaration is checked by the kernel?

A second experiment contrasts a definitional equality with a theorem-driven rewrite:

```lean
def aliasNat : Type := Nat

example (n : aliasNat) : aliasNat := n

theorem aliasNat_eq : aliasNat = Nat := rfl
```

The first declaration uses definitional unfolding of the type alias. The theorem records a propositional equality as a declaration; it is not needed to make the alias definitionally equal to `Nat`.

## 8.13 Summary

The kernel is small in *language*, not necessarily trivial in *implementation*. It must validate dependent typing, universes, inductive declarations, conversion, and Lean-specific logical features. Its narrowness is what allows the frontend to be expressive and extensible without moving all of that complexity into the trusted logical checker.

The key boundaries to retain are:

- `Expr` is not automatically a well-typed term.
- Type inference and conversion are mutually supporting kernel operations.
- WHNF is not full normalization.
- Conversion is not simplification.
- Conversion is not elaborator unification.
- Surface recursion is translated before kernel validation.
- A kernel-accepted theorem is relative to the axioms and declarations in its environment.

## Further reading

- [Lean Language Reference: Elaboration and Compilation](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/)
- [Lean Language Reference: Inductive Types](https://lean-lang.org/doc/reference/latest/The-Type-System/Inductive-Types/)
- [Lean Language Reference: External Kernels](https://lean-lang.org/doc/reference/latest/External-Kernels/)
- [Lean 4 source repository](https://github.com/leanprover/lean4/tree/v4.37.1)
- [Environment and trust boundary](environment-trust.md)
- [Metavariables and unification](../03-frontend/metavariables-unification.md)
