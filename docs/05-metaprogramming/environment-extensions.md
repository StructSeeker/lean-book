# 21. Commands, attributes, and environment extensions

> **Edition status:** Substantive chapter added in 0.4.0.  
> **Baseline:** Lean 4.37.1.

## 21.1 Why the environment needs extension points

The environment stores more than a mapping from declaration names to types and values. Lean features need tables for:
- simplifier lemmas;
- typeclass instances;
- coercions;
- notation and syntax registrations;
- custom pretty printers and delaborators;
- compiler metadata;
- user-defined indexes and registries.

A feature that adds a declaration may also need to register metadata so later commands can discover it. Lean's environment extensions provide a structured way to attach such state to an environment and, when appropriate, serialize it into module files.

The official reference describes environment extensions as additional tables associated with the environment and notes that many features, including simplifier lemmas and compiler intermediate representations, use them. See [Elaboration and Compilation](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/).

## 21.2 Environment values are persistent snapshots

Conceptually, the environment is an immutable value. Updating it yields a new environment snapshot. The command elaborator or compiler state then makes the new snapshot current for subsequent commands.

This is different from an ordinary global mutable hash map:
- a command sees the environment at its point in the file;
- imported modules contribute their declarations and extension data;
- later commands observe the updated environment;
- tooling and incremental elaboration can retain snapshots;
- environment extension updates are integrated into the module serialization pipeline.

The term “persistent environment extension” has a specific meaning: its entries can be serialized and imported through `.olean` files. It does not mean that a process-global database is modified.

## 21.3 Three types in a persistent environment extension

A general persistent environment extension is parameterized by three types:

```lean
PersistentEnvExtension α β σ
```

They have different roles:

| Type | Role |
|---|---|
| `α` | Serialized entry type stored in module data. |
| `β` | Value supplied when adding an entry in the current process. |
| `σ` | Efficient in-memory state used to answer queries. |

For simple extensions, `α` and `β` are the same. For more sophisticated extensions, `β` may contain information such as closures that cannot be serialized, while `α` stores a serializable representation.

The state `σ` might be a `NameMap`, `HashMap`, set, array, or custom structure. Choose it to support the queries that users of the extension will actually perform.

## 21.4 The module import lifecycle

At a high level, a persistent extension participates in the following lifecycle:

```text
extension registered during initialization
        ↓
commands add entries to current environment
        ↓
extension maintains in-memory state
        ↓
module is compiled and exported
        ↓
export function serializes entries
        ↓
another module imports dependency
        ↓
imported entries are made available
        ↓
new module continues adding entries
```

A persistent extension's imported data is organized by module. The extension's `addImportedFn` receives arrays of entries from imported modules and reconstructs the local state as needed.

The API documentation notes an important performance pattern: it is often better to query a module's imported entries only when needed than to eagerly merge all imported data into one global structure. The best choice depends on expected query patterns and index size.

## 21.5 Simple persistent extensions

`SimplePersistentEnvExtension` is appropriate when:
- each entry has a serializable representation;
- the same value can be used as the update input;
- the extension's state can be built by folding entries;
- no custom serialization pipeline is required.

The descriptor supplies:
- `name`;
- `addEntryFn`;
- `addImportedFn`;
- `toArrayFn`.

Registration is performed in an initialization block:

```lean
initialize myExtension : SimplePersistentEnvExtension Entry State ←
  registerSimplePersistentEnvExtension {
    name := `myExtension
    addEntryFn := addEntry
    addImportedFn := ...
    toArrayFn := ...
  }
```

This is an architectural sketch. The complete worked implementation appears in the laboratory and example project.

## 21.6 Worked extension: a persistent note index

Suppose a library wants to associate a short note with a name and retrieve the notes from later modules.

The entry type is `Name × String`; the query state is `NameMap String`.

```lean
import Lean

open Lean Elab Command

def addNote (state : NameMap String) (entry : Name × String) :
    NameMap String :=
  state.insert entry.1 entry.2

