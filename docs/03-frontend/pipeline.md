# 9. The processing pipeline

## 9.1 A useful high-level model

Lean's processing of source code can be described through several stages:

```text
characters
   ↓
parser
   ↓
Syntax trees
   ↓
macro expansion and elaboration
   ↓
core Expr / declarations + editor metadata
   ↓
kernel checking
   ↓
environment update
   ↓
compiler and runtime (for executable definitions)
```

This diagram is conceptual, not a claim that the compiler runs after every command in a single linear pass. Lean processes top-level commands incrementally. Macro expansion is interleaved with elaboration: a macro can remain nested inside a larger syntax tree until the elaborator reaches that portion.

## 9.2 Parsing

The parser consumes characters and produces `Syntax`. Lean's parser is extensible. New syntax categories and parser rules can be registered, so `Syntax` is a general representation rather than a closed AST corresponding to a fixed grammar.

Parsing does not generally resolve the semantic meaning of identifiers, insert implicit arguments, or determine overloaded operations. Those are elaboration tasks.

## 9.3 Macro expansion

Macros transform syntax into syntax. They are useful for syntactic sugar and for domain-specific surface forms. A macro does not need to construct a kernel expression; it can expand into ordinary Lean syntax that is later elaborated.

Macro hygiene and scoped name behavior matter because generated identifiers must not accidentally capture or be captured by identifiers in the surrounding program. Prefer syntax quotations and the documented hygiene mechanisms over hand-building raw syntax nodes.

## 9.4 Elaboration

Elaboration turns user-facing syntax into explicit expressions and declarations. It resolves names, inserts implicit arguments and coercions, synthesizes typeclass instances, interprets overloaded notation, infers universe levels, and solves definitional-equality constraints. Tactic execution is a specialized form of term elaboration.

Elaboration is not merely desugaring. It is type-directed and may involve search, postponed constraints, and multiple passes through an expression.

## 9.5 Kernel checking

The kernel checks the elaborated declaration. This separation is what allows the frontend to be sophisticated without requiring every frontend component to be part of the trusted logical core.

The kernel does not verify that the elaborator chose the “best” implicit argument or that a macro author designed intuitive syntax. It verifies that the generated declaration is admissible in the core theory.

## 9.6 Compilation

Compilation is separate from kernel checking. The compiler translates executable definitions into an intermediate representation and then into code. The kernel's reduction rules define conversion for proofs and type checking; the compiler/runtime implement program execution efficiently. One must not infer that `#eval`, `#reduce`, `decide`, and `native_decide` all use the same evaluator or carry the same trust assumptions.

## 9.7 The recurring trace exercise

Use the following declaration as a trace target:

```lean
def mapLike {α β : Type} (f : α → β) : List α → List β
  | [] => []
  | x :: xs => f x :: mapLike f xs
```

Questions to investigate:

1. Which parts of the source are grammar and which are elaboration conventions?
2. What is the parsed representation of the equation clauses?
3. Which implicit parameters and universe levels are inferred?
4. Which auxiliary declarations and equation theorems are produced?
5. What recursor-based expression is ultimately checked?
6. What compiled code is generated?

Do not expect one source construct to correspond to one core expression. The frontend may generate auxiliaries and rewrite the declaration substantially.

## 9.8 Source landmarks

Start with the official reference's “Elaboration and Compilation” chapter. Then navigate from the parser and elaborator entry points in the source at the pinned tag. Source filenames and internal APIs can move, so treat the current API docs and source tree as authoritative for the chosen release.

## Further reading

- [Elaboration and Compilation](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/)
- [Lean metaprogramming book](https://github.com/leanprover-community/lean4-metaprogramming-book)
