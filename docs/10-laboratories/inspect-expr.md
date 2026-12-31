# Inspecting expressions and declarations

This laboratory develops the habit of moving deliberately between source syntax, elaborated expressions, declarations in the environment, and kernel-checked types. It is aimed at readers preparing to write tactics, elaborators, commands, or debugging tools.

> **Toolchain:** Lean 4.37.1. The examples use public metaprogramming interfaces, but have not been executed in the authoring environment. Treat printed formatting as illustrative; pretty-printer output and internal representation details may change.

## 1. Start with the interactive commands

Create `Inspect.lean`:

```lean
namespace Inspect

def twice (n : Nat) : Nat := n + n

theorem twice_eq (n : Nat) : twice n = n + n := by
  rfl

#print twice
#print twice_eq
#check twice
#check @twice
#check Nat.rec
#print axioms twice_eq

end Inspect
```

Observe the distinction:

- `#check` reports the elaborated type of a name or term.
- `#print` displays a declaration's type and, when available, value.
- `@` makes implicit parameters explicit in the elaborated application/type presentation.
- `#print axioms` reports transitive axiom dependencies.

Try adding namespace openings and local notation. Notice that name resolution and notation affect how source is interpreted, but they do not change the declaration's kernel-level type once elaboration has produced it.

## 2. Inspect an `Expr`

Lean metaprograms represent elaborated terms with `Lean.Expr`. The following command prints the expression associated with a term after elaboration:

```lean
import Lean
open Lean Elab Command Term

elab "#inspect_term " t:term : command => do
  liftTermElabM none do
    let e ← elabTerm t none
    logInfo m!"expression: {e}"
    logInfo m!"type: {← inferType e}"
```

Try:

```lean
#inspect_term (fun x : Nat => x + 1)
#inspect_term (twice 3)
#inspect_term (if true then 1 else 2)
```

The pretty-printed `Expr` is not the original token stream. It has already passed through parsing, macro expansion, name resolution, elaboration, and implicit argument insertion. Depending on the expression, you may see constructors corresponding to constants, applications, lambdas, lets, literals, metadata, or other core forms.

The `Expr` API is documented in the source and metaprogramming references. The key constructors include:

- `.const name levels` for constants with universe levels;
- `.app f a` for application;
- `.lam name type body binderInfo` for lambda abstraction;
- `.forallE name type body binderInfo` for dependent function types;
- `.letE name type value body nonDep` for local definitions;
- `.lit` for literals;
- `.fvar` and `.mvar` for free variables and metavariables;
- `.sort` for sorts.

These are expression constructors, not a one-to-one rendering of Lean source syntax. Pattern matches, notation, macros, and tactic scripts may elaborate into quite different expression shapes.

## 3. Inspect structure rather than relying on pretty printing

Pretty printing is useful for humans but is not a stable serialization format. A metaprogram should inspect constructors and use the corresponding API rather than parse the printed representation.

```lean
import Lean
open Lean

#eval (Expr.const `Nat []).isConst
#eval (Expr.lit (Literal.natVal 3)).isLit
```

The exact helper methods available in a given release should be confirmed by `#check` and source navigation. The general pattern is:

```lean
def describeExpr (e : Expr) : String :=
  match e with
  | .const n _ => s!"constant {n}"
  | .app _ _ => "application"
  | .lam n _ _ _ => s!"lambda {n}"
  | .forallE n _ _ _ => s!"function type, binder {n}"
  | .letE n _ _ _ _ => s!"let binding {n}"
  | .lit _ => "literal"
  | .sort _ => "sort"
  | .fvar id => s!"free variable {id}"
  | .mvar id => s!"metavariable {id}"
  | _ => "other expression form"
```

This is intentionally a shallow classifier. A production tool should recurse when it needs a full tree, and should account for all constructors relevant to its purpose. Do not assume every term is a constant or application.

## 4. Inspect declarations in the environment

A declaration is stored in an environment. The environment contains constants and metadata contributed by imported modules and commands already processed.

A command elaborator can inspect a declaration by name:

```lean
import Lean
open Lean Elab Command

elab "#inspect_decl " id:ident : command => do
  let env ← getEnv
  let name := id.getId
  match env.find? name with
  | none => logError m!"no declaration named {name}"
  | some info =>
      logInfo m!"name: {info.name}"
      logInfo m!"type: {info.type}"
      match info with
      | .defnInfo val => logInfo m!"value: {val.value}"
      | .thmInfo val => logInfo m!"theorem value: {val.value}"
      | .axiomInfo _ => logInfo "axiom: no value"
      | .opaqueInfo _ => logInfo "opaque declaration"
      | _ => logInfo "other declaration kind"
```

