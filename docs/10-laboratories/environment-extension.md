# Laboratory: a persistent environment extension

> **Edition status:** Completed in 0.4.0.  
> **Expected baseline:** Lean 4.37.1. The multi-module persistence behavior should be tested with Lake.

## Goal

Implement a tiny index of notes attached to names. Add entries in one module, export them, and query them from a downstream module.

This lab is about compiler metadata, not theorem proving.

## 1. Producer module

Create `Notes.lean`:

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

Add entries:

```lean
#remember_note importantLemma "Used in the normalization proof"
#remember_note helper "Avoid unfolding this in routine proofs"

#show_notes
```

## 2. Consumer module

Create `UseNotes.lean`:

```lean
import Notes

#show_notes

#remember_note downstream "Added by the importing module"
#show_notes
```

Build both modules with Lake. The imported module's serialized extension entries should be available to the consumer.

## 3. Understand the descriptor

The extension has three type parameters:

```lean
SimplePersistentEnvExtension (Name × String) (NameMap String)
```

The entry is `(Name × String)`. The state is `NameMap String`. The simple extension uses the same entry type for updates and serialization.

- `addEntryFn` updates the in-memory state.
- `addImportedFn` reconstructs state from imported modules' entry arrays.
- `toArrayFn` serializes the local entry log.
- `getState` returns the current accumulated state.
- `addEntry` returns an updated environment value.

## 4. Experiments

1. Import the producer module twice through two different dependency paths and observe whether duplicate entries matter.
2. Add an update policy: overwrite old notes or keep the first note.
3. Replace `NameMap` with a list and compare lookup behavior.
4. Sort the serialized entries to make the exported representation deterministic.
5. Extend the command to query one name instead of dumping all entries.
6. Change the entry type to a custom structure and derive `Inhabited` and `Repr` where appropriate.

## 5. Design questions

- Does the extension need to be persistent across imports?
- Must it retain ordering?
- Can its entries be serialized?
- Is eager reconstruction of all imported entries appropriate?
- Are entries associated with declarations in their defining module only, or can they refer across modules?
- Does the extension's state need to be updated by an attribute instead of a command?

## Further reading

- [Lean API: `Environment`](https://lean-lang.org/doc/api/Lean/Environment.html)
- [Lean API: `EnvExtension`](https://lean-lang.org/doc/api/Lean/EnvExtension.html)
- [Commands, attributes, and environment extensions](../05-metaprogramming/environment-extensions.md)
