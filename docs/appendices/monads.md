# Monads and contexts quick reference

Lean's elaboration and metaprogramming APIs are organized around computations that share context, mutable state, error handling, and—in some layers—goal state. The monad names are not merely stylistic aliases: they indicate which capabilities are available and which invariants the caller must maintain.

## 1. Conceptual stack

The following diagram is conceptual rather than a literal expansion of every transformer in Lean 4.37.1. Concrete implementations and helper layers may change.

```text
CommandElabM
  command syntax, current environment, command state, messages

TermElabM
  term syntax, expected type, local context, metavariable context

TacticM
  tactic syntax, goal list, main goal, local context, metavariable context

MetaM
  expressions, metavariables, local contexts, environment-aware reasoning

CoreM
  environment, options, messages, name generation, core services

Base IO / runtime
  external effects, resources, filesystem, processes, concurrency
```

`TacticM` and `TermElabM` are distinct elaboration contexts. Tactic elaboration is not simply a synonym for term elaboration: it adds proof-state management and goal-focused operations. Command elaboration is a separate context for processing top-level commands and updating the environment.

## 2. Context comparison

| Context | Main question it answers | Typical data available |
|---|---|---|
| `CoreM` | What environment and core services are active? | Environment, options, messages, name generation |
| `MetaM` | What can be inferred or proved about these expressions? | Metavariable context, local context, local instances, transparency, environment |
| `TermElabM` | How should this source term be elaborated here? | Expected type, syntax, local context, term elaboration state |
| `TacticM` | How should this tactic transform the current proof state? | Goal list, main goal, tactic context, meta operations |
| `CommandElabM` | What does this top-level command do to the environment? | Command syntax, environment, command state, messages |

The table describes responsibilities, not a guarantee that every operation is available in every version under exactly the same name.

## 3. Reader, state, and errors

A useful mental model is to separate three kinds of information:

- **Context (reader-like):** information an operation consults, such as options, local context, expected type, or current environment.
- **State:** information an operation may update, such as metavariable assignments, goal lists, command state, or extension state.
- **Errors and messages:** failure and diagnostic channels, which are not interchangeable with ordinary return values.

For example, `isDefEq e₁ e₂` is not simply a mathematical predicate returning whether two immutable trees are equal. It operates in a metavariable context and may assign unknowns while attempting to establish definitional equality.

## 4. Choosing a monad

| You want to… | Prefer… | Why |
|---|---|---|
| Inspect an expression and infer its type | `MetaM` | The task concerns elaborated expressions |
| Elaborate a custom term form | `TermElabM` | Expected types and local elaboration context matter |
| Implement a tactic that reads or changes goals | `TacticM` | Goal management is intrinsic to the task |
| Add a top-level command or declaration | `CommandElabM` | The environment is updated at command scope |
| Read options or emit a message in a core utility | `CoreM` | No term- or goal-specific capability is needed |
| Perform filesystem or process effects | An `IO`-capable layer | External effects should be explicit |

Prefer a smaller capability surface when possible. A helper that only transforms `Expr` values should not require an entire tactic context unless it genuinely needs the active goal or local proof state.

## 5. Lifting and context transitions

A computation in a lower-level context can often be used from a richer context through lifting operations. The exact helper depends on the source and destination monads. Conceptually:

```text
CoreM computation  ──lift──> MetaM
MetaM computation  ──lift──> TermElabM / TacticM (where supported)
MetaM computation  ──lift──> CommandElabM (where supported)
```

Lifting does not magically supply a meaningful local context. A `MetaM` operation may need to run under the local context associated with the current goal; tactic APIs such as `withMainContext` make that transition explicit. Similarly, elaborating syntax requires the right expected type and source reference information.

## 6. Tactic state discipline

A tactic should treat goals as a worklist of obligations. A tactic may:

1. inspect the main goal;
2. create new metavariables representing subgoals;
3. assign the original goal using a term that depends on those subgoals;
4. replace the goal list with the remaining obligations.

The central invariant is that a tactic must not report success while leaving an unsolved goal that it was responsible for solving. Goal-list manipulation and metavariable assignment are related but distinct: a goal can be assigned while still appearing in a stale list, or a goal can be removed without a valid assignment if an extension is implemented incorrectly.

Useful operations include `getMainGoal`, `getGoals`, `setGoals`, `withMainContext`, and `liftMetaMAtMain`. Treat these as stateful operations, not pure list utilities.

## 7. Common mistakes

- **Using `MetaM` as if it were `TacticM`:** meta-level expression reasoning does not automatically manipulate the tactic goal list.
- **Forgetting the local context:** free variables in an expression are meaningful only relative to an appropriate local context.
- **Assuming `isDefEq` is read-only:** unification may assign metavariables.
- **Confusing messages with exceptions:** diagnostics may be accumulated even when a computation returns normally; errors may abort a computation.
- **Lifting without context:** running a computation in a richer monad does not guarantee it is running under the intended goal's local context.
- **Leaking metavariables:** a generated term with unresolved metavariables is not a completed proof term.
- **Performing effects too early:** external effects during speculative elaboration can be surprising because elaboration may backtrack or be rerun.

## 8. A design pattern

Keep the logical core of a tactic in a helper with a narrow signature, and put goal plumbing at the boundary:

```lean
-- Schematic: the helper works with expressions, not tactic syntax.
def transformGoalType (goalType : Expr) : MetaM (Option Expr) := do
  -- inspect goalType, construct a candidate expression
  pure none

-- The tactic elaborator obtains the main goal, enters its local context,
-- invokes the helper, and then applies/assigns the resulting proof term.
```

The snippet is intentionally schematic: the correct assignment and goal-management code depends on the transformation being implemented.

## 9. Further reading

- [Metaprogramming monad architecture](../05-metaprogramming/monad-architecture.md)
- [Tactics and term elaborators](../05-metaprogramming/tactics-elaborators.md)
- [Info Trees and editor feedback](../03-frontend/info-trees.md)
- [API index](api-index.md)
