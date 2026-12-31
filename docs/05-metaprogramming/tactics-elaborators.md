# 20. Building tactics and term elaborators

> **Edition status:** Substantive chapter added in 0.4.0.  
> **Baseline:** Lean 4.37.1.

## 20.1 The first choice: macro or elaborator?

A new surface construct can be implemented in several ways.

| Need | Preferred mechanism |
|---|---|
| A shorter spelling for an existing expression | `notation` |
| A syntactic rewrite into existing syntax | `macro` / `macro_rules` |
| A tactic that expands into existing tactics | Tactic macro |
| A new term whose meaning depends on expected type or local context | Term elaborator |
| A tactic that inspects or changes goals | Tactic elaborator |
| A top-level command with environment effects | Command elaborator |

A macro transforms syntax into syntax. An elaborator translates syntax into semantic objects or environment effects. The difference is not cosmetic: an elaborator can use type information and metavariable state; a macro intentionally cannot.

The Lean reference makes this division explicit: macros translate new syntax into existing syntax, while elaborators give new syntax direct meaning using the same infrastructure as built-in Lean features. See [Elaborators](https://lean-lang.org/doc/reference/latest/Notations-and-Macros/Elaborators/).

## 20.2 Syntax is a parser contract

Before implementing a macro or elaborator, declare the syntax:

```lean
syntax "double% " term : term
```

This extends the `term` category with a form consisting of a keyword followed by a term. The parser builds a `Syntax` node for it.

The category matters. `term`, `command`, `tactic`, `attr`, `binder`, and other categories each have different grammatical contexts. If the syntax is declared in the wrong category, Lean will not parse it in the intended place.

Syntax declarations describe grammar. They do not themselves assign meaning to the new form.

## 20.3 Syntax quotation and antiquotation

A quotation such as:

```lean
`(term| $x + $x)
```

constructs a `Syntax` tree by parsing the quoted fragment. `$x` inserts an existing syntax fragment at the appropriate category.

Quotation is much safer than manually constructing raw `Syntax.node` trees. The latter requires knowledge of parser node kinds and child ordering, which are not the abstraction most extension authors should depend on.

Antiquotations preserve the inserted syntax. In typed syntax APIs, category-specific syntax types can offer additional checking; ordinary quotations commonly use the general `Syntax` type.

## 20.4 Macro example: duplicate an expression

```lean
import Lean

syntax "double% " term : term

macro_rules
  | `(double% $x) => `($x + $x)

#eval double% 21
```

The macro does not inspect the type of `x`. It simply constructs syntax equivalent to `x + x`. Ordinary elaboration later determines which addition operation is meant and resolves its typeclass arguments.

This example illustrates the correct division of work:
- macro: syntactic expansion;
- elaborator: resolve `+`, infer types, synthesize instances;
- kernel: check the final expression.

The macro itself does not prove that `x + x` is well-typed.

## 20.5 Hygiene is a semantic requirement

Macros must not accidentally capture identifiers from the caller's context or cause their introduced binders to capture caller-provided identifiers.

Lean's hygiene system uses macro scopes on names. Ordinary syntax quotations arrange those scopes for identifiers that the macro introduces. Directly constructing identifiers can require explicit scope management, for example with `withFreshMacroScope` or `addMacroScope`.

Consider:

```lean
def hidden : Nat := 100

syntax "withHidden% " term : term

macro_rules
  | `(withHidden% $body) => `(let hidden := 0; $body)

#eval withHidden% hidden
```

The identifier introduced by the macro is hygienically distinct from the source-level global name `hidden`. The inserted `body` does not accidentally become captured by the macro's binder. This is the intended hygienic behavior.

The general rule: use quotations for generated syntax, and do not strip or invent macro scopes casually. A macro that intentionally captures or refers to a caller name should make that behavior explicit.

## 20.6 Macro expansion order and fallthrough

Several macros may be registered for one syntax kind. They are tried in order. A macro that does not handle a given syntax shape should use the documented unsupported-syntax mechanism to allow later candidates to run; an ordinary error means that the macro claims responsibility and the input is invalid.

Macro expansion is interleaved with elaboration and tactic execution. It is not necessarily a single whole-file pass that fully expands all nested syntax before any elaboration begins.

This is especially important for tactic macros: recursive tactic macros can be expanded just before execution, allowing the expansion of one branch to make progress before a recursive occurrence is reached.

## 20.7 When a term elaborator is necessary

Suppose a DSL form should only elaborate if a term has type `Nat`, or a construct should behave differently depending on the expected result type. A macro cannot inspect those semantic facts.

A term elaborator receives:
- the source syntax;
- an optional expected type;
- a `TermElabM` context that includes local variables, instances, and metavariable state.

Its type is:

```lean
Syntax → Option Expr → TermElabM Expr
```

The most important discipline is to elaborate child syntax using an appropriate expected type whenever one is known. This reduces ambiguity and allows the ordinary elaborator to do its work.

## 20.8 Worked term elaborator: `succNat%`

```lean
import Lean

open Lean Elab Term Meta

syntax "succNat% " term : term

elab_rules : term
  | `(succNat% $n) => do
      let n ← elabTerm n (some (mkConst ``Nat))
      let one := mkNatLit 1
      pure <| mkApp (mkApp (mkConst ``Nat.add) n) one

#eval succNat% 41
```

The extension follows a simple pipeline:

1. The parser recognizes `succNat% n`.
2. The term elaborator receives syntax for `n`.
3. `elabTerm` elaborates `n` with expected type `Nat`.
4. The elaborator constructs an expression for `Nat.add n 1`.
5. The outer term-elaboration process checks the result in its surrounding context.

This example deliberately delegates ordinary subterm elaboration to Lean. It does not parse numerals, resolve local identifiers, or reconstruct their types by hand.

The exact helper API should be checked against the pinned toolchain, but the example uses the standard public elaboration pattern.

## 20.9 Expected type: a resource, not merely a final test

The expected type supplied to a term elaborator can guide the elaboration of the subterm. It may determine:
- the type of an implicit lambda;
- the intended instance for an overloaded numeral;
- the result type of an overloaded operator;
- coercions to insert;
- a universe level.

Do not ignore the expected type and elaborate the child syntax with `none` unless there is a reason. Conversely, do not treat the optional expected type as a guarantee that it has already been fully solved: it may contain metavariables.

`elabTerm` uses an expected type to guide elaboration. When the extension must enforce a type, use the appropriate ensuring/checking API and handle the resulting mismatch.

## 20.10 Error reporting and fallback

Elaborators should distinguish:
- **unsupported syntax:** another elaborator may understand this syntax;
- **user error:** the syntax is understood, but the user's input is invalid;
- **postponement:** more type or elaboration information is needed before a decision can be made.

Throwing a normal error when the syntax is merely unsupported prevents later elaborators from handling it. Conversely, postponing every failure can produce confusing delayed errors.

Attach errors to the most specific original syntax node possible. This is important for editors and for users who need to locate the source of the failed elaboration.

## 20.11 Tactic macros: the cheap extension path

A tactic macro expands into existing tactic syntax:

```lean
import Lean

syntax "closeByRfl% " : tactic

macro_rules
  | `(tactic| closeByRfl%) => `(tactic| rfl)

example : 37 = 37 := by
  closeByRfl%
```

No custom goal algorithm is needed. The tactic interpreter eventually runs `rfl`.

Tactic macros are appropriate for:
- abbreviating a stable tactic sequence;
- defining domain-specific proof scripts from existing tactics;
- creating a readable surface vocabulary;
- composing tactics without changing the proof-state semantics.

Use a full tactic elaborator only when the tactic needs to inspect or manipulate goal state programmatically.

## 20.12 Full tactic elaborators

A tactic elaborator has the conceptual type:

```lean
Syntax → TacticM Unit
```

It runs with access to the current goal list. A tactic can:
- obtain the main goal;
- enter its local context;
- inspect the target and hypotheses;
- use `MetaM` to construct or check expressions;
- assign a proof term to the goal;
- replace the main goal with new subgoals;
- invoke existing tactic syntax.

The key invariant is simple: a tactic must not report success while leaving the original goal unproved or silently removing obligations. Goal-list manipulation is part of the tactic protocol, not an implementation detail.

## 20.13 Worked tactic: close a `True` target

The following small tactic illustrates direct goal assignment:

```lean
import Lean

open Lean Elab Tactic Meta

elab "solve_true%" : tactic => do
  let goal ← getMainGoal
  goal.withContext do
    let target ← instantiateMVars (← goal.getType)
    if ← isDefEq target (mkConst ``True) then
      goal.assign (mkConst ``True.intro)
      replaceMainGoal []
    else
      throwError "solve_true% expects a target definitionally equal to True"

example : True := by
  solve_true%
```

The operations are conceptually:
1. obtain the main goal identifier;
2. run semantic operations in that goal's local context;
3. inspect and instantiate the target;
4. check whether it is definitionally equal to `True`;
5. assign `True.intro` as the proof;
6. remove the solved goal from the tactic goal list.

This is a teaching example, not a replacement for robust tactics. Production tactics need to think about multiple goals, recoverable errors, synthetic metavariables, and preserving other goals.

## 20.14 Delegating to existing tactics

A full tactic can also construct tactic syntax and call `evalTactic`. This is useful when the custom tactic needs to make one semantic decision and then delegate the routine proof work to existing tactics.

For example, a tactic may:
- inspect whether a goal is a conjunction;
- choose between `constructor` and another branch;
- invoke a standard simplifier on each resulting goal.

This avoids reimplementing proof procedures that Lean or Mathlib already provide. It also lets a custom tactic concentrate on the domain-specific step.

## 20.15 Tactic state and goal discipline

A tactic state is more than a list of printable goals. Each goal is a metavariable with:
- a local context;
- a target expression;
- an assignment state;
- a unique identity and associated metadata.

A robust tactic should:
- enter the context of the goal before inspecting its local declarations;
- instantiate metavariables before relying on their current form;
- check definitional equality when appropriate;
- make goal-list changes explicit;
- avoid assigning terms that mention unavailable local variables;
- preserve goals it did not intend to solve;
- ensure every successful branch produces a valid proof term.

For alternatives such as `first | tac₁ | tac₂`, remember that failed branches must not leak metavariable assignments or other state changes into the next branch. Use the supported backtracking mechanisms rather than manual mutation outside Lean's state protocol.

## 20.16 A decision table

| Extension | Uses local context? | Uses expected type? | Changes environment? | Manipulates goals? |
|---|---:|---:|---:|---:|
| Macro | No semantic access | No | No | No |
| Term elaborator | Yes | Yes, optional | Not as its normal result | May create obligations |
| Tactic macro | Only via expanded tactics | Through those tactics | No | Via expansion |
| Tactic elaborator | Yes, for active goals | For terms it elaborates | No as its primary role | Yes |
| Command elaborator | Top-level/scoped context | Can invoke term elaboration | Yes | No proof-goal list |

## 20.17 Exercises

1. Add a macro `triple% t` that expands to `t + t + t`.
2. Test its hygiene by inserting a caller identifier with the same spelling as a generated binder.
3. Modify `succNat%` so that it accepts a syntax form only when its child elaborates as `Nat`.
4. Implement a tactic that closes a target definitionally equal to `True`, then extend it to preserve unrelated goals.
5. Implement a tactic macro that expands to `first | assumption | rfl`.
6. Explain why an elaborator that constructs `Nat.add` manually should still use ordinary elaboration for the child syntax.

## Further reading

- [Lean Language Reference: Macros](https://lean-lang.org/doc/reference/latest/Notations-and-Macros/Macros/)
- [Lean Language Reference: Elaborators](https://lean-lang.org/doc/reference/latest/Notations-and-Macros/Elaborators/)
- [Lean Language Reference: Custom Tactics](https://lean-lang.org/doc/reference/latest/Tactic-Proofs/Custom-Tactics/)
- [Metaprogramming in Lean 4: Elaboration](https://leanprover-community.github.io/lean4-metaprogramming-book/main/07_elaboration.html)
- [Metaprogramming in Lean 4: Tactics](https://leanprover-community.github.io/lean4-metaprogramming-book/main/09_tactics.html)
- [The metaprogramming monad architecture](monad-architecture.md)
