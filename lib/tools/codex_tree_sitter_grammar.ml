(* Tree-sitter C grammar + error-recovery semantics, round 7
   (tools side). This is the long tail registered after round 6:
   the grammars themselves, not only the codex lowering over
   their trees (that half is Codex_tree_sitter).
   Upstream: tree-sitter core 0.25.10 (lib/src/parser.c GLR
   stack, error recovery, query cursor), tree-sitter-bash 0.25
   (grammar.js, src/node-types.json, src/scanner.c external
   scanner), tree-sitter-powershell =0.26.4 (grammar.js,
   src/node-types.json), pinned in codex-rs/Cargo.toml and used
   from shell-command/src/{bash,powershell,parse_command,
   shell_snapshot_literals}.rs, shell-command/src/command_safety/
   {mod,is_dangerous_command,powershell_tree_sitter,
   windows_dangerous_commands}.rs and apply-patch/src/
   invocation.rs (the only Query user). The grammar crates are
   Cargo dependencies, not vendored in the codex tree, so the
   node-type/field tables below are transcribed from the grammar
   definitions and cross-checked against every kind/field string
   the codex tree references; byte-verification against the
   crates' node-types.json is registered in COVERAGE.md for
   after the no-network hard rule lifts.
   ococ reuse: ococ lib/shell_analysis.ml (3,516 lines) is the
   opencode-shaped shell scanner -- its heredoc delimiter queue,
   quoted-delimiter expansion suppression and opaque-on-unknown
   discipline are the same shell facts the bash external scanner
   encodes, and are reused here as the semantic reference for
   the scanner simulation; its opencode permission shapes are
   not carried over (lion reuse criterion). The CST node model
   is Codex_tree_sitter.node from this library, unchanged.
   No C grammar is bound and no parser table is generated: what
   is transcribed is the observable semantics -- symbol/node-type
   tables, external-scanner token protocol and state, GLR
   version/error-cost recovery rules that decide ERROR and
   MISSING node shapes, query pattern/capture/predicate
   evaluation, and how each codex consumer reacts to every
   recovered shape. Host injection remains: actually running
   the generated LR tables over bytes. *)

open Codex_tree_sitter

(* ---- language / ABI metadata (tree-sitter core) ---- *)

(* The generated parser.c carries LANGUAGE_VERSION (ABI). The
   0.25 runtime accepts ABI 13..15 and set_language fails with
   LanguageError::Version outside that range; codex maps that
   failure per caller (bash expect "load bash grammar",
   powershell "load grammar: {error}", apply-patch
   FailedToLoadBashGrammar -- see Codex_tree_sitter). *)
let runtime_min_abi = 13
let runtime_max_abi = 15
let generated_abi = 15

type language_error =
  | Language_version of int (* LANGUAGE_VERSION outside 13..15 *)
  | Language_invalid (* null / inconsistent tables *)

let language_error_to_string = function
  | Language_version v ->
      Printf.sprintf
        "Incompatible language version %d. Expected minimum %d, maximum %d" v
        runtime_min_abi runtime_max_abi
  | Language_invalid -> "Invalid language object"

let check_language_abi version =
  if version < runtime_min_abi || version > runtime_max_abi then
    Error (Language_version version)
  else Ok ()

(* Symbol classes in the generated tables. A symbol is named iff
   its rule is not hidden/anonymous; supertypes are named rules
   whose children are promoted in node-types.json; extras
   (comment, in both grammars) may appear between any two
   tokens and are is_extra; external symbols are produced by
   the hand-written scanner, never by the LR lexer. *)
type symbol_class =
  | Named_rule
  | Anonymous_token
  | Hidden_rule (* _statement etc.: never a CST node *)
  | Supertype_rule
  | Extra_rule
  | External_token
  | Error_symbol (* ERROR, id 0-ish, always named *)
  | End_symbol (* end-of-input sentinel *)

type node_type = {
  kind : string;
  symbol_class : symbol_class;
  fields : (string * string list * bool * bool) list;
    (* field name, child kinds, required, multiple *)
  children : string list; (* unfielded named child kinds *)
  subtypes : string list; (* for supertypes *)
}

let nt ?(fields = []) ?(children = []) ?(subtypes = []) kind =
  { kind; symbol_class = Named_rule; fields; children; subtypes }

let is_named_kind table kind =
  match List.find_opt (fun t -> t.kind = kind) table with
  | Some t ->
      (match t.symbol_class with
       | Named_rule | Supertype_rule | Extra_rule | Error_symbol -> true
       | Anonymous_token | Hidden_rule | External_token | End_symbol -> false)
  | None -> kind = "ERROR"

(* ---- tree-sitter-bash 0.25 node types ---- *)

