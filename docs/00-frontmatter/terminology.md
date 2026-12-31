# Terminology

| Term | Meaning in this book |
|---|---|
| Core expression | A term in Lean's kernel language, represented by `Lean.Expr`. |
| Surface syntax | The syntax a user writes in a Lean source file. |
| `Syntax` | The parser's general syntax-tree representation. It is not the same as `Expr`. |
| Elaboration | Translation from user-facing syntax to core expressions and declarations, resolving omitted information along the way. |
| Macro expansion | Syntax-to-syntax transformation, generally expanding convenient forms into more basic syntax. |
| Metavariable | An elaboration-time placeholder whose value is to be inferred or supplied later. |
| Free variable (`fvar`) | A variable represented through the local context. |
| Bound variable (`bvar`) | A variable represented by an index relative to binders in an expression. |
| Universe level | A level expression used to stratify sorts and avoid inconsistent self-typing. |
| Definitional equality | Equality recognized by the type checker through computation and the kernel's conversion rules. |
| Propositional equality | The proposition `a = b`, inhabited by a proof term. |
| Environment | The collection of declarations and associated extension data available at a point in elaboration. |
| Kernel | The trusted checker for declarations in Lean's core type theory. |
| TCB | Trusted computing base: components whose correctness is required for a stated assurance claim. |
| `MetaM` | The metaprogramming monad for operations on expressions and metavariable state. |
| `TermElabM` | The monad/context for elaborating terms. |
| `CommandElabM` | The monad/context for elaborating commands. |
| `TacticM` | The tactic execution monad, built on the elaboration/metaprogramming infrastructure. |
| Mathlib | The community-maintained mathematical library for Lean 4. |
| Bundled morphism | A function packaged together with properties such as preservation of operations or continuity. |

The word *compiler* is used carefully. Lean has a frontend that elaborates declarations and a compiler that turns executable definitions into code. Kernel reduction is not the same thing as compiled execution.
