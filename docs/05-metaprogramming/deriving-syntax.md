# 22. Deriving handlers and syntax extensions

> **Edition status:** Substantive chapter added in 0.4.0.  
> **Baseline:** Lean 4.37.1.

## 22.1 Deriving is controlled code generation

A declaration such as:

```lean
inductive Color where
  | red
  | green
  | blue
  deriving Repr, DecidableEq
```

asks Lean to generate instances for the new type. The generated instances are ordinary declarations. Their terms are elaborated and checked.

The deriving mechanism is therefore a code-generation framework attached to declaration elaboration, not a kernel primitive for typeclass instances.

Lean supports deriving both as part of a type declaration and as a later command:

```lean
deriving instance Repr, DecidableEq for Color
```

The latter form is useful when a type's declaration should remain separate from the derivation policy.

## 22.2 A table of handlers

Deriving uses a table that associates class names with handler programs. A handler receives the names of the types in the mutual inductive block and returns whether it handled the request.

The documented handler interface is:

```lean
Array Name → CommandElabM Bool
```

The Boolean result is meaningful:
- `true`: the handler successfully generated the requested instance(s), so no later handler should handle this class request;
- `false`: the handler declines, allowing the next registered handler to try.

This is a small extensible protocol. It lets Lean add built-in and library-provided derivation strategies without making every class a kernel-level special case.

## 22.3 Registering a handler

The registration function is `Lean.Elab.registerDerivingHandler`. It is intended to be called from an `initialize` block.

A handler should:
1. inspect the requested declaration names;
2. determine whether its class can be derived for those declarations;
3. elaborate or generate the instance declarations;
4. return `true` only when it has completed the request;
5. return `false` without partially changing the environment when it declines.

The last rule is important. A handler that mutates the environment and then returns `false` can leave confusing partial effects for later handlers.

The core library has handlers for common classes such as `BEq`, `DecidableEq`, `Hashable`, `Inhabited`, `Ord`, `Repr`, and others. The complete list is version-sensitive; consult the pinned API documentation.

## 22.4 Deriving and mutual declarations

A deriving handler may be invoked with multiple declaration names because a `mutual` block introduces a group of inductive types. The handler must either support the group or decline.

For recursive structures, the derived instance may itself need recursive functions over constructors. The derivation algorithm must understand parameters, fields, recursive occurrences, and universe levels. If the type shape is outside its supported fragment, it should fail with a useful error or decline to another handler where the protocol permits.

## 22.5 A sketch of a custom handler

The handler implementation depends on the class being derived. A minimal registration sketch looks like:

```lean
import Lean

open Lean Elab Command

def myHandler (declNames : Array Name) : CommandElabM Bool := do
  -- Inspect the declarations and determine whether this handler applies.
  -- Generate checked declarations only after the applicability check.
  return false

initialize
  registerDerivingHandler ``MyClass myHandler
```

This handler intentionally declines. It demonstrates the registration point without pretending that arbitrary instance generation is a one-line operation.

A real handler must construct the instance type and value, usually by inspecting the declaration metadata and generating syntax or expressions. Use existing handlers in Lean's source as the reference implementation for the desired class.

## 22.6 Syntax extensions are separate from deriving

A deriving handler runs after Lean has recognized a deriving request. It does not define the grammar of the deriving clause itself.

Syntax extensions provide the parser rules for new forms. Macros or elaborators give those forms meaning. Deriving, attributes, commands, and tactics are all separate extension points even when one feature uses several of them.

This distinction helps avoid a common design mistake: trying to implement everything in a macro when the task needs to inspect declarations or create environment state.

## 22.7 Attributes as extensible compile-time annotations

Attributes associate metadata or behavior with declarations. An attribute can use:
- an attribute syntax declaration;
- an implementation registered with Lean's attribute system;
- persistent extension storage;
- validation or post-application callbacks.

