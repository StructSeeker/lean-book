# 6. Typing, conversion, and reduction

## 6.1 Type checking is not elaboration

The kernel checks an explicit expression against an explicit type in a context. It is not responsible for guessing omitted arguments, finding a suitable overloaded addition operation, or solving arbitrary elaboration constraints.

The elaborator may ask the metaprogramming layer whether two expressions are definitionally equal while it solves constraints. The kernel independently checks that the final declaration is well-typed. These operations are related but must not be conflated.

## 6.2 Definitional equality

Definitional equality is the conversion relation used by typing. It identifies expressions that are computationally equal according to Lean's rules and the transparency of declarations in the relevant checking context.

Important reduction principles include:

- **Beta:** application of a lambda substitutes the argument into the body.
- **Zeta:** a local `let` binding can be unfolded.
- **Iota:** a recursor or pattern match reduces when its major premise is a constructor.
- **Delta:** a transparent constant can be unfolded to its body.
- **Projection reduction:** projections from known constructors reduce to their corresponding fields.
- **Eta-like behavior:** function and structure extensional behavior has specific rules; consult the reference for exact current details.

The exact conversion algorithm is an implementation topic. The logical point is that the kernel has a specified conversion relation, not that every term is fully normalized before checking.

## 6.3 Weak-head reduction and conversion checking

A practical type checker often reduces only enough to expose the head constructor needed for the next comparison. Weak-head normalization (WHNF) reduces the head of an expression without recursively normalizing every argument. This is usually more efficient than normalizing everything.

Lean's metaprogramming API exposes operations such as `whnf`, `reduce`, and definitional-equality tests. These are powerful, but their behavior depends on transparency and context. A tactic author should understand when a call is a normalization operation, when it is a conversion check, and whether the operation may assign metavariables.

## 6.4 Transparency is not simply “unfold or never unfold”

Definitions have reducibility information, and elaborator operations may run under different transparency modes. In broad terms, transparency controls which definitions are available for unfolding during elaboration-time reasoning. It is not equivalent to changing the mathematical meaning of a definition.

The default `def` behavior, `abbrev`, irreducible declarations, opaque constants, and theorem opacity should be treated separately. In particular:

- an opaque declaration has no reducible body available to conversion;
- a definition can have a body but be treated as irreducible under a chosen mode;
- an `abbrev` is intended to unfold readily;
- theorem opacity is version-sensitive and should be checked against the pinned Lean release.

When a `change`, `rfl`, or unification attempt fails, inspect the actual expressions and transparency mode before rewriting the definition merely to silence the error.

## 6.5 Kernel conversion versus simplification

The kernel's conversion relation is not the same as `simp`.

`rfl` can close a goal when the equality is reflexive after conversion. `simp` applies a chosen collection of oriented theorems and proves that the transformed expression is equal (or propositionally equivalent in supported contexts) to the original. Simplification is a theorem-driven transformation, not a general kernel reduction rule.

This distinction is a foundational debugging tool:

- “These expressions are definitionally equal” is a conversion claim.
- “These expressions are equal by a theorem” is a proof claim.
- “The simplifier knows a rewrite from one to the other” is a property of the active simplification set and traversal machinery.

## 6.6 Recursion and the kernel

The kernel is not a general-purpose syntactic termination checker for surface recursive definitions. Lean's frontend checks termination and elaborates accepted recursive definitions into core terms using recursors and well-founded recursion machinery. The kernel checks the resulting declarations and computation principles.

This is a critical boundary. A termination checker bug should not be able to insert an ill-typed arbitrary constant if the resulting declaration still goes through kernel checking.

## 6.7 Experiments

```lean
def addOne (n : Nat) : Nat := n + 1

example (n : Nat) : addOne n = n + 1 := by
  rfl

example (n : Nat) : addOne n = Nat.succ n := by
  simp [addOne]
```

The first proof relies on definitional computation of the definition and `Nat` addition in the relevant form. The second uses simplification to apply known equations. Use `#reduce addOne 4` and `#eval addOne 4` to compare kernel-oriented reduction with executable evaluation; they serve different purposes.

## Further reading

- [Kernel and pipeline in the official reference](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/)
- [Definitions and transparency](https://lean-lang.org/doc/reference/latest/)
