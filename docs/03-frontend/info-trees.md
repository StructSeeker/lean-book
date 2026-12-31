# 14. Info Trees, diagnostics, and editor feedback

> **Edition status:** Substantive chapter added in 0.2.0.  
> **Baseline:** Lean 4.37.1.

## 14.1 Why a compiler needs a second account of the source

A command-line compiler can often discard most of the source after translation. An interactive theorem prover cannot.

While the user is editing a proof, the editor should be able to answer questions such as:

- What is the type of the expression beneath the cursor?
- Which declaration does this identifier refer to?
- What are the current goals at this point in a tactic block?
- What documentation belongs to this name?
- Which implicit arguments and coercions were inserted?
- Where did a diagnostic originate?
- What completion or code action is relevant here?

The core expression alone does not answer all of these questions. The kernel-facing term has deliberately forgotten many surface details and source positions.

Lean therefore records elaboration metadata in **Info Trees**. The official reference describes them as a side table produced during elaboration and related to the original syntax. The tree structure broadly corresponds to syntax structure, but a syntax node may have multiple associated information nodes. See [Info Trees in the official reference](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/).

## 14.2 Information trees are not an alternative proof language

The distinction is architectural:

| Artifact | Primary purpose |
|---|---|
| `Syntax` | What the user wrote, represented as parser output. |
| `Expr` | The core term constructed by elaboration. |
| `Environment` | Declarations and persistent extension state available to later commands. |
| `InfoTree` | Metadata connecting source syntax to elaboration results and interactive context. |
| Diagnostics/messages | Errors, warnings, information messages, and source locations. |

The Info Tree is not what makes a theorem true. It is not checked as a proof term by the kernel. It records how elaboration interpreted the source and what information the interactive tools should make available.

This separation enables Lean to provide rich editor behavior without enlarging the kernel's logical language.

## 14.3 What an information node can record

Depending on the elaboration context and node kind, information can include:

- the elaborated expression corresponding to syntax;
- the inferred type of a term;
- the expected type supplied by the surrounding context;
- the tactic goals at a point in a proof;
- identifier-resolution information;
- documentation and completion information;
- custom metadata inserted by extensions.

Not every syntax node has every kind of information. Some syntax is only structural; some elaboration is delayed; some generated syntax does not map neatly back to one user-written node.

When building tooling, treat the Info Tree as a structured collection of records rather than as a guaranteed one-to-one mirror of the syntax tree.

## 14.4 Why the mapping is not one-to-one

A single surface expression can elaborate into a larger core expression. A numeral may introduce an `OfNat` application and an instance argument. A coercion can insert a function application not visibly written by the user. A macro can replace one syntax node with several nodes or rewrite its structure.

Conversely, a core expression may have been constructed by elaboration without corresponding to one unique surface fragment. Generated auxiliary declarations, synthetic terms, and tactic-produced proof components complicate source correspondence.

Info Trees preserve useful links across this translation, but they should not be treated as a perfect reversible source map.

## 14.5 Tactic states are source-position-sensitive information

Consider:

```lean
example (P Q : Prop) (hP : P) (hQ : Q) : P ∧ Q := by
  constructor
  · exact hP
  · exact hQ
```

The proof term eventually assembled for the theorem is a single expression. The editor, however, needs to show different goals at different positions in the tactic block.

That interactive behavior requires elaboration-time information associated with the tactic syntax. The editor can then display the state that was active at the selected source position.

This is why a theorem's final proof term is not enough to reconstruct every intermediate tactic state after the fact.

## 14.6 Extending the information channel

Lean permits custom information to be attached to the information infrastructure. The official reference documents `Info.ofCustomInfo` as an extension point using dynamically typed payloads.

The design pattern is:

1. define a payload type suitable for the tool or extension;
2. create and attach custom info at the relevant elaboration location;
3. make the consumer recognize the payload and interpret it;
4. preserve source locations and avoid assuming the metadata is always present.

Custom Info Tree data is useful for editor features, domain-specific navigation, and code actions. It should not be used as a hidden substitute for a kernel-checked declaration.

## 14.7 Diagnostics are a separate output channel

A diagnostic is not merely a string printed to standard output. It is a structured message associated with a source location and a severity/category. The frontend can produce errors, warnings, information messages, and tracing output.

A robust elaborator should report failures at the narrowest source location that can be identified. It should also preserve useful context: the expected type, the term being checked, and the constraint that failed can be much more helpful than a generic “elaboration failed.”

When authoring custom elaborators or tactics:

- use the standard error-reporting mechanisms;
- attach the original syntax reference where possible;
- distinguish user mistakes from internal invariant failures;
- use trace classes for debugging rather than exposing noisy logs by default;
- do not swallow exceptions merely to make a tactic appear successful.

## 14.8 Relationship to `.ilean` and language-server operation

Lean's build pipeline produces information used by interactive tooling in addition to the module's declarations. The official reference distinguishes `.olean` module data from `.ilean` information used by the language server.

At a conceptual level:

- `.olean` is about importing declarations and environment information;
- `.ilean` is an index of source-oriented information that supports interactive features without requiring the editor to reconstruct everything from scratch.

The precise serialization format is an implementation detail. For the current release, consult the source and the official reference rather than assuming that a file extension fully specifies the payload.

## 14.9 Practical inspection

Useful first steps include:

```lean
import Lean

#check Lean.Syntax
#check Lean.InfoTree
#check Lean.Elab.Info
```

These checks are exploratory; exact public names and module organization should be verified against the pinned toolchain. Then:

1. elaborate a small term;
2. inspect the syntax tree;
3. inspect the corresponding elaboration information;
4. compare the source ranges with the generated expression;
5. repeat inside a tactic block and observe proof-state information.

For direct API work, read the Lean 4.37.1 source and API docs. The shape and constructors of Info Tree nodes are more version-sensitive than the high-level idea.

## 14.10 Design implications for tool authors

An editor extension should not assume:

- that every syntax node has a term;
- that every term has exactly one source span;
- that macro expansion preserves a simple tree shape;
- that all goals shown in the editor correspond to independent final theorem declarations;
- that metadata is always available when processing imported modules;
- that custom metadata can be used as a substitute for a checked term.

Instead, treat Info Trees as an optional, structured explanation of the elaboration process. Query them defensively and preserve the possibility that a node or payload is absent.

## 14.11 Summary

Info Trees solve a different problem from the kernel and the elaborator:

- the parser records written syntax;
- the elaborator assigns meaning and constructs core expressions;
- the kernel checks declarations;
- Info Trees preserve the connection between source code and the elaboration process for interactive tools.

This side channel is part of what makes Lean both a proof assistant and an interactive programming environment.

## Further reading

- [Info Trees — Lean Language Reference](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/)
- [Elaboration and Compilation](https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/)
- [Lean as a Library](https://lean-lang.org/doc/reference/latest/Lean-as-a-Library/)
- [Source-code reading index](../appendices/source-index.md)
