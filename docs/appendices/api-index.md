# API index: navigating Lean's metaprogramming interfaces

This appendix is a **navigation index**, not a replacement for API documentation. It organizes the principal namespaces and operations by the kind of task they support. Exact signatures can evolve; use the pinned Lean 4.37.1 documentation and source when a signature matters.

## 1. Choose the right layer

| Task | Main layer | Typical namespace / type |
|---|---|---|
| Inspect or construct core terms | Core expression API | `Lean.Expr`, `Lean.Level` |
| Read declarations and imports | Environment | `Lean.Environment`, `Lean.ConstantInfo` |
| Reduce terms, infer types, solve definitional equality | Metavariable/meta layer | `Lean.Meta`, `MetaM` |
| Elaborate source syntax into a term | Term elaboration | `Lean.Elab.Term`, `TermElabM` |
| Elaborate commands and add declarations | Command elaboration | `Lean.Elab.Command`, `CommandElabM` |
| Inspect and transform tactic goals | Tactic elaboration | `Lean.Elab.Tactic`, `TacticM` |
| Parse and transform syntax | Syntax and macros | `Lean.Syntax`, parser and macro declarations |
| Persist imported metadata | Environment extensions | `Lean.EnvExtension` and related APIs |
| Build packages and targets | Lake | `Lake` configuration and build APIs |

A useful rule is to use the highest-level interface that expresses the task. A macro should not become a custom elaborator merely because both can rewrite syntax. A tactic should not manipulate raw metavariable state when a focused tactic combinator already expresses the operation.

## 2. Core term and universe APIs

| Concept | Main names | Use |
|---|---|---|
| Expressions | `Expr`, `Expr.const`, `Expr.app`, `Expr.lam`, `Expr.forallE`, `Expr.letE`, `Expr.mvar`, `Expr.fvar`, `Expr.bvar` | Represent elaborated kernel terms |
| Universe levels | `Level`, `Level.succ`, `Level.max`, `Level.imax`, `Level.param`, `Level.mvar` | Represent universe expressions |
| Declaration metadata | `ConstantInfo`, `Declaration` | Inspect constants and declaration kinds |
| Names | `Name`, `Name.str`, `Name.num` | Construct hierarchical names |
| Local declarations | `LocalDecl`, `LocalContext`, `FVarId` | Represent local variables and hypotheses |

**Construction discipline.** `Expr` constructors are intentionally low-level. Constructing an expression does not automatically establish that it is well-typed. Use metavariable-aware helpers where appropriate, and validate a completed term with the relevant checking operation before treating it as a proof or declaration value.

## 3. Meta operations by intent

| Intent | Representative operations | Notes |
|---|---|---|
| Infer a type | `inferType` | Returns a type expression; it does not solve every surrounding elaboration problem |
| Reduce to weak-head normal form | `whnf` | Exposes the outer constructor only as far as needed |
| Test definitional equality | `isDefEq` | May assign metavariables; it is not a pure Boolean comparison |
| Instantiate assignments | `instantiateMVars` | Replaces assigned metavariables in an expression |
| Create an unknown | `mkFreshExprMVar`, `mkFreshTypeMVar` | Creates contextual metavariables |
| Construct applications | `mkAppM`, `mkAppOptM` | Uses declaration names and implicit-argument information |
| Construct binders | `mkLambdaFVars`, `mkForallFVars` | Abstracts over local free variables |
| Revert locals | `revert` | Moves local declarations into the target's binder structure |
| Check a term | `check` | Checks a term against the meta/kernel checking infrastructure |
| Synthesize instances | `synthInstance` | Searches for a term of an instance-implicit type |

The most important semantic caution is that many `MetaM` operations are stateful. In particular, unification can assign metavariables, reduction can depend on transparency mode, and typeclass synthesis can create constraints or fail with diagnostics. See the chapters on [elaboration](../03-frontend/elaboration.md), [unification](../03-frontend/metavariables-unification.md), and [typeclass synthesis](../03-frontend/typeclasses-coercions.md).

## 4. Elaboration and tactic APIs

| Need | Interface | Typical entry point |
|---|---|---|
| Elaborate syntax as a term | `TermElabM` | `elabTerm`, `elabTermEnsuringType` |
| Elaborate a command | `CommandElabM` | command elaborator registered with `elab` |
| Define a syntax macro | Macro expander | `macro`, `macro_rules` |
| Define a tactic with goal access | `TacticM` | `elab "name" : tactic => ...` |
| Run tactic syntax from metaprogram code | Tactic evaluator | `evalTactic` |
| Read the active goal | `TacticM` | `getMainGoal`, `getGoals` |
| Replace the goal list | `TacticM` | `setGoals` |
| Work under the main goal's local context | `TacticM` | `withMainContext` |
| Lift a meta computation at the main goal | `TacticM` | `liftMetaMAtMain` |

Do not confuse syntax macros with elaborators. A macro maps syntax to syntax and generally runs before term elaboration. An elaborator interprets syntax in a context that can include expected types, local variables, metavariables, and options.

## 5. Environment and persistent extension APIs

An environment is not just a dictionary from names to values. It also carries imported declarations and extension state. For persistent custom metadata, use an environment extension rather than a process-global mutable table.

| Requirement | Mechanism |
|---|---|
| Read a declaration | Environment lookup (`find?` and related lookup APIs) |
| Add a declaration | Command elaboration and declaration APIs |
| Attach metadata to declarations | Attributes and attribute handlers |
| Maintain imported custom data | Persistent environment extension |
| Maintain derived in-memory cache | Scoped or simple environment extension, according to lifecycle needs |
| Add syntax and parsing rules | Syntax declarations and parser extensions |
| Generate boilerplate declarations | Deriving handlers |

The extension's import/export behavior is part of its semantics. Specify how entries are serialized, merged, replayed, and made available after imports. See [environment extensions](../05-metaprogramming/environment-extensions.md).

## 6. API selection checklist

Before implementing an extension, answer:

1. Is the input syntax-only, or must it be interpreted using expected types and local context?
2. Does the operation need to inspect or modify goals?
3. Does it add declarations or persistent metadata?
4. Must its output survive module serialization and import?
5. Can a macro or existing tactic combinator express the operation?
6. Which operations can assign metavariables or depend on transparency?
7. What is the failure mode: parser error, elaboration error, tactic failure, or kernel rejection?

## 7. Further reading

- [Metaprogramming monad architecture](../05-metaprogramming/monad-architecture.md)
- [Tactics and term elaborators](../05-metaprogramming/tactics-elaborators.md)
- [Syntax and macros](../03-frontend/syntax-macros.md)
- [Environment extensions](../05-metaprogramming/environment-extensions.md)
- [Source-code reading index](source-index.md)
- [Lean reference and API documentation](https://lean-lang.org/doc/reference/latest/)
