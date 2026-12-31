# 12. Metavariables and unification

> **Edition status:** Expanded in 0.2.0.  
> **Baseline:** Lean 4.37.1.

## 12.1 An unknown in elaboration is not just a textual hole

A metavariable is an unknown term or universe level that the elaborator is allowed to solve later. It is not merely the string `?_` inserted into the source.

An expression metavariable has, at minimum, two crucial pieces of context:

- a type that the eventual assignment must inhabit;
- a local context describing which local declarations are available to the assignment.

The metavariable context tracks its declaration and, once solved, its assignment. Universe metavariables are tracked separately from expression metavariables because universe levels have their own syntax and constraint rules.

This contextual view is essential. An unknown created while elaborating under local assumptions cannot be assigned an arbitrary term that mentions unrelated local variables.

## 12.2 Three kinds of variables that must not be confused

| Kind | Representation | Meaning |
|---|---|---|
| Bound variable | `bvar` | A variable bound by a surrounding lambda, Pi, or let binder. |
| Free variable | `fvar` | A local declaration identified through a local context. |
| Metavariable | `mvar` | An unknown expression whose assignment is managed by the metavariable context. |

A bound variable is not a metavariable: its value is supplied by its binder. A free variable is not a metavariable: its declaration is already known. A metavariable is an unresolved obligation.

The kernel accepts neither dangling bound variables nor unresolved elaboration metavariables in a completed declaration.

## 12.3 Metavariables record the context in which they were created

Imagine elaborating a term while local variables `x : α` and `h : P x` are in scope. A metavariable created there may be intended to use `x` and `h`.

When Lean later considers assigning that metavariable, it must respect the recorded context. Informally, the assignment must:

1. have the required type;
2. not refer to local variables unavailable when the metavariable was created;
3. not contain the metavariable itself in a way that would create a circular assignment;
4. satisfy the relevant universe constraints;
5. be well-typed after the assignment is instantiated.

This is more than a conventional occurs check. Dependent types make the local context and the type of the metavariable part of the assignment problem.

## 12.4 How ordinary proof goals use metavariables

A tactic goal is a metavariable whose type is the proposition to prove and whose local context contains the hypotheses available to the tactic.

For example:

```lean
example (P Q : Prop) (hP : P) (hQ : Q) : P ∧ Q := by
  constructor
  · exact hP
  · exact hQ
```

Conceptually, `constructor` decomposes the goal into subgoals. The tactic framework creates or exposes metavariables for those obligations. `exact hP` supplies an assignment to one; `exact hQ` supplies an assignment to the other. Once the proof is complete, the original goal metavariable is assigned a term assembling the two components.

The tactic state is therefore a view of unresolved term construction, not a separate logical proof object. The completed proof is an expression.

## 12.5 Unification: solve equality constraints by assigning unknowns

Definitional equality asks whether two expressions are equal under the core conversion rules. Unification asks a more operational question:

> Can these expressions be made definitionally equal by assigning the metavariables that are still under our control?

A simple schematic example is:

```text
constraint: ?A = Nat
assignment: ?A := Nat
```

A dependent example may require a more complex assignment because the metavariable's type depends on local variables and previously inferred parameters.

Unification thus combines:
- structural comparison;
- reduction and definitional equality;
- metavariable assignment;
- universe constraints;
- restrictions arising from local contexts;
- postponement when the current information is insufficient.

It is not accurately described as only first-order syntactic unification.

## 12.6 A conceptual unification loop

The following is a high-level explanatory model. It is **not** Lean's literal implementation or a promise about its exact order of heuristics.

1. If the expressions are already structurally equal, succeed.
2. If a metavariable can be assigned safely, consider an assignment.
3. If the heads differ, try the permitted reduction needed to expose their forms.
4. If both heads are compatible, compare corresponding arguments and binder domains.
5. Solve or record universe-level constraints as required.
6. If the problem depends on information that is not yet available, postpone it rather than making an unjustified assignment.
7. Revisit postponed work when new assignments or expected types become available.
8. Report failure when the constraints cannot be solved within the supported procedure and current configuration.

Lean's actual unifier is engineered for dependent expressions and the elaborator's workflow. Its details are implementation-sensitive; the model above exists to explain the interaction of the components.

## 12.7 The occurs check and dependency

The ordinary occurs-check intuition remains important. An assignment such as:

```text
?x := f ?x
```

would be circular. If accepted as an ordinary finite expression assignment, it would make the unknown depend on itself.

Dependent typing introduces further restrictions. A metavariable's type may depend on local variables. Its assignment must be meaningful in the local context captured by the metavariable declaration. An assignment that mentions an unavailable local variable is not a valid solution even if its outer shape appears plausible.

This is one reason it is dangerous for metaprograms to build or assign raw expressions without using the context-aware APIs in `Lean.Meta`.

## 12.8 Higher-order structure and pattern problems

Lean metavariables may occur under binders and in applications. The unknown is therefore not always a first-order variable standing for a closed term.

