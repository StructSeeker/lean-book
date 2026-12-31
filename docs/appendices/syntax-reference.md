# Syntax and command reference

This appendix is a compact map of common Lean surface forms. It is not a complete grammar: notation, macros, scoped syntax, and imported libraries can extend the language. Read entries as descriptions of the standard language and core conventions, not as a promise that every notation is available without imports.

## 1. Terms and binders

| Form | Reading / role | Notes |
|---|---|---|
| `fun x : α => t` | Lambda abstraction | Introduces a term-level binder |
| `∀ x : α, P x` | Dependent function / universal quantification | In `Prop`, represents universal quantification |
| `α → β` | Nondependent function type | Notation for a `forall` with an unused binder |
| `let x := t; u` | Local let-binding | `x` is available in `u` |
| `have h : P := p` | Local proof/term binding | Common in tactic-style proof blocks |
| `show P` | State the intended type | Often guides elaboration or clarifies a goal |
| `by ...` | Tactic proof block | Elaborates tactics into a proof term |
| `do ...` | Monadic sequencing | Elaborates into operations in a suitable monad |
| `if h : p then a else b` | Dependent conditional | Branches can use the proof `h` |
| `match e with ...` | Pattern matching | May compile to recursor applications |
| `⟨a, b⟩` | Constructor notation | Meaning depends on expected type |
| `rfl` | Reflexivity proof | Closes goals by definitional equality |

## 2. Declaration forms

| Form | Purpose | Important distinction |
|---|---|---|
| `def f ... := ...` | Define a term | Usually reducible according to transparency settings |
| `theorem t : P := ...` | Declare a proof | Proof declaration is opaque for ordinary unfolding |
| `abbrev f := ...` | Abbreviation | Intended for more transparent unfolding |
| `opaque f : α := ...` | Opaque definition | Body is not ordinarily unfolded by conversion |
| `axiom a : P` | Add an assumption | No proof body is checked |
| `inductive T ... where ...` | Declare an inductive type | Generates constructors and eliminators |
| `structure S ... where ...` | Declare a structure | A specialized inductive declaration with fields/projections |
| `class C ... where ...` | Declare a typeclass | Structure plus instance-synthesis conventions |
| `instance : C α := ...` | Register an instance | Makes a term available to typeclass search |
| `namespace N ... end N` | Group names | Does not create a runtime or logical module |
| `section ... end` | Scope local variables/options/attributes | Section variables can be generalized |
| `mutual ... end` | Mutually recursive declarations | Used when recursion crosses declaration boundaries |

## 3. Imports, namespaces, and notation

| Form | Purpose |
|---|---|
| `import A.B` | Import a module |
| `open N` | Make names from namespace `N` available unqualified |
| `open scoped S` | Activate scoped notation/instances in scope |
| `export N (x y)` | Re-export selected names under the current namespace context |
| `namespace N` | Begin a namespace |
| `variable (x : α)` | Declare a section/local variable |
| `universe u v` | Declare universe parameters |
| `set_option trace.Meta.isDefEq true` | Set an option in the current scope |
| `local notation ...` | Introduce notation locally |
| `scoped notation ...` | Introduce notation activated by `open scoped` |
| `infixl`, `infixr`, `prefix`, `postfix` | Declare operator notation and associativity/precedence |

Namespaces organize names; modules organize compilation and import boundaries. These concepts are related but not interchangeable.

## 4. Syntax extension forms

| Form | Layer | Purpose |
|---|---|---|
| `syntax ... : term` | Parser | Add a syntax production |
| `syntax ... : command` | Parser | Add command syntax |
| `syntax ... : tactic` | Parser | Add tactic syntax |
| `macro_rules \| ... => ...` | Macro expansion | Rewrite syntax into syntax |
| `macro "kw" ... : term => ...` | Macro expansion | Define a syntax-directed macro |
| `elab "kw" ... : term => ...` | Elaboration | Elaborate custom term syntax |
| `elab "kw" ... : command => ...` | Command elaboration | Implement a top-level command |
| `elab "kw" ... : tactic => ...` | Tactic elaboration | Implement a tactic with proof-state access |
| `@[term_elab ...]` | Elaboration registration | Register a term elaborator for syntax |
| `declare_syntax_cat name` | Parser | Declare a custom syntax category |

