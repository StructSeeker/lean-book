# 10. Syntax trees, parsers, and macros

## 10.1 Why `Syntax` is deliberately general

Lean allows users and libraries to extend the parser. A closed AST with one constructor for every possible language feature would not fit this design. Instead, parser output is represented by a general syntax datatype whose nodes carry syntax kinds and children, alongside source information and other metadata.

A syntax tree is a representation of *written form*, not yet a representation of the meaning of a term. The same semantic term can be written using different notations; the same token sequence can be interpreted differently depending on parser state, namespaces, scopes, and syntax declarations.

## 10.2 Syntax categories

A syntax declaration introduces a grammar form in a category such as `term`, `command`, `tactic`, or a custom category. Parser combinators define how the form is recognized. Precedence and associativity determine how operators group.

```lean
import Lean

syntax "twice " term : term
macro_rules
  | `(twice $t) => `($t + $t)

#check twice (2 : Nat)
```

The example is intentionally small. The macro receives syntax and returns syntax. It expands `twice e` into `e + e`; only later does term elaboration resolve `+` and check the expression.

## 10.3 Syntax quotations

Syntax quotations provide a typed, category-aware way to construct syntax. Antiquotations splice previously parsed syntax into a quotation. This is preferable to constructing arbitrary syntax nodes by hand because it preserves category and hygiene expectations more reliably.

When writing macros, distinguish:

- the syntax category being parsed;
- the syntax kind produced by a parser rule;
- the syntax form expected by the macro quotation;
- the elaborator that will interpret the expanded result.

## 10.4 Macro expansion is not term evaluation

A macro computes during elaboration, but it computes over syntax trees. It does not execute the term it is transforming. For example, a macro can rearrange syntax or generate a `match`; it does not evaluate the value of an arbitrary user expression at runtime.

This is analogous to the distinction between a compiler macro and a runtime function. Macros have access to syntax and elaboration context, not magical access to arbitrary runtime values.

## 10.5 Hygiene and generated names

Macro hygiene prevents accidental capture by tracking scopes on identifiers. This is essential when a macro introduces a binder or references a helper name. Use hygienic syntax quotations for ordinary cases. When intentionally referring to a global declaration, use the appropriate fully qualified or hygienic identifier construction mechanism and document the choice.

## 10.6 Commands and terms are different syntactic worlds

A `term` elaborator produces an expression. A `command` elaborator can modify the environment by introducing declarations or extensions. A `tactic` elaborator operates on proof goals. They may share syntax and metaprogramming facilities, but their result types and authority differ.

## 10.7 Practical inspection

Useful commands include `#check`, `#print`, `set_option pp.all true`, and tracing options for macro expansion and elaboration. In a metaprogram, inspect `Syntax.getKind`, children, source information, and syntax quotations. Prefer printing the tree structurally rather than assuming its textual rendering preserves all relevant information.

## Further reading

- [Notations and Macros](https://lean-lang.org/doc/reference/latest/)
- [Lean metaprogramming book](https://github.com/leanprover-community/lean4-metaprogramming-book)