Examples of built-in attributes include `simp`, `instance`, `ext`, `inline`, `reducible`, and many others. Their semantics differ: some add an entry to a table, some influence elaboration or reduction, and some affect compilation.

An attribute should be documented as an API:
- which declarations accept it;
- what validation it performs;
- what scope is used;
- whether order matters;
- what effect it has on later commands;
- whether its data is imported into dependent modules.

See [Attributes](https://lean-lang.org/doc/reference/latest/Attributes/).

## 22.8 Notation, macros, elaborators, and delaborators

A complete language extension often has both an input and an output side:

| Mechanism | Direction | Purpose |
|---|---|---|
| Parser syntax | Text → `Syntax` | Recognize the new form. |
| Macro | `Syntax` → `Syntax` | Rewrite into existing syntax. |
| Elaborator | `Syntax` → `Expr` or command effects | Give the form semantic meaning. |
| Unexpander | `Syntax` → `Syntax` | Recover preferred surface notation from an encoding. |
| Delaborator | `Expr` → `Syntax` | Pretty-print core expressions using the new notation. |

If an extension only supports input syntax, users may see low-level core terms in error messages, `#check`, or the editor. Output extensions can make the feature feel like a native part of Lean.

Unexpanders are associated with macro-like encodings. Delaborators are associated with expression forms and pretty-printing. They should preserve correctness and avoid making pretty-printing ambiguous or misleading.

## 22.9 Choosing an extension mechanism

Use the narrowest mechanism that provides the required information:

1. New spelling only: notation.
2. New syntax that expands to existing syntax: macro.
3. New syntax whose meaning depends on type or local context: term elaborator.
4. New proof script built from existing tactics: tactic macro.
5. New proof automation with custom goal search: tactic elaborator.
6. New top-level declaration or metadata command: command elaborator.
7. New declaration annotation: attribute.
8. New generated instance from a type declaration: deriving handler.
9. New preferred output syntax: unexpander or delaborator.

An extension may combine mechanisms, but each layer should have a clear responsibility.

## 22.10 Failure modes

### Deriving handler returns `true` too early

If it claims success without generating every requested declaration, later elaboration fails with missing instances.

### Handler mutates state and returns `false`

This violates the intended fallback protocol. Perform applicability checks before irreversible effects or use supported state restoration.

### Generated instance has unresolved metavariables

A metaprogram can construct an incomplete expression; the ordinary declaration checker still rejects unresolved obligations or an ill-typed result.

### Attribute stores data that cannot be serialized

If the data must survive imports, use an appropriate serializable entry type rather than trying to serialize a closure or process-local object.

### Input notation prints poorly

The extension may elaborate correctly but expose raw core expressions in output. Add an unexpander or delaborator when a stable and unambiguous preferred syntax exists.

## 22.11 Exercises

1. Inspect the built-in `Repr` deriving handler and identify how it handles constructors and fields.
2. Implement a handler for a deliberately small class and a restricted enumeration type.
3. Explain why the handler needs to receive all names in a mutual block.
4. Add an attribute that records a declaration name in a persistent environment extension.
5. Build a syntax extension with a macro and compare it with a term elaborator that uses an expected type.
6. Add output support so a generated expression is printed using the extension's surface notation.

## Further reading

- [Lean Language Reference: Deriving Instances](https://lean-lang.org/doc/reference/latest/Type-Classes/Deriving-Instances/)
- [Lean API: Deriving](https://lean-lang.org/doc/api/Lean/Elab/Deriving/Basic.html)
- [Lean Language Reference: Attributes](https://lean-lang.org/doc/reference/latest/Attributes/)
- [Lean Language Reference: Extending Lean's Output](https://lean-lang.org/doc/reference/latest/Notations-and-Macros/Extending-Lean___s-Output/)
- [Metaprogramming monad architecture](monad-architecture.md)
- [Persistent environment extensions](environment-extensions.md)
