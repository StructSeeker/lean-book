# Part III — The frontend: from source to expressions

This part is the bridge between the language users write and the core language checked by the kernel. It is central to understanding why Lean feels expressive while its kernel remains comparatively small.

**Prerequisites:** Parts I and II.  
**Guiding distinction:** parsing, macro expansion, elaboration, kernel checking, and compilation are different activities, even though their execution is interleaved at command granularity.


## The frontend as a constraint-solving system

This part should be read after the kernel part. The elaborator is not a second kernel: it is a type-directed translator that resolves surface-language choices and constructs explicit terms. It uses metavariables and a unification procedure while doing so. Info Trees preserve source-oriented information for the editor, but they are not part of the proof term.

For a focused advanced reading sequence:

1. [The processing pipeline](pipeline.md)
2. [Syntax trees, parsers, and macros](syntax-macros.md)
3. [Elaboration](elaboration.md)
4. [Metavariables and unification](metavariables-unification.md)
5. [Typeclass synthesis and coercions](typeclasses-coercions.md)
6. [Info Trees and editor feedback](info-trees.md)
