# Part VI — Proof engineering and automation

This part treats proof automation as software built on top of the core theory. A tactic is not a magic proof rule: it is a program that constructs a term, and the kernel checks that term. However, tactics differ greatly in their search strategy, rewrite systems, certificates, and performance characteristics.


## Chapters in this part

- [23. Proof terms and tactic execution](proof-terms-tactics.md) — the goal state, tactic programs, proof-term construction, and kernel checking.
- [24. Simplification and congruence](simplifier.md) — simp sets, rewrite orientation, congruence, simprocs, and debugging.
- [25. Search and automation](automation.md) — Aesop, Grind, and specialist arithmetic/algebra tactics.
- [26. Reflection and decision procedures](reflection.md) — `Decidable`, `decide`, `native_decide`, normalization, and trust boundaries.

## Architectural summary

The common interface is “a tactic transforms a proof state,” but the engines behind that interface are different. The simplifier normalizes by oriented rewrites; Aesop searches a rule space; Grind accumulates facts and coordinates solvers; arithmetic and algebra tactics decide or normalize specialized fragments. Each route must ultimately be understood in terms of the evidence it constructs and the dependencies that evidence carries.
