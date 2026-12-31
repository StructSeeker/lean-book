# 37. Lean as a library, LSP, and documentation system

Lean is not only a command-line compiler and proof assistant. It is also a programmable frontend, a language server, an extensible editor platform, and a library that other applications can embed. These interfaces are important when building tools around Lean rather than merely writing Lean files.

The architecture is layered: source text is processed by the frontend; elaboration produces environments and information trees; the language server exposes incremental document processing and queries; editor clients render diagnostics, goals, widgets, and navigation results.

## 37.1 The frontend as a reusable pipeline

At a high level, processing a Lean file involves:

1. initializing the search path and imported environment;
2. reading source text and constructing a syntax tree;
3. expanding macros and elaborating commands;
4. updating the environment declaration by declaration;
5. recording source-associated information for editor features;
6. producing serialized artifacts and diagnostics.

This pipeline is not simply `parse : String → Expr`. Commands can change the environment, macros can transform syntax, elaborators can create declarations, and imported extensions can affect later parsing and elaboration.

Lean exposes frontend functionality through its libraries. The exact entry points and APIs are version-sensitive; inspect the `Lean.Elab` and server modules in the pinned source release. If an application only needs to check a file, prefer a supported command-line or server interface over embedding private implementation details.

## 37.2 The language server protocol

The Language Server Protocol (LSP) standardizes communication between an editor and a language server. The editor sends document lifecycle and cursor-position events; the server responds with diagnostics, completion, hover information, definition locations, semantic tokens, and other capabilities.

Lean's server has Lean-specific features beyond generic LSP requests. Its responses can include information derived from elaboration, such as goals and term information. The VS Code extension's infoview is a client-side presentation of that information.

An LSP server is stateful. It tracks document versions, incremental edits, snapshots, and background elaboration tasks. A request may refer to a particular document snapshot; tooling must avoid mixing positions or results from incompatible versions.

## 37.3 Snapshots and incremental elaboration

Interactive editing requires low latency. Rechecking the entire project after every keystroke would be too expensive. Lean's server maintains snapshots and processes document changes incrementally.

A snapshot represents a versioned state of document processing. Background tasks can elaborate commands and produce information associated with source positions. Queries such as “what is the goal at this cursor position?” need to locate the relevant snapshot and environment.

This is one reason Info Trees are important. They associate elaboration results with source ranges and allow tools to recover information about expressions and tactics without re-running the entire elaboration process from scratch.

The exact scheduling and snapshot APIs are implementation details. The stable conceptual point is that editor features operate on versioned, incrementally produced elaboration state.

## 37.4 Goals and the infoview

The infoview is not a second proof engine. It displays information produced by Lean's elaboration and tactic execution. For example, a tactic block may have an associated goal state, and hovering over a term may reveal its inferred type.

This distinction matters when debugging editor behavior. If the displayed goal seems stale, the cause may be a document-version or elaboration-snapshot issue rather than a logical error in the theorem.

The Info Tree and related server messages are designed to preserve source context. A tool that wants to present proof states should consume the appropriate server information rather than attempting to infer goals by scraping rendered text.

## 37.5 User widgets

Lean supports user widgets that render interactive UI components in the infoview. A widget module can associate a Lean declaration with frontend JavaScript and can communicate with server-side RPC methods.

A simplified declaration has this shape:

```lean
import Lean
open Lean Widget

@[widget_module]
def helloWidget : Widget.Module where
  javascript := """
    import * as React from 'react';
    export default function(props) {
      return React.createElement('p', {}, 'Hello ' + (props.name || 'world'));
    }
  """

#widget helloWidget
```

This is a structural example; the exact widget APIs and frontend build requirements should be checked against the pinned Lean release and its examples. A widget's JavaScript is UI code, not a proof. If a widget invokes RPC methods, the server-side method must validate its inputs and use the correct document environment.

## 37.6 RPC and server-side context

Lean's server supports RPC-style interactions. A request may need a reference to a document position or snapshot because an expression alone may not determine the environment in which it should be interpreted.

Expressions depend on context: constants are resolved through an environment, local variables through a local context, and metavariables through metavariable state. Serializing an `Expr` as plain JSON without its context is therefore generally insufficient for arbitrary semantic queries.

A robust protocol either passes an opaque server-side reference or sends a context-aware representation such as pretty-printed code with source information. Do not design an RPC interface that assumes arbitrary internal Lean objects can be reconstructed from their printed strings.

## 37.7 Documentation generation

Lean documentation commonly combines module docstrings, declaration docstrings, source links, and generated API pages. Mathlib and Lean ecosystem projects often use `doc-gen4` to generate browsable documentation.

A useful declaration docstring should explain:

- the mathematical or computational purpose;
- important assumptions and typeclass requirements;
- behavior at boundary cases;
- relevant lemmas and companion declarations;
- intended usage and stability expectations.

Documentation generators read declarations and metadata from built modules. Consequently, documentation builds are also build-system consumers and should use the project's pinned toolchain and dependencies.

## 37.8 Embedding Lean in another application

Embedding Lean can mean several different things:

- invoking `lean` or `lake` as a subprocess;
- communicating with the language server over LSP;
- using Lean libraries from a native application;
- linking generated Lean code through the runtime/FFI;
- exposing a restricted Lean-like DSL and compiling it to Lean declarations.

These choices have different complexity and trust profiles. A subprocess is often the most robust integration boundary. Direct embedding can provide tighter control and lower overhead, but it couples the host application to Lean's runtime, initialization, ABI, and version-specific APIs.

For applications that accept user-supplied Lean code, remember that elaboration executes metaprograms and build configuration may execute arbitrary code. A proof assistant is not automatically a sandbox. Use process isolation and operating-system security boundaries for untrusted code.

## 37.9 When to use which interface

| Goal | Natural interface | Main caveat |
|---|---|---|
| Batch-check files | `lean` / `lake` CLI | Process and filesystem environment |
| Build packages | Lake | Configuration and dependencies are executable inputs |
| Editor integration | LSP | Stateful snapshots and document versions |
| Rich proof UI | Infoview and widgets | UI is separate from proof validity |
| Generate API docs | doc-gen4 and module metadata | Must build matching modules |
| Host-side semantic tooling | Lean libraries or RPC | Environment/context coupling |
| Run generated code in another runtime | FFI | ABI, ownership, and initialization |

## 37.10 Exercises

1. Trace a simple hover request from editor cursor position to the elaborated expression and displayed type.
2. Explain why a document snapshot is needed for a semantic query in an incrementally edited file.
3. Build a minimal widget and identify which part runs in the editor and which part runs in Lean.
4. Design an RPC method that accepts a source position and returns the type of the expression at that position. List the context needed to answer correctly.
5. Compare subprocess integration with direct library embedding for an application that checks user-submitted Lean code.
6. Explain why running Lean code from an untrusted user is a sandboxing problem, not merely a parser problem.

## Further reading

- [Lean 4 source: Language Server](https://github.com/leanprover/lean4/tree/v4.37.1/src/Lean/Server)
- [Lean 4 source: Widgets examples](https://github.com/leanprover/lean4/tree/v4.37.1/doc/examples)
- [Lean 4 reference and documentation](https://lean-lang.org/doc/)
- [doc-gen4](https://github.com/leanprover/doc-gen4)
