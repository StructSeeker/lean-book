# Pattern-match compilation and dependent elimination

> **Edition status:** Substantive chapter added in 0.3.0.  
> **Baseline:** Lean 4.37.1.

## 1. Why pattern matching is a frontend feature

Pattern matching is a compact notation for defining functions and proving theorems by cases. The kernel does not need to understand every equation-clause arrangement, nested pattern, wildcard, or user-defined match pattern. It needs a term built from the core language and the recursors of inductive types.

Lean's **equation compiler** translates high-level equations into applications of recursors and auxiliary matcher functions. Its output is checked by the kernel; the equation compiler itself is not part of the trusted kernel. This is a central trust-boundary example: the frontend can be complex, while the kernel independently verifies the resulting term.

See [Induction and Recursion](https://lean-lang.org/theorem_proving_in_lean4/Induction-and-Recursion/) and the [official reference's elaboration account](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/).

## 2. The equation-clause model

A typical definition has parameters, arguments to be matched, a result type, and a sequence of equation clauses:

```lean
def describe : Color → String
  | .red   => "red"
  | .green => "green"
  | .blue  => "blue"
```

The equations describe the result for each constructor. The compiler interprets the patterns, builds the necessary case split, and arranges the branch bodies into the minor premises expected by the relevant recursor.

A multi-argument definition can match on several arguments. Nested patterns can induce nested case splits. The equation compiler must also handle variable patterns, wildcards, overlapping patterns, and patterns that are normalized before comparison.

## 3. Pattern interpretation precedes the case split

A pattern is not necessarily a direct kernel constructor application. It may be:
- a variable that binds the matched value;
- a wildcard that ignores it;
- a constructor with subpatterns;
- an inaccessible pattern that records an expression forced by typing;
- a pattern recognized through a declaration marked with `@[match_pattern]`.

Constructor patterns induce case splits. Variables bind fields exposed by the constructor. Inaccessible patterns do not create an additional runtime test; they record information that follows from the dependent typing constraints.

Do not confuse inaccessible patterns with guards. A guard is a logical or computational condition that must be tested; an inaccessible pattern expresses a value determined by the types and the other matched information.

## 4. Nested matches become nested eliminators

For a simple recursive syntax tree:

```lean
inductive Expr where
  | lit : Nat → Expr
  | add : Expr → Expr → Expr

def eval : Expr → Nat
  | .lit n => n
  | .add left right => eval left + eval right
```

The source has two clauses. At the core level, this becomes an elimination on `Expr`, with one minor premise for `lit` and one for `add`. The recursive calls are justified by the recursive structure exposed by the `add` constructor.

A more complicated source definition may require several nested matches. The equation compiler generates helper matcher functions to keep the elaborated declaration manageable. These helpers are frontend artifacts; the logical content is still a composition of recursors and ordinary functions.

## 5. Dependent pattern matching refines indices

Pattern matching becomes more subtle when the type of the scrutinee carries an index.

Using vectors:

```lean
inductive Vec (α : Type u) : Nat → Type u where
  | nil : Vec α 0
  | cons : {n : Nat} → α → Vec α n → Vec α (n + 1)
```

A function that accepts a nonempty vector can return its first element:

```lean
def head {α : Type u} {n : Nat} : Vec α (n + 1) → α
  | .cons x _ => x
```

There is only one possible constructor for a `Vec α (n + 1)`: `cons`. The `nil` constructor has index `0`, which cannot unify with `n + 1`. The type index rules out the other case.

The branch is not merely selected by inspecting runtime data. The type checker uses the constructor's result type to refine the indices and local equalities available in the branch.

## 6. Motives explain dependent matches

A dependent elimination is best understood through its motive.

For a general match on `x : T`, the branch results must inhabit a family `P x`. A constructor branch supplies a branch term of type `P (constructor ...)`. The recursor combines these cases into a result of type `P x`.

The equation compiler infers a motive where possible. In difficult cases, an explicit `motive := ...` annotation or a more carefully shaped surrounding function type can guide elaboration.

The central debugging question is:

> What does the result type need to depend on, and which constructor equalities are available in each branch?

Once that question is answered, many dependent-match errors become ordinary type mismatches.

## 7. The convoy pattern

A common dependent elimination issue arises when a value depends on the discriminant being matched. If the discriminant changes in a branch, the dependent data may need to be transported or abstracted so that it remains well-typed.

The **convoy pattern** carries the relevant value and its dependencies together. Rather than matching only on a component while leaving a dependent expression outside, the term is restructured so the branch receives enough information to type-check its result.

In practice, a good workflow is:

1. write down the type of the scrutinee;
2. write down the type of every value depending on it;
3. inspect the constructor result type in the branch;
4. determine which equalities are available;
5. generalize dependent variables or make the motive explicit if required.

## 8. `match h : e with` records an equation

Lean supports matches that name the equation relating the original scrutinee to the branch pattern:

```lean
match h : xs with
| .nil => ...
| .cons x tail => ...
```

The equation hypothesis can be useful when branch reasoning needs an explicit equality between the original value and the constructor form. It is often clearer than manually reconstructing such an equality later.

This mechanism is especially useful in proofs involving indexed families, where the constructor choice refines indices and the surrounding context may need the refinement in an explicit form.

## 9. Generalizing dependent variables

In ordinary term elaboration, a `match` does not always generalize all variables whose types depend on the discriminant. The `generalizing := true` option exists for cases where that generalization is needed.

Conceptually, generalization moves dependent information into the motive so that the match can refine it in each branch. This is related to, but not identical with, the tactic idiom `induction x generalizing y`.

Before enabling generalization, inspect whether the result type actually needs to depend on the constructor-refined index. An explicit and minimal motive is often easier to understand than broad generalization of an entire local context.

## 10. Overlapping clauses and order

Pattern clauses can overlap. Lean's equation compiler checks coverage and interprets clauses according to the documented pattern rules; wildcards and variable patterns can make a later clause unreachable.

A definition that compiles is not automatically a definition whose clause order expresses the intended specification. Review:
- whether all constructors are covered;
- whether a wildcard makes later clauses redundant;
- whether a pattern is a constructor pattern or a normalized match pattern;
- whether an inaccessible expression is genuinely forced by the type;
- whether a branch condition belongs in the pattern or in an `if`/guard.

Use exhaustiveness and unreachable-pattern diagnostics as design feedback rather than silencing them reflexively.

## 11. Inspecting the result

The following commands help reveal what the frontend generated:

```lean
#print eval
#check eval
set_option pp.all true in
#check eval
```

For source equations, inspect the equation theorems offered by name completion and `#print`. Their precise names depend on the declaration and compiler output; the book deliberately avoids hard-coding a fragile suffix.

The `pp.match` option can display match expressions in a way that helps inspect the result of elaboration. Consult the pinned version's reference for its exact behavior.

## 12. The trust argument

The equation compiler may perform substantial transformations:
- reorder or nest case splits;
- create matcher helper declarations;
- insert equality transport;
- instantiate implicit parameters;
- infer motives;
- build recursor applications.

The kernel does not trust the compiler's claim that the resulting program is valid. It checks the term against its type. The equation compiler can therefore be extended and improved without making every transformation a new kernel rule.

The separate question of whether a transformation preserves the *intended equations* is addressed by the generated equational theorems and by tests of the compiler. Kernel checking establishes well-typedness of the generated declaration; it does not prove that the compiler author implemented the user's intended algorithm.

## 13. Exercises

1. Define a function on `Color` by equation clauses. Inspect its printed body.
2. Define a recursive function on `Expr`; identify the constructor field that supplies each recursive hypothesis.
3. Define `head` for `Vec α (n + 1)` and explain why there is no `nil` branch.
4. Write a function or theorem using `match h : ...` and inspect the branch equality.
5. Construct a dependent match that needs an explicit motive or generalization; explain which dependency was previously missing.

## Further reading

- [Theorem Proving in Lean 4: Pattern Matching](https://lean-lang.org/theorem_proving_in_lean4/Induction-and-Recursion/)
- [Lean Language Reference: Elaboration and Compilation](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/)
- [Lean Language Reference: Recursive Definitions](https://lean-lang.org/doc/reference/latest/Definitions/Recursive-Definitions/)
- [Recursors and induction principles](recursors-induction.md)
