# 11. Elaboration as type-directed constraint solving

> **Edition status:** Expanded in 0.2.0.  
> **Baseline:** Lean 4.37.1.

## 11.1 The problem: source code intentionally leaves information implicit

Lean programs are not written in the same language that the kernel checks. A user may write:

```lean
def keep {α : Type} (x : α) : α := x

#check keep (17 : Nat)
```

The source omits the type parameter `α` at the use site. The numeral has a compact surface form. The parser recognizes notation, but the parser cannot know that `α` should be `Nat` merely from the characters in the file.

Other examples of intentionally omitted information include:

- implicit and strict-implicit parameters;
- universe levels;
- overloaded operators such as `+`;
- typeclass instance arguments;
- coercions between types;
- the type of a lambda binder when an expected function type is already available;
- proof terms represented by tactic scripts.

The elaborator turns this user-facing language into explicit core expressions and declarations. It is not merely a desugaring pass: its choices depend on typing information and constraints.

The official pipeline separates parsing, macro expansion, elaboration, kernel checking, and compilation, while emphasizing that these stages are interleaved at command granularity. See [Elaboration and Compilation](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/).

## 11.2 The central distinction: synthesis and checking

Bidirectional type systems distinguish two judgments:

\[
\Gamma \vdash e \Rightarrow A
\quad\text{(synthesize a type)}
\]

and

\[
\Gamma \vdash e \Leftarrow A
\quad\text{(check against an expected type)}.
\]

This is an explanatory model, not a complete formal specification of Lean's elaborator. It nevertheless explains an important everyday phenomenon: the same syntax may be easy to elaborate when an expected type is available and ambiguous when it is not.

For example, a lambda's body can often be checked after the expected function type supplies the binder type:

```lean
def increment : Nat → Nat :=
  fun n => n + 1
```

The expression `fun n => n + 1` is not interpreted in a vacuum. The declaration's expected type tells Lean that `n` is a `Nat`.

Likewise, a numeral can be interpreted using the expected type:

```lean
def answer : Nat := 42
```

The expected type participates in choosing an `OfNat` instance. It is not simply a later check applied after an entirely independent parse-time decision.

## 11.3 Elaboration is a sequence of interacting decisions

A useful model for term elaboration is:

1. Read syntax in a category and elaboration context.
2. Resolve identifiers as far as the current scope permits.
3. Create metavariables for omitted arguments, unknown types, and universe levels.
4. Elaborate subexpressions using synthesis or checking, according to available expected types.
5. Insert implicit arguments and resolve overloaded operations.
6. Create constraints for definitional equality, coercions, and typeclass instances.
7. Solve constraints that are currently determined.
8. Postpone constraints that need more information.
9. Retry pending work as assignments reveal more types.
10. Ensure that the final expression has no unresolved obligations required for the declaration.
11. Submit the resulting declaration to the kernel for checking.

This order is a conceptual dependency graph, not a promise that Lean executes one global pass in precisely this order. Real elaboration is recursive and interleaved. Solving one problem can change the information available to an earlier-looking expression.

## 11.4 Application elaboration: implicit arguments are ordinary arguments

Consider a polymorphic function:

```lean
def identity {α : Type} (x : α) : α := x
```

At a use site such as:

```lean
#check identity (17 : Nat)
```

the elaborator must construct an application whose core representation contains the relevant argument for `α`, even though the programmer did not write that argument explicitly.

A conceptual application procedure is:

1. Elaborate the function expression.
2. Infer or expose its function type.
3. For each binder, determine whether the argument is explicit, implicit, strict implicit, or instance implicit.
4. Create a metavariable for an omitted argument where appropriate.
5. Elaborate supplied arguments against the corresponding domains.
6. Instantiate dependent codomains with the arguments.
7. Continue until the source application is consumed.

The result is an ordinary core application tree. “Implicit” describes how an argument is supplied at the surface level; it does not make the argument disappear from the logical term.

