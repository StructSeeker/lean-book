# Laboratory: a tactic from `MetaM` to `TacticM`

> **Edition status:** Completed in 0.4.0.  
> **Expected baseline:** Lean 4.37.1. The code should be compiled with the project's pinned toolchain before being used as a compatibility test.

## Goal

Build a tactic that inspects the current target and assigns a proof term when the target is definitionally equal to `True`.

This is intentionally tiny. The point is not to write a useful automation tactic, but to trace the interface between:
- the tactic goal list;
- the goal metavariable;
- the goal's local context;
- `MetaM` operations;
- proof-term assignment.

## 1. Implementation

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
```

## 2. Use it

```lean
example : True := by
  solve_true%

def TrueAlias : Prop := True

example : TrueAlias := by
  solve_true%
```

The second example checks whether the tactic uses definitional equality rather than only inspecting the exact syntax of the target.

## 3. Trace the state

The implementation performs these steps:

1. `getMainGoal` returns the first goal identifier.
2. `goal.withContext` runs the enclosed operation with the local context of that metavariable.
3. `goal.getType` reads the target type.
4. `instantiateMVars` substitutes assignments already present in the metavariable context.
5. `isDefEq` compares the target with `True`, using the metaprogramming conversion procedure.
6. `goal.assign` fills the goal with the expression `True.intro`.
7. `replaceMainGoal []` removes the now-solved goal from the tactic goal list.

The resulting proof is still an ordinary core expression. The tactic is not a trusted proof oracle.

## 4. Extend carefully

Possible extensions:
- accept a target that simplifies to `True` using a controlled simplifier;
- preserve additional goals if the tactic is generalized to work on a selected goal;
- report a more informative error showing the actual target;
- add a macro-only version that expands to `trivial`;
- build a tactic that searches local hypotheses for one whose type is definitionally equal to the target.

For the last task, iterate through the goal's local context and assign the corresponding free variable. Be careful to ignore implementation-detail declarations and to use the current goal context.

## 5. Common mistakes

- Reading local declarations outside `goal.withContext`.
- Treating syntactic equality as definitional equality.
- Assigning a term whose free variables are not in the goal's context.
- Removing a goal before it has been assigned.
- Replacing the entire goal list when the tactic intends to solve only the main goal.
- Catching every exception and reporting success.

## 6. Questions

1. Why is the goal a metavariable rather than an object of a separate proof-state logic?
2. What is the difference between assigning the goal and removing it from the tactic goal list?
3. Which operation comes from `MetaM`, and which operations come from `TacticM`?
4. Why should the tactic not use `native_decide` to prove its own correctness?
5. What would change if the target depended on local hypotheses?

## Further reading

- [Lean API: TacticM](https://lean-lang.org/doc/api/Lean/Elab/Tactic/Basic.html)
- [Metaprogramming in Lean 4: Tactics](https://leanprover-community.github.io/lean4-metaprogramming-book/main/09_tactics.html)
- [Building tactics and term elaborators](../05-metaprogramming/tactics-elaborators.md)