Then run:

```lean
def sample (n : Nat) := n + 1

theorem sample_spec (n : Nat) : sample n = n + 1 := rfl

#inspect_decl sample
#inspect_decl sample_spec
#inspect_decl Nat
```

This example illustrates the conceptual distinction between a definition with a value, a theorem, an axiom, and an opaque declaration. The precise fields and constructors of `ConstantInfo` are public API but are release-sensitive; use `#check Lean.ConstantInfo` and the source for the pinned release when adapting the command.

## 5. Infer types and normalize selectively

A common metaprogramming workflow is:

1. Elaborate syntax into an expression.
2. Infer its type with `inferType`.
3. Use the metavariable context and local context as required.
4. Normalize only as much as the task requires.

For example, a command can report the inferred type of a term:

```lean
import Lean
open Lean Elab Command Term

elab "#type_of " t:term : command => do
  liftTermElabM none do
    let e ← elabTerm t none
    let ty ← inferType e
    logInfo m!"{ty}"
```

Try the command with numerals, overloaded operators, polymorphic functions, and lambdas. Notice that the type may contain universe parameters, implicit arguments, or typeclass-determined constants that were absent from the source text.

Normalization should be deliberate. Full normalization can be expensive and may unfold definitions that the user expects to remain abstract. Use weak-head normalization when only the outer shape matters, and use transparency modes appropriate to the question. These operations belong to `MetaM`; a command elaborator commonly enters a term elaboration context through `liftTermElabM`.

## 6. Local variables, free variables, and metavariables

An `Expr` can refer to variables in several ways. Bound variables use de Bruijn indices and occur under binders. Free variables identify entries in a local context. Metavariables represent unknown expressions managed by the metavariable context.

A frequent beginner error is to treat an expression as a self-contained syntax tree. It may only make sense relative to a local context and metavariable context. When inspecting an expression produced inside a tactic or term elaborator, preserve the context in which it was created.

Useful experiments:

- Inspect the body of a lambda and observe how the bound variable is represented.
- Elaborate a term with an omitted type annotation and inspect the resulting metavariables before and after synthesis.
- Compare a local hypothesis with a global constant.
- Inspect the type of an expression before and after weak-head normalization.

## 7. Failure modes

### Parsing printed expressions

Pretty-printer output is for display, not a stable machine interface. Use `Expr` constructors and APIs.

### Ignoring the local context

A free variable identifier is meaningful only relative to the local context that declares it. Do not cache or reuse such expressions outside their context without a deliberate abstraction step.

### Confusing syntax and expressions

A `Syntax` node preserves parsed source structure; an `Expr` is an elaborated term. Macros operate on syntax, while type-directed metaprogramming generally operates on expressions.

### Unfolding too much

Normalization can cause performance problems and destroy useful abstraction boundaries. Prefer targeted operations and explain the transparency policy of a metaprogram.

### Assuming every declaration has a value

Axioms, opaque declarations, theorems, definitions, and inductive declarations have different `ConstantInfo` forms and different value visibility. Pattern-match on declaration kinds rather than assuming a `.value` field exists for all of them.

## 8. Exercises

1. Extend `#inspect_term` to recursively count constants, applications, binders, and literals.
2. Write a command that reports the inferred type and weak-head-normal form of a term.
3. Extend `#inspect_decl` to distinguish inductive types, constructors, recursors, axioms, theorems, and definitions.
4. Inspect a theorem proved with tactics and compare its expression with a theorem proved by `rfl`.
5. Elaborate a polymorphic expression and identify the universe levels and implicit arguments inserted by elaboration.
6. Add error handling for unknown names and malformed terms. Ensure that diagnostics point to the relevant syntax reference.

## Further reading

- [Metaprogramming in Lean 4: Expressions](https://leanprover-community.github.io/lean4-metaprogramming-book/main/03_expressions.html).
- Lean source: `src/Lean/Expr.lean`, `src/Lean/Environment.lean`, and the elaborator modules in the pinned repository.
- [Chapter 5: The core expression language](../02-kernel/expressions.md).
- [Chapter 11: Elaboration as type-directed constraint solving](../03-frontend/elaboration.md).
- [Appendix: Monads and contexts](../appendices/monads.md).