Some higher-order patterns admit direct, predictable solutions. Other equations require choices that are not uniquely determined or are not handled by the supported unification procedure. Elaborators use specialized heuristics and postponement rather than pretending that arbitrary higher-order unification is a complete decision procedure.

When reading an implementation or debugging a difficult goal, distinguish:
- a constraint that is logically solvable;
- a constraint that is solvable by a supported unification pattern;
- a constraint that can only be resolved after more information arrives;
- a constraint for which the elaborator needs user guidance.

## 12.9 Universe metavariables are a separate constraint language

Polymorphic constants and types introduce unknown universe levels. A universe metavariable is not an ordinary term metavariable of type `Sort _`.

Universe expressions have their own syntax, including level parameters and constructors such as successor, maximum, and imaximum. The elaborator must solve constraints between these expressions while respecting the universe hierarchy.

A universe error can therefore be caused by a genuinely inconsistent level assignment even when all term-level types look plausible. Use universe-printing options and inspect the level parameters in polymorphic declarations before changing the term-level proof.

## 12.10 Synthetic obligations and postponed work

Not all metavariables represent holes that the user should fill manually. Some encode a specific elaboration task.

Examples include:
- instance synthesis;
- delayed coercion resolution;
- overloaded notation whose type is not yet known;
- elaboration that needs a surrounding expected type;
- tactic goals intentionally exposed to the user.

The elaborator can distinguish ordinary metavariables from synthetic tasks and can postpone selected tasks until the information required to solve them becomes available. The exact internal kinds and scheduling mechanisms are API details; consult the pinned source and API documentation before depending on a particular constructor or ordering.

A practical implication is that “unsolved metavariable” does not always mean “the user forgot to write a proof.” It may mean “a specialized elaboration procedure has not yet received enough information.”

## 12.11 Transparency changes what counts as an easy solution

Unification frequently relies on definitional equality. If an expression contains a definition that is not unfolded under the current transparency mode, two terms that a human recognizes as related may not be convertible in that operation.

The distinction is:

- a definition may have a body;
- a particular operation may or may not be allowed to unfold it;
- an opaque declaration is not simply a reducible alias;
- a theorem's default irreducibility is not the same concept as proof irrelevance.

When a constraint appears obviously solvable, inspect the declaration kind and transparency mode before trying arbitrary rewrites.

See [Typing, conversion, and reduction](../02-kernel/typechecking-reduction.md).

## 12.12 Common failure modes

### Unsolved goals

A goal metavariable remains unassigned. The remedy is to supply a proof term or a tactic that constructs one.

### Failed instance synthesis

An instance-implicit metavariable remains unresolved because no applicable instance was found or the search failed. Inspect the target class type, local instances, imports, priorities, and loops.

### Type mismatch

The inferred and expected types cannot be made definitionally equal under the current constraints and transparency policy. Display implicit arguments and inspect the exact types.

### Universe inconsistency

The universe-level constraints cannot be satisfied. Print universe parameters and simplify the polymorphic declaration.

### Escaping local variable

An assignment depends on a local variable outside the metavariable's allowed context. Inspect where the metavariable was created and whether the elaborator has generalized or abstracted over the relevant variables.

### Delayed ambiguity

A term is locally plausible but a later expected type or instance request cannot be resolved. Add a type ascription or make the intended argument explicit at the smallest useful location.

## 12.13 A debugging workflow

Start with a minimal example, then:

```lean
set_option pp.explicit true in
#check someTerm
```

For a proof state, inspect the goal type and local declarations. For a universe issue, enable universe printing. For a coercion or typeclass issue, trace the specific synthesis procedure after isolating the relevant target.

A good sequence is:

1. identify the metavariable or constraint that remains;
2. record its type and local context;
3. inspect the expression on each side of the constraint;
4. determine whether reduction should make the expressions convertible;
5. check whether an assignment would violate context or occurs-check restrictions;
6. inspect synthetic obligations separately from user-facing goals;
7. add an expected type or explicit argument if the ambiguity is genuinely underdetermined.

Avoid responding to every unification error with `simp`. Simplification can prove equations, but it is not a substitute for diagnosing an unknown type, a universe constraint, or an unresolved instance.

## 12.14 Exercises

1. Use `refine` with two holes to construct a pair or conjunction, then observe how the holes become goals.
2. Compare a term with an explicit type argument to the same term with the argument omitted.
3. Create a polymorphic definition and inspect its universe parameters.
4. Introduce overloaded notation and intentionally leave its operand type ambiguous; then resolve it with a local ascription.
5. Read the `Lean.Meta` API documentation for metavariable assignment and explain why an assignment must be checked in its creation context.

## Further reading

- [Reading proof states: metavariables](https://lean-lang.org/doc/reference/latest/Tactic-Proofs/Reading-Proof-States/)
- [Checking Types and underdetermined expressions](https://lean-lang.org/doc/reference/latest/Interacting-with-Lean/)
- [Lean 4 metaprogramming book](https://github.com/leanprover-community/lean4-metaprogramming-book)
- [Kernel algorithms](../02-kernel/kernel-algorithms.md)
- [Elaboration](elaboration.md)
