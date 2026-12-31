# Introduction

Lean is easiest to misunderstand when it is treated as only one kind of thing. It is a proof assistant, a dependently typed functional language, an extensible compiler, a metaprogramming platform, and the host for a large mathematical library. These are not unrelated products glued together. They share a common term language and a collection of environments and transformations.

This book studies the connections between those layers.

## The central thesis

Lean's design can be understood through a division of labor:

- The **surface language** is convenient, extensible, and rich in notation.
- The **frontend** parses and elaborates that language, resolving implicit information and producing explicit core expressions.
- The **kernel** checks declarations against a comparatively small dependent type theory.
- The **compiler and runtime** execute computational definitions, with different operational concerns from kernel reduction.
- **Metaprograms** use Lean's own language and APIs to extend syntax, elaboration, tactics, and commands.
- **Mathlib** organizes a very large body of mathematics using Lean's type system, typeclasses, bundled maps, automation, and disciplined APIs.

The book's recurring question is: *what does this surface construct become, who processes it, and what guarantees remain after that processing?*

## Three systems, one platform

### 1. A dependent type theory

Lean's kernel checks expressions in a dependent type theory related to the Calculus of Inductive Constructions. Types are expressions; functions can depend on values; inductive declarations generate recursors; equality supports transport; and universes prevent a naive `Type : Type` collapse. Lean also has design choices that must be understood on their own terms, including an impredicative `Prop`, proof irrelevance, and quotient types.

### 2. A language implementation

Lean source does not enter the kernel unchanged. Parsing produces syntax trees. Macro expansion and elaboration interpret user syntax. Elaboration inserts implicit arguments, synthesizes instances, inserts coercions, solves constraints, and turns tactic scripts into terms. The compiler separately translates executable definitions into code.

### 3. A programmable workbench

Lean's metaprogramming APIs expose syntax, expressions, environments, metavariable contexts, and tactic state. This lets users build domain-specific languages, commands, tactics, and automation without modifying the kernel. The kernel remains the final checker for declarations, but metaprogramming still deserves careful trust analysis: not every tool that contributes to a build has the same guarantee.

## Why Mathlib is a core part of the story

Mathlib is not simply a collection of lemmas. It is a large software system whose abstractions are encoded in Lean. Its algebraic hierarchy illustrates how typeclasses model mathematical structure; bundled morphisms show how to package functions with laws; its simplifier and automation illustrate how libraries shape proof practice; its import graph and style conventions reveal how large formal developments remain maintainable.

This book therefore treats Lean and Mathlib together while distinguishing their responsibilities. A tactic provided by Mathlib is not thereby part of the kernel. A theorem in Mathlib is an ordinary declaration checked by Lean. A typeclass hierarchy is a library design built on the language's instance synthesis mechanism.

## How to use the book

Read [How to read this book](how-to-read.md) for the three learning modes. The recommended first pass is Foundations → Kernel → Frontend → Declarations. The Mathlib chapters can be read after the basic language and typeclass chapters. Laboratories should be performed alongside the relevant chapters rather than postponed until the end.

## Scope boundaries

This is not a replacement for the official Lean Language Reference, API documentation, Mathlib docs, or source code. It explains the conceptual and implementation structure needed to use those resources effectively. Where implementation details are version-sensitive, the book identifies the baseline and links to authoritative sources.
