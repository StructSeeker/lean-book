# Laboratory: a small term elaborator

> **Edition status:** Completed in 0.4.0.  
> **Expected baseline:** Lean 4.37.1. The code should be compiled with the project's pinned toolchain before being used as a compatibility test.

## Goal

Implement one new term form that elaborates a child expression under a fixed expected type and then constructs a core expression.

This lab demonstrates the full path:
1. declare syntax in the `term` category;
2. register a term elaborator;
3. elaborate child syntax with `elabTerm`;
4. construct an `Expr`;
5. allow the ordinary elaboration pipeline to check the result.

## 1. The extension

Create `MiniElab.lean`:

```lean
import Lean

open Lean Elab Term Meta

syntax "succNat% " term : term

elab_rules : term
  | `(succNat% $n) => do
      let n ← elabTerm n (some (mkConst ``Nat))
      let one := mkNatLit 1
      pure <| mkApp (mkApp (mkConst ``Nat.add) n) one
```

## 2. Try it

```lean
#eval succNat% 41

example : Nat := succNat% 4

example : succNat% 10 = 11 := by
  rfl
```

The term elaborator ensures that the argument is elaborated as a natural number. The result expression is `Nat.add n 1`.

The final example should reduce by the ordinary computation rules for natural-number addition. The term elaborator itself does not prove the equality.

## 3. Add a macro for comparison

In the same file:

```lean
syntax "double% " term : term

macro_rules
  | `(double% $n) => `($n + $n)

#eval double% 21
```

The macro does not explicitly choose the type of `n`. The ordinary elaborator infers the type and resolves the overloaded addition.

Compare this with `succNat%`, which elaborates the child under a fixed expected type and directly constructs a specific core application.

## 4. Inspect the output

Use:
```lean
set_option pp.all true in
#check succNat% 5

set_option pp.all true in
#check double% (5 : Nat)
```

The output is the elaborated core expression, not a pretty-printed copy of the original syntax. Depending on the pretty-printer options, some inserted details may remain hidden.

## 5. Deliberately cause errors

Try:
```lean
#check succNat% "not a Nat"
```

The elaborator should fail while elaborating the child term at expected type `Nat`. This is better than constructing an arbitrary expression and relying on a distant final mismatch: the error is tied to the actual domain-specific requirement.

## 6. Questions

1. Which part of the code runs in `TermElabM`?
2. Why does `succNat%` use `elabTerm` rather than manually parsing its child?
3. What information would be lost if the elaborator always passed `none` as the expected type?
4. Why is `double%` a macro while `succNat%` is an elaborator?
5. What still checks the expression returned by the term elaborator?

## Further reading

- [Building tactics and term elaborators](../05-metaprogramming/tactics-elaborators.md)
- [TermElabM API](https://lean-lang.org/doc/api/Lean/Elab/Term/TermElabM.html)