initialize noteExtension :
    SimplePersistentEnvExtension (Name × String) (NameMap String) ←
  registerSimplePersistentEnvExtension {
    name := `noteExtension
    addEntryFn := addNote
    addImportedFn := fun imported =>
      pure <| mkStateFromImportedEntries addNote {} imported
    toArrayFn := fun entries => entries.toArray
  }
```

The extension has two views:
- a serialized stream of `(name, note)` pairs;
- an in-memory `NameMap` for efficient lookup.

The import function folds imported entries into the map. The export function converts the local entry log into an array for serialization.

Commands can now update and query the extension:

```lean
syntax "#remember_note " ident str : command

elab_rules : command
  | `(#remember_note $n:ident $s:str) => do
      modifyEnv fun env =>
        noteExtension.addEntry env (n.getId, s.getString)

syntax "#show_notes" : command

elab "#show_notes" : command => do
  let state := noteExtension.getState (← getEnv)
  for (name, note) in state.toList do
    logInfo m!"{name}: {note}"
```

A producer module can contain:

```lean
#remember_note importantLemma "Used by the normalization proof"
```

A consumer module that imports the producer can run `#show_notes` and retrieve the imported entry. The example project includes separate producer and consumer modules so the import behavior can be exercised.

## 21.7 Why the extension entry is not just a new declaration

A note entry is metadata. It does not introduce a constant with a type and value, and it is not a proof. It is serialized and retrieved by an extension-specific mechanism.

If the note is intended to be documentation for a declaration, consider whether a docstring or attribute already expresses the intended semantics. Environment extensions are most useful when an extension needs a structured index that ordinary declarations do not provide.

## 21.8 Ephemeral versus persistent extensions

Not all environment extensions need to survive module boundaries.

- A persistent extension serializes entries into `.olean` data and restores them on import.
- A nonpersistent environment extension stores state associated with the current environment process but does not export entries in the same way.
- Scoped extension mechanisms can support section/namespace-local behavior, where entries are active only in the appropriate scope.

Choose based on the semantic lifetime of the metadata. A lookup table that must affect downstream imports needs persistence. A cache that can be recomputed locally may not.

## 21.9 Attributes are user-facing APIs over environment state

An attribute is a declaration annotation interpreted by an attribute implementation. Attributes may:
- validate a declaration;
- insert it into an extension table;
- associate a parameter with the declaration;
- generate additional code;
- create a scoped or local registration.

For example, `@[simp]` is not merely a comment on a theorem. It registers the theorem with the simplifier infrastructure. The simplifier later queries the relevant extension state.

Custom attributes usually combine:
1. syntax in the `attr` category;
2. an attribute implementation;
3. environment extension storage when entries must be queryable or persistent;
4. validation and diagnostics.

The attribute is the interface; the environment extension is often the data structure behind it.

## 21.10 Declaration attributes have scope and timing

Lean attributes can be global, local, or scoped. The precise scope behavior matters:
- a global attribute is intended to affect later uses and imported modules;
- a local attribute applies within its local section/namespace scope;
- a scoped attribute is activated by opening the corresponding namespace.

Attributes may also be applied as declaration modifiers or by a later `attribute` command. Some attributes run when a declaration is added; others may be applied later and update associated extension state.

Do not confuse a scoped attribute with a persistent extension. Persistence answers how data crosses module imports; scope answers where and when a registration is active.

## 21.11 Command elaborators and environment mutation

A command elaborator is appropriate when a new command must register or inspect extension data. Its environment can be read through `getEnv` and updated through `modifyEnv` or a higher-level declaration/attribute API.

For declarations, prefer established APIs such as the declaration elaboration machinery rather than bypassing checks or injecting raw kernel state. The kernel's guarantee applies when the declaration is added through the ordinary checked path.

A command elaborator that updates metadata is not automatically asserting a logical theorem. It is modifying compiler state. The extension author must define and document the invariants of that metadata.

## 21.12 Registration and initialization order

Environment extensions are registered during initialization. They receive an extension index used to store their state in the environment's extension array. This means registration has a lifecycle requirement: the extension must be registered as part of module initialization before the environment is used with that extension.

Use `initialize` for ordinary user-defined extensions. Built-in initialization facilities are intended for Lean's core startup machinery. A module that uses an extension must import the module that registers it, so the extension exists before its commands execute.

Do not register the same extension name repeatedly from different modules or attempt to create a new extension opportunistically every time a command runs.

## 21.13 Data structure and performance design

Choose `σ` based on read operations:
- a list is simple but can make lookups linear;
- a map supports keyed lookup;
- a set supports membership and deduplication;
- an array is useful for ordered iteration and compact storage.

Consider whether imports should be eagerly merged or queried per module. If the extension only stores metadata associated with declarations in the same module, module-indexed lookup can be efficient. If entries can refer to declarations in arbitrary modules, a global merged index may be simpler but more expensive.

Also consider deterministic export order. Stable ordering improves reproducibility, test behavior, and debugging.

## 21.14 Trust and correctness

Environment extensions are not kernel axioms. They are compiler metadata structures.

However, an extension can influence elaboration and proof construction. If a custom tactic or elaborator consults incorrect metadata, it may construct a bad candidate term. The kernel should reject an ill-typed term produced through the safe declaration path, but the extension may still produce incorrect diagnostics, omit useful declarations, or change automation behavior.

State clearly what an extension guarantees:
- an index is complete;
- entries are unique;
- declaration names exist;
- metadata is serializable;
- queries are deterministic;
- the extension does not claim more than kernel checking establishes.

## 21.15 Exercises

1. Implement the persistent note extension and query it in the same module.
2. Split it into a producer module and a consumer module. Confirm that an entry from the producer is available after import.
3. Replace `NameMap` with a different state structure and compare the query complexity.
4. Add duplicate detection to `addEntryFn`.
5. Design an attribute that registers declarations in a persistent set. State whether it should be global, local, or scoped.
6. Explain why `PersistentEnvExtension` has separate serialized-entry, update-entry, and state types.

## Further reading

- [Lean API: `Environment`](https://lean-lang.org/doc/api/Lean/Environment.html)
- [Lean API: `EnvExtension`](https://lean-lang.org/doc/api/Lean/EnvExtension.html)
- [Lean API: `Attributes`](https://lean-lang.org/doc/api/Lean/Attributes.html)
- [Lean Language Reference: Attributes](https://lean-lang.org/doc/reference/latest/Attributes/)
- [Lean Language Reference: Elaboration and Compilation](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/)
- [Persistent note extension laboratory](../10-laboratories/environment-extension.md)
