import Lean

universe u

def keep {α : Type u} (x : α) : α := x

def twice (n : Nat) : Nat := n + n

example (n : Nat) : twice n = n + n := by
  rfl

example (P : Prop) (h : P) : P := h

#check Lean.Expr
#check Lean.Environment
#print twice
#print axioms keep
