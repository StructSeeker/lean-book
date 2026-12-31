import Lean

open Lean Elab Term Meta Tactic

/-- Macro expansion: the elaborator later resolves `+`. -/
syntax "double% " term : term
macro_rules
  | `(double% $n) => `($n + $n)

#eval double% 21

/-- Term elaboration with a fixed expected type for the child. -/
syntax "succNat% " term : term
elab_rules : term
  | `(succNat% $n) => do
      let n ← elabTerm n (some (mkConst ``Nat))
      let one := mkNatLit 1
      pure <| mkApp (mkApp (mkConst ``Nat.add) n) one

#eval succNat% 41

/-- A hygienic macro-introduced binder does not capture the caller's name. -/
def hidden : Nat := 100
syntax "withHidden% " term : term
macro_rules
  | `(withHidden% $body) => `(let hidden := 0; $body)

#eval withHidden% hidden

/-- A tactic that closes goals definitionally equal to `True`. -/
elab "solve_true%" : tactic => do
  let goal ← getMainGoal
  goal.withContext do
    let target ← instantiateMVars (← goal.getType)
    if ← isDefEq target (mkConst ``True) then
      goal.assign (mkConst ``True.intro)
      replaceMainGoal []
    else
      throwError "solve_true% expects a target definitionally equal to True"

example : True := by
  solve_true%

def TrueAlias : Prop := True

example : TrueAlias := by
  solve_true%

/-- A tiny top-level command that reports the number of constants. -/
syntax "#count_decls" : command
elab "#count_decls" : command => do
  let env ← getEnv
  let mut count := 0
  for _ in env.constants do
    count := count + 1
  logInfo m!"environment constants: {count}"

#count_decls