## 11.5 Expected types flow inward

Expected types are among the most powerful sources of elaboration information.

```lean
def chooseNat : Nat :=
  if True then 1 else 2
```

The expected result type constrains the branches. The proposition used by `if` requires a decision procedure, which in ordinary elaboration is represented by a `Decidable` instance. The source expression is concise, but its elaborated term makes the relevant decision data and types explicit.

A good debugging technique is to add a type ascription at the smallest ambiguous subexpression:

```lean
#check (show Nat from 17)
```

This is usually more informative than adding a type ascription around the entire declaration, because it tells you exactly where you expect type information to enter.

## 11.6 Overloading is resolved by elaboration, not by the parser

The token `+` does not uniquely identify one function. In the common case it is notation for an overloaded operation, mediated by classes such as `HAdd`.

A term of the form:

```lean
#check (fun (n : Nat) => n + 1)
```

contains enough information to select the natural-number addition instance. In a more polymorphic term, the elaborator may need to create metavariables for the operand types, result type, and instance.

The same principle applies to numerals through `OfNat`, equality notation, comparison notation, collection notation, and many Mathlib-specific notations.

This has two consequences:

- syntax trees should not be read as though every operator already denotes one fixed global function;
- an elaboration error can be caused by missing type information rather than by a missing declaration.

## 11.7 Typeclass synthesis is a specialized subproblem

When the elaborator encounters an instance-implicit parameter, it creates an instance synthesis problem. For example, a function requiring `[Monoid α]` creates a request for a term of type `Monoid α`.

The synthesis procedure searches local and registered instances, instantiates candidates, and recursively tries to satisfy their prerequisites. The procedure is not unrestricted logical theorem proving. It follows dedicated rules involving priorities, reducibility, local instances, scoped instances, and recursion limits.

A successful synthesis result is still an ordinary term passed to the kernel. The class system changes how the term is found, not the fundamental typing discipline.

