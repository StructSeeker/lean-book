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

#remember_note importantLemma "Used by the normalization proof"
#remember_note helper "Avoid unfolding in routine proofs"

#show_notes
