# Part I — Foundations: the calculus Lean uses

This part establishes the formal setting before turning to implementation. Its purpose is not to present a complete metatheory of Lean, but to make the core design legible: dependent functions, universes, propositions, inductive families, equality, and quotients.

**Prerequisites:** a working knowledge of lambda calculus, type systems, and inductive types.  
**Next:** [Part II — The kernel](../02-kernel/README.md).

## Learning objectives

After this part, you should be able to:

- distinguish a term from its type and a proposition from its proof;
- read dependent function and pair types;
- explain the role of universes and the distinction between `Prop` and `Type`;
- derive simple eliminators for inductive types;
- distinguish definitional equality from propositional equality;
- explain why Lean's proof irrelevance and quotient support matter;
- distinguish logical validity, definitional reduction, and executable computation;
- explain decidability, classical choice, axioms, and noncomputable definitions.

The key discipline is to avoid collapsing the formal theory, the surface syntax, and a particular implementation into one notion of “what Lean does.”
