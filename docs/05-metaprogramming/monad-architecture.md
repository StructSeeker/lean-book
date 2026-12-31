# 19. The metaprogramming monad architecture

> **Edition status:** Expanded in 0.4.0.  
> **Baseline:** Lean 4.37.1. Monad aliases and APIs are implementation-facing and should be checked against the pinned release.

## 19.1 The problem: metaprograms need different kinds of authority

A metaprogram may need to:

- inspect the declarations currently in scope;
- parse or construct syntax;
- inspect a term's type;
- reduce a term or test definitional equality;
- create and assign metavariables;
- elaborate a piece of syntax using an expected type;
- manipulate the goals of a tactic;
- add a declaration or update metadata associated with declarations;
- emit diagnostics or interact with the outside world.

These tasks do not all require the same information or authority. A macro should not need the full term elaborator merely to translate a piece of notation. A tactic needs goal state that a general term elaborator does not need. A command elaborator needs to update the global compilation environment, but it does not run inside one local proof goal.

Lean expresses these differences through monads. The monads provide structured access to contexts and mutable state while making the intended phase of a metaprogram visible in its type.

## 19.2 First orient by the data being manipulated

Before memorizing monad names, identify the principal object:

| Task | Principal object | Typical layer |
|---|---|---|
| Rewrite new syntax into existing syntax | `Syntax` | `MacroM` |
| Inspect constants and options | `Environment`, options | `CoreM` capabilities |
| Construct/check expressions with holes | `Expr`, local context, metavariable context | `MetaM` |
| Elaborate user syntax into a core expression | `Syntax`, expected `Expr`, elaboration state | `TermElabM` |
| Run a proof tactic | goal identifiers and tactic state | `TacticM` |
| Process a top-level command | command syntax, environment, messages, extension state | `CommandElabM` |

This is a better starting point than the mistaken idea that every metaprogram is simply an `IO` program with a few Lean helper functions.

## 19.3 `CoreM`: the common compiler-level context

`CoreM` provides operations tied to Lean's core frontend state. The important information includes the current environment, options, message reporting, source references, name-resolution facilities, traces, and related compiler state.

The environment answers questions such as:
- Which declarations have already been imported or added?
- What is the type and kind of a constant?
- Which syntax, macro, attribute, or elaborator registrations are available?
- What persistent extension data has been imported?

The environment is conceptually an immutable snapshot: operations such as adding a declaration or an extension entry produce an updated environment value. Lean's surrounding monad stores and threads the current value. This design is compatible with snapshots, incremental compilation, and asynchronous elaboration.

`CoreM` is not synonymous with ordinary `IO`. It supplies Lean-aware compiler context and state. Some higher-level monads can perform IO as well, but that does not make all state in Lean a process-global mutable variable.

## 19.4 `MetaM`: expressions acquire meaning

An `Expr` is a syntax tree for Lean's core language. On its own, however, an expression may contain constants, free variables, and metavariables whose meaning depends on contextual information.

`MetaM` adds the state needed for semantic operations on expressions. Its important resources include:
- a local context for free variables;
- a metavariable context for unknown expressions and their assignments;
- caches for expensive operations;
- access to the environment and core-level facilities.

Common operations include:

```lean
inferType e
whnf e
isDefEq e₁ e₂
mkFreshExprMVar type
mkAppM ``SomeDeclaration args
```

These names are representative of the API. Consult the pinned Lean API docs for exact signatures and overloads.

A `MetaM` computation can construct a candidate expression and check many of its properties. It does not thereby certify a declaration. The kernel still validates a term when it is added through the ordinary checked declaration path.

### Local contexts are essential

A local free variable is meaningful only together with its declaration. A metavariable also carries a local context describing which local declarations its solution may use.

Therefore, metaprograms that operate on a goal should enter that goal's context, often using `MVarId.withContext`. A term built under the wrong local context can be ill-scoped even when its raw `Expr` tree looks plausible.

### Metavariable assignments are state changes

An operation such as `isDefEq` may solve metavariables as part of unification. This means that a metaprogram must reason about state and failure, not just about a Boolean comparison. Backtracking and saved states are important when trying alternatives: a failed branch should not accidentally leave assignments that constrain the next branch.

## 19.5 `TermElabM`: syntax interpreted under an expected type

Term elaboration has more information than a general `MetaM` computation. It knows about the syntax currently being elaborated, the local elaboration context, open declarations, local instances, expected type, postponed tasks, and elaboration metadata.

A term elaborator has the conceptual interface:

```lean
Syntax → Option Expr → TermElabM Expr
```

The optional expression is the expected type. It is optional because the surrounding context does not always determine one. The elaborator returns a core expression.

This is the natural layer for extensions that introduce new *terms*. For example, a domain-specific syntax form might elaborate a compact command into a lambda, a constructor tree, or a call to a library function.

`TermElabM` can use `MetaM` operations. It must also cooperate with the term-elaboration framework: postponed elaboration, synthetic metavariables, expected-type checking, source information, and error recovery are not incidental details.

A useful rule:

> Use `TermElabM` when you need to interpret new term syntax, not merely rewrite that syntax.

## 19.6 `TacticM`: term elaboration plus goal state

A tactic operates on proof goals. Internally, a goal is a metavariable whose type is the proposition to prove and whose local context contains the hypotheses available to the proof.