A syntax production determines what parses. A macro determines a syntax transformation. An elaborator determines how syntax is interpreted in a typing and environment context.

## 5. Common proof and tactic forms

| Form | Intended use |
|---|---|
| `intro x` | Introduce a binder into the local context |
| `exact h` | Supply a term matching the target |
| `apply f` | Match the target against a function's result and create obligations |
| `refine t` | Supply a partial term with holes to be solved |
| `constructor` | Apply a suitable constructor to the target |
| `cases h` | Eliminate an inductive object by cases |
| `induction n` | Perform induction using an eliminator |
| `rcases h with ...` | Destructure inductive data/proofs |
| `rw [h]` | Rewrite using an equality or iff theorem |
| `simp [f, h]` | Simplify using simp rules and supplied declarations |
| `simpa using h` | Simplify source and target while closing the goal |
| `change P` | Replace target by a definitionally equal form |
| `calc ...` | Build a chain of relations |
| `by_cases h : P` | Split on a proposition with a `Decidable` instance |
| `by_contra h` | Prove by contradiction, typically using classical reasoning where needed |
| `omega` | Solve supported linear arithmetic goals over Presburger-style domains |
| `decide` | Close a decidable proposition by computation in the kernel |
| `native_decide` | Use compiled evaluation for a decidable proposition; see trust caveats |

The tactic list is illustrative. Tactics are commands in a proof language; their successful execution must ultimately produce a term accepted by the kernel, subject to the trust caveats discussed in [validation](../09-ecosystem/validation.md).

## 6. Attributes and command modifiers

| Form | Role |
|---|---|
| `@[simp]` | Add a declaration to the simplifier's rule set |
| `@[instance]` | Register an instance (usually written with `instance`) |
| `@[inline]` | Influence compiler inlining |
| `@[extern "symbol"]` | Connect a declaration to an external implementation |
| `@[export name]` | Export a Lean declaration under a symbol name |
| `@[implemented_by f]` | Associate an alternative implementation for execution |
| `private def` | Restrict name visibility to the module's private namespace mechanism |
| `protected def` | Require qualified access through the declaring namespace convention |
| `noncomputable def` | Permit classical/noncomputable dependencies in a definition |
| `unsafe def` | Mark a declaration as using unsafe facilities |
| `partial def` | Permit partial recursive computation with restricted logical use |

Attributes have subsystem-specific semantics. Do not infer that an attribute is harmless merely because it does not change the declaration's displayed type.

## 7. Command-line and project commands

| Command | Purpose |
|---|---|
| `lean file.lean` | Elaborate/check a Lean file |
| `lake init name` | Initialize a Lake project |
| `lake build` | Build configured targets |
| `lake env lean file.lean` | Run Lean in the project's configured environment |
| `lake update` | Resolve/update dependencies and manifest |
| `lake exe name` | Run a configured executable target |
| `#check e` | Display the inferred type of an expression |
| `#print n` | Print a declaration |
| `#eval e` | Evaluate a computational expression |
| `#reduce e` | Request kernel-style reduction for inspection |
| `#synth C α` | Ask for an instance term |
| `#where` | Inspect the current namespace context |
| `#guard_msgs` | Assert expected diagnostics in tests |

## 8. Reading syntax correctly

The same token can be interpreted differently depending on parser category, precedence, expected type, namespace openings, and imported notation. When a term surprises you, diagnose in this order:

1. What syntax tree was parsed?
2. Which macro expansions ran?
3. What expected type and local context were available?
4. Which implicit arguments, coercions, and instances were synthesized?
5. What core expression was produced?
6. Does the kernel accept the resulting declaration or proof?

See [syntax and macros](../03-frontend/syntax-macros.md), [elaboration](../03-frontend/elaboration.md), and [typeclass synthesis](../03-frontend/typeclasses-coercions.md).
