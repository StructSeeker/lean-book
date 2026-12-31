# 15. Definitions, equations, and recursion

> **Edition status:** Expanded in 0.3.0.  
> **Baseline:** Lean 4.37.1.

## 15.1 Declarations are not all interchangeable

Lean has several declaration forms with different intended roles:

- `def` introduces a definition;
- `theorem` and `lemma` introduce proof declarations;
- `opaque` introduces a constant whose implementation is not available for ordinary unfolding;
- `abbrev` introduces a definition intended to be reducible;
- `axiom` introduces an assumption without a proof body;
- `inductive` and `structure` introduce types and constructors with generated elimination/projection infrastructure.

These forms may all add names to the environment, but their reducibility, compilation behavior, and role in the logical foundation differ. A declaration command is frontend behavior; the kernel validates the resulting declaration.

A top-level command can generate more than one environment entry. For instance, an inductive declaration generates constructors and recursors, while a recursive function may generate matcher helpers and equation theorems.

## 15.2 The declaration pipeline

A useful high-level view is:

```text
source command
    ↓
parse and macro-expand syntax
    ↓
command elaboration
    ↓
elaborate binders, types, terms, instances, and universe levels
    ↓
compile patterns and recursion
    ↓
construct one or more declarations
    ↓
kernel validation and environment insertion
```

This is a conceptual pipeline. Lean processes commands incrementally, and elaboration stages can interleave. The important distinction is that surface-language decisions are performed before a final core declaration is admitted to the environment.

## 15.3 Pattern matching is compiled

A source definition can use equations and patterns. The kernel core language does not need the full surface equation syntax. The equation compiler interprets the patterns, generates case splits and matcher helpers, and constructs recursor applications. The resulting term is checked by the kernel.

Generated artifacts matter when debugging `simp`, unfolding a definition, or understanding why an equation theorem has a particular shape. Use `#print` and name completion rather than assuming a fixed auxiliary name.

See [Pattern-match compilation](pattern-matching.md).

## 15.4 Structural recursion is the preferred computational path

For structurally recursive definitions, recursive calls are made on subterms exposed by matching an inductive constructor. The equation compiler translates such definitions into recursor-based terms.

For example:

```lean
inductive Expr where
  | lit : Nat → Expr
  | add : Expr → Expr → Expr

def size : Expr → Nat
  | .lit _ => 1
  | .add left right => size left + size right + 1
```

In the `add` case, both recursive calls are on direct recursive fields of the matched constructor. This aligns exactly with the generated induction/recursion principle.

Structural recursion is valuable not only because the termination argument is simple. Its equations are generally definitionally reducible, making it convenient when functions appear in types or when kernel conversion should compute through them.

## 15.5 Mutual recursion

Mutually recursive functions are defined in a `mutual ... end` block or arise from other recursive declaration forms. Their recursive calls may switch between functions, but the group as a whole must satisfy the applicable structural or well-founded criteria.

For structural mutual recursion, Lean checks the decreasing arguments across the mutually recursive group. The decreasing arguments must be drawn from compatible inductive types (or the same mutual inductive family), with compatible parameter structure.

Mutual recursion is a property of the dependency graph of definitions, not merely a way to place declarations next to each other.

## 15.6 Structural inference and explicit guidance

When no explicit termination annotation is given, Lean attempts to infer structural recursion by testing suitable parameters. If structural recursion cannot be inferred, Lean can attempt well-founded recursion.

Use:

```lean
termination_by structural x
```

when the intended structural argument is known and should be enforced. This is useful when inference examines arguments in an order that does not match the desired decreasing parameter.

Use `termination_by?` to ask Lean to suggest the inferred annotation in the current version. The exact suggestion can be version-sensitive.

## 15.7 Well-founded recursion

When recursive calls decrease according to a semantic relation rather than merely taking a syntactic subterm, use `termination_by` with an appropriate measure or relation and prove the decreases.

A well-founded definition is elaborated through `WellFounded.fix` and accessibility. The kernel checks the resulting term and its proof arguments; it does not run an unrestricted termination analysis on the source program.

Unlike structural recursion, well-founded recursive equations typically do not hold by definitional equality. Lean proves equational theorems that let users reason about the equations propositionally.

See [Well-founded recursion](well-founded.md).

## 15.8 Partial computation is not one feature

Three mechanisms must be distinguished:

- `partial def`: permits a function without a termination proof, but the function is opaque for logical reasoning; compiled code can execute its implementation.
- `partial_fixpoint`: constructs a total logical function with specified equations using partial-fixpoint machinery. The equations need not determine a unique value on every input.
- `unsafe`: marks code whose operations are not available to safe declarations as ordinary logical evidence. It is a safety boundary, not a proof of termination.

The fact that a compiler can execute a function does not entail that the kernel can unfold it as a definition.

See [Coinductive predicates and lazy data](coinduction-laziness.md) for another form of non-structural recursion, where greatest fixpoints describe infinite behavior.

## 15.9 Proof definitions versus executable definitions

A theorem produces a proof term and lives in `Prop`; an ordinary function produces data in `Type`. Proof irrelevance, theorem opacity, runtime erasure, and compilation are separate mechanisms.

Do not equate “proofs are erased by the compiler” with “proof declarations have no effect on kernel checking.” Conversely, do not infer from the existence of a compiled implementation that the logical environment can unfold the declaration.

## 15.10 Experiments

```lean
def sumTo : Nat → Nat
  | 0 => 0
  | n + 1 => sumTo n + (n + 1)

#check sumTo
#print sumTo
#reduce sumTo 5
#eval sumTo 5
```

Use this example to compare:
- the surface equations;
- the generated core body;
- kernel reduction;
- compiled execution.

These commands may exercise different mechanisms. `#reduce` is not a substitute for `#eval`, and `#eval` is not evidence that the kernel can reduce the same expression in a type.

## Further reading

- [Definitions](https://lean-lang.org/doc/reference/latest/Definitions/)
- [Recursive Definitions](https://lean-lang.org/doc/reference/latest/Definitions/Recursive-Definitions/)
- [Elaboration and Compilation](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/)
- [Kernel algorithms](../02-kernel/kernel-algorithms.md)