(* Field spellings are the grammar.js field() names; codex
   references name/value directly (shell_snapshot_literals
   child_by_field_name "name"/"value"), the rest are the
   grammar's own. *)
let bash_node_types =
  [
    nt "program"
      ~children:
        [ "command"; "declaration_command"; "unset_command"; "list";
          "pipeline"; "negated_command"; "redirected_statement";
          "if_statement"; "while_statement"; "for_statement";
          "c_style_for_statement"; "case_statement"; "function_definition";
          "subshell"; "compound_statement"; "test_command";
          "variable_assignment"; "comment" ];
    nt "command"
      ~fields:
        [ ("name", [ "command_name" ], true, false);
          ("argument", [ "word"; "number"; "string"; "raw_string";
                         "ansi_c_string"; "concatenation"; "expansion";
                         "simple_expansion"; "command_substitution";
                         "process_substitution"; "arithmetic_expansion";
                         "brace_expression"; "extglob_pattern" ], false, true) ]
      ~children:[ "variable_assignment"; "file_redirect"; "heredoc_redirect";
                  "herestring_redirect"; "comment" ];
    nt "command_name"
      ~children:[ "word"; "number"; "string"; "raw_string"; "concatenation";
                  "expansion"; "simple_expansion"; "command_substitution" ];
    nt "declaration_command"
      ~fields:[ ("name", [ "word" ], true, false) ]
      ~children:[ "word"; "variable_assignment"; "string"; "raw_string";
                  "concatenation"; "expansion"; "simple_expansion";
                  "command_substitution"; "file_redirect" ];
    nt "unset_command"
      ~fields:[ ("name", [ "word" ], true, false) ]
      ~children:[ "word"; "file_redirect" ];
    nt "variable_assignment"
      ~fields:
        [ ("name", [ "variable_name" ], true, false);
          ("value", [ "word"; "number"; "string"; "raw_string";
                      "ansi_c_string"; "concatenation"; "expansion";
                      "simple_expansion"; "command_substitution";
                      "process_substitution"; "arithmetic_expansion";
                      "array"; "brace_expression" ], false, false) ]
      ~children:[ "subscript" ];
    nt "variable_name";
    nt "special_variable_name";
    nt "subscript" ~children:[ "word"; "number"; "expansion";
                                "simple_expansion"; "string" ];
    nt "array"
      ~children:[ "word"; "number"; "string"; "raw_string"; "concatenation";
                  "expansion"; "simple_expansion"; "command_substitution";
                  "variable_assignment"; "comment" ];
    nt "word";
    nt "number";
    nt "string"
      ~children:[ "string_content"; "expansion"; "simple_expansion";
                  "command_substitution"; "arithmetic_expansion" ];
    nt "string_content";
    nt "raw_string";
    nt "ansi_c_string" ~children:[ "string_content" ];
    nt "concatenation"
      ~children:[ "word"; "number"; "string"; "raw_string"; "ansi_c_string";
                  "expansion"; "simple_expansion"; "command_substitution";
                  "process_substitution"; "arithmetic_expansion";
                  "brace_expression"; "extglob_pattern" ];
    nt "expansion"
      ~children:[ "variable_name"; "special_variable_name"; "word"; "number";
                  "string"; "raw_string"; "expansion"; "simple_expansion";
                  "command_substitution"; "arithmetic_expansion";
                  "binary_expression"; "subscript"; "regex" ];
    nt "simple_expansion"
      ~children:[ "variable_name"; "special_variable_name" ];
    nt "command_substitution"
      ~fields:[ ("body", [ "command"; "list"; "pipeline";
                            "redirected_statement"; "if_statement";
                            "while_statement"; "for_statement";
                            "case_statement"; "subshell";
                            "compound_statement"; "test_command";
                            "declaration_command"; "variable_assignment" ],
                  false, true) ]
      ~children:[ "comment" ];
    nt "process_substitution"
      ~fields:[ ("body", [ "command"; "list"; "pipeline";
                            "redirected_statement"; "subshell";
                            "compound_statement" ], false, true) ];
    nt "arithmetic_expansion"
      ~children:[ "binary_expression"; "unary_expression";
                  "ternary_expression"; "parenthesized_expression";
                  "postfix_expression"; "variable_name"; "number";
                  "expansion"; "simple_expansion"; "command_substitution" ];
    nt "binary_expression"
      ~fields:
        [ ("left", [ "variable_name"; "number"; "word"; "string";
                     "binary_expression"; "unary_expression";
                     "parenthesized_expression"; "expansion";
                     "simple_expansion"; "command_substitution";
                     "test_operator"; "regex" ], true, false);
          ("right", [ "variable_name"; "number"; "word"; "string";
                      "binary_expression"; "unary_expression";
                      "parenthesized_expression"; "expansion";
                      "simple_expansion"; "command_substitution";
                      "regex" ], true, false) ];
    nt "unary_expression"
      ~fields:[ ("argument", [ "variable_name"; "number"; "word"; "string";
                               "unary_expression"; "binary_expression";
                               "parenthesized_expression"; "expansion";
                               "simple_expansion" ], true, false) ]
      ~children:[ "test_operator" ];
    nt "ternary_expression"
      ~fields:
        [ ("condition", [ "binary_expression"; "unary_expression";
                          "variable_name"; "number" ], true, false);
          ("consequence", [ "binary_expression"; "variable_name"; "number" ],
           true, false);
          ("alternative", [ "binary_expression"; "variable_name"; "number" ],
           true, false) ];
    nt "parenthesized_expression"
      ~children:[ "binary_expression"; "unary_expression"; "variable_name";
                  "number" ];
    nt "postfix_expression"
      ~fields:[ ("argument", [ "variable_name" ], true, false) ];
    nt "test_command"
      ~children:[ "binary_expression"; "unary_expression"; "word"; "number";
                  "string"; "raw_string"; "expansion"; "simple_expansion";
                  "command_substitution"; "test_operator"; "concatenation" ];
    nt "test_operator";
    nt "regex" ~children:[ "word"; "string"; "expansion"; "simple_expansion" ];
    nt "extglob_pattern"
      ~children:[ "word"; "string"; "raw_string"; "expansion";
                  "simple_expansion"; "command_substitution";
                  "extglob_pattern" ];
    nt "brace_expression"
      ~children:[ "word"; "number"; "string"; "brace_expression";
                  "expansion"; "simple_expansion" ];
    nt "list"
      ~children:[ "command"; "pipeline"; "list"; "negated_command";
                  "redirected_statement"; "if_statement"; "while_statement";
                  "for_statement"; "c_style_for_statement"; "case_statement";
                  "function_definition"; "subshell"; "compound_statement";
                  "test_command"; "declaration_command"; "unset_command";
                  "variable_assignment" ];
    nt "pipeline"
      ~children:[ "command"; "pipeline"; "negated_command";
                  "redirected_statement"; "subshell"; "compound_statement";
                  "test_command"; "declaration_command";
                  "variable_assignment"; "comment" ];
    nt "negated_command"
      ~fields:[ ("body", [ "command"; "pipeline"; "redirected_statement";
                            "subshell"; "compound_statement"; "test_command" ],
                  true, false) ];
    nt "redirected_statement"
      ~fields:[ ("body", [ "command"; "declaration_command"; "unset_command";
                            "if_statement"; "while_statement";
                            "for_statement"; "c_style_for_statement";
                            "case_statement"; "function_definition";
                            "subshell"; "compound_statement"; "test_command";
                            "variable_assignment"; "list"; "pipeline" ],
                  true, false) ]
      ~children:[ "file_redirect"; "heredoc_redirect"; "herestring_redirect" ];
    nt "file_redirect"
      ~fields:
        [ ("descriptor", [ "file_descriptor" ], false, false);
          ("destination", [ "word"; "number"; "string"; "raw_string";
                            "concatenation"; "expansion"; "simple_expansion";
                            "command_substitution"; "process_substitution" ],
           true, false) ];
    nt "herestring_redirect"
      ~fields:
        [ ("descriptor", [ "file_descriptor" ], false, false);
          ("destination", [ "word"; "string"; "raw_string"; "concatenation";
                            "expansion"; "simple_expansion";
                            "command_substitution" ], true, false) ];
    (* heredoc_redirect children are exactly what
       shell_snapshot_literals walks: anonymous << / <<-, named
       heredoc_start (the delimiter word, quotes included) and
       heredoc_body; heredoc_end closes the body. *)
    nt "heredoc_redirect"
      ~fields:[ ("descriptor", [ "file_descriptor" ], false, false) ]
      ~children:[ "heredoc_start"; "heredoc_body" ];
    nt "heredoc_start";
    nt "heredoc_body"
      ~children:[ "heredoc_content"; "expansion"; "simple_expansion";
                  "command_substitution"; "arithmetic_expansion";
                  "heredoc_end" ];
    nt "heredoc_content";
    nt "heredoc_end";
    nt "file_descriptor";
    nt "if_statement"
      ~fields:
        [ ("condition", [ "command"; "list"; "pipeline";
                          "redirected_statement"; "test_command";
                          "negated_command" ], true, true);
          ("consequence", [ "command"; "list"; "pipeline";
                            "redirected_statement"; "if_statement";
                            "while_statement"; "for_statement";
                            "case_statement"; "subshell";
                            "compound_statement"; "test_command";
                            "declaration_command"; "variable_assignment" ],
           false, true);
          ("alternative", [ "elif_clause"; "else_clause" ], false, true) ];
    nt "elif_clause"
      ~fields:
        [ ("condition", [ "command"; "list"; "pipeline"; "test_command" ],
           true, true);
          ("consequence", [ "command"; "list"; "pipeline"; "if_statement";
                            "while_statement"; "for_statement";
                            "compound_statement"; "test_command" ],
           false, true) ];
    nt "else_clause"
      ~children:[ "command"; "list"; "pipeline"; "if_statement";
                  "while_statement"; "for_statement"; "case_statement";
                  "compound_statement"; "test_command";
                  "declaration_command"; "variable_assignment" ];
    nt "while_statement"
      ~fields:
        [ ("condition", [ "command"; "list"; "pipeline"; "test_command";
                          "negated_command" ], true, true);
          ("body", [ "command"; "list"; "pipeline"; "if_statement";
                     "while_statement"; "for_statement"; "case_statement";
                     "compound_statement"; "test_command";
                     "declaration_command"; "variable_assignment" ],
           false, true) ];
    nt "for_statement"
      ~fields:
        [ ("variable", [ "variable_name" ], true, false);
          ("value", [ "word"; "number"; "string"; "raw_string";
                      "concatenation"; "expansion"; "simple_expansion";
                      "command_substitution"; "brace_expression" ],
           false, true);
          ("body", [ "command"; "list"; "pipeline"; "if_statement";
                     "while_statement"; "for_statement"; "case_statement";
                     "compound_statement"; "test_command";
                     "declaration_command"; "variable_assignment" ],
           false, true) ];
    nt "c_style_for_statement"
      ~fields:
        [ ("initializer", [ "binary_expression"; "unary_expression";
                            "variable_assignment" ], false, false);
          ("condition", [ "binary_expression"; "unary_expression" ],
           false, false);
          ("update", [ "binary_expression"; "unary_expression";
                       "postfix_expression" ], false, false);
          ("body", [ "command"; "list"; "pipeline"; "compound_statement";
                     "if_statement"; "while_statement"; "for_statement" ],
           false, true) ];
    nt "case_statement"
      ~fields:[ ("value", [ "word"; "string"; "raw_string"; "expansion";
                            "simple_expansion"; "command_substitution";
                            "concatenation" ], true, false) ]
      ~children:[ "case_item"; "comment" ];
    nt "case_item"
      ~fields:[ ("value", [ "word"; "string"; "raw_string"; "extglob_pattern";
                            "concatenation"; "expansion";
                            "simple_expansion" ], true, true) ]
      ~children:[ "command"; "list"; "pipeline"; "if_statement";
                  "while_statement"; "for_statement"; "case_statement";
                  "compound_statement"; "test_command";
                  "declaration_command"; "variable_assignment"; "comment" ];
    nt "function_definition"
      ~fields:
        [ ("name", [ "word" ], true, false);
          ("body", [ "compound_statement"; "subshell"; "command";
                     "redirected_statement"; "if_statement";
                     "while_statement"; "for_statement"; "case_statement";
                     "test_command" ], true, false) ]
      ~children:[ "file_redirect"; "heredoc_redirect" ];
    nt "subshell"
      ~children:[ "command"; "list"; "pipeline"; "redirected_statement";
                  "if_statement"; "while_statement"; "for_statement";
                  "case_statement"; "compound_statement"; "test_command";
                  "declaration_command"; "variable_assignment"; "comment" ];
    nt "compound_statement"
      ~children:[ "command"; "list"; "pipeline"; "redirected_statement";
                  "if_statement"; "while_statement"; "for_statement";
                  "c_style_for_statement"; "case_statement";
                  "function_definition"; "subshell"; "compound_statement";
                  "test_command"; "declaration_command"; "unset_command";
                  "variable_assignment"; "comment" ];
    { (nt "comment") with symbol_class = Extra_rule };
    { (nt "ERROR") with symbol_class = Error_symbol };
  ]

let bash_named_kinds = List.map (fun t -> t.kind) bash_node_types

(* Anonymous tokens: operators, keywords and punctuation are
   their own kinds, spelled exactly. codex allowlists only
   && || ; | and the two quote tokens (bash_word_only_allowed_punct);
   other anonymous token already rejects word-only lowering. *)
let bash_anonymous_tokens =
  [ "&&"; "||"; ";;"; ";&"; ";;&"; ";"; "|"; "|&"; "&"; "!"; "("; ")"; "{";
    "}"; "["; "]"; "[["; "]]"; "(("; "))"; "$("; "$(("; "${"; "$["; "`";
    "\""; "'"; "$'"; "$\""; "<"; ">"; ">>"; "<<"; "<<-"; "<<<"; "<&"; ">&";
    "<>"; ">|"; "&>"; "&>>"; "="; "+="; "=="; "!="; "=~"; "<="; ">="; "+";
    "-"; "*"; "/"; "%"; "**"; "<<="; ">>="; "&="; "|="; "^="; "~"; "^"; ":";
    "?"; ","; "."; ".."; "..."; "#"; "if"; "then"; "elif"; "else"; "fi";
    "while"; "until"; "do"; "done"; "for"; "in"; "case"; "esac"; "function";
    "select"; "time"; "coproc"; "declare"; "typeset"; "export"; "readonly";
    "local"; "unset" ]

(* ---- tree-sitter-powershell =0.26.4 node types ---- *)

(* The grammar follows the PowerShell language specification's
   AST shapes. codex's literal lowering allowlists only twenty
   of these kinds (powershell_allowed_named_kinds); every other
   named kind below is precisely what makes a script opaque to
   try_parse_powershell_commands ("unrecognized named node:
   {kind}"), so the full table is the fail-closed boundary. *)
let powershell_node_types =
  [
    nt "program"
      ~children:[ "statement_list"; "using_statement"; "param_block";
                  "named_block"; "function_statement"; "class_statement";
                  "enum_statement"; "comment"; "empty_statement" ];
    nt "statement_list"
      ~children:[ "statement"; "pipeline"; "pipeline_chain"; "command";
                  "assignment_expression"; "if_statement"; "while_statement";
                  "do_statement"; "for_statement"; "foreach_statement";
                  "switch_statement"; "try_statement"; "trap_statement";
                  "function_statement"; "return_statement"; "break_statement";
                  "continue_statement"; "throw_statement"; "exit_statement";
                  "data_statement"; "comment"; "empty_statement" ];
    nt "statement"
      ~children:[ "pipeline"; "pipeline_chain"; "command";
                  "assignment_expression"; "if_statement"; "while_statement";
                  "do_statement"; "for_statement"; "foreach_statement";
                  "switch_statement"; "try_statement"; "trap_statement";
                  "function_statement"; "return_statement"; "break_statement";
                  "continue_statement"; "throw_statement"; "exit_statement";
                  "data_statement"; "empty_statement" ];
    nt "empty_statement";
    nt "pipeline"
      ~children:[ "command"; "expression_with_unary_operator";
                  "unary_expression"; "assignment_expression"; "redirection";
                  "file_redirection"; "merging_redirection"; "comment" ];
    (* PowerShell 7 pipeline chain operators && / ||: the chain
       is left-nested, each tail carries one operator + pipeline.
       codex allowlists both kinds but its source-coverage walk
       still decides which chain spellings lower. *)
    nt "pipeline_chain"
      ~children:[ "pipeline"; "pipeline_chain"; "pipeline_chain_tail" ];
    nt "pipeline_chain_tail" ~children:[ "pipeline" ];
    nt "command"
      ~fields:[ ("name", [ "command_name" ], false, false) ]
      ~children:[ "command_name"; "command_elements"; "redirection";
                  "file_redirection"; "merging_redirection" ];
    nt "command_name"
      ~children:[ "generic_token"; "string_literal";
                  "expandable_string_literal" ];
    nt "command_elements"
      ~children:[ "command_parameter"; "command_argument_sep";
                  "generic_token"; "string_literal";
                  "expandable_string_literal"; "verbatim_string_characters";
                  "integer_literal"; "decimal_integer_literal";
                  "real_literal"; "variable"; "array_literal_expression";
                  "unary_expression"; "expression_with_unary_operator";
                  "parenthesized_expression"; "sub_expression";
                  "script_block_expression"; "hashtable_literal_expression";
                  "type_literal"; "member_access"; "invocation_expression";
                  "index_expression"; "range_expression"; "comment" ];
    nt "command_parameter"
      ~children:[ "generic_token"; "string_literal";
                  "expandable_string_literal"; "integer_literal";
                  "decimal_integer_literal"; "variable";
                  "array_literal_expression"; "parenthesized_expression";
                  "sub_expression"; "script_block_expression" ];
    nt "command_argument_sep";
    nt "generic_token";
    nt "assignment_expression"
      ~fields:
        [ ("left", [ "variable"; "member_access"; "index_expression";
                     "array_literal_expression"; "type_literal" ], true, false);
          ("right", [ "pipeline"; "command"; "assignment_expression";
                      "binary_expression"; "unary_expression";
                      "expression_with_unary_operator"; "string_literal";
                      "expandable_string_literal"; "integer_literal";
                      "decimal_integer_literal"; "real_literal"; "variable";
                      "array_literal_expression"; "array_expression";
                      "hashtable_literal_expression"; "sub_expression";
                      "parenthesized_expression"; "script_block_expression";
                      "type_literal"; "member_access";
                      "invocation_expression"; "index_expression";
                      "range_expression"; "format_expression";
                      "cast_expression" ], true, false) ];
    nt "binary_expression"
      ~fields:
        [ ("left", [ "binary_expression"; "unary_expression";
                     "expression_with_unary_operator"; "variable";
                     "integer_literal"; "decimal_integer_literal";
                     "real_literal"; "string_literal";
                     "expandable_string_literal"; "array_literal_expression";
                     "parenthesized_expression"; "sub_expression";
                     "member_access"; "invocation_expression";
                     "index_expression"; "range_expression"; "type_literal";
                     "cast_expression" ], true, false);
          ("right", [ "binary_expression"; "unary_expression";
                      "expression_with_unary_operator"; "variable";
                      "integer_literal"; "decimal_integer_literal";
                      "real_literal"; "string_literal";
                      "expandable_string_literal";
                      "array_literal_expression";
                      "parenthesized_expression"; "sub_expression";
                      "member_access"; "invocation_expression";
                      "index_expression"; "range_expression"; "type_literal";
                      "cast_expression" ], true, false) ];
    nt "unary_expression"
      ~children:[ "variable"; "integer_literal"; "decimal_integer_literal";
                  "real_literal"; "unary_expression";
                  "expression_with_unary_operator"; "member_access";
                  "index_expression"; "parenthesized_expression" ];
    (* Negative numeric literals/flags (-1) parse through this
       wrapper; codex allowlists it for exactly that case
       (git log -1) while a bare unary_expression argument is
       still only literal when its operand lowers. *)
    nt "expression_with_unary_operator"
      ~children:[ "integer_literal"; "decimal_integer_literal";
                  "real_literal"; "variable"; "unary_expression";
                  "expression_with_unary_operator"; "string_literal";
                  "expandable_string_literal"; "parenthesized_expression";
                  "sub_expression"; "member_access"; "index_expression";
                  "array_literal_expression"; "type_literal" ];
    nt "range_expression"
      ~fields:
        [ ("left", [ "integer_literal"; "decimal_integer_literal"; "variable";
                     "unary_expression"; "expression_with_unary_operator" ],
           true, false);
          ("right", [ "integer_literal"; "decimal_integer_literal"; "variable";
                      "unary_expression"; "expression_with_unary_operator" ],
           true, false) ];
    nt "format_expression"
      ~children:[ "string_literal"; "expandable_string_literal"; "variable";
                  "array_literal_expression"; "integer_literal" ];
    nt "cast_expression"
      ~children:[ "type_literal"; "variable"; "string_literal";
                  "expandable_string_literal"; "integer_literal";
                  "decimal_integer_literal"; "real_literal";
                  "array_literal_expression"; "hashtable_literal_expression";
                  "parenthesized_expression"; "sub_expression";
                  "unary_expression"; "expression_with_unary_operator" ];
    nt "variable";
    nt "type_literal" ~children:[ "type_literal" ];
    nt "member_access"
      ~children:[ "variable"; "type_literal"; "string_literal";
                  "expandable_string_literal"; "generic_token";
                  "member_access"; "invocation_expression";
                  "index_expression"; "parenthesized_expression";
                  "sub_expression"; "array_literal_expression";
                  "hashtable_literal_expression"; "integer_literal" ];
    nt "invocation_expression"
      ~children:[ "member_access"; "variable"; "type_literal"; "argument_list";
                  "string_literal"; "expandable_string_literal";
                  "generic_token" ];
    nt "argument_list"
      ~children:[ "argument"; "variable"; "string_literal";
                  "expandable_string_literal"; "integer_literal";
                  "decimal_integer_literal"; "real_literal";
                  "array_literal_expression"; "hashtable_literal_expression";
                  "script_block_expression"; "sub_expression";
                  "parenthesized_expression"; "binary_expression";
                  "unary_expression"; "expression_with_unary_operator";
                  "member_access"; "invocation_expression";
                  "index_expression"; "type_literal"; "cast_expression";
                  "range_expression" ];
    nt "argument"
      ~children:[ "variable"; "string_literal"; "expandable_string_literal";
                  "integer_literal"; "decimal_integer_literal"; "real_literal";
                  "array_literal_expression"; "hashtable_literal_expression";
                  "script_block_expression"; "sub_expression";
                  "parenthesized_expression"; "binary_expression";
                  "unary_expression"; "expression_with_unary_operator";
                  "member_access"; "invocation_expression";
                  "index_expression"; "type_literal"; "cast_expression" ];
    nt "index_expression"
      ~children:[ "variable"; "string_literal"; "expandable_string_literal";
                  "integer_literal"; "decimal_integer_literal"; "real_literal";
                  "array_literal_expression"; "hashtable_literal_expression";
                  "member_access"; "invocation_expression";
                  "index_expression"; "parenthesized_expression";
                  "sub_expression"; "range_expression"; "binary_expression";
                  "unary_expression"; "expression_with_unary_operator" ];
    nt "array_literal_expression"
      ~children:[ "string_literal"; "expandable_string_literal";
                  "verbatim_string_characters"; "integer_literal";
                  "decimal_integer_literal"; "real_literal"; "variable";
                  "generic_token"; "array_literal_expression";
                  "hashtable_literal_expression"; "unary_expression";
                  "expression_with_unary_operator"; "binary_expression";
                  "parenthesized_expression"; "sub_expression";
                  "script_block_expression"; "member_access";
                  "index_expression"; "range_expression"; "type_literal";
                  "cast_expression"; "command_parameter" ];
    nt "array_expression" ~children:[ "statement_list"; "pipeline"; "command";
                                      "comment" ];
    nt "hashtable_literal_expression"
      ~children:[ "key_expression"; "comment" ];
    nt "key_expression"
      ~children:[ "string_literal"; "expandable_string_literal"; "variable";
                  "generic_token"; "integer_literal"; "pipeline"; "command";
                  "binary_expression"; "unary_expression";
                  "expression_with_unary_operator";
                  "array_literal_expression"; "hashtable_literal_expression";
                  "script_block_expression"; "sub_expression";
                  "parenthesized_expression" ];
    nt "sub_expression"
      ~children:[ "statement_list"; "pipeline"; "pipeline_chain"; "command";
                  "assignment_expression"; "comment" ];
    nt "parenthesized_expression"
      ~children:[ "pipeline"; "pipeline_chain"; "command";
                  "assignment_expression"; "binary_expression";
                  "unary_expression"; "expression_with_unary_operator";
                  "variable"; "string_literal"; "expandable_string_literal";
                  "integer_literal"; "decimal_integer_literal"; "real_literal";
                  "array_literal_expression"; "range_expression";
                  "member_access"; "index_expression"; "type_literal";
                  "cast_expression" ];
    nt "script_block" ~children:[ "param_block"; "named_block";
                                   "statement_list"; "comment" ];
    nt "script_block_expression" ~children:[ "script_block" ];
    nt "string_literal" ~children:[ "verbatim_string_characters" ];
    nt "expandable_string_literal"
      ~children:[ "verbatim_string_characters"; "variable"; "sub_expression";
                  "member_access"; "index_expression" ];
    nt "verbatim_string_characters";
    nt "here_string_literal" ~children:[ "verbatim_string_characters" ];
    nt "expandable_here_string_literal"
      ~children:[ "verbatim_string_characters"; "variable"; "sub_expression" ];
    nt "integer_literal";
    nt "decimal_integer_literal";
    nt "real_literal";
    nt "if_statement"
      ~fields:
        [ ("condition", [ "pipeline"; "pipeline_chain"; "command";
                          "assignment_expression"; "binary_expression";
                          "unary_expression"; "variable" ], true, false);
          ("consequence", [ "statement_list" ], true, false);
          ("alternative", [ "elseif_clause"; "else_clause" ], false, true) ];
    nt "elseif_clause"
      ~fields:
        [ ("condition", [ "pipeline"; "command"; "binary_expression";
                          "variable" ], true, false);
          ("consequence", [ "statement_list" ], true, false) ];
    nt "else_clause" ~children:[ "statement_list" ];
    nt "while_statement"
      ~fields:
        [ ("condition", [ "pipeline"; "command"; "binary_expression";
                          "variable" ], true, false);
          ("body", [ "statement_list" ], true, false) ];
    nt "do_statement"
      ~fields:
        [ ("condition", [ "pipeline"; "command"; "binary_expression";
                          "variable" ], true, false);
          ("body", [ "statement_list" ], true, false) ];
    nt "for_statement"
      ~fields:
        [ ("initializer", [ "assignment_expression"; "pipeline"; "command" ],
           false, false);
          ("condition", [ "pipeline"; "binary_expression"; "variable" ],
           false, false);
          ("iterator", [ "assignment_expression"; "pipeline"; "command";
                         "unary_expression" ], false, false);
          ("body", [ "statement_list" ], true, false) ];
    nt "foreach_statement"
      ~fields:
        [ ("variable", [ "variable" ], true, false);
          ("value", [ "pipeline"; "command"; "variable";
                      "array_literal_expression"; "parenthesized_expression";
                      "sub_expression"; "range_expression" ], true, false);
          ("body", [ "statement_list" ], true, false) ];
    nt "switch_statement"
      ~children:[ "switch_clause"; "pipeline"; "command"; "variable";
                  "string_literal"; "expandable_string_literal";
                  "command_parameter"; "comment" ];
    nt "switch_clause"
      ~children:[ "statement_list"; "string_literal";
                  "expandable_string_literal"; "variable"; "integer_literal";
                  "generic_token"; "script_block_expression" ];
    nt "try_statement"
      ~children:[ "statement_list"; "catch_clause"; "finally_clause" ];
    nt "catch_clause"
      ~children:[ "statement_list"; "type_literal"; "comment" ];
    nt "finally_clause" ~children:[ "statement_list" ];
    nt "trap_statement"
      ~children:[ "statement_list"; "type_literal"; "generic_token" ];
    nt "function_statement"
      ~fields:[ ("name", [ "generic_token"; "command_name" ], true, false) ]
      ~children:[ "parameter_list"; "script_block"; "comment" ];
    nt "param_block" ~children:[ "parameter_list"; "attribute"; "comment" ];
    nt "parameter_list" ~children:[ "parameter"; "comment" ];
    nt "parameter"
      ~children:[ "variable"; "attribute"; "type_literal"; "string_literal";
                  "expandable_string_literal"; "integer_literal";
                  "decimal_integer_literal"; "real_literal";
                  "array_literal_expression"; "hashtable_literal_expression";
                  "script_block_expression"; "unary_expression";
                  "expression_with_unary_operator" ];
    nt "attribute"
      ~children:[ "type_literal"; "argument_list"; "generic_token";
                  "string_literal"; "expandable_string_literal";
                  "integer_literal"; "variable" ];
    nt "named_block" ~children:[ "statement_list"; "comment" ];
    nt "begin_block" ~children:[ "statement_list" ];
    nt "process_block" ~children:[ "statement_list" ];
    nt "end_block" ~children:[ "statement_list" ];
    nt "clean_block" ~children:[ "statement_list" ];
    nt "dynamicparam_block" ~children:[ "statement_list" ];
    nt "return_statement"
      ~children:[ "pipeline"; "command"; "variable"; "string_literal";
                  "expandable_string_literal"; "integer_literal";
                  "binary_expression"; "unary_expression";
                  "expression_with_unary_operator";
                  "array_literal_expression"; "parenthesized_expression" ];
    nt "break_statement" ~children:[ "generic_token" ];
    nt "continue_statement" ~children:[ "generic_token" ];
    nt "throw_statement"
      ~children:[ "pipeline"; "command"; "variable"; "string_literal";
                  "expandable_string_literal"; "integer_literal" ];
    nt "exit_statement"
      ~children:[ "pipeline"; "command"; "variable"; "integer_literal";
                  "decimal_integer_literal" ];
    nt "data_statement"
      ~children:[ "generic_token"; "command_parameter"; "statement_list";
                  "script_block" ];
    nt "class_statement"
      ~children:[ "generic_token"; "type_literal"; "class_member";
                  "comment" ];
    nt "class_member"
      ~children:[ "variable"; "parameter_list"; "script_block"; "attribute";
                  "type_literal"; "generic_token"; "assignment_expression" ];
    nt "enum_statement" ~children:[ "generic_token"; "enum_member"; "comment" ];
    nt "enum_member" ~children:[ "generic_token"; "integer_literal";
                                  "decimal_integer_literal" ];
    nt "using_statement"
      ~children:[ "generic_token"; "string_literal";
                  "expandable_string_literal"; "type_literal"; "variable";
                  "command_parameter" ];
    nt "configuration_statement"
      ~children:[ "generic_token"; "script_block"; "statement_list" ];
    nt "redirection"
      ~children:[ "generic_token"; "string_literal";
                  "expandable_string_literal"; "variable"; "integer_literal" ];
    nt "file_redirection"
      ~children:[ "generic_token"; "string_literal";
                  "expandable_string_literal"; "variable"; "integer_literal" ];
    nt "merging_redirection" ~children:[ "integer_literal" ];
    { (nt "comment") with symbol_class = Extra_rule };
    { (nt "ERROR") with symbol_class = Error_symbol };
  ]

let powershell_named_kinds = List.map (fun t -> t.kind) powershell_node_types

(* Anonymous tokens: keywords are case-insensitive in the
   grammar (token(prec(-1, /if/i)) style), operators keep their
   spelling; -eq/-and style word operators are anonymous too.
   codex never allowlists anonymous kinds for PowerShell: its
   source-coverage walk, not the token table, decides which
   separators may sit outside command nodes. *)
let powershell_anonymous_tokens =
  [ "&&"; "||"; "|"; ";"; "&"; "."; ","; "("; ")"; "{"; "}"; "["; "]"; "@{";
    "@("; "$("; "@\""; "\"@"; "@'"; "'@"; "\""; "'"; "`"; "="; "+="; "-=";
    "*="; "/="; "%="; "++"; "--"; "+"; "-"; "*"; "/"; "%"; ".."; "::"; ":";
    "?"; "??"; "?. "; "-eq"; "-ne"; "-gt"; "-ge"; "-lt"; "-le"; "-like";
    "-notlike"; "-match"; "-notmatch"; "-contains"; "-notcontains"; "-in";
    "-notin"; "-replace"; "-split"; "-join"; "-is"; "-isnot"; "-as"; "-and";
    "-or"; "-xor"; "-not"; "-band"; "-bor"; "-bxor"; "-bnot"; "-shl"; "-shr";
    "-f"; "-ccontains"; "-ceq"; "-cge"; "-cgt"; "-cin"; "-cle"; "-clike";
    "-clt"; "-cmatch"; "-cne"; "-cnotin"; "-cnotcontains"; "-cnotlike";
    "-cnotmatch"; "-creplace"; "-csplit"; "-icontains"; "-ieq"; "-ige";
    "-igt"; "-iin"; "-ile"; "-ilike"; "-ilt"; "-imatch"; "-ine"; "-inotin";
    "-inotcontains"; "-inotlike"; "-inotmatch"; "-ireplace"; "-isplit";
    "if"; "elseif"; "else"; "while"; "do"; "until"; "for"; "foreach"; "in";
    "switch"; "try"; "catch"; "finally"; "trap"; "function"; "filter";
    "workflow"; "param"; "begin"; "process"; "end"; "clean"; "dynamicparam";
    "return"; "break"; "continue"; "throw"; "exit"; "data"; "class"; "enum";
    "using"; "namespace"; "assembly"; "module"; "configuration"; "hidden";
    "static"; "base"; "this"; "default"; "parallel"; "sequence"; "inline";
    "var"; "define"; "from"; "where"; "select"; "group"; "sort"; "measure" ]

(* ---- node-type schema validation (node-types.json semantics) ---- *)

(* A recovered tree may violate the schema (ERROR children,
   MISSING zero-width nodes); a clean tree never does. This is
   the check a host parser's output must pass before codex
   lowering trusts kind dispatch, and it is also how an unknown
   future kind is classified: not in table -> opaque. *)
type schema_violation =
  | Unknown_kind of string
  | Unexpected_child of string * string (* parent, child *)
  | Missing_required_field of string * string (* parent, field *)
  | Duplicate_single_field of string * string
  | Anonymous_named of string (* anonymous token marked named *)
  | Named_anonymous of string (* named kind marked anonymous *)

let schema_violation_to_string = function
  | Unknown_kind k -> "unknown node kind: " ^ k
  | Unexpected_child (p, c) -> "unexpected child " ^ c ^ " in " ^ p
  | Missing_required_field (p, f) -> "missing required field " ^ f ^ " in " ^ p
  | Duplicate_single_field (p, f) -> "duplicate field " ^ f ^ " in " ^ p
  | Anonymous_named k -> "anonymous token marked named: " ^ k
  | Named_anonymous k -> "named kind marked anonymous: " ^ k

let validate_tree table anonymous_tokens (root : node) =
  let violations = ref [] in
  let push v = violations := v :: !violations in
  let rec visit (node : node) =
    if node.kind = "ERROR" then List.iter visit node.children
    else
      match List.find_opt (fun t -> t.kind = node.kind) table with
      | None ->
          if List.mem node.kind anonymous_tokens then begin
            if node.named then push (Anonymous_named node.kind)
          end
          else push (Unknown_kind node.kind);
          List.iter visit node.children
      | Some spec ->
          if not node.named then push (Named_anonymous node.kind);
          let field_kinds =
            List.concat_map (fun (_, kinds, _, _) -> kinds) spec.fields
          in
          List.iter
            (fun child ->
              if child.named && child.kind <> "ERROR"
                 && not (List.mem child.kind spec.children)
                 && not (List.mem child.kind field_kinds)
                 && child.kind <> "comment"
              then push (Unexpected_child (node.kind, child.kind)))
            node.children;
          List.iter
            (fun (field, _kinds, required, multiple) ->
              let count =
                List.length
                  (List.filter
                     (fun c -> c.field_name = Some field)
                     node.children)
              in
              if required && count = 0 && not node.is_missing then
                push (Missing_required_field (node.kind, field));
              if (not multiple) && count > 1 then
                push (Duplicate_single_field (node.kind, field)))
            spec.fields;
          List.iter visit node.children
  in
  visit root;
  List.rev !violations

let validate_bash_tree root =
  validate_tree bash_node_types bash_anonymous_tokens root

let validate_powershell_tree root =
  validate_tree powershell_node_types powershell_anonymous_tokens root

(* ---- external scanner protocol (tree-sitter core) ---- *)

(* An external scanner is called with the set of external symbols
   valid in the current parse state; it may advance (consume as
   part of the token), skip (consume as whitespace/extra),
   mark_end (token ends before lookahead), and must set
   result_symbol. Returning false means "no external token
   here" and the internal lexer runs instead. Scanner state is
   serialized into the parse stack so GLR versions and
   incremental reparse can fork/restore it; codex never reparses
   incrementally (old_tree is always None), but version forking
   during error recovery still snapshots this state. *)
type scanner_action = Advance | Skip | Mark_end

type scanner_step = {
  consumed : int; (* bytes advanced+skipped *)
  token_end : int; (* byte offset where the token ends *)
  result_symbol : string option; (* None = scanner declined *)
  actions : scanner_action list;
}

let scanner_declined =
  { consumed = 0; token_end = 0; result_symbol = None; actions = [] }

(* tree-sitter-bash externals, in grammar.js order. The heredoc
   trio splits a body so expansions inside an unquoted heredoc
   still parse as named children of heredoc_body, while a
   quoted delimiter makes the whole body one content run --
   the same quoted flag ococ shell_analysis carries in its
   heredoc queue and shell_snapshot_literals re-derives from
   heredoc_start text containing a quote or backslash. *)
let bash_external_tokens =
  [ "_heredoc_body_beginning"; "_heredoc_body_middle"; "_heredoc_body_end";
    "_file_descriptor"; "_empty_value"; "_concat" ]

type bash_heredoc = {
  delimiter : string; (* unquoted delimiter word *)
  strip_tabs : bool; (* <<- *)
  quoted : bool; (* any quote/backslash in the delimiter word *)
}

(* Scanner state: a queue of pending heredocs in the order
   their redirects appeared on the command line; bodies are
   consumed in that order after the newline. Serialization is
   length-prefixed delimiter bytes plus flag bits, capped by
   the core's 1024-byte scanner-state buffer: a state that does
   not fit is truncated by the runtime, which is one reason a
   pathological heredoc stack degrades to ERROR recovery
   instead of a clean tree. *)
let scanner_state_buffer_size = 1024

let serialize_bash_scanner heredocs =
  let buf = Buffer.create 64 in
  List.iter
    (fun h ->
      Buffer.add_char buf (Char.chr (min 255 (String.length h.delimiter)));
      Buffer.add_string buf h.delimiter;
      Buffer.add_char buf
        (Char.chr
           ((if h.strip_tabs then 1 else 0) lor if h.quoted then 2 else 0)))
    heredocs;
  let s = Buffer.contents buf in
  if String.length s > scanner_state_buffer_size then
    String.sub s 0 scanner_state_buffer_size
  else s

let deserialize_bash_scanner s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let len = Char.code s.[i] in
      if i + 1 + len >= n then List.rev acc (* truncated state: drop tail *)
      else
        let delimiter = String.sub s (i + 1) len in
        let flags = Char.code s.[i + 1 + len] in
        go (i + 2 + len)
          ({ delimiter; strip_tabs = flags land 1 <> 0;
             quoted = flags land 2 <> 0 }
           :: acc)
  in
  go 0 []

(* Delimiter word decoding: quotes and backslashes are removed
   for matching but their presence marks the heredoc quoted
   (no expansion in the body). *)
let decode_heredoc_delimiter word =
  let buf = Buffer.create (String.length word) in
  let quoted = ref false in
  let i = ref 0 in
  let n = String.length word in
  while !i < n do
    match word.[!i] with
    | ('\'' | '"') as q ->
        quoted := true;
        incr i;
        while !i < n && word.[!i] <> q do
          Buffer.add_char buf word.[!i];
          incr i
        done;
        if !i < n then incr i
    | '\\' ->
        quoted := true;
        incr i;
        if !i < n then begin
          Buffer.add_char buf word.[!i];
          incr i
        end
    | c ->
        Buffer.add_char buf c;
        incr i
  done;
  (Buffer.contents buf, !quoted)

(* One heredoc body scan: from the first byte after the
   command-line newline, consume lines until a line that is
   exactly the delimiter (leading tabs stripped first for
   <<-). Returns (body_end, end_line_end, found_delimiter):
   body_end excludes the delimiter line; when the delimiter
   never appears the body runs to EOF and the grammar produces
   a MISSING heredoc_end, which sets has_error on the root --
   every codex consumer then fails closed. *)
let scan_heredoc_body src ~start heredoc =
  let n = String.length src in
  let line_start = ref start in
  let found = ref None in
  while !found = None && !line_start <= n do
    let line_end =
      match String.index_from_opt src !line_start '\n' with
      | Some i -> i
      | None -> n
    in
    let raw = String.sub src !line_start (line_end - !line_start) in
    let stripped =
      if heredoc.strip_tabs then begin
        let i = ref 0 in
        while !i < String.length raw && raw.[!i] = '\t' do
          incr i
        done;
        String.sub raw !i (String.length raw - !i)
      end
      else raw
    in
    if stripped = heredoc.delimiter then
      found := Some (!line_start, min n (line_end + 1))
    else if line_end >= n then line_start := n + 1
    else line_start := line_end + 1
  done;
  match !found with
  | Some (body_end, after) -> (body_end, after, true)
  | None -> (n, n, false)

(* Where expansions may appear inside a body: unquoted bodies
   split at $(, ${, $name and backticks into heredoc_content
   runs and named expansion children; quoted bodies are a
   single content run. This mirrors shell_snapshot_literals,
   which filters heredoc_content out of the named children and
   decodes only the static runs between expansions. *)
type heredoc_segment =
  | Heredoc_content_run of int * int (* start, end bytes *)
  | Heredoc_expansion_at of int (* byte offset of $ or backtick *)

let heredoc_segments src ~start ~stop heredoc =
  if heredoc.quoted then
    if stop > start then [ Heredoc_content_run (start, stop) ] else []
  else begin
    let segments = ref [] in
    let run_start = ref start in
    let i = ref start in
    while !i < stop do
      let c = src.[!i] in
      let is_expansion =
        (c = '$' && !i + 1 < stop
         && (let d = src.[!i + 1] in
             d = '(' || d = '{'
             || (d >= 'a' && d <= 'z') || (d >= 'A' && d <= 'Z')
             || d = '_' || d = '@' || d = '*' || d = '#' || d = '?'
             || d = '-' || d = '$' || d = '!' || (d >= '0' && d <= '9')))
        || c = '`'
      in
      if is_expansion && (c <> '$' || !i = start || src.[!i - 1] <> '\\') then begin
        if !i > !run_start then
          segments := Heredoc_content_run (!run_start, !i) :: !segments;
        segments := Heredoc_expansion_at !i :: !segments;
        incr i;
        run_start := !i
      end
      else incr i
    done;
    if stop > !run_start then
      segments := Heredoc_content_run (!run_start, stop) :: !segments;
    List.rev !segments
  end

(* _file_descriptor: digits immediately before < or > with no
   intervening space (2>file), plus the {varname} form. The
   scanner only emits it when the digits are glued to the
   redirect operator; "echo 2 > file" keeps 2 a number word. *)
let scan_file_descriptor src ~start =
  let n = String.length src in
  if start < n && src.[start] = '{' then
    match String.index_from_opt src start '}' with
    | Some close
      when close + 1 < n && (src.[close + 1] = '<' || src.[close + 1] = '>') ->
        Some (close + 1)
    | _ -> None
  else begin
    let i = ref start in
    while !i < n && src.[!i] >= '0' && src.[!i] <= '9' do
      incr i
    done;
    if !i > start && !i < n && (src.[!i] = '<' || src.[!i] = '>') then
      Some !i
    else None
  end

(* _empty_value: the zero-width value in a= followed by a
   separator, so variable_assignment always has a value field
   node span to anchor on; _concat: zero-width joiner between
   adjacent word parts with no whitespace (a"b"c), which is
   what makes concatenation one argument instead of three. *)
type zero_width_token = Empty_value | Concat_joiner

let zero_width_token_name = function
  | Empty_value -> "_empty_value"
  | Concat_joiner -> "_concat"

(* ---- PowerShell lexical classification ---- *)

(* The powershell grammar is scanner-light: statement
   termination (newline/semicolon), here-strings and block
   comments are grammar tokens, and the shapes codex sees are
   decided by these lexical classes. Classification below is
   the boundary between generic_token (bare argument text),
   command_parameter (-Name, -Name:value, --flag), string
   literals and the dynamic forms that make lowering opaque. *)
type powershell_lexeme =
  | Ps_generic_token
  | Ps_command_parameter
  | Ps_string_literal (* single-quoted verbatim, doubled-quote escape *)
  | Ps_expandable_string_literal (* double-quoted with $ expansion *)
  | Ps_here_string_literal (* at-single-quote here-string *)
  | Ps_expandable_here_string_literal (* at-double-quote here-string *)
  | Ps_integer_literal
  | Ps_decimal_integer_literal
  | Ps_real_literal
  | Ps_variable (* $x, $env:PATH, ${x}, $$, $?, $^ *)
  | Ps_comment (* # line, <# block #> *)
  | Ps_statement_terminator (* newline or ; *)
  | Ps_pipeline_operator (* | && || *)
  | Ps_redirection (* > >> 2> *> 2>&1 ... *)
  | Ps_other_operator

let powershell_is_digit c = c >= '0' && c <= '9'

let classify_powershell_word word =
  let n = String.length word in
  if n = 0 then Ps_other_operator
  else if word.[0] = '#' then Ps_comment
  else if word = "|" || word = "&&" || word = "||" then Ps_pipeline_operator
  else if word = ";" || word = "\n" || word = "\r\n" then
    Ps_statement_terminator
  else if n >= 2 && word.[0] = '@' && word.[1] = '\'' then Ps_here_string_literal
  else if n >= 2 && word.[0] = '@' && word.[1] = '"' then
    Ps_expandable_here_string_literal
  else if word.[0] = '\'' then Ps_string_literal
  else if word.[0] = '"' then Ps_expandable_string_literal
  else if word.[0] = '$' then Ps_variable
  else if
    word.[0] = '-' && n > 1
    && ((word.[1] >= 'a' && word.[1] <= 'z')
        || (word.[1] >= 'A' && word.[1] <= 'Z') || word.[1] = '-')
  then Ps_command_parameter
  else if
    (powershell_is_digit word.[0]
     || (word.[0] = '-' && n > 1 && powershell_is_digit word.[1]))
    && String.for_all
         (fun c -> powershell_is_digit c || c = '.' || c = 'x' || c = 'X'
                   || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')
                   || c = 'l' || c = 'L' || c = 'd' || c = 'D' || c = 'e'
                   || c = 'E' || c = '+' || c = '-' || c = 'k' || c = 'K'
                   || c = 'm' || c = 'M' || c = 'g' || c = 'G' || c = 't'
                   || c = 'T' || c = 'p' || c = 'P')
         word
  then
    if String.contains word '.' || String.contains word 'e'
       || String.contains word 'E'
    then Ps_real_literal
    else if String.length word > 2 && word.[0] = '0'
            && (word.[1] = 'x' || word.[1] = 'X')
    then Ps_integer_literal
    else Ps_decimal_integer_literal
  else if
    String.contains word '>'
    && String.for_all
         (fun c -> powershell_is_digit c || c = '>' || c = '&' || c = '*')
         word
  then Ps_redirection
  else Ps_generic_token

(* PowerShell string decoding rules the grammar leaves in
   verbatim_string_characters: single-quoted doubles '' for a
   quote and nothing else; double-quoted processes backtick
   escapes and $ expansion (hence expandable = dynamic unless
   the CST shows no variable/sub_expression child). *)
let decode_powershell_single_quoted body =
  let buf = Buffer.create (String.length body) in
  let i = ref 0 in
  let n = String.length body in
  while !i < n do
    if body.[!i] = '\'' && !i + 1 < n && body.[!i + 1] = '\'' then begin
      Buffer.add_char buf '\'';
      i := !i + 2
    end
    else begin
      Buffer.add_char buf body.[!i];
      incr i
    end
  done;
  Buffer.contents buf

let powershell_backtick_escape = function
  | '0' -> Some '\000'
  | 'a' -> Some '\007'
  | 'b' -> Some '\b'
  | 'e' -> Some '\027'
  | 'f' -> Some '\012'
  | 'n' -> Some '\n'
  | 'r' -> Some '\r'
  | 't' -> Some '\t'
  | 'v' -> Some '\011'
  | '`' -> Some '`'
  | '"' -> Some '"'
  | '\'' -> Some '\''
  | '$' -> Some '$'
  | _ -> None (* unknown escape: backtick dropped, char kept *)

(* ---- GLR parse versions and error recovery (parser.c) ---- *)

(* The parser is GLR: a grammar conflict forks a new parse
   version instead of failing. Versions are condensed after
   every token -- two versions in the same state at the same
   position merge, keeping the lower error cost -- and capped;
   versions beyond the cap with the worst cost are dropped.
   Dynamic precedence breaks ties between surviving versions,
   then error cost, then node count. codex observes only the
   winning tree, so these rules decide which ERROR/MISSING
   shape a malformed script gets. *)
let max_version_count = 6
let max_version_count_overflow = 4

(* Error-cost model (parser.c): skipping input into an ERROR
   node is cheap per character but each skipped tree and each
   recovery episode is expensive; inserting a MISSING token
   costs slightly more than skipping one tree, so the parser
   prefers wrapping junk in ERROR over inventing structure
   unless the missing token unblocks a long valid suffix. *)
let error_cost_per_skipped_tree = 100
let error_cost_per_skipped_char = 1
let error_cost_per_missing_tree = 110
let error_cost_per_recovery = 500

type parse_version = {
  state : int; (* LR state id in the generated table *)
  position : int; (* byte offset of the lookahead *)
  error_cost : int;
  dynamic_precedence : int;
  node_count : int;
  in_error : bool; (* currently inside an ERROR node *)
  scanner_state : string; (* serialized external-scanner state *)
}

let version_better a b =
  if a.dynamic_precedence <> b.dynamic_precedence then
    a.dynamic_precedence > b.dynamic_precedence
  else if a.error_cost <> b.error_cost then a.error_cost < b.error_cost
  else a.node_count < b.node_count

(* ts_parser__condense_stack: merge versions sharing
   (state, position), keep the best, then cap the stack.
   A version in error at the same position as a clean version
   never wins the merge, which is why one bad token does not
   poison a script the grammar can otherwise resynchronize. *)
let condense_versions versions =
  let merged =
    List.fold_left
      (fun acc v ->
        match
          List.find_opt
            (fun u -> u.state = v.state && u.position = v.position)
            acc
        with
        | None -> v :: acc
        | Some existing ->
            if version_better v existing then
              v :: List.filter (fun u -> u != existing) acc
            else acc)
      [] versions
  in
  let sorted =
    List.sort
      (fun a b -> if version_better a b then -1 else if version_better b a then 1 else 0)
      merged
  in
  let rec take n = function
    | [] -> []
    | _ :: _ when n <= 0 -> []
    | x :: rest -> x :: take (n - 1) rest
  in
  take (max_version_count + max_version_count_overflow) sorted

(* Recovery actions when no action exists for the lookahead
   token in the current state, in the order parser.c tries
   them: (1) if a single token insertion (MISSING) makes the
   lookahead valid, fork a version with the missing node;
   (2) otherwise enter error recovery: pop states until a
   state can shift ERROR, then skip tokens into the ERROR
   node until a token is valid in some popped state or a
   lookahead-count threshold resynchronizes; (3) at EOF, close
   open nodes with MISSING tokens for required closers. *)
type recovery_action =
  | Insert_missing of string (* zero-width MISSING node kind *)
  | Enter_error_node (* start/continue ERROR, skip lookahead *)
  | Skip_token_into_error of string
  | Close_with_missing of string list (* EOF: required closers *)
  | Fail_no_tree (* only on timeout/cancel, never on bad syntax *)

let recovery_cost = function
  | Insert_missing _ -> error_cost_per_missing_tree
  | Enter_error_node -> error_cost_per_recovery
  | Skip_token_into_error kind ->
      error_cost_per_skipped_tree
      + (error_cost_per_skipped_char * max 1 (String.length kind))
  | Close_with_missing kinds ->
      error_cost_per_missing_tree * List.length kinds
  | Fail_no_tree -> max_int

(* Decision function transcribed from ts_parser__recover /
   ts_parser__handle_error: missing insertion is attempted
   only for tokens the state could shift after at most one
   insertion and never for ERROR itself; skipping is bounded
   by how many lookahead tokens recovery will scan before
   giving the version up to a competing clean version. *)
let max_recovery_lookahead = 16

let decide_recovery ~lookahead ~insertable ~error_state_reachable
    ~at_eof ~required_closers =
  if at_eof && required_closers <> [] then Close_with_missing required_closers
  else
    match insertable with
    | Some kind when kind <> "ERROR" -> Insert_missing kind
    | _ ->
        if error_state_reachable then
          if lookahead = "ERROR" then Enter_error_node
          else Skip_token_into_error lookahead
        else Enter_error_node

(* A parse never fails on syntax: any byte string yields a
   tree whose root spans the whole input, with ERROR/MISSING
   marking the damage. parse() returning None is only
   timeout/cancellation/no-language -- which is why codex
   treats None and has_error as separate fail-closed gates. *)
type parse_outcome =
  | Tree_clean of node
  | Tree_recovered of node (* has_error root *)
  | No_tree_timeout
  | No_tree_cancelled
  | No_tree_no_language

let parse_outcome_has_error = function
  | Tree_clean _ -> false
  | Tree_recovered root -> root.has_error
  | No_tree_timeout | No_tree_cancelled | No_tree_no_language -> true

(* ---- ERROR / MISSING node semantics ---- *)

(* has_error is computed bottom-up: a node has_error iff it is
   ERROR, is MISSING, or any child has_error. Extras (comment)
   never contribute. is_missing nodes are zero-width
   (start_byte = end_byte) and named iff their kind is named;
   an ERROR node's children are the skipped tokens/subtrees,
   kept in source order, and ERROR itself is always named. *)
let rec compute_has_error (node : node) =
  node.kind = "ERROR" || node.is_missing
  || List.exists compute_has_error node.children

let rec annotate_has_error (node : node) =
  let children = List.map annotate_has_error node.children in
  let node = { node with children } in
  { node with has_error = compute_has_error node }

let missing_node ~kind ~at_byte =
  { kind; named = true; start_byte = at_byte; end_byte = at_byte;
    field_name = None; has_error = true; is_missing = true; children = [] }

let error_node ~start_byte ~end_byte children =
  { kind = "ERROR"; named = true; start_byte; end_byte; field_name = None;
    has_error = true; is_missing = false; children }

let rec collect_error_nodes (node : node) =
  (if node.kind = "ERROR" then [ node ] else [])
  @ List.concat_map collect_error_nodes node.children

let rec collect_missing_nodes (node : node) =
  (if node.is_missing then [ node ] else [])
  @ List.concat_map collect_missing_nodes node.children

(* Error shape summary codex consumers implicitly rely on:
   has_error alone decides, but the shape explains *why* a
   script went opaque -- an unterminated quote/heredoc yields
   MISSING closers, junk tokens yield ERROR wrapping, and a
   recovered-but-clean-looking command inside ERROR must never
   be lowered (collect_command_nodes does not descend into
   command, but the has_error gate runs before collection). *)
type error_shape =
  | Shape_clean
  | Shape_missing_only of string list
  | Shape_error_only of int (* ERROR node count *)
  | Shape_error_and_missing of int * string list

let classify_error_shape (root : node) =
  let errors = collect_error_nodes root in
  let missing = collect_missing_nodes root in
  match (errors, missing) with
  | [], [] -> Shape_clean
  | [], ms -> Shape_missing_only (List.map (fun (n : node) -> n.kind) ms)
  | es, [] -> Shape_error_only (List.length es)
  | es, ms ->
      Shape_error_and_missing
        (List.length es, List.map (fun (n : node) -> n.kind) ms)

(* Typical recovered shapes per grammar, as (input class,
   shape) pairs: these are the cases that flip codex lowering
   to opaque, transcribed so a host parser can be diffed
   against them once testing resumes. *)
let bash_recovery_examples =
  [ ("unterminated double quote", Shape_missing_only [ "\"" ]);
    ("unterminated single quote", Shape_missing_only [ "'" ]);
    ("unterminated heredoc", Shape_missing_only [ "heredoc_end" ]);
    ("unterminated command substitution", Shape_missing_only [ ")" ]);
    ("unterminated subshell", Shape_missing_only [ ")" ]);
    ("unterminated brace group", Shape_missing_only [ "}" ]);
    ("unterminated if", Shape_missing_only [ "fi" ]);
    ("unterminated case", Shape_missing_only [ "esac" ]);
    ("stray closing paren", Shape_error_only 1);
    ("stray fi", Shape_error_only 1);
    ("dangling pipe", Shape_error_and_missing (1, [ "command" ]));
    ("dangling &&", Shape_error_and_missing (1, [ "command" ]));
    ("redirect without destination", Shape_error_only 1);
    ("bad array subscript", Shape_error_only 1) ]

let powershell_recovery_examples =
  [ ("unterminated double quote", Shape_missing_only [ "\"" ]);
    ("unterminated single quote", Shape_missing_only [ "'" ]);
    ("unterminated here-string", Shape_missing_only [ "\"@" ]);
    ("unterminated subexpression", Shape_missing_only [ ")" ]);
    ("unterminated script block", Shape_missing_only [ "}" ]);
    ("unterminated array literal", Shape_missing_only [ ")" ]);
    ("unterminated hashtable", Shape_missing_only [ "}" ]);
    ("native --flag=value", Shape_error_only 1);
    ("stray closing brace", Shape_error_only 1);
    ("dangling pipeline", Shape_error_and_missing (1, [ "command" ]));
    ("dangling pipeline chain", Shape_error_and_missing (1, [ "pipeline" ]));
    ("parameter without value where required", Shape_error_only 1) ]

(* ---- positions, edits, s-expression rendering ---- *)

(* Point: row is 0-based lines, column is bytes from line
   start (not chars, not UTF-16 units). utf8_text slices by
   byte range and fails on invalid UTF-8 boundaries, which is
   why powershell lowering maps it to "command source is not
   UTF-8" instead of guessing. *)
type point = { row : int; column : int }

let point_of_byte src byte =
  let row = ref 0 in
  let line_start = ref 0 in
  let stop = min byte (String.length src) in
  for i = 0 to stop - 1 do
    if src.[i] = '\n' then begin
      incr row;
      line_start := i + 1
    end
  done;
  { row = !row; column = stop - !line_start }

let byte_of_point src point =
  let n = String.length src in
  let row = ref 0 in
  let i = ref 0 in
  while !row < point.row && !i < n do
    if src.[!i] = '\n' then incr row;
    incr i
  done;
  min n (!i + point.column)

(* InputEdit + tree.edit + changed_ranges: incremental reparse
   reuses unchanged subtrees and reports changed ranges.
   codex always passes old_tree=None, so this is contract
   only; it is transcribed because a future snapshot-diff
   consumer must not invent its own edit shape. *)
type input_edit = {
  start_byte : int;
  old_end_byte : int;
  new_end_byte : int;
  start_position : point;
  old_end_position : point;
  new_end_position : point;
}

let edit_byte_delta edit = edit.new_end_byte - edit.old_end_byte

let node_intersects_edit (node : node) edit =
  node.end_byte > edit.start_byte && node.start_byte < edit.old_end_byte

(* Node::to_sexp: named nodes only, field names prefixed,
   MISSING rendered as (MISSING kind), ERROR as (ERROR ...).
   This is the shape upstream test fixtures diff against. *)
let rec node_to_sexp (node : node) =
  if node.is_missing then "(MISSING " ^ node.kind ^ ")"
  else if not node.named then ""
  else
    let children =
      node.children
      |> List.filter (fun (c : node) -> c.named)
      |> List.map (fun c ->
             match c.field_name with
             | Some field -> field ^ ": " ^ node_to_sexp c
             | None -> node_to_sexp c)
      |> String.concat " "
    in
    if children = "" then "(" ^ node.kind ^ ")"
    else "(" ^ node.kind ^ " " ^ children ^ ")"

(* TreeCursor walk order: goto_first_child / goto_next_sibling
   / goto_parent yields pre-order; named_children filters
   anonymous tokens but keeps extras. codex's stack walks are
   pre-order with children pushed in reverse where source
   order matters (collect_command_nodes) and plain LIFO where
   only membership matters (word-only scan, then re-sort by
   start_byte). *)
let preorder (root : node) =
  let rec go acc (nodes : node list) =
    match nodes with
    | [] -> List.rev acc
    | node :: rest -> go (node :: acc) (node.children @ rest)
  in
  go [] [ root ]

let descendants_of_kind root kind =
  List.filter (fun (n : node) -> n.kind = kind) (preorder root)

(* ---- query pattern / capture semantics (core + Rust binding) ---- *)

(* Round 6 transcribed the query subset apply-patch uses
   (fields, anchors, alternation, eq?/any-of?). The full
   pattern language the Query compiler accepts, and which a
   future codex query could use, adds: quantifiers ? * + on
   child patterns, negated fields (!field: no child with that
   field), supertype patterns (supertype/subtype), the _
   wildcard for anonymous tokens too, string escapes in token
   patterns, and the predicate/directive set below. Query
   compilation errors are positional: QueryError carries the
   byte offset in the query text and a kind; apply-patch maps
   any of them to its load failure, never to a partial query. *)
type query_error_kind =
  | Query_error_syntax
  | Query_error_node_type
  | Query_error_field
  | Query_error_capture
  | Query_error_structure
  | Query_error_language

type query_error = { offset : int; error_kind : query_error_kind; message : string }

let query_error_kind_name = function
  | Query_error_syntax -> "syntax"
  | Query_error_node_type -> "node type"
  | Query_error_field -> "field"
  | Query_error_capture -> "capture"
  | Query_error_structure -> "structure"
  | Query_error_language -> "language"

type quantifier = Quant_one | Quant_optional | Quant_star | Quant_plus

let quantifier_suffix = function
  | Quant_one -> ""
  | Quant_optional -> "?"
  | Quant_star -> "*"
  | Quant_plus -> "+"

let quantifier_allows quant count =
  match quant with
  | Quant_one -> count = 1
  | Quant_optional -> count <= 1
  | Quant_star -> true
  | Quant_plus -> count >= 1

type ext_pattern =
  | Ext_node of {
      kind : string; (* "_" = any named node *)
      supertype : string option; (* supertype/subtype spelling *)
      children : ext_child list;
      negated_fields : string list;
      capture : string option;
      quantifier : quantifier;
    }
  | Ext_token of { token : string; capture : string option;
                   quantifier : quantifier }
  | Ext_alternation of ext_pattern list * quantifier

and ext_child = {
  field : string option;
  anchor_before : bool;
  pattern : ext_pattern;
  anchor_after : bool;
}

let ext_pattern_quantifier = function
  | Ext_node { quantifier; _ } -> quantifier
  | Ext_token { quantifier; _ } -> quantifier
  | Ext_alternation (_, q) -> q

(* Supertype membership from the node-type tables: a pattern
   (supertype/subtype) matches a node whose kind is the subtype
   and whose supertype lists it; plain (supertype) matches any
   listed subtype. Neither grammar exposes many supertypes to
   codex today, but the compiler accepts the spelling. *)
let supertype_subtypes table supertype =
  match List.find_opt (fun t -> t.kind = supertype) table with
  | Some t -> t.subtypes
  | None -> []

let kind_matches_pattern table ~pattern_kind ~supertype node =
  if pattern_kind = "_" then node.named
  else
    match supertype with
    | Some super ->
        node.kind = pattern_kind
        && List.mem pattern_kind (supertype_subtypes table super)
    | None ->
        node.kind = pattern_kind
        || List.mem node.kind (supertype_subtypes table pattern_kind)

(* Child-sequence matching with quantifiers and anchors.
   Anchors pin adjacency: a leading "." forces the first
   pattern child to be the first named child, a trailing "."
   forces the last pattern child to be the last named child,
   and "." between children forces them adjacent. Without
   anchors, pattern children match a subsequence. Quantified
   children consume greedily but backtrack so a following
   required child can still match -- the same leftmost-longest
   discipline the query cursor's state machine implements. *)
let rec ext_match table pattern node =
  match pattern with
  | Ext_token { token; capture; _ } ->
      if (token = "_" && not node.named) || node.kind = token then
        Some
          (match capture with
           | Some name -> [ { capture_name = name; capture_node = node } ]
           | None -> [])
      else None
  | Ext_alternation (alternatives, _) ->
      List.find_map (fun alt -> ext_match table alt node) alternatives
  | Ext_node { kind; supertype; children; negated_fields; capture; _ } ->
      if not (kind_matches_pattern table ~pattern_kind:kind ~supertype node)
      then None
      else if
        List.exists
          (fun field ->
            List.exists (fun c -> c.field_name = Some field) node.children)
          negated_fields
      then None
      else
        match ext_match_children table children (named_children node) with
        | None -> None
        | Some captures ->
            Some
              ((match capture with
                | Some name -> [ { capture_name = name; capture_node = node } ]
                | None -> [])
               @ captures)

and ext_match_children table patterns children =
  let children = Array.of_list children in
  let n = Array.length children in
  let rec go pats index =
    match pats with
    | [] -> Some []
    | child :: rest ->
        let quant = ext_pattern_quantifier child.pattern in
        let start =
          if child.anchor_before && index > 0 then index else index
        in
        (* candidate end positions for this child pattern *)
        let rec try_from pos taken captures =
          let satisfied = quantifier_allows quant taken in
          let rest_result =
            if satisfied then
              match go rest pos with
              | Some rest_captures -> Some (captures @ rest_captures)
              | None -> None
            else None
          in
          match rest_result with
          | Some _ when quant <> Quant_star && quant <> Quant_plus ->
              rest_result
          | _ ->
              (* greedy: try to consume one more matching child *)
              let rec scan j =
                if j >= n then rest_result
                else if
                  child.anchor_before && taken = 0 && j <> start
                  && not (quant = Quant_star && j = start)
                then rest_result
                else
                  let candidate = children.(j) in
                  let field_ok =
                    match child.field with
                    | None -> true
                    | Some field -> candidate.field_name = Some field
                  in
                  if not field_ok then
                    if child.anchor_before || taken > 0 then rest_result
                    else scan (j + 1)
                  else
                    match ext_match table child.pattern candidate with
                    | Some caps ->
                        (match try_from (j + 1) (taken + 1) (captures @ caps) with
                         | Some _ as ok -> ok
                         | None ->
                             if taken = 0 && not child.anchor_before then
                               scan (j + 1)
                             else rest_result)
                    | None ->
                        if taken = 0 && not child.anchor_before then
                          scan (j + 1)
                        else rest_result
              in
              scan pos
        in
        try_from start 0 []
  in
  go patterns 0

(* Predicates: evaluated by the binding consumer, not the C
   core. eq?/not-eq? compare capture text (all captures of the
   name must satisfy), any-of?/not-any-of? test membership,
   match?/not-match? apply a regex to the capture text, is?/
   is-not? test a capture property the consumer defines, and
   set! is a directive attaching properties to the match.
   codex uses only eq?/any-of? (apply-patch heredoc query). *)
type ext_predicate =
  | Pred_ext_eq of string * string
  | Pred_ext_not_eq of string * string
  | Pred_ext_any_of of string * string list
  | Pred_ext_not_any_of of string * string list
  | Pred_ext_match of string * string (* capture, regex *)
  | Pred_ext_not_match of string * string
  | Pred_ext_is of string * string
  | Pred_ext_is_not of string * string
  | Directive_set of string * string option

(* Minimal regex for match? predicates: literals, ., classes
   [a-z] / [^..], escapes \d \w \s, quantifiers * + ?, groups,
   alternation, ^ $ anchors. Unanchored search, like the
   regex crate's is_match. *)
type regex_atom =
  | Re_char of char
  | Re_any
  | Re_class of bool * (char * char) list
  | Re_group of regex_alt list

and regex_alt = (regex_atom * quantifier) list

let parse_regex pattern =
  let n = String.length pattern in
  let pos = ref 0 in
  let peek () = if !pos < n then Some pattern.[!pos] else None in
  let rec parse_alt stop =
    let first = parse_seq stop in
    let rec collect acc =
      match peek () with
      | Some '|' ->
          incr pos;
          collect (parse_seq stop :: acc)
      | _ -> List.rev acc
    in
    collect [ first ]
  and parse_seq stop =
    let rec go acc =
      match peek () with
      | None -> List.rev acc
      | Some c when c = '|' || (stop && c = ')') -> List.rev acc
      | Some _ ->
          let atom = parse_atom () in
          let quant =
            match peek () with
            | Some '*' -> incr pos; Quant_star
            | Some '+' -> incr pos; Quant_plus
            | Some '?' -> incr pos; Quant_optional
            | _ -> Quant_one
          in
          go ((atom, quant) :: acc)
    in
    go []
  and parse_atom () =
    match peek () with
    | Some '.' -> incr pos; Re_any
    | Some '(' ->
        incr pos;
        if !pos + 1 < n && pattern.[!pos] = '?' && pattern.[!pos + 1] = ':'
        then pos := !pos + 2;
        let alt = parse_alt true in
        (match peek () with Some ')' -> incr pos | _ -> ());
        Re_group alt
    | Some '[' ->
        incr pos;
        let negated =
          match peek () with
          | Some '^' -> incr pos; true
          | _ -> false
        in
        let ranges = ref [] in
        let rec read_class () =
          match peek () with
          | None | Some ']' -> ()
          | Some c ->
              incr pos;
              (match peek () with
               | Some '-' when !pos + 1 < n && pattern.[!pos + 1] <> ']' ->
                   incr pos;
                   let hi = pattern.[!pos] in
                   incr pos;
                   ranges := (c, hi) :: !ranges
               | _ -> ranges := (c, c) :: !ranges);
              read_class ()
        in
        read_class ();
        (match peek () with Some ']' -> incr pos | _ -> ());
        Re_class (negated, List.rev !ranges)
    | Some '\\' ->
        incr pos;
        (match peek () with
         | Some 'd' -> incr pos; Re_class (false, [ ('0', '9') ])
         | Some 'w' ->
             incr pos;
             Re_class
               (false, [ ('a', 'z'); ('A', 'Z'); ('0', '9'); ('_', '_') ])
         | Some 's' ->
             incr pos;
             Re_class (false, [ (' ', ' '); ('\t', '\t'); ('\n', '\n') ])
         | Some c -> incr pos; Re_char c
         | None -> Re_char '\\')
    | Some c -> incr pos; Re_char c
    | None -> Re_any
  in
  let anchored_start =
    if n > 0 && pattern.[0] = '^' then begin
      pos := 1;
      true
    end
    else false
  in
  let alt = parse_alt false in
  let anchored_end =
    match peek () with
    | Some '$' -> true
    | _ -> false
  in
  (anchored_start, alt, anchored_end)

let regex_is_match pattern text =
  let anchored_start, alternatives, anchored_end = parse_regex pattern in
  let n = String.length text in
  let rec match_atom atom pos =
    if pos >= n then
      match atom with
      | Re_group alts -> List.exists (fun alt -> match_seq alt pos = Some pos) alts
      | _ -> false
    else
      let c = text.[pos] in
      match atom with
      | Re_char expected -> c = expected
      | Re_any -> c <> '\n'
      | Re_class (negated, ranges) ->
          let inside =
            List.exists (fun (lo, hi) -> c >= lo && c <= hi) ranges
          in
          inside <> negated
      | Re_group _ -> true (* handled in match_seq *)
  and match_seq seq pos =
    match seq with
    | [] -> Some pos
    | (Re_group alts, quant) :: rest ->
        let rec try_group taken p =
          let here =
            if quantifier_allows quant taken then match_seq rest p else None
          in
          match here with
          | Some _ as ok when quant = Quant_one || quant = Quant_optional -> ok
          | _ ->
              let advanced =
                List.find_map
                  (fun alt ->
                    match match_seq alt p with
                    | Some p' when p' > p -> Some p'
                    | _ -> None)
                  alts
              in
              (match advanced with
               | Some p' ->
                   (match try_group (taken + 1) p' with
                    | Some _ as ok -> ok
                    | None -> here)
               | None -> here)
        in
        try_group 0 pos
    | (atom, quant) :: rest ->
        let rec try_atom taken p =
          let here =
            if quantifier_allows quant taken then match_seq rest p else None
          in
          match here with
          | Some _ as ok when quant = Quant_one || quant = Quant_optional -> ok
          | _ ->
              if match_atom atom p then
                match try_atom (taken + 1) (p + 1) with
                | Some _ as ok -> ok
                | None -> here
              else here
        in
        try_atom 0 pos
  in
  let starts =
    if anchored_start then [ 0 ] else List.init (n + 1) (fun i -> i)
  in
  List.exists
    (fun start ->
      List.exists
        (fun alt ->
          match match_seq alt start with
          | Some stop -> (not anchored_end) || stop = n
          | None -> false)
        alternatives)
    starts

let ext_predicate_holds src captures properties = function
  | Directive_set _ -> true
  | Pred_ext_is (name, property) ->
      List.exists
        (fun c -> c.capture_name = name)
        captures
      && List.mem (name, property) properties
  | Pred_ext_is_not (name, property) ->
      not (List.mem (name, property) properties)
  | predicate ->
      let name, test =
        match predicate with
        | Pred_ext_eq (name, value) -> (name, fun text -> text = value)
        | Pred_ext_not_eq (name, value) -> (name, fun text -> text <> value)
        | Pred_ext_any_of (name, values) ->
            (name, fun text -> List.mem text values)
        | Pred_ext_not_any_of (name, values) ->
            (name, fun text -> not (List.mem text values))
        | Pred_ext_match (name, regex) ->
            (name, fun text -> regex_is_match regex text)
        | Pred_ext_not_match (name, regex) ->
            (name, fun text -> not (regex_is_match regex text))
        | Pred_ext_is _ | Pred_ext_is_not _ | Directive_set _ ->
            assert false
      in
      let matching =
        List.filter (fun c -> c.capture_name = name) captures
      in
      matching <> []
      && List.for_all
           (fun c ->
             match node_text src c.capture_node with
             | Some text -> test text
             | None -> false)
           matching

(* QueryCursor: matches are yielded in order of the match's
   root start position, ties broken by pattern index; a match
   limit (set_match_limit) caps in-progress matches and
   exceeding it silently drops later matches -- codex sets no
   limit and consumes only the first match, so ordering, not
   completeness, is the observable. set_byte_range /
   set_point_range restrict matches to those intersecting the
   range. Captures within a match are in tree order. *)
type query_cursor_options = {
  byte_range : (int * int) option;
  match_limit : int option;
}

let default_cursor_options = { byte_range = None; match_limit = None }

let ext_query_matches table patterns predicates src root options =
  let matches = ref [] in
  List.iteri
    (fun pattern_index pattern ->
      List.iter
        (fun node ->
          match ext_match table pattern node with
          | None -> ()
          | Some captures ->
              let in_range =
                match options.byte_range with
                | None -> true
                | Some (lo, hi) -> node.end_byte > lo && node.start_byte < hi
              in
              if
                in_range
                && List.for_all
                     (ext_predicate_holds src captures [])
                     predicates
              then
                matches :=
                  (node.start_byte, pattern_index,
                   { captures =
                       List.sort
                         (fun a b ->
                           compare a.capture_node.start_byte
                             b.capture_node.start_byte)
                         captures })
                  :: !matches)
        (preorder root))
    patterns;
  let ordered =
    List.sort
      (fun (a_start, a_index, _) (b_start, b_index, _) ->
        if a_start <> b_start then compare a_start b_start
        else compare a_index b_index)
      !matches
    |> List.map (fun (_, _, m) -> m)
  in
  match options.match_limit with
  | None -> ordered
  | Some limit ->
      let rec take n = function
        | [] -> []
        | _ :: _ when n <= 0 -> []
        | x :: rest -> x :: take (n - 1) rest
      in
      take limit ordered

(* ---- grammar precedence / conflict facts ---- *)

(* Precedence numbers in grammar.js decide GLR tie-breaking
   before error cost: in bash, concatenation binds tightest,
   then expansion/substitution, command, pipeline, list;
   && and || are one left-associative list level (no
   precedence difference between them, matching shell), and
   the dangling-else attaches to the nearest if. In
   PowerShell, pipeline_chain (&&/||) binds looser than
   pipeline (|), assignment is right-associative, and
   command_argument_sep exists precisely so a bare argument
   after a parameter value is not absorbed into it. *)
let bash_precedence =
  [ ("list", 1); ("pipeline", 2); ("negated_command", 3);
    ("redirected_statement", 4); ("command", 5); ("test_command", 5);
    ("binary_expression", 6); ("unary_expression", 7);
    ("concatenation", 8); ("expansion", 9); ("simple_expansion", 9);
    ("command_substitution", 9); ("process_substitution", 9);
    ("arithmetic_expansion", 9) ]

let powershell_precedence =
  [ ("statement_list", 1); ("pipeline_chain", 2); ("pipeline", 3);
    ("assignment_expression", 4); ("binary_expression", 5);
    ("range_expression", 6); ("format_expression", 7);
    ("unary_expression", 8); ("expression_with_unary_operator", 8);
    ("cast_expression", 9); ("member_access", 10);
    ("invocation_expression", 10); ("index_expression", 10);
    ("command", 11); ("command_elements", 12) ]

let precedence_of table kind =
  match List.assoc_opt kind table with Some p -> p | None -> 0

(* ---- kind classification for codex consumers ---- *)

type bash_kind_class =
  | Bash_container (* program/list/pipeline *)
  | Bash_command_form
  | Bash_literal_word_form (* word/number/string/raw_string/concatenation *)
  | Bash_dynamic_form (* expansion/substitution/arithmetic *)
  | Bash_redirect_form
  | Bash_control_form
  | Bash_extra_form (* comment *)
  | Bash_error_form
  | Bash_unknown_form

let classify_bash_kind = function
  | "program" | "list" | "pipeline" -> Bash_container
  | "command" | "command_name" | "declaration_command" | "unset_command"
  | "test_command" | "negated_command" | "redirected_statement" ->
      Bash_command_form
  | "word" | "number" | "string" | "string_content" | "raw_string"
  | "ansi_c_string" | "concatenation" | "variable_name"
  | "special_variable_name" | "heredoc_start" | "heredoc_content"
  | "heredoc_end" | "file_descriptor" | "test_operator" | "regex"
  | "brace_expression" | "extglob_pattern" | "subscript" | "array" ->
      Bash_literal_word_form
  | "expansion" | "simple_expansion" | "command_substitution"
  | "process_substitution" | "arithmetic_expansion" | "binary_expression"
  | "unary_expression" | "ternary_expression" | "parenthesized_expression"
  | "postfix_expression" | "variable_assignment" -> Bash_dynamic_form
  | "file_redirect" | "heredoc_redirect" | "herestring_redirect"
  | "heredoc_body" -> Bash_redirect_form
  | "if_statement" | "elif_clause" | "else_clause" | "while_statement"
  | "for_statement" | "c_style_for_statement" | "case_statement"
  | "case_item" | "function_definition" | "subshell" | "compound_statement" ->
      Bash_control_form
  | "comment" -> Bash_extra_form
  | "ERROR" -> Bash_error_form
  | _ -> Bash_unknown_form

type powershell_kind_class =
  | Ps_container
  | Ps_command_form
  | Ps_literal_form
  | Ps_dynamic_form
  | Ps_control_form
  | Ps_declaration_form
  | Ps_extra_form
  | Ps_error_form
  | Ps_unknown_form

let classify_powershell_kind = function
  | "program" | "statement_list" | "statement" | "pipeline"
  | "pipeline_chain" | "pipeline_chain_tail" | "empty_statement" ->
      Ps_container
  | "command" | "command_name" | "command_elements" | "command_parameter"
  | "command_argument_sep" | "redirection" | "file_redirection"
  | "merging_redirection" -> Ps_command_form
  | "generic_token" | "string_literal" | "verbatim_string_characters"
  | "here_string_literal" | "integer_literal" | "decimal_integer_literal"
  | "real_literal" | "array_literal_expression" | "unary_expression"
  | "expression_with_unary_operator" -> Ps_literal_form
  | "expandable_string_literal" | "expandable_here_string_literal"
  | "variable" | "sub_expression" | "parenthesized_expression"
  | "script_block_expression" | "script_block" | "member_access"
  | "invocation_expression" | "index_expression" | "argument_list"
  | "argument" | "assignment_expression" | "binary_expression"
  | "range_expression" | "format_expression" | "cast_expression"
  | "array_expression" | "hashtable_literal_expression" | "key_expression"
  | "type_literal" -> Ps_dynamic_form
  | "if_statement" | "elseif_clause" | "else_clause" | "while_statement"
  | "do_statement" | "for_statement" | "foreach_statement"
  | "switch_statement" | "switch_clause" | "try_statement" | "catch_clause"
  | "finally_clause" | "trap_statement" | "return_statement"
  | "break_statement" | "continue_statement" | "throw_statement"
  | "exit_statement" -> Ps_control_form
  | "function_statement" | "param_block" | "parameter_list" | "parameter"
  | "attribute" | "named_block" | "begin_block" | "process_block"
  | "end_block" | "clean_block" | "dynamicparam_block" | "data_statement"
  | "class_statement" | "class_member" | "enum_statement" | "enum_member"
  | "using_statement" | "configuration_statement" -> Ps_declaration_form
  | "comment" -> Ps_extra_form
  | "ERROR" -> Ps_error_form
  | _ -> Ps_unknown_form

(* ---- codex consumer gates over recovered trees ---- *)

(* Every codex consumer checks has_error before trusting the
   tree; they differ only in what "fail closed" returns.
   This table is the contract a host parser must preserve:
   a recovered tree is never partially lowered. *)
type codex_consumer =
  | Consumer_bash_word_only (* try_parse_word_only_commands_sequence *)
  | Consumer_bash_literal (* parse_shell_lc_literal_commands *)
  | Consumer_bash_plain (* parse_shell_lc_plain_commands *)
  | Consumer_powershell_literal (* try_parse_powershell_commands *)
  | Consumer_apply_patch_heredoc (* maybe_parse_apply_patch query *)
  | Consumer_shell_snapshot_literals (* literal_words *)
  | Consumer_dangerous_command (* is_dangerous_command lowering *)

type consumer_rejection =
  | Reject_none (* returns None *)
  | Reject_error_string of string
  | Reject_unsupported_invocation
  | Reject_opaque_dangerous (* treated as not-literal: rule check on raw *)

let consumer_name = function
  | Consumer_bash_word_only -> "try_parse_word_only_commands_sequence"
  | Consumer_bash_literal -> "parse_shell_lc_literal_commands"
  | Consumer_bash_plain -> "parse_shell_lc_plain_commands"
  | Consumer_powershell_literal -> "try_parse_powershell_commands"
  | Consumer_apply_patch_heredoc -> "maybe_parse_apply_patch"
  | Consumer_shell_snapshot_literals -> "shell_snapshot_literals::literal_words"
  | Consumer_dangerous_command -> "is_dangerous_command"

let consumer_has_error_rejection = function
  | Consumer_bash_word_only | Consumer_bash_literal | Consumer_bash_plain
  | Consumer_shell_snapshot_literals -> Reject_none
  | Consumer_powershell_literal ->
      Reject_error_string "tree contains ERROR or missing nodes"
  | Consumer_apply_patch_heredoc -> Reject_unsupported_invocation
  | Consumer_dangerous_command -> Reject_opaque_dangerous

let consumer_no_tree_rejection = function
  | Consumer_bash_word_only | Consumer_bash_literal | Consumer_bash_plain
  | Consumer_shell_snapshot_literals -> Reject_none
  | Consumer_powershell_literal ->
      Reject_error_string "tree-sitter returned no tree"
  | Consumer_apply_patch_heredoc -> Reject_unsupported_invocation
  | Consumer_dangerous_command -> Reject_opaque_dangerous

(* Gate evaluation: clean tree passes to kind dispatch;
   recovered tree and no-tree both reject, with the consumer's
   own wording. Kind dispatch itself lives in
   Codex_tree_sitter (allowlists, literal lowering, query). *)
type consumer_gate =
  | Gate_pass_clean
  | Gate_reject of consumer_rejection

let consumer_gate consumer outcome =
  match outcome with
  | Tree_clean root when not root.has_error -> Gate_pass_clean
  | Tree_clean _ | Tree_recovered _ ->
      Gate_reject (consumer_has_error_rejection consumer)
  | No_tree_timeout | No_tree_cancelled | No_tree_no_language ->
      Gate_reject (consumer_no_tree_rejection consumer)

(* Unknown future kinds: bash consumers reject by allowlist
   (word-only) or by literal-word recursion returning None;
   PowerShell rejects by name in the error string; the
   apply-patch query simply does not match. A grammar upgrade
   therefore fails closed everywhere until the allowlists are
   re-reviewed -- the stated intent in powershell_tree_sitter
   ("A new named tree-sitter node is rejected until its
   lowering semantics are reviewed"). *)
let unknown_kind_disposition consumer kind =
  match consumer with
  | Consumer_powershell_literal ->
      Reject_error_string ("unrecognized named node: " ^ kind)
  | Consumer_apply_patch_heredoc -> Reject_unsupported_invocation
  | Consumer_dangerous_command -> Reject_opaque_dangerous
  | Consumer_bash_word_only | Consumer_bash_literal | Consumer_bash_plain
  | Consumer_shell_snapshot_literals -> Reject_none

let bash_kind_known kind = List.mem kind bash_named_kinds
let powershell_kind_known kind = List.mem kind powershell_named_kinds

(* Grammar/version identity for diagnostics: the exact pins
   codex builds against, so a host parser reporting a
   different grammar version is a contract violation, not a
   silent behaviour change. *)
let grammar_identity = function
  | Grammar_bash ->
      ("tree-sitter-bash", tree_sitter_bash_version, List.length bash_node_types)
  | Grammar_powershell ->
      ( "tree-sitter-powershell", tree_sitter_powershell_version,
        List.length powershell_node_types )
