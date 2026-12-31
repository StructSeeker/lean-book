# Glossary

This glossary uses Lean-specific meanings where a term has several meanings in programming-language theory or mathematics.

- **Abbreviation (`abbrev`):** a definition intended to be transparently unfolded by elaboration and reduction more readily than an ordinary `def`.
- **Application:** applying a function expression to an argument; represented by `Expr.app` in core expressions.
- **Axiom:** a declaration accepted as an assumption, without a proof body.
- **Binder:** a construct that introduces a variable, such as `fun`, `∀`, or `let`.
- **Bound variable:** a variable represented by an index relative to surrounding binders in a locally nameless expression representation.
- **Coercion:** an elaboration-inserted conversion function that adapts an expression to an expected type.
- **Command:** a top-level syntactic unit that can update the environment or command state.
- **Compilation unit / module:** a source file with a module identity and import boundary.
- **Congruence theorem:** a theorem describing when a relation is preserved by applying a function or constructor to related arguments.
- **Conversion:** the kernel's definitional-equality relation used in type checking.
- **Declaration:** a named object entered into the environment, such as a definition, theorem, axiom, or inductive type.
- **Definitional equality:** equality recognized by computation and the kernel's conversion rules, rather than by an arbitrary proposition-level proof.
- **Elaboration:** interpretation of user-facing syntax into explicit core terms and declarations, guided by expected types and context.
- **Environment:** the collection of declarations and associated extension state available at a point in compilation.
- **Environment extension:** persistent or scoped data associated with the environment, used by features such as attributes and syntax registrations.
- **Expression (`Expr`):** Lean's internal representation of core terms.
- **Facet:** a particular build artifact or operation associated with a Lake target, such as an object or interface artifact.
- **Free variable:** a local variable represented by an identifier and interpreted through a local context.
- **Heartbeat:** a unit in Lean's resource-accounting mechanism for limiting elaboration and metaprogram execution.
- **Inductive family:** an inductive type whose type depends on one or more indices.
- **Instance synthesis:** search for a term inhabiting an instance-implicit typeclass argument.
- **Kernel:** the trusted core type checker.
- **Macro:** a syntax-to-syntax transformation.
- **Metavariable:** a contextual unknown to be solved during elaboration or tactic execution.
- **Module:** a compiled Lean source unit, distinct from a namespace.
- **Namespace:** a naming convention and scope for declarations; it is not itself a compilation unit.
- **Opaque constant:** a declaration whose body is not available for ordinary definitional unfolding.
- **Parser:** the component translating source characters into syntax trees.
- **Persistent environment extension:** an extension whose data can be serialized and reconstructed across module imports.
- **Recursor:** the eliminator generated for an inductive declaration.
- **Reducibility / transparency:** controls governing which definitions may be unfolded during meta-level reasoning and conversion checks.
- **Simp set:** the collection of theorem rules used by the simplifier.
- **Syntax (`Syntax`):** parsed source representation, distinct from core expressions.
- **TCB:** trusted computing base; components whose correctness is relied upon for a stated guarantee.
- **Term elaborator:** a component that interprets syntax in a term context and produces an expression.
- **Typeclass:** a structure used for ad-hoc polymorphism and automatically synthesized instance arguments.
- **Universe:** a level in the hierarchy of sorts.
- **Weak-head normal form (WHNF):** a form reduced enough to expose the outermost constructor or binder, without necessarily normalizing subexpressions.

## Related concepts

- [Type theory](../01-foundations/type-theory.md)
- [Kernel expressions](../02-kernel/expressions.md)
- [Elaboration](../03-frontend/elaboration.md)
- [Metaprogramming monads](../05-metaprogramming/monad-architecture.md)
- [Lake and modules](../09-ecosystem/modules-lake.md)