`TacticM` extends the term elaborator with a tactic context and state, especially the current list of goals. Its commonly used operations include:

- `getGoals`, `setGoals`;
- `getMainGoal`, `replaceMainGoal`;
- `withMainContext`;
- goal assignment and goal creation through `MetaM`;
- evaluation of tactic syntax via `evalTactic`.

The published alias in the Lean API is structurally:

```lean
TacticM α =
  ReaderT Tactic.Context
    (StateRefT Tactic.State TermElabM) α
```

The exact internal transformer spelling can differ in generated docs. The key architectural fact is that tactic state is layered on term elaboration, which is layered on the metavariable machinery.

A tactic does not introduce a second proof language. Its job is to construct or assign expressions to proof metavariables. Once the proof is complete, the resulting expression is checked as an ordinary term.

## 19.7 `CommandElabM`: a distinct top-level command context

Command elaboration is not merely term elaboration with a larger goal list. A command is a top-level unit of a Lean file. It can:
- add declarations;
- register syntax, macros, attributes, or deriving handlers;
- update environment extensions;
- emit messages, warnings, and errors;
- run IO;
- alter name-resolution or section/namespace state that affects later commands.

A command elaborator has the conceptual interface:

```lean
Syntax → CommandElabM Unit
```

The result is `Unit` because the command's meaning is primarily its effects on the compilation process and environment.

`CommandElabM` has its own command context and state. It is not just another node in the `CoreM → MetaM → TermElabM → TacticM` chain. When command processing needs to elaborate a term, Lean provides lifting operations such as `liftTermElabM` and `runTermElabM`. These bridges make the transition explicit.

This separation explains why a custom command can inspect or create declarations without itself being a term, while a custom term elaborator must return an expression.

## 19.8 `MacroM`: intentionally less powerful

A macro transforms syntax into syntax:

```lean
Syntax → MacroM Syntax
```

The macro monad provides the facilities needed for expansion, source references, hygienic quotation, limited environment queries, and diagnostics. It intentionally does not expose the full power of type-directed elaboration.

A macro can rewrite `twice% t` into `t + t`. It cannot generally ask for the local type of `t` and choose an elaboration based on that type. That requires an elaborator.

The restricted interface is a feature: ordinary syntactic rewriting should be simpler, safer, and easier to reason about than arbitrary elaboration.

## 19.9 Do not draw the monads as one perfectly linear stack

The following diagram is a useful approximation, with an important branch:

```text
CoreM capabilities / compiler state
       │
       └── MetaM: local context + metavariable context
                │
                └── TermElabM: syntax elaboration state
                         │
                         └── TacticM: proof goals and tactic state

CommandElabM: separate top-level command context/state
       └── explicit bridges to term elaboration and MetaM facilities

MacroM: a separate, restricted syntax-expansion context
```

The exact implementation uses capability typeclasses and lifting instances, not only a nominal inheritance chain. The diagram tells you where state comes from, not every possible monadic coercion.

## 19.10 Errors, messages, traces, and references

Metaprograms should report errors as Lean diagnostics rather than printing arbitrary text to the terminal. The relevant facilities preserve:
- severity and message data;
- a source reference;
- elaboration context;
- trace classes for opt-in debugging.

When writing an elaborator, prefer error-reporting helpers that attach the original syntax node. This lets the editor underline the relevant code and present the error in the appropriate place.

Use tracing for internal investigation. Do not leave huge debug traces enabled as part of a library's ordinary behavior.

## 19.11 A practical choice procedure

When choosing an extension mechanism, ask:

1. Can the task be expressed as a syntax-to-syntax rewrite? Use a macro.
2. Does the construct denote a term whose meaning depends on types or local variables? Use `TermElabM`.
3. Does the construct transform a proof goal? Use `TacticM`.
4. Does it add declarations, register metadata, or inspect the top-level environment? Use `CommandElabM`.
5. Does it need only expression construction and analysis, independent of source syntax? Use `MetaM`.
6. Does it need environment or diagnostic capabilities only? Prefer the narrowest Core-level interface.

Starting with a more powerful monad than necessary often makes an extension harder to maintain and harder to reason about.

## 19.12 Exercises

1. Write down the data required to implement a macro, term elaborator, tactic, and command elaborator. Explain why the contexts differ.
2. Inspect the definitions of `MetaM`, `TermElabM`, and `TacticM` in the pinned API documentation. Identify which state is added at each layer.
3. Find a command elaborator that invokes `liftTermElabM`. Explain what information is passed across the boundary.
4. Write a `MetaM` function that takes an expression, infers its type, and formats both.
5. Explain why a successful `MetaM` type inference is not equivalent to adding a declaration to the environment.

## Further reading

- [Metaprogramming in Lean 4: `MetaM`](https://leanprover-community.github.io/lean4-metaprogramming-book/main/04_metam.html)
- [Lean API: `MetaM`](https://lean-lang.org/doc/api/Lean/Meta/Basic.html)
- [Lean API: `TermElabM`](https://lean-lang.org/doc/api/Lean/Elab/Term/TermElabM.html)
- [Lean API: `TacticM`](https://lean-lang.org/doc/api/Lean/Elab/Tactic/Basic.html)
- [Elaboration and Compilation](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/)
- [Building tactics and term elaborators](tactics-elaborators.md)
