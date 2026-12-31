import Mathlib

example (P Q : Prop) (hp : P) (hpq : P → Q) : Q := by
  aesop

example (n : Nat) : n + 0 = n := by
  simp

example (a b : Nat) (h : a ≤ b) : a + 5 ≤ b + 5 := by
  omega

example (x y : ℤ) :
    (x + y) * (x + y) = x*x + 2*x*y + y*y := by
  ring

example : (12345 : Nat) * 67890 = 838102050 := by
  norm_num

theorem small_decision_example : (7 : Nat) < 8 := by
  decide

#print axioms small_decision_example

theorem native_decision_example : (List.range 10000).length = 10000 := by
  native_decide

#print axioms native_decision_example

example (a b c : Nat)
    (hab : a = b) (hbc : b = c) : a = c := by
  grind