See [Typeclass synthesis and coercions](typeclasses-coercions.md) and the [official Type Classes chapter](https://lean-lang.org/doc/reference/latest/Type-Classes/).

## 11.8 Coercions are elaborated applications

A coercion is generally represented by an inserted function application, often found using a coercion typeclass. This means that an expression written as though it has type `B` may elaborate to a term that begins with a conversion function applied to an expression of type `A`.

The elaborator must decide whether the expected type calls for a coercion, whether a coercion path is available, and whether the inserted term type-checks. A coercion is therefore not a kernel-level subtyping relation that silently changes the type of a term.

When debugging:

```lean
set_option pp.all true in
#check (fun (n : Nat) => n + 1)
```

Inspect the explicit output and compare it with the surface expression. Use the coercion tracing facilities documented for the pinned version when the inserted conversion is not obvious.

See [Coercions](https://lean-lang.org/doc/reference/latest/Coercions/).

## 11.9 Elaboration and definitional equality

Elaboration uses definitional equality to solve type constraints. For example, a type alias may be definitionally equal to the type it names. The elaborator can ask whether two expressions are definitionally equal under a given transparency mode.

However:

- a conversion check asks whether two expressions are definitionally equal;
- a unification problem may also assign metavariables to make them equal;
- a rewrite theorem proves a propositional equality;
- `simp` applies a selected rewrite system.

These are related mechanisms, not interchangeable names for one operation.

A useful model is that elaboration uses a *metavariable-aware* form of definitional-equality reasoning, while the kernel checks the final completed expression using kernel conversion. See [Kernel algorithms](../02-kernel/kernel-algorithms.md) and [Metavariables and unification](metavariables-unification.md).

## 11.10 Term elaboration, command elaboration, and tactics

Lean has distinct elaboration entry points for different kinds of syntax.

| Kind | Typical input | Result or effect |
|---|---|---|
| Term elaboration | `term` syntax | A core `Expr`, with associated metadata and constraints. |
| Command elaboration | top-level `command` syntax | Environment changes, declarations, syntax/attribute registration, messages, and other effects. |
| Tactic elaboration | `tactic` syntax inside a proof | Goal-state transformations, ultimately producing assignments to proof metavariables. |

A `def` command invokes command-level machinery that elaborates its type and value, constructs the declaration, and submits it for checking. A `by` block is a term whose internal tactic syntax is interpreted by tactic elaboration. The result must still be a term of the declared proposition.

This is why it is misleading to say “the tactic proves the theorem instead of Lean.” A tactic is an elaboration-time program that constructs a term; the kernel checks the term.

## 11.11 Pattern matching and recursion are transformed before kernel checking

Surface pattern matching is not a primitive kernel expression. The elaborator compiles it into auxiliary matcher functions and recursor applications. Recursive definitions require an additional step: accepted recursion is transformed into core constructions that satisfy the kernel's termination and typing discipline.

The official reference describes a two-stage process for recursive definitions: pattern matching is first elaborated using matcher functions, then recursive calls are transformed into recursor-based, well-founded, or supported partial-recursion forms for the kernel-facing declaration. The compiler may receive a different pre-definition so executable recursion can be preserved. See [the official recursion/elaboration account](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/).

This explains a useful apparent paradox: a definition can have a complicated surface `match` and recursive syntax even though the kernel's core language is much smaller.

## 11.12 Why `#check` can display unresolved metavariables

Not every interactive command has the same finalization requirements as adding a checked declaration. In particular, `#check` is useful for exploring a partially determined term. For example, a lambda whose element type is never constrained may be displayed with a metavariable in its type.

This behavior is documented in [Checking Types](https://lean-lang.org/doc/reference/latest/Interacting-with-Lean/). Do not infer from a successful exploratory `#check` that an ordinary theorem or definition may be stored with arbitrary unsolved metavariables.

## 11.13 A practical elaboration debugging procedure

When a term fails to elaborate, use the following sequence:

1. **Inspect the parsed form.** Is the syntax you intended actually what the parser produced?
2. **Expand notation mentally or explicitly.** Identify the overloaded operation or macro involved.
3. **Expose implicit arguments.** Use `set_option pp.explicit true` or `pp.all` in a minimal example.
4. **Add local expected types.** Constrain the smallest ambiguous subterm.
5. **Check universe information.** Turn on universe printing if a polymorphic constraint is suspect.
6. **Trace instances.** Do this only after identifying an instance-implicit request.
7. **Inspect coercions.** Confirm whether an inserted conversion is available and has the intended direction.
8. **Inspect metavariables.** Determine which unknown is unresolved and what context it was created in.
9. **Check transparency.** If a type appears definitionally equal but fails conversion, inspect the reducibility mode and declaration kind.
10. **Reduce the example.** Remove unrelated commands, imports, notation, and instances until the true constraint remains.

The point is to identify the *kind of problem* before changing the code. A missing instance, a universe inconsistency, and an expected-type mismatch require different remedies.

## 11.14 Exercises

1. Elaborate `identity (17 : Nat)` and inspect the explicit arguments.
2. Compare `#check (fun x => [x])` with `#check (fun (x : Nat) => [x])`. Explain the difference in information available to the elaborator.
3. Introduce a polymorphic function using `HAdd` or `OfNat`, then add only the smallest possible type ascription that makes its use elaborate.
4. Define a small function by pattern matching. Inspect its printed declaration and compare the result with the source.
5. Write a term that requires a coercion, then inspect the fully explicit elaborated form.

## Further reading

- [Elaboration and Compilation](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/)
- [Checking Types](https://lean-lang.org/doc/reference/latest/Interacting-with-Lean/)
- [Metavariables and unification](metavariables-unification.md)
- [Typeclass synthesis and coercions](typeclasses-coercions.md)
- [Lean 4 metaprogramming book](https://github.com/leanprover-community/lean4-metaprogramming-book)
