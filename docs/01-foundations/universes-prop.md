# 2. Universes, `Prop`, and proof irrelevance

## 2.1 Why universes exist

A naive type theory with a type containing itself in the wrong way admits paradoxes. The familiar warning sign is an unrestricted judgment resembling `Type : Type`. Lean instead stratifies types into a hierarchy of sorts.

The notation is:

- `Prop` is `Sort 0`;
- `Type u` is `Sort (u + 1)`;
- `Type` is notation for `Type 0`.

The sort of a Pi type depends on the sorts of its domain and codomain. Universe levels may be parameters, successors, maxima, or imax expressions. `imax` is useful because a proposition-valued dependent function remains in `Prop` under impredicative quantification.

```lean
universe u v

#check Prop
#check Type
#check Type u
#check Sort u

universe u
#check (fun {α : Type u} (x : α) => x)
```

Use `set_option pp.universes true` when inspecting inferred universe levels.

## 2.2 Universe polymorphism

A definition can be polymorphic over universe levels:

```lean
universe u

def keep {α : Type u} (x : α) : α := x

#check keep
```

The declaration is not specialized to one fixed universe. Universe parameters are part of the declaration and are instantiated when the constant is used.

A frequent debugging mistake is to interpret every universe error as an ordinary type mismatch. Inspect the universe variables and constraints. If an object must be placed into a larger universe, `ULift` is one available encoding, but it should not be used as a reflexive fix before understanding the mismatch.

## 2.3 `Prop` and `Type` have different roles

`Prop` is impredicative: quantifying over propositions can still produce a proposition. It is also proof-irrelevant in Lean's kernel: any two proofs of the same proposition are treated as definitionally equal.

`Type u` is intended for computationally informative data. A `Subtype` stores a value together with a proof that it satisfies a predicate, while an `Exists` proposition asserts that a witness exists without making it freely extractable as data.

```lean
variable {α : Type}
variable (p : α → Prop)

#check {x : α // p x}   -- computationally informative subtype
#check ∃ x : α, p x     -- proposition
#check α × α            -- pair of data
#check α ∧ α            -- proposition
```

The restriction on eliminating arbitrary propositions into data is not a cosmetic inconvenience. It is related to proof irrelevance and erasure: an arbitrary proof should not carry computational information that a program can inspect. There are carefully specified exceptions for certain proposition-valued inductives with a single constructor and no informative fields.

## 2.4 Proof irrelevance and equality

If `h₁ h₂ : P` and `P : Prop`, Lean's kernel treats `h₁` and `h₂` as definitionally equal. This makes proof fields in structures easier to handle. For example, two subtype elements are equal once their underlying values are equal; the proof components do not require a separate proof-irrelevance axiom.

Do not confuse this with function extensionality. Equality of functions from pointwise equality is provided by `funext`; it is not obtained merely by proof irrelevance because functions are generally data in `Type`.

Likewise, propositional extensionality (`propext`) turns logical equivalence into equality of propositions. It is an axiom in Lean's foundational environment, distinct from the kernel's proof-irrelevance conversion behavior.

## 2.5 Axioms and constructive content

Lean supports constructive definitions and proofs, but its standard environment also makes classical reasoning available. The presence of `Classical.choice` or `Classical.em` in a proof dependency does not mean the kernel has been bypassed: axioms are explicit assumptions in the trusted foundation. It does mean the development is not constructive in the corresponding sense.

For computational definitions, distinguish:

- a proposition that is decidable and has an executable `Decidable` instance;
- a classical existence proof that does not provide a computational witness;
- a `noncomputable` definition whose body cannot be compiled as ordinary executable code.

Use `#print axioms name` to inspect dependencies of a declaration. The output is a useful audit, but it should be interpreted with an understanding of the axioms and the environment being imported.

## 2.6 Lean is not HoTT by default

Proof irrelevance for `Prop`, the treatment of equality, and the standard axioms mean Lean's ordinary foundational theory is not univalent type theory. In particular, one should not import HoTT intuitions about identity types wholesale. Lean remains extremely useful for formalizing category theory and homotopy-flavored mathematics, but its native equality and universe structure are not the same as a cubical or univalent foundation.

## Exercises

1. Use `#check` and `set_option pp.universes true` to inspect a polymorphic identity function.
2. Compare `Subtype` and `Exists` by trying to define a function that extracts a witness from each. Explain which elimination is permitted and why.
3. Use `#print axioms` on a theorem proved with `by_contra` and on a theorem proved constructively.
4. Prove a subtype equality from equality of its `.val` fields using the library's extensionality theorem.

## Further reading

- [Lean Type System reference](https://lean-lang.org/doc/reference/latest/)
- [Axioms reference](https://lean-lang.org/doc/reference/latest/)
- [Lean's formal type theory overview](https://lean-lang.org/papers/lean4.pdf)
