# 13. Typeclass synthesis and coercions

## 13.1 Typeclasses are ordinary structures plus a synthesis convention

A Lean typeclass is declared using `class`, which is structurally close to a one-constructor structure. The distinctive behavior comes from instance synthesis: when an argument is marked as an instance implicit, the elaborator attempts to find a term of the required class automatically.

```lean
class HasCombine (α : Type) where
  combine : α → α → α

instance : HasCombine Nat where
  combine := Nat.add

def combine {α : Type} [HasCombine α] (x y : α) : α :=
  HasCombine.combine x y

#eval combine 7 5
```

The example is deliberately minimal. The class is data, and an instance is a term inhabiting that data type. Synthesis is a search procedure that constructs the term.

## 13.2 Backward-chaining intuition

A request such as `[Monoid α]` creates an instance synthesis problem. Lean looks for applicable registered instances whose result type can match the target and recursively solves their prerequisites. This resembles logic-programming resolution, but the actual procedure has priorities, local instances, reducibility behavior, caching, recursion limits, and other implementation details.

Typeclass synthesis is not a proof search engine for arbitrary propositions. It is a specialized mechanism for constructing terms of class types.

## 13.3 Local and global instances

Instances can be declared globally, locally, or scoped. Local instances are especially important in mathematical proofs, where the same carrier may temporarily be equipped with different structures. Scoped instances affect availability according to namespace/scope opening.

Overlapping instances can make synthesis surprising. Priorities and default instances influence which candidate is selected. Lean does not provide a blanket guarantee that all user-defined overlapping instances are coherent in the strong sense familiar from some typeclass systems.

Design advice:

- prefer canonical instances where possible;
- avoid introducing competing global structures for the same type without a clear reason;
- use local/scoped instances for context-dependent alternatives;
- use explicit instance arguments when inference is obscure;
- use tracing to see the search path.

## 13.4 Multi-parameter classes and output parameters

Classes may have multiple parameters. Some parameters are determined by the others; `outParam` marks a parameter as an output for synthesis behavior. This is related to functional dependencies in Haskell but should not be treated as identical in every detail.

For overloaded arithmetic, classes such as `HAdd` can separate left input type, right input type, and result type. This flexibility is useful, but it contributes to the importance of expected types and elaboration constraints.

## 13.5 Coercions are inserted functions

A coercion is not a mystical subtyping rule. In many common cases, elaboration inserts a function application to convert a term of one type into another. The coercion mechanism is integrated with typeclass synthesis and expected-type checking.

Relevant classes include `Coe`, `CoeTail`, `CoeHead`, and specialized coercion interfaces such as `CoeFun` and `CoeSort`. Exact selection behavior and chaining rules should be studied from the current reference and API docs.

A coercion to a function can make a structure usable in function position; a coercion to a sort can make a type-like object usable as a type. These are powerful facilities and can also make error messages less obvious.

## 13.6 Inspect what was inserted

When an expression looks simpler than its elaborated meaning, try:

```lean
set_option pp.all true in
#check (fun (n : Nat) => n + 1)
```

For class synthesis, use the trace options documented by the current Lean release. For coercions, inspect the fully explicit term and search the relevant coercion instances. Do not rely on visual notation to infer which operation was selected.

## 13.7 Typeclasses in Mathlib

Mathlib builds most mathematical abstraction through typeclasses: a type may carry a monoid, ring, module, topology, order, measurable-space, or other structure. This permits generic theorems to be stated once and instantiated for many concrete types.

This also creates design obligations. The hierarchy must be arranged so that parent structures are inherited predictably, notation resolves, and generic theorems do not become unusable due to instance loops or diamonds. See [Mathlib's algebraic hierarchy](../08-mathlib/algebraic-hierarchy.md).

## Further reading

- [Type Classes](https://lean-lang.org/doc/reference/latest/)
- [Coercions](https://lean-lang.org/doc/reference/latest/)
- [Mathlib documentation](https://leanprover-community.github.io/mathlib4_docs/)
