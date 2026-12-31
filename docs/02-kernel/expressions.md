# 5. The core expression language

## 5.1 Why inspect `Expr`?

Lean's surface language is large and extensible. The kernel needs a smaller representation with explicit binders, applications, constants, universe levels, and inductive eliminations. In Lean's metaprogramming API, this representation is exposed as `Lean.Expr`.

A metaprogram that inspects or constructs terms must understand `Expr` rather than treating Lean code as strings. String manipulation is almost always the wrong abstraction for semantic tasks: it loses binding structure, types, source information, and the distinction between syntax and terms.

## 5.2 Principal expression forms

The important expression constructors include:

| Form | Informal role |
|---|---|
| `bvar` | Bound variable, represented by an index relative to binders. |
| `fvar` | Free variable represented through a local declaration in the local context. |
| `mvar` | Metavariable, a placeholder recorded in the metavariable context. |
| `sort` | A sort such as `Prop` or a universe-indexed type sort. |
| `const` | A named constant with universe-level arguments. |
| `app` | Function application. |
| `lam` | Lambda abstraction. |
| `forallE` | Dependent function/Pi type. |
| `letE` | Local let binding. |
| `lit` | Literal expression. |
| `mdata` | Metadata wrapper used by tooling and elaboration. |
| `proj` | Structure projection. |

The expression datatype also has implementation-specific details. Consult the source and the API docs for the pinned toolchain rather than relying on a remembered constructor list.

## 5.3 Bound variables and de Bruijn indices

Bound variables are represented by indices, not by globally meaningful source names. In a lambda such as `fun x => x`, the bound occurrence points to the nearest enclosing binder. Under nested binders, indices shift according to the number of binders crossed.

This representation avoids variable capture and makes alpha-equivalent expressions structurally comparable after the appropriate transformations. It also means that manually constructing an `Expr` requires careful binder-depth accounting.

Free variables use a different mechanism: an `fvar` refers to a declaration in a `LocalContext`. A free variable is therefore meaningful relative to a context. Do not confuse a local free variable with a global constant.

## 5.4 Constants and universe levels

A constant expression refers to a declaration in the environment and carries universe-level instantiations. A polymorphic declaration can therefore be represented by one declaration whose universe parameters are instantiated at each occurrence.

Universe levels have their own expression language, represented by `Lean.Level`. It includes forms for zero, parameters, metavariables, successors, maxima, and imaxima. Universe constraints are solved as part of elaboration and declaration checking; they are not ordinary term metavariables.

## 5.5 `Expr` is not `Syntax`

`Syntax` represents parsed source. It preserves syntactic categories and source-oriented structure. `Expr` represents the core term language and its binding structure. Macro expansion transforms `Syntax` into `Syntax`; term elaboration translates syntax into expressions.

A syntax tree may contain notation, overloaded numerals, placeholders, identifiers awaiting name resolution, and constructs that do not correspond one-to-one with core forms. An expression has already passed through much of that interpretation.

## 5.6 Contexts are part of the meaning

An `Expr` containing an `fvar` or `mvar` cannot be interpreted in isolation. The local context tells us what free variables mean; the metavariable context records each metavariable's type, local context, and assignment state. The global environment provides declarations and their metadata.

A useful mental model is:

```text
Expr              syntax of core terms
Level             syntax of universe levels
LocalContext      local variables and local declarations
MetavarContext    unresolved term/universe metavariables
Environment       global declarations and persistent extension data
```

The exact APIs and internal caching structures can change. The conceptual separation is much more stable.

## 5.7 Practical inspection

Start with queries rather than constructors:

```lean
import Lean

#check Lean.Expr
#check Lean.Level
#check Lean.Environment
#check Lean.LocalContext
#check Lean.MetavarContext
```

Then inspect definitions using `#print` and the editor's go-to-definition. When studying a constructor, record:

- its arguments;
- which context makes its references meaningful;
- which invariants callers must maintain;
- which APIs should be preferred over constructing it manually.

## 5.8 Construction discipline

For real metaprograms, prefer helper functions such as `mkConst`, `mkApp`, `mkAppM`, `mkLambdaFVars`, `mkForallFVars`, and related APIs where appropriate. These helpers encode common invariants and reduce mistakes around binders and universe arguments.

Do not assume a metaprogrammatically constructed expression is kernel-valid merely because it has type `Expr`. `Expr` is a syntax tree datatype, not a proof that the expression is well typed. Use the appropriate inference/checking APIs and ultimately ensure that declarations are passed through the kernel's validation path.

## Further reading

- [Lean as a library](https://lean-lang.org/doc/reference/latest/)
- [External kernel and export format](https://lean-lang.org/doc/reference/latest/External-Kernels/)
- Lean source: `src/lean/Lean/Expr.lean`, `src/lean/Lean/Level.lean` (paths can move; verify against the pinned tag).
