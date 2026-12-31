import Mathlib

#check Monoid
#check Ring
#check Module
#check LinearMap
#check RingHom

example (a b : ℤ) : a + b = b + a := by
  exact add_comm a b

example (n : Nat) : n + 0 = n := by
  simp
