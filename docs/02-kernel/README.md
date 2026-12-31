# Part II — The kernel and core representation

This part moves from the abstract calculus to the objects Lean actually checks. The kernel is deliberately much smaller than the user-facing language. It does not parse tactics, resolve overloaded notation, or run a general unification procedure. Those tasks belong to the frontend.

**Prerequisites:** Part I.  
**Key idea:** the elaborator may be complex, but its output must pass a comparatively small checker.

## Learning objectives

- Read the main constructors of `Lean.Expr`.
- Explain the role of `Level`, `LocalContext`, `MetavarContext`, and `Environment`.
- Distinguish kernel conversion from elaborator unification.
- Understand how declarations are validated and inserted.
- Explain the broad structure of the kernel's inference and conversion algorithms.
- Distinguish the kernel's conversion procedure from elaboration-time unification.
- State precisely what the kernel-based assurance claim does and does not cover.
