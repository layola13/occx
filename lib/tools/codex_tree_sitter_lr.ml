(* Tree-sitter LR parse-table structure semantics, round 8
   (tools side). Round 7 (Codex_tree_sitter_grammar) transcribed
   the observable grammar semantics -- node-type tables, external
   scanner protocol, GLR error recovery, query language, codex
   consumer gates. This round transcribes the layer underneath:
   the generated LR table format itself, so that when the table
   DATA is mechanically extracted the occx side already has the
   exact structure it lands in, plus the node-types.json wire
   schema, the external-scanner ABI, and the host-injection
   contract a real parser must satisfy.

   Upstream: tree-sitter core 0.25.10 (lib/include/tree_sitter/
   api.h, lib/src/language.h TSLanguage, lib/src/parser.c table
   lookup + stack actions, lib/src/lexer.c), tree-sitter-bash
   0.25 and tree-sitter-powershell =0.26.4 (each crate's
   src/parser.c generated tables, src/node-types.json,
   src/scanner.c where present, src/tree_sitter/parser.h),
   pinned in codex-rs/Cargo.toml; consumers shell-command/src/
   {bash,parse_command,shell_snapshot_literals}.rs,
   shell-command/src/command_safety/{powershell_tree_sitter,
   is_dangerous_command,windows_dangerous_commands}.rs,
   apply-patch/src/invocation.rs.

   Table DATA status: the grammar crates are Cargo dependencies
   and are NOT vendored in ~/workspace/codex (verified this
   round: no parser.c / node-types.json / grammar.json anywhere
   in the codex or ococ trees, no cargo registry on this
   machine), and the no-network hard rule (until 2026-12-24
   07:36 CST) forbids fetching them. So no generated table rows
   are transcribed here and none are invented: what is
   transcribed is (a) the complete structural semantics of the
   generated format, (b) a mechanical extractor for the
   generated parser.c array syntax plus an OCaml emitter, so
   extraction later is running code, not re-derivation, and
   (c) the node-types.json parser/renderer/differ that
   byte-verifies round 7's tables once the files exist.
   Byte-verification is registered in COVERAGE.md, not done.

   ococ reuse check (iron rule): ococ lib/ has no LR parser,
   parse-table, or tree-sitter code (grep for lr_/parse_table/
   shift_reduce/goto_table over lib/ is empty), so there is
   nothing to carry for the table format itself; the shell
   facts were already reused via lib/shell_analysis.ml as
   semantic reference in round 7. Reused unchanged from this
   library: Codex_tree_sitter.node / grammar / version pins,
   Codex_tree_sitter_grammar node-type tables + scanner state,
   Codex_json for node-types.json (serde_json::Value stand-in).
   New code is justified only where no ococ/occx asset exists:
   TSLanguage layout, action encoding, small-table compression,
   field/alias maps, lexer contract, host injection. *)

open Codex_tree_sitter
module G = Codex_tree_sitter_grammar
module J = Codex_json

(* ---- symbol and field ids ---- *)

(* In the generated parser.c every symbol is a uint16 id.
   Id 0 is the end-of-input sentinel (sym_end / aux_sym_end in
   the enum); the ERROR symbol is the first named symbol after
   the anonymous tokens in most grammars but code must never
   assume its numeric value -- api.h exposes it only through
   ts_builtin_sym_error. Ids are allocated by the generator in
   enum order: aux_sym_* (hidden/auxiliary rules), anon_sym_*
   (anonymous tokens), sym_* (named rules), then external
   tokens are numbered separately in the external scanner's own
   index space and mapped through external_scanner.symbol_map.
   Field ids are a separate uint16 space; 0 means "no field". *)
type symbol_id = int
type field_id = int
type state_id = int
type production_id = int

let end_symbol : symbol_id = 0
let no_field : field_id = 0

(* The generator's enum prefix for a symbol records its class;
   the extractor below classifies enum entries by prefix, which
   is also how a reader tells hidden rules (aux_sym_) from
   visible anonymous tokens (anon_sym_) in parser.c. *)
type enum_prefix = Aux_sym | Anon_sym | Sym | External_sym

let enum_prefix_name = function
  | Aux_sym -> "aux_sym_"
  | Anon_sym -> "anon_sym_"
  | Sym -> "sym_"
  | External_sym -> "external_sym_"

let classify_enum_entry name =
  let starts prefix =
    let lp = String.length prefix in
    String.length name >= lp && String.sub name 0 lp = prefix
  in
  if starts "aux_sym_" then Some Aux_sym
  else if starts "anon_sym_" then Some Anon_sym
  else if starts "sym_" then Some Sym
  else if starts "external_sym_" then Some External_sym
  else None

(* ts_symbol_metadata: three booleans per symbol. visible =
   appears as a CST node (named rules and anonymous tokens);
   named = is_named in the Rust binding / node-types.json;
   supertype = declared in grammar.js supertypes, children
   promoted in node-types.json and query matching. Hidden
   (aux) symbols are invisible and unnamed; extras (comment)
   are visible+named but flagged separately by being reachable
   as shift-extra actions, not by metadata. *)
type symbol_metadata = {
  visible : bool;
  named : bool;
  supertype : bool;
}

let metadata_of_class (c : G.symbol_class) =
  match c with
  | G.Named_rule -> { visible = true; named = true; supertype = false }
  | G.Supertype_rule -> { visible = true; named = true; supertype = true }
  | G.Extra_rule -> { visible = true; named = true; supertype = false }
  | G.Error_symbol -> { visible = true; named = true; supertype = false }
  | G.Anonymous_token -> { visible = true; named = false; supertype = false }
  | G.Hidden_rule -> { visible = false; named = false; supertype = false }
  | G.External_token -> { visible = false; named = false; supertype = false }
  | G.End_symbol -> { visible = false; named = false; supertype = false }

(* ---- parse actions (TSParseAction) ---- *)

(* One table cell holds an index into parse_actions; index 0 is
   the empty action set (no action = syntax error / recovery).
   At parse_actions.(i) sits a header {count, reusable} followed
   by count actions. count > 1 is a GLR conflict cell: the
   parser forks one version per action (round 7 condense/cap
   rules then apply). reusable means the action list is shared
   verbatim by many cells (the generator deduplicates). *)
type parse_action =
  | Shift of {
      state : state_id;
      extra : bool;
        (* shift as extra (comment): does not advance the LR
           state for the surrounding rule, node is_extra *)
      repetition : bool;
        (* shift that begins a repetition: stack node is marked
           so a later reduce can splice repeated children *)
    }
  | Reduce of {
      symbol : symbol_id; (* nonterminal produced *)
      child_count : int; (* stack entries popped *)
      dynamic_precedence : int;
        (* summed over the production; compared when two
           versions reduce the same span (prec.dynamic) *)
      production_id : production_id;
        (* indexes alias_sequences and field_map_slices *)
    }
  | Accept (* root production complete at end of input *)
  | Recover (* enter error recovery from this state *)

type action_entry = { reusable : bool; actions : parse_action list }

let action_is_conflict entry = List.length entry.actions > 1

(* Dynamic precedence comparison between two versions that have
   consumed the same input: higher total dynamic precedence
   wins; ties fall back to round 7's error-cost comparison.
   Static precedence never appears at runtime -- it is fully
   resolved into table shape by the generator. *)
let dynamic_precedence_of_actions actions =
  List.fold_left
    (fun acc -> function
      | Reduce r -> acc + r.dynamic_precedence
      | Shift _ | Accept | Recover -> acc)
    0 actions

(* ---- TSLanguage layout (language.h, ABI 13..15) ---- *)

(* Field order below is the C struct order at ABI 15 (the
   generated_abi round 7 recorded). ABI 13/14 languages lack
   the trailing fields (name, metadata, reserved words,
   supertype maps, initial_state); the 0.25 runtime reads them
   only when version >= the ABI that introduced them, which is
   why set_language accepts 13..15 but a 13 table silently has
   no reserved-word or supertype-map behaviour. *)
type lex_mode = {
  lex_state : int; (* entry state of the generated lexer fn *)
  external_lex_state : int;
    (* index into external_scanner.states; 0 = no external
       tokens valid in this parse state *)
  reserved_word_set_id : int; (* ABI 15; 0 = none *)
}

type field_map_entry = {
  field : field_id;
  child_index : int; (* index among the production's children *)
  inherited : bool;
    (* field assigned by an ancestor production, propagated
       down through hidden rules *)
}

type field_map_slice = { index : int; length : int }

type language_metadata = { major : int; minor : int; patch : int }

type external_scanner_abi = {
  states : bool list list;
    (* per external_lex_state: valid-symbol bitset in external
       token order; states.(0) is all-false by construction *)
  symbol_map : symbol_id list;
    (* external index -> symbol id in the main symbol space *)
  has_create_destroy : bool;
    (* scanner payload allocated per Parser; bash heredoc
       queue lives here *)
  has_serialize : bool;
    (* state snapshot into the 1024-byte buffer (round 7);
       required for GLR version forking to be sound *)
}

type language = {
  version : int; (* LANGUAGE_VERSION / ABI *)
  symbol_count : int;
  alias_count : int;
  token_count : int; (* symbols that are tokens (terminals) *)
  external_token_count : int;
  state_count : int;
  large_state_count : int;
    (* states below this use the dense parse_table; the rest
       use the compressed small_parse_table *)
  production_id_count : int;
  field_count : int;
  max_alias_sequence_length : int;
  parse_table : int array array;
    (* dense: parse_table.(state).(symbol) = action index *)
  small_parse_table : int array;
  small_parse_table_map : int array;
    (* small state -> offset into small_parse_table *)
  parse_actions : action_entry array;
  symbol_names : string array;
  symbol_metadata : symbol_metadata array;
  public_symbol_map : symbol_id array;
    (* internal symbol -> public symbol (hidden rule mapped to
       the named node it surfaces as, else identity) *)
  alias_map : (symbol_id * bool) list;
    (* alias symbol id -> (aliased symbol, named?) pairs the
       generator emitted for alias() rules *)
  alias_sequences : symbol_id array;
    (* flat: production_id * max_alias_sequence_length + i,
       0 = no alias for child i *)
  lex_modes : lex_mode array; (* one per parse state *)
  keyword_capture_token : symbol_id;
    (* the "word" token; 0 when the grammar has no word rule *)
  external_scanner : external_scanner_abi option;
  primary_state_ids : state_id array;
    (* canonical state for each state after merging states
       that differ only by lookahead (used by incremental
       reparse to decide subtree reuse) *)
  name : string; (* ABI 14+: "bash" / "powershell" *)
  field_names : string array; (* field_names.(0) is null *)
  field_map_slices : field_map_slice array;
    (* one per production_id *)
  field_map_entries : field_map_entry array;
  reserved_words : symbol_id list list;
    (* ABI 15: per reserved_word_set_id, keyword symbols that
       may not be lexed as the word token in that state *)
  supertype_symbols : symbol_id list; (* ABI 15 *)
  supertype_map_slices : field_map_slice array;
  supertype_map_entries : symbol_id array;
  metadata : language_metadata option; (* ABI 15 *)
  initial_state : state_id; (* ABI 15; earlier ABIs start at 1 *)
}

(* Structural invariants the runtime relies on; a table set
   violating any of these is Language_invalid (round 7), never
   a partially-working parser. Checked here so extracted data
   can be validated before it is trusted. *)
type language_violation =
  | Abi_out_of_range of int
  | Symbol_table_size_mismatch
  | State_table_size_mismatch
  | Action_index_out_of_range of state_id * symbol_id * int
  | Shift_state_out_of_range of state_id
  | Reduce_symbol_not_nonterminal of symbol_id
  | Lex_mode_count_mismatch
  | External_symbol_map_size_mismatch
  | Field_slice_out_of_range of production_id
  | Alias_sequence_size_mismatch

let language_violation_to_string = function
  | Abi_out_of_range v -> Printf.sprintf "ABI %d outside 13..15" v
  | Symbol_table_size_mismatch -> "symbol_names/metadata size != symbol_count"
  | State_table_size_mismatch -> "parse_table rows != large_state_count"
  | Action_index_out_of_range (st, sym, i) ->
      Printf.sprintf "action index %d out of range at state %d symbol %d" i st
        sym
  | Shift_state_out_of_range st ->
      Printf.sprintf "shift to state %d out of range" st
  | Reduce_symbol_not_nonterminal s ->
      Printf.sprintf "reduce symbol %d is a token, not a nonterminal" s
  | Lex_mode_count_mismatch -> "lex_modes length != state_count"
  | External_symbol_map_size_mismatch ->
      "external symbol_map length != external_token_count"
  | Field_slice_out_of_range p ->
      Printf.sprintf "field map slice out of range for production %d" p
  | Alias_sequence_size_mismatch ->
      "alias_sequences length != production_id_count * max_alias_sequence_length"

let validate_language lang =
  let violations = ref [] in
  let add v = violations := v :: !violations in
  if lang.version < G.runtime_min_abi || lang.version > G.runtime_max_abi then
    add (Abi_out_of_range lang.version);
  if
    Array.length lang.symbol_names <> lang.symbol_count
    || Array.length lang.symbol_metadata <> lang.symbol_count
  then add Symbol_table_size_mismatch;
  if Array.length lang.parse_table <> lang.large_state_count then
    add State_table_size_mismatch;
  if Array.length lang.lex_modes <> lang.state_count then
    add Lex_mode_count_mismatch;
  (match lang.external_scanner with
   | Some scanner ->
       if List.length scanner.symbol_map <> lang.external_token_count then
         add External_symbol_map_size_mismatch
   | None ->
       if lang.external_token_count <> 0 then
         add External_symbol_map_size_mismatch);
  if
    Array.length lang.alias_sequences
    <> lang.production_id_count * lang.max_alias_sequence_length
  then add Alias_sequence_size_mismatch;
  Array.iteri
    (fun production_id slice ->
      if
        slice.index < 0
        || slice.length < 0
        || slice.index + slice.length > Array.length lang.field_map_entries
      then add (Field_slice_out_of_range production_id))
    lang.field_map_slices;
  Array.iteri
    (fun state row ->
      Array.iteri
        (fun symbol action_index ->
          if action_index < 0 || action_index >= Array.length lang.parse_actions
          then add (Action_index_out_of_range (state, symbol, action_index)))
        row)
    lang.parse_table;
  Array.iter
    (fun entry ->
      List.iter
        (function
          | Shift s ->
              if s.state < 0 || s.state >= lang.state_count then
                add (Shift_state_out_of_range s.state)
          | Reduce r ->
              if r.symbol < lang.token_count then
                add (Reduce_symbol_not_nonterminal r.symbol)
          | Accept | Recover -> ())
        entry.actions)
    lang.parse_actions;
  List.rev !violations

(* ---- table lookup: dense and small states ---- *)

(* ts_language_table_entry: large states index the dense table
   directly. Small states are stored as a group: at
   small_parse_table_map.(state - large_state_count) sits a
   count followed by that many (symbol, action_index) pairs;
   a symbol absent from the group has no action. The generator
   puts a state in the small table when its row is sparse,
   which is most states in both shell grammars (deep inside a
   construct only a handful of continuations are legal). *)
let table_entry lang state symbol =
  if state < lang.large_state_count then
    if state < 0 || symbol < 0 || symbol >= lang.symbol_count then 0
    else lang.parse_table.(state).(symbol)
  else
    let offset = lang.small_parse_table_map.(state - lang.large_state_count) in
    let group_count = lang.small_parse_table.(offset) in
    let rec scan i =
      if i >= group_count then 0
      else
        let sym = lang.small_parse_table.(offset + 1 + (2 * i)) in
        if sym = symbol then lang.small_parse_table.(offset + 2 + (2 * i))
        else scan (i + 1)
    in
    scan 0

let actions_at lang state symbol =
  match table_entry lang state symbol with
  | 0 -> []
  | index -> lang.parse_actions.(index).actions

(* Valid symbols in a state (for error messages and for the
   external scanner's valid set derivation): every symbol with
   a non-empty action, in symbol-id order. *)
let valid_symbols lang state =
  let acc = ref [] in
  for symbol = lang.symbol_count - 1 downto 0 do
    if table_entry lang state symbol <> 0 then acc := symbol :: !acc
  done;
  !acc

(* Goto is not a separate table: after a reduce, the parser
   looks up the produced nonterminal in the state now on top
   of the stack and shifts it. A missing goto is a generator
   bug, surfaced as recovery, never a codex-visible shape. *)
let goto_state lang state nonterminal =
  match actions_at lang state nonterminal with
  | [ Shift s ] -> Some s.state
  | _ -> None

(* Field assignment for a production: entries of its slice,
   child_index counted over all children including anonymous
   ones; inherited entries were already assigned by an outer
   production and must not be overwritten. *)
let fields_of_production lang production_id =
  if production_id < 0 || production_id >= Array.length lang.field_map_slices
  then []
  else
    let slice = lang.field_map_slices.(production_id) in
    List.init slice.length (fun i -> lang.field_map_entries.(slice.index + i))

let alias_of_child lang production_id child_index =
  if child_index >= lang.max_alias_sequence_length then None
  else
    let idx =
      (production_id * lang.max_alias_sequence_length) + child_index
    in
    if idx < 0 || idx >= Array.length lang.alias_sequences then None
    else
      match lang.alias_sequences.(idx) with
      | 0 -> None
      | symbol -> Some symbol

(* Public symbol: what Node::kind reports. Hidden rules that
   surface as a named node (e.g. a _statement that is really a
   command) map through public_symbol_map; everything else is
   identity. Round 7's kind tables are public kinds. *)
let public_symbol lang symbol =
  if symbol < 0 || symbol >= Array.length lang.public_symbol_map then symbol
  else lang.public_symbol_map.(symbol)

let kind_of_symbol lang symbol =
  let public = public_symbol lang symbol in
  if public < 0 || public >= Array.length lang.symbol_names then "ERROR"
  else lang.symbol_names.(public)

let field_name lang field =
  if field <= 0 || field >= Array.length lang.field_names then None
  else Some lang.field_names.(field)

let supertype_subtypes lang symbol =
  let rec find_index i = function
    | [] -> None
    | s :: _ when s = symbol -> Some i
    | _ :: rest -> find_index (i + 1) rest
  in
  match find_index 0 lang.supertype_symbols with
  | None -> []
  | Some i ->
      if i >= Array.length lang.supertype_map_slices then []
      else
        let slice = lang.supertype_map_slices.(i) in
        List.init slice.length (fun j ->
            lang.supertype_map_entries.(slice.index + j))

(* ---- generated lexer contract (lexer.c / parser.h) ---- *)

(* The internal lexer is a generated DFA function
   ts_lex_*(TSLexer *, TSStateId) driven by lex_state. Its
   observable contract, which any host lexer must reproduce:
   - lookahead is a Unicode codepoint (int32), -1 at EOF;
     invalid UTF-8 bytes surface as the replacement codepoint
     and advance one byte, so lexing never fails on bytes.
   - ADVANCE consumes the lookahead into the current token;
     SKIP consumes it as leading trivia (whitespace) that is
     not part of any node; both move current_position.
   - ACCEPT_TOKEN(symbol) ends the token; the token's byte
     range is [token_start, current_position) after the last
     mark_end, which may be earlier than the consumed range
     when the DFA looked ahead past the token end.
   - Returning false means no token at this position: the
     parser treats the next character as an ERROR token of
     width one codepoint and enters recovery (round 7 costs).
   Extras (comment) are lexed in every state: the DFA accepts
   them and the table shifts them with extra=true. *)
type lexer_event =
  | Lex_advance of int (* codepoint consumed into token *)
  | Lex_skip of int (* codepoint consumed as trivia *)
  | Lex_mark_end
  | Lex_accept of symbol_id
  | Lex_no_token

type lexed_token = {
  symbol : symbol_id;
  start_byte : int;
  end_byte : int; (* mark_end position, <= consumed end *)
  consumed_end_byte : int; (* where the next lex resumes *)
}

let lexed_token_is_extra lang token =
  (* Extras are exactly the symbols whose shift actions carry
     extra=true in every state where they can shift; comment
     in both grammars. *)
  let seen_shift = ref false in
  let all_extra = ref true in
  for state = 0 to lang.state_count - 1 do
    List.iter
      (function
        | Shift shift ->
            seen_shift := true;
            if not shift.extra then all_extra := false
        | Reduce _ | Accept | Recover -> ())
      (actions_at lang state token.symbol)
  done;
  !seen_shift && !all_extra

(* Keyword capture: when the grammar declares a word token
   (bash: word; powershell: generic_token-ish word rule), the
   lexer first lexes the longest word, then the runtime checks
   whether the text is a keyword valid in the current state;
   if so the token is reclassified to that keyword symbol,
   otherwise it stays the word token. This is why "if" is a
   keyword at statement start but a plain word as a command
   argument in bash, and why PowerShell keywords are
   case-insensitive only where the grammar declares them so:
   the comparison is against the keyword's literal text with
   the grammar's case rule, not a global fold. Reserved words
   (ABI 15) invert this: in states whose reserved_word_set
   lists a keyword, that text may NOT lex as the word token,
   forcing the keyword reading. *)
type keyword_capture = {
  word_symbol : symbol_id;
  keyword_symbols : (string * symbol_id) list;
  case_insensitive : bool;
}

let capture_keyword capture ~valid_keywords text =
  let normalize s =
    if capture.case_insensitive then String.lowercase_ascii s else s
  in
  let text = normalize text in
  match
    List.find_opt
      (fun (literal, symbol) ->
        normalize literal = text && List.mem symbol valid_keywords)
      capture.keyword_symbols
  with
  | Some (_, symbol) -> symbol
  | None -> capture.word_symbol

let reserved_word_blocked lang lex_mode symbol =
  match List.nth_opt lang.reserved_words lex_mode.reserved_word_set_id with
  | None -> false
  | Some reserved -> List.mem symbol reserved

(* Lex mode selection: the mode is a function of parse state
   only (plus, for external tokens, the scanner state). Two
   states sharing a lex_state lex identically; the generator
   deduplicates modes, so lex_modes has state_count entries but
   far fewer distinct lex_state values. *)
let lex_mode_of_state lang state =
  if state < 0 || state >= Array.length lang.lex_modes then
    { lex_state = 0; external_lex_state = 0; reserved_word_set_id = 0 }
  else lang.lex_modes.(state)

let external_tokens_valid lang state =
  let mode = lex_mode_of_state lang state in
  match lang.external_scanner with
  | None -> []
  | Some scanner -> (
      match List.nth_opt scanner.states mode.external_lex_state with
      | None -> []
      | Some valid ->
          List.filter_map
            (fun (index, is_valid) -> if is_valid then Some index else None)
            (List.mapi (fun i v -> (i, v)) valid))

(* ---- external scanner ABI, deepened ---- *)

(* TSExternalScanner function set. Lifecycle: create() once per
   Parser when the language is set (payload freed by destroy()
   on parser deletion or language change); scan() per token
   position where external_lex_state <> 0; serialize() /
   deserialize() snapshot the payload into/out of the stack
   node so GLR forks and error-recovery versions each carry
   their own scanner state (round 7: 1024-byte cap, truncation
   degrades to recovery). A scanner that declines (returns
   false) must leave the lexer position exactly as found --
   any advance/skip it performed is rolled back by the
   runtime, which is what makes speculative heredoc probing
   safe. *)
type scanner_lifecycle =
  | Scanner_create
  | Scanner_destroy
  | Scanner_scan of { valid_external : int list }
  | Scanner_serialize
  | Scanner_deserialize of string

(* Invariants of one scan call, checked against a recorded
   step (round 7 scanner_step): result_symbol must be in the
   valid set; token_end <= consumed; a declined scan consumes
   nothing observably; mark_end may only move token_end
   backwards relative to consumption, never forwards. *)
type scanner_violation =
  | Result_symbol_not_valid of string
  | Token_end_past_consumed
  | Declined_but_consumed
  | Negative_consumption

let scanner_violation_to_string = function
  | Result_symbol_not_valid s ->
      Printf.sprintf "external scanner returned %s, not valid in this state" s
  | Token_end_past_consumed -> "mark_end past consumed input"
  | Declined_but_consumed -> "declined scan left input consumed"
  | Negative_consumption -> "scanner consumed a negative amount"

let check_scanner_step ~valid_names (step : G.scanner_step) =
  let violations = ref [] in
  if step.consumed < 0 then violations := Negative_consumption :: !violations;
  if step.token_end > step.consumed then
    violations := Token_end_past_consumed :: !violations;
  (match step.result_symbol with
   | None ->
       if step.consumed <> 0 then
         violations := Declined_but_consumed :: !violations
   | Some name ->
       if not (List.mem name valid_names) then
         violations := Result_symbol_not_valid name :: !violations);
  List.rev !violations

(* Bash scanner state machine over the round 7 heredoc queue.
   The six external tokens (grammar.js order, round 7
   bash_external_tokens) drive these transitions; the queue
   head is the heredoc whose body is being read.
   - _heredoc_body_beginning: first body chunk after the
     newline; emitted only when the body is non-empty and
     (unquoted) an expansion follows, or as the whole body
     start for quoted heredocs.
   - _heredoc_body_middle: chunk between two expansions.
   - _heredoc_body_end: final chunk up to the delimiter line;
     pops the queue head.
   - _file_descriptor: digits glued to < or > (round 7 scan).
   - _empty_value: zero-width, a= at a value boundary.
   - _concat: zero-width marker that two word parts are glued
     with no intervening whitespace (a"b"c), which is how the
     grammar builds concatenation nodes without a lexer mode.
   Zero-width tokens must not be emitted twice at the same
   position for the same state: the runtime would loop, so
   the scanner tracks last position per zero-width symbol --
   the classic external-scanner footgun, registered here as
   an invariant a host scanner must keep. *)
type bash_scanner_event =
  | Heredoc_body_beginning
  | Heredoc_body_middle
  | Heredoc_body_end
  | File_descriptor_token
  | Empty_value_token
  | Concat_token

let bash_scanner_event_name = function
  | Heredoc_body_beginning -> "_heredoc_body_beginning"
  | Heredoc_body_middle -> "_heredoc_body_middle"
  | Heredoc_body_end -> "_heredoc_body_end"
  | File_descriptor_token -> "_file_descriptor"
  | Empty_value_token -> "_empty_value"
  | Concat_token -> "_concat"

let bash_scanner_event_of_name = function
  | "_heredoc_body_beginning" -> Some Heredoc_body_beginning
  | "_heredoc_body_middle" -> Some Heredoc_body_middle
  | "_heredoc_body_end" -> Some Heredoc_body_end
  | "_file_descriptor" -> Some File_descriptor_token
  | "_empty_value" -> Some Empty_value_token
  | "_concat" -> Some Concat_token
  | _ -> None

let bash_event_zero_width = function
  | Empty_value_token | Concat_token -> true
  | Heredoc_body_beginning | Heredoc_body_middle | Heredoc_body_end
  | File_descriptor_token ->
      false

type bash_scanner_state = {
  queue : G.bash_heredoc list;
  in_body : bool; (* between beginning/middle and end *)
  last_zero_width : (bash_scanner_event * int) list;
}

let bash_scanner_initial =
  { queue = []; in_body = false; last_zero_width = [] }

let bash_scanner_enqueue state heredoc =
  { state with queue = state.queue @ [ heredoc ] }

(* Transition legality: body chunks require a queued heredoc;
   middle/end require in_body (or an empty body, where end
   follows the newline directly); end pops the head and
   clears in_body so the next queued heredoc starts fresh. *)
type bash_scanner_transition =
  | Transition_ok of bash_scanner_state
  | Transition_illegal of string

let bash_scanner_transition state event ~at_byte =
  let zero_width_repeat =
    bash_event_zero_width event
    && List.mem (event, at_byte) state.last_zero_width
  in
  if zero_width_repeat then
    Transition_illegal
      (Printf.sprintf "zero-width %s repeated at byte %d"
         (bash_scanner_event_name event) at_byte)
  else
    let record state =
      if bash_event_zero_width event then
        { state with
          last_zero_width = (event, at_byte) :: state.last_zero_width }
      else state
    in
    match (event, state.queue) with
    | Heredoc_body_beginning, _ :: _ ->
        Transition_ok (record { state with in_body = true })
    | Heredoc_body_middle, _ :: _ when state.in_body ->
        Transition_ok (record state)
    | Heredoc_body_end, _ :: rest ->
        Transition_ok (record { state with queue = rest; in_body = false })
    | (Heredoc_body_beginning | Heredoc_body_middle | Heredoc_body_end), [] ->
        Transition_illegal
          (Printf.sprintf "%s with empty heredoc queue"
             (bash_scanner_event_name event))
    | Heredoc_body_middle, _ :: _ ->
        Transition_illegal "_heredoc_body_middle before _heredoc_body_beginning"
    | File_descriptor_token, _ | Empty_value_token, _ | Concat_token, _ ->
        Transition_ok (record state)

(* PowerShell scanner status: round 7 classified the grammar
   as scanner-light from codex-visible behaviour, but whether
   =0.26.4 ships a scanner.c (and with which external tokens)
   is exactly the registered byte-verification item; the model
   therefore carries both shapes and codex-visible semantics
   (round 6/7 lowering) are identical either way, because
   external tokens are hidden symbols that never surface as
   named nodes. Do not collapse this to a claim. *)
type powershell_scanner_status =
  | Powershell_no_external_scanner
  | Powershell_external_scanner of string list (* token order *)

let powershell_scanner_status = Powershell_external_scanner []
(* [] = order unverified, registered for byte-verification *)

let scanner_status_external_count = function
  | Powershell_no_external_scanner -> 0
  | Powershell_external_scanner tokens -> List.length tokens

(* ---- LR engine step semantics over injected tables ---- *)

(* The runtime stack: each entry is a state plus the subtree
   shifted/reduced into it. Extras sit on the stack with the
   state unchanged; repetition shifts mark the entry so the
   eventual reduce knows the children form a flat repetition
   rather than nested binary structure. This interpreter is
   the executable form of the table semantics: given extracted
   tables and a token stream it performs exactly the
   shift/reduce/accept/recover steps parser.c performs for a
   single GLR version (forking/condense/costs are round 7).
   It is not a substitute for the generated lexer/scanner,
   which stay host injection. *)
type stack_entry = {
  state : state_id;
  subtree : node;
  is_extra_entry : bool;
  is_repetition_entry : bool;
  dynamic_precedence : int;
}

type lr_stack = stack_entry list (* head = top *)

let stack_state = function
  | [] -> 0
  | entry :: _ -> entry.state

type lr_step_result =
  | Stepped of lr_stack
  | Accepted of node
  | Needs_recovery of lr_stack
  | Forked of lr_stack list (* conflict cell: one stack per action *)

let leaf_node lang symbol token =
  let metadata =
    if symbol >= 0 && symbol < Array.length lang.symbol_metadata then
      lang.symbol_metadata.(symbol)
    else { visible = true; named = false; supertype = false }
  in
  { kind = kind_of_symbol lang symbol;
    named = metadata.named;
    start_byte = token.start_byte;
    end_byte = token.end_byte;
    field_name = None;
    has_error = false;
    is_missing = false;
    children = [] }

(* Apply field map + alias sequence of a production to the
   popped children, in child order. Inherited field entries
   do not overwrite a field already set by an inner
   production. Alias replaces the child's kind (and named
   flag) with the alias symbol's public kind. *)
let apply_production_decorations lang production_id (children : node list) =
  let fields = fields_of_production lang production_id in
  List.mapi
    (fun child_index (child : node) ->
      let child =
        match alias_of_child lang production_id child_index with
        | None -> child
        | Some alias_symbol ->
            let metadata =
              if alias_symbol < Array.length lang.symbol_metadata then
                lang.symbol_metadata.(alias_symbol)
              else { visible = true; named = child.named; supertype = false }
            in
            ({ child with
               kind = kind_of_symbol lang alias_symbol;
               named = metadata.named } : node)
      in
      match
        List.find_opt (fun e -> e.child_index = child_index) fields
      with
      | None -> child
      | Some entry ->
          if entry.inherited && child.field_name <> None then child
          else { child with field_name = field_name lang entry.field })
    children

let rec take_drop n list =
  if n <= 0 then ([], list)
  else
    match list with
    | [] -> ([], [])
    | x :: rest ->
        let taken, dropped = take_drop (n - 1) rest in
        (x :: taken, dropped)

(* One action applied to one stack. Reduce pops child_count
   entries (extras interleaved among them are carried into
   the new node at their relative positions, which is why
   child_count counts stack entries, not visible children),
   builds the parent node spanning first..last child (zero
   width at the lookahead for an empty production), then
   performs the goto shift of the produced symbol. *)
let apply_action lang stack lookahead action =
  match action with
  | Shift s ->
      let entry =
        { state = (if s.extra then stack_state stack else s.state);
          subtree = leaf_node lang lookahead.symbol lookahead;
          is_extra_entry = s.extra;
          is_repetition_entry = s.repetition;
          dynamic_precedence = 0 }
      in
      Stepped (entry :: stack)
  | Reduce r ->
      let popped, rest = take_drop r.child_count stack in
      let children_rev = List.map (fun e -> e.subtree) popped in
      let children = List.rev children_rev in
      let children =
        apply_production_decorations lang r.production_id children
      in
      let start_byte, end_byte =
        match children with
        | [] -> (lookahead.start_byte, lookahead.start_byte)
        | first :: _ ->
            let last = List.nth children (List.length children - 1) in
            (first.start_byte, last.end_byte)
      in
      let metadata =
        if r.symbol < Array.length lang.symbol_metadata then
          lang.symbol_metadata.(r.symbol)
        else { visible = true; named = true; supertype = false }
      in
      let parent =
        { kind = kind_of_symbol lang r.symbol;
          named = metadata.named;
          start_byte;
          end_byte;
          field_name = None;
          has_error = List.exists (fun c -> c.has_error) children;
          is_missing = false;
          children }
      in
      let base_state = stack_state rest in
      (match goto_state lang base_state r.symbol with
       | Some goto ->
           let entry =
             { state = goto;
               subtree = parent;
               is_extra_entry = false;
               is_repetition_entry = false;
               dynamic_precedence =
                 r.dynamic_precedence
                 + List.fold_left
                     (fun acc e -> acc + e.dynamic_precedence)
                     0 popped }
           in
           Stepped (entry :: rest)
       | None -> Needs_recovery stack)
  | Accept -> (
      match stack with
      | entry :: _ -> Accepted entry.subtree
      | [] -> Needs_recovery stack)
  | Recover -> Needs_recovery stack

(* Step one version on one lookahead token: empty action set
   is the error/recovery entry (round 7 decide_recovery);
   multiple actions fork. Reduces do not consume the
   lookahead: the caller re-steps with the same token until a
   shift/accept/recovery consumes it -- the standard LR loop,
   and the reason a reduce chain at EOF terminates in Accept
   only when the end symbol's cell says so. *)
let lr_step lang stack lookahead =
  match actions_at lang (stack_state stack) lookahead.symbol with
  | [] -> Needs_recovery stack
  | [ action ] -> apply_action lang stack lookahead action
  | actions ->
      Forked
        (List.filter_map
           (fun action ->
             match apply_action lang stack lookahead action with
             | Stepped stack' -> Some stack'
             | Accepted _ | Needs_recovery _ | Forked _ -> None)
           actions)

let action_consumes_lookahead = function
  | Shift _ -> true
  | Reduce _ | Accept | Recover -> false

(* Conflict classification for diagnostics/extraction review:
   shift/reduce conflicts are resolved by precedence into
   table shape where possible; remaining ones are GLR forks
   the grammar author accepted (bash: command vs assignment
   ambiguities; powershell: pipeline vs expression). A
   reduce/reduce fork is the dangerous kind -- both versions
   build different trees for the same span and dynamic
   precedence / error cost decide. *)
type conflict_kind =
  | No_conflict
  | Shift_reduce_conflict
  | Reduce_reduce_conflict
  | Accept_conflict

let classify_conflict actions =
  let shifts =
    List.length
      (List.filter (function Shift _ -> true | _ -> false) actions)
  in
  let reduces =
    List.length
      (List.filter (function Reduce _ -> true | _ -> false) actions)
  in
  let accepts =
    List.length
      (List.filter (function Accept -> true | _ -> false) actions)
  in
  if List.length actions <= 1 then No_conflict
  else if accepts > 0 then Accept_conflict
  else if reduces > 1 then Reduce_reduce_conflict
  else if shifts > 0 && reduces > 0 then Shift_reduce_conflict
  else No_conflict

(* ---- node-types.json wire schema ---- *)

(* The generated src/node-types.json is a JSON array, one entry
   per visible symbol (named rules, supertypes, anonymous
   tokens, ERROR), sorted by type name with anonymous tokens
   interleaved by their literal text. Entry shape:
     { "type": "command", "named": true,
       "fields": { "name": { "multiple": false,
                             "required": true,
                             "types": [ { "type": "command_name",
                                          "named": true } ] } },
       "children": { "multiple": true, "required": false,
                     "types": [ ... ] } }
   Supertypes carry "subtypes" instead of fields/children.
   Generation rules that decide the content:
   - hidden rules are inlined: their children/fields promote
     into the parent entry;
   - a field's types are the union over all productions;
     required = present in every production, multiple =
     can repeat within one production;
   - children.types excludes kinds that only ever appear
     under a field, and excludes extras (comment may appear
     anywhere and is listed only as its own entry);
   - anonymous tokens have named=false and no fields/children
     keys at all (absent, not empty). *)
type node_type_ref = { ref_type : string; ref_named : bool }

type node_type_slot = {
  slot_multiple : bool;
  slot_required : bool;
  slot_types : node_type_ref list;
}

type node_type_entry = {
  entry_type : string;
  entry_named : bool;
  entry_fields : (string * node_type_slot) list;
  entry_children : node_type_slot option;
  entry_subtypes : node_type_ref list;
}

let slot_of_json json =
  let multiple =
    match J.member "multiple" json with
    | Some v -> Option.value (J.to_bool_opt v) ~default:false
    | None -> false
  in
  let required =
    match J.member "required" json with
    | Some v -> Option.value (J.to_bool_opt v) ~default:false
    | None -> false
  in
  let types =
    match J.member "types" json with
    | Some (J.Array items) ->
        List.filter_map
          (fun item ->
            match (J.member "type" item, J.member "named" item) with
            | Some (J.String t), Some (J.Bool n) ->
                Some { ref_type = t; ref_named = n }
            | _ -> None)
          items
    | _ -> []
  in
  { slot_multiple = multiple; slot_required = required; slot_types = types }

let entry_of_json json =
  match (J.member "type" json, J.member "named" json) with
  | Some (J.String entry_type), Some (J.Bool entry_named) ->
      let entry_fields =
        match J.member "fields" json with
        | Some (J.Object fields) ->
            List.map (fun (name, slot) -> (name, slot_of_json slot)) fields
        | _ -> []
      in
      let entry_children =
        match J.member "children" json with
        | Some slot -> Some (slot_of_json slot)
        | None -> None
      in
      let entry_subtypes =
        match J.member "subtypes" json with
        | Some (J.Array items) ->
            List.filter_map
              (fun item ->
                match (J.member "type" item, J.member "named" item) with
                | Some (J.String t), Some (J.Bool n) ->
                    Some { ref_type = t; ref_named = n }
                | _ -> None)
              items
        | _ -> []
      in
      Some
        { entry_type; entry_named; entry_fields; entry_children;
          entry_subtypes }
  | _ -> None

let parse_node_types_json text =
  match J.of_string text with
  | Error _ -> Error "node-types.json is not valid JSON"
  | Ok (J.Array items) ->
      let entries = List.filter_map entry_of_json items in
      if List.length entries <> List.length items then
        Error "node-types.json entry missing type/named"
      else Ok entries
  | Ok _ -> Error "node-types.json root is not an array"

let slot_to_json slot =
  J.Object
    [ ("multiple", J.Bool slot.slot_multiple);
      ("required", J.Bool slot.slot_required);
      ( "types",
        J.Array
          (List.map
             (fun r ->
               J.Object
                 [ ("type", J.String r.ref_type); ("named", J.Bool r.ref_named) ])
             slot.slot_types) ) ]

let entry_to_json entry =
  let base =
    [ ("type", J.String entry.entry_type); ("named", J.Bool entry.entry_named) ]
  in
  let base =
    if entry.entry_fields = [] then base
    else
      base
      @ [ ( "fields",
            J.Object
              (List.map
                 (fun (name, slot) -> (name, slot_to_json slot))
                 entry.entry_fields) ) ]
  in
  let base =
    match entry.entry_children with
    | None -> base
    | Some slot -> base @ [ ("children", slot_to_json slot) ]
  in
  let base =
    if entry.entry_subtypes = [] then base
    else
      base
      @ [ ( "subtypes",
            J.Array
              (List.map
                 (fun r ->
                   J.Object
                     [ ("type", J.String r.ref_type);
                       ("named", J.Bool r.ref_named) ])
                 entry.entry_subtypes) ) ]
  in
  J.Object base

let render_node_types_json entries =
  J.to_string (J.Array (List.map entry_to_json entries))

(* Schema self-validation: duplicate types, subtype/field/
   children references to unknown types, named-flag mismatch
   between a reference and its entry, supertype with fields,
   anonymous entry with children. A generated file violating
   these is a generator-version skew, not data to trust. *)
type node_types_violation =
  | Duplicate_entry_type of string
  | Unknown_referenced_type of string * string (* from, to *)
  | Named_flag_mismatch of string
  | Supertype_with_fields of string
  | Anonymous_with_children of string

let node_types_violation_to_string = function
  | Duplicate_entry_type t -> "duplicate node-types entry: " ^ t
  | Unknown_referenced_type (from_, to_) ->
      Printf.sprintf "%s references unknown type %s" from_ to_
  | Named_flag_mismatch t -> "named flag mismatch for " ^ t
  | Supertype_with_fields t -> "supertype entry carries fields: " ^ t
  | Anonymous_with_children t -> "anonymous entry carries children: " ^ t

let validate_node_types entries =
  let violations = ref [] in
  let by_type = Hashtbl.create 128 in
  List.iter
    (fun entry ->
      if Hashtbl.mem by_type entry.entry_type then
        violations := Duplicate_entry_type entry.entry_type :: !violations
      else Hashtbl.add by_type entry.entry_type entry)
    entries;
  let check_ref from_ r =
    match Hashtbl.find_opt by_type r.ref_type with
    | None ->
        violations :=
          Unknown_referenced_type (from_, r.ref_type) :: !violations
    | Some target ->
        if target.entry_named <> r.ref_named then
          violations := Named_flag_mismatch r.ref_type :: !violations
  in
  List.iter
    (fun entry ->
      if entry.entry_subtypes <> [] && entry.entry_fields <> [] then
        violations := Supertype_with_fields entry.entry_type :: !violations;
      if (not entry.entry_named) && entry.entry_children <> None then
        violations := Anonymous_with_children entry.entry_type :: !violations;
      List.iter
        (fun (_, slot) -> List.iter (check_ref entry.entry_type) slot.slot_types)
        entry.entry_fields;
      (match entry.entry_children with
       | Some slot -> List.iter (check_ref entry.entry_type) slot.slot_types
       | None -> ());
      List.iter (check_ref entry.entry_type) entry.entry_subtypes)
    entries;
  List.rev !violations

(* Diff extracted node-types.json against round 7's transcribed
   tables: the byte-verification procedure, as code. Reports
   kinds only in the file, kinds only in the transcription,
   and per-kind field-name set differences. Anonymous tokens
   compare against round 7's anonymous token lists. *)
type node_types_diff = {
  only_in_file : string list;
  only_in_transcription : string list;
  field_differences : (string * string list * string list) list;
    (* kind, fields only in file, fields only in transcription *)
}

let diff_node_types ~transcribed ~anonymous entries =
  let file_named =
    List.filter (fun e -> e.entry_named) entries
    |> List.map (fun e -> e.entry_type)
  in
  let file_anonymous =
    List.filter (fun e -> not e.entry_named) entries
    |> List.map (fun e -> e.entry_type)
  in
  let transcribed_kinds = List.map (fun (t : G.node_type) -> t.kind) transcribed in
  let only_in_file =
    List.filter (fun k -> not (List.mem k transcribed_kinds)) file_named
    @ List.filter (fun k -> not (List.mem k anonymous)) file_anonymous
  in
  let only_in_transcription =
    List.filter (fun k -> not (List.mem k file_named)) transcribed_kinds
    @ List.filter (fun k -> not (List.mem k file_anonymous)) anonymous
  in
  let field_differences =
    List.filter_map
      (fun (t : G.node_type) ->
        match List.find_opt (fun e -> e.entry_type = t.kind) entries with
        | None -> None
        | Some entry ->
            let file_fields = List.map fst entry.entry_fields in
            let transcribed_fields =
              List.map (fun (name, _, _, _) -> name) t.fields
            in
            let only_file =
              List.filter
                (fun f -> not (List.mem f transcribed_fields))
                file_fields
            in
            let only_transcribed =
              List.filter (fun f -> not (List.mem f file_fields))
                transcribed_fields
            in
            if only_file = [] && only_transcribed = [] then None
            else Some (t.kind, only_file, only_transcribed))
      transcribed
  in
  { only_in_file; only_in_transcription; field_differences }

let diff_bash_node_types entries =
  diff_node_types ~transcribed:G.bash_node_types
    ~anonymous:G.bash_anonymous_tokens entries

let diff_powershell_node_types entries =
  diff_node_types ~transcribed:G.powershell_node_types
    ~anonymous:G.powershell_anonymous_tokens entries

(* ---- mechanical extraction from generated parser.c ---- *)

(* Extraction method (registered procedure; runs once the
   crate sources exist locally, after the no-network rule):
   for each grammar crate (tree-sitter-bash 0.25,
   tree-sitter-powershell =0.26.4) take src/parser.c,
   src/node-types.json, src/scanner.c (if present),
   src/tree_sitter/parser.h. From parser.c mechanically read:
   #define counts (LANGUAGE_VERSION, STATE_COUNT,
   LARGE_STATE_COUNT, SYMBOL_COUNT, ALIAS_COUNT, TOKEN_COUNT,
   EXTERNAL_TOKEN_COUNT, FIELD_COUNT, PRODUCTION_ID_COUNT,
   MAX_ALIAS_SEQUENCE_LENGTH), the symbol enum, ts_symbol_names,
   ts_symbol_metadata, ts_parse_table, ts_small_parse_table +
   map, ts_parse_actions, ts_lex_modes, ts_primary_state_ids,
   ts_field_names, ts_field_map_slices/entries,
   ts_alias_sequences, ts_public_symbol_map,
   ts_external_scanner_states + symbol_map, reserved words and
   supertype maps (ABI 15). Emit OCaml arrays verbatim (no
   renumbering: symbol/state ids are the contract), then
   validate_language + diff_*_node_types, then byte-compare
   node-types.json rendering. The scanner.c and lexer function
   bodies are NOT extracted as data: they are code, transcribed
   semantically (round 7 + scanner ABI above) or bound as host
   injection; pretending otherwise would be invention. *)
type extraction_source = {
  crate_name : string;
  crate_version : string;
  parser_c_path : string;
  node_types_path : string;
  scanner_c_path : string option;
  parser_h_path : string;
}

let bash_extraction_source =
  { crate_name = "tree-sitter-bash";
    crate_version = tree_sitter_bash_version;
    parser_c_path = "src/parser.c";
    node_types_path = "src/node-types.json";
    scanner_c_path = Some "src/scanner.c";
    parser_h_path = "src/tree_sitter/parser.h" }

let powershell_extraction_source =
  { crate_name = "tree-sitter-powershell";
    crate_version = tree_sitter_powershell_version;
    parser_c_path = "src/parser.c";
    node_types_path = "src/node-types.json";
    scanner_c_path = None (* unverified: see powershell_scanner_status *);
    parser_h_path = "src/tree_sitter/parser.h" }

let extraction_source_of_grammar = function
  | Grammar_bash -> bash_extraction_source
  | Grammar_powershell -> powershell_extraction_source

(* #define NAME value lines: the count header of parser.c. *)
let extract_defines text =
  let lines = String.split_on_char '\n' text in
  List.filter_map
    (fun line ->
      let line = String.trim line in
      if String.length line > 8 && String.sub line 0 8 = "#define " then
        let rest = String.trim (String.sub line 8 (String.length line - 8)) in
        match String.split_on_char ' ' rest with
        | name :: value :: _ -> (
            match int_of_string_opt (String.trim value) with
            | Some n -> Some (name, n)
            | None -> None)
        | _ -> None
      else None)
    lines

let define_value defines name = List.assoc_opt name defines

type language_counts = {
  count_abi : int option;
  count_states : int option;
  count_large_states : int option;
  count_symbols : int option;
  count_aliases : int option;
  count_tokens : int option;
  count_external_tokens : int option;
  count_fields : int option;
  count_productions : int option;
  count_max_alias_sequence : int option;
}

let counts_of_defines defines =
  { count_abi = define_value defines "LANGUAGE_VERSION";
    count_states = define_value defines "STATE_COUNT";
    count_large_states = define_value defines "LARGE_STATE_COUNT";
    count_symbols = define_value defines "SYMBOL_COUNT";
    count_aliases = define_value defines "ALIAS_COUNT";
    count_tokens = define_value defines "TOKEN_COUNT";
    count_external_tokens = define_value defines "EXTERNAL_TOKEN_COUNT";
    count_fields = define_value defines "FIELD_COUNT";
    count_productions = define_value defines "PRODUCTION_ID_COUNT";
    count_max_alias_sequence =
      define_value defines "MAX_ALIAS_SEQUENCE_LENGTH" }

(* Find a named C array initializer body: text between the
   first '{' after the array name and its matching '}'. The
   generated tables contain no nested braces except
   ts_parse_actions / ts_lex_modes struct entries, handled by
   the depth counter here and the entry parsers below. *)
let extract_array_body text name =
  let find_sub haystack needle start =
    let hn = String.length haystack and nn = String.length needle in
    let rec go i =
      if i + nn > hn then None
      else if String.sub haystack i nn = needle then Some i
      else go (i + 1)
    in
    go start
  in
  match find_sub text name 0 with
  | None -> None
  | Some name_at -> (
      match find_sub text "{" name_at with
      | None -> None
      | Some open_at ->
          let depth = ref 0 in
          let i = ref open_at in
          let n = String.length text in
          let close_at = ref None in
          while !i < n && !close_at = None do
            (match text.[!i] with
             | '{' -> incr depth
             | '}' ->
                 decr depth;
                 if !depth = 0 then close_at := Some !i
             | _ -> ());
            incr i
          done;
          match !close_at with
          | None -> None
          | Some close_at ->
              Some (String.sub text (open_at + 1) (close_at - open_at - 1)))

(* Integer list from an array body: decimal and hex literals,
   enum identifiers resolved through the symbol enum map,
   ACTIONS(n)/STATE(n) style macros unwrapped to n. Comments
   and whitespace are separators. Unresolvable identifiers are
   collected, never silently zeroed. *)
let parse_int_list ~enum_map body =
  let n = String.length body in
  let values = ref [] in
  let unresolved = ref [] in
  let i = ref 0 in
  let is_ident c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9') || c = '_'
  in
  while !i < n do
    let c = body.[!i] in
    if c = '/' && !i + 1 < n && body.[!i + 1] = '*' then begin
      i := !i + 2;
      while !i + 1 < n && not (body.[!i] = '*' && body.[!i + 1] = '/') do
        incr i
      done;
      i := min n (!i + 2)
    end
    else if is_ident c && not (c >= '0' && c <= '9') then begin
      let start = !i in
      while !i < n && is_ident body.[!i] do
        incr i
      done;
      let ident = String.sub body start (!i - start) in
      (* macro unwrap: IDENT(number) *)
      if !i < n && body.[!i] = '(' then begin
        incr i;
        let num_start = !i in
        while !i < n && body.[!i] <> ')' do
          incr i
        done;
        let num_text =
          String.trim (String.sub body num_start (!i - num_start))
        in
        if !i < n then incr i;
        match int_of_string_opt num_text with
        | Some v -> values := v :: !values
        | None -> unresolved := ident :: !unresolved
      end
      else
        match List.assoc_opt ident enum_map with
        | Some v -> values := v :: !values
        | None ->
            if ident <> "true" && ident <> "false" then
              unresolved := ident :: !unresolved
            else values := (if ident = "true" then 1 else 0) :: !values
    end
    else if c >= '0' && c <= '9' then begin
      let start = !i in
      while !i < n && is_ident body.[!i] do
        incr i
      done;
      let num_text = String.sub body start (!i - start) in
      match int_of_string_opt num_text with
      | Some v -> values := v :: !values
      | None -> unresolved := num_text :: !unresolved
    end
    else incr i
  done;
  (List.rev !values, List.rev !unresolved)

(* Symbol enum: enum ts_symbol_identifiers { aux_sym_...,
   anon_sym_..., sym_..., external_sym_... } with implicit
   sequential values; explicit = n resets the counter. *)
let extract_symbol_enum text =
  match extract_array_body text "ts_symbol_identifiers" with
  | None -> []
  | Some body ->
      let entries = String.split_on_char ',' body in
      let counter = ref 0 in
      List.filter_map
        (fun entry ->
          let entry = String.trim entry in
          if entry = "" then None
          else
            match String.split_on_char '=' entry with
            | [ name ] ->
                let name = String.trim name in
                let value = !counter in
                incr counter;
                Some (name, value)
            | name :: value :: _ -> (
                let name = String.trim name in
                match int_of_string_opt (String.trim value) with
                | Some v ->
                    counter := v + 1;
                    Some (name, v)
                | None -> None)
            | [] -> None)
        entries

(* ts_symbol_names: array of C string literals / NULL. *)
let extract_symbol_names text =
  match extract_array_body text "ts_symbol_names" with
  | None -> []
  | Some body ->
      let n = String.length body in
      let names = ref [] in
      let i = ref 0 in
      while !i < n do
        match body.[!i] with
        | '"' ->
            incr i;
            let buf = Buffer.create 16 in
            while !i < n && body.[!i] <> '"' do
              if body.[!i] = '\\' && !i + 1 < n then begin
                incr i;
                Buffer.add_char buf
                  (match body.[!i] with
                   | 'n' -> '\n'
                   | 't' -> '\t'
                   | c -> c)
              end
              else Buffer.add_char buf body.[!i];
              incr i
            done;
            incr i;
            names := Buffer.contents buf :: !names
        | 'N' when !i + 3 < n && String.sub body !i 4 = "NULL" ->
            names := "" :: !names;
            i := !i + 4
        | _ -> incr i
      done;
      List.rev !names

(* ts_parse_actions entries are designated-initializer structs:
   [index] = {.count = n, .reusable = true},
   {.type = TSParseActionTypeShift, .shift = {.state = s,
   .extra = b, .repetition = b}},
   {.type = TSParseActionTypeReduce, .reduce = {.symbol = sym,
   .child_count = n, .dynamic_precedence = n,
   .production_id = n}}, Accept / Recover likewise. The parser
   below reads that shape tolerantly (field order free) and
   reports entries it cannot read instead of guessing. *)
let extract_parse_actions ~enum_map text =
  match extract_array_body text "ts_parse_actions" with
  | None -> ([], [ "ts_parse_actions not found" ])
  | Some body ->
      let entries = ref [] in
      let problems = ref [] in
      let current : action_entry ref =
        ref { reusable = false; actions = [] }
      in
      let flush () =
        if !current.actions <> [] then begin
          entries := !current :: !entries;
          current := { reusable = false; actions = [] }
        end
      in
      let field_int chunk field =
        let needle = "." ^ field in
        let hn = String.length chunk and nn = String.length needle in
        let rec find i =
          if i + nn > hn then None
          else if String.sub chunk i nn = needle then Some (i + nn)
          else find (i + 1)
        in
        match find 0 with
        | None -> None
        | Some at ->
            let i = ref at in
            while
              !i < hn
              && (chunk.[!i] = ' ' || chunk.[!i] = '=' || chunk.[!i] = '\t')
            do
              incr i
            done;
            let start = !i in
            while
              !i < hn
              && ((chunk.[!i] >= 'a' && chunk.[!i] <= 'z')
                 || (chunk.[!i] >= 'A' && chunk.[!i] <= 'Z')
                 || (chunk.[!i] >= '0' && chunk.[!i] <= '9')
                 || chunk.[!i] = '_' || chunk.[!i] = '-')
            do
              incr i
            done;
            let token = String.sub chunk start (!i - start) in
            (match int_of_string_opt token with
             | Some v -> Some v
             | None -> List.assoc_opt token enum_map)
      in
      let field_bool chunk field =
        match field_int chunk field with
        | Some v -> v <> 0
        | None ->
            let needle = "." ^ field ^ " = true" in
            let hn = String.length chunk and nn = String.length needle in
            let rec find i =
              if i + nn > hn then false
              else if String.sub chunk i nn = needle then true
              else find (i + 1)
            in
            find 0
      in
      (* split top-level struct entries on "}," at depth 1 *)
      let chunks = ref [] in
      let depth = ref 0 in
      let start = ref 0 in
      let n = String.length body in
      for i = 0 to n - 1 do
        match body.[i] with
        | '{' -> incr depth
        | '}' ->
            decr depth;
            if !depth = 0 then begin
              chunks := String.sub body !start (i - !start + 1) :: !chunks;
              start := i + 1
            end
        | _ -> ()
      done;
      List.iter
        (fun chunk ->
          if String.length chunk > 0 then
            if field_int chunk "count" <> None then begin
              flush ();
              current :=
                { reusable = field_bool chunk "reusable"; actions = [] }
            end
            else if
              let needle = "TSParseActionTypeShift" in
              let hn = String.length chunk and nn = String.length needle in
              let rec find i =
                i + nn <= hn
                && (String.sub chunk i nn = needle || find (i + 1))
              in
              find 0
            then
              match field_int chunk "state" with
              | Some state ->
                  current :=
                    { !current with
                      actions =
                        !current.actions
                        @ [ Shift
                              { state;
                                extra = field_bool chunk "extra";
                                repetition = field_bool chunk "repetition" } ]
                    }
              | None -> problems := "shift without state" :: !problems
            else if
              let needle = "TSParseActionTypeReduce" in
              let hn = String.length chunk and nn = String.length needle in
              let rec find i =
                i + nn <= hn
                && (String.sub chunk i nn = needle || find (i + 1))
              in
              find 0
            then
              match
                ( field_int chunk "symbol",
                  field_int chunk "child_count",
                  field_int chunk "production_id" )
              with
              | Some symbol, Some child_count, Some production_id ->
                  current :=
                    { !current with
                      actions =
                        !current.actions
                        @ [ Reduce
                              { symbol;
                                child_count;
                                dynamic_precedence =
                                  Option.value
                                    (field_int chunk "dynamic_precedence")
                                    ~default:0;
                                production_id } ]
                    }
              | _ -> problems := "reduce missing fields" :: !problems
            else if
              let needle = "TSParseActionTypeAccept" in
              let hn = String.length chunk and nn = String.length needle in
              let rec find i =
                i + nn <= hn
                && (String.sub chunk i nn = needle || find (i + 1))
              in
              find 0
            then
              current :=
                { !current with actions = !current.actions @ [ Accept ] }
            else if
              let needle = "TSParseActionTypeRecover" in
              let hn = String.length chunk and nn = String.length needle in
              let rec find i =
                i + nn <= hn
                && (String.sub chunk i nn = needle || find (i + 1))
              in
              find 0
            then
              current :=
                { !current with actions = !current.actions @ [ Recover ] }
            else if String.trim chunk <> "" then
              problems := ("unread action entry: " ^ String.trim chunk)
                          :: !problems)
        (List.rev !chunks);
      flush ();
      (List.rev !entries, List.rev !problems)

(* OCaml emitter for extracted integer tables: verbatim ids,
   one array per table, header records crate + version +
   source path so generated code is never mistaken for
   hand transcription. *)
let emit_ocaml_int_array ~name values =
  let buf = Buffer.create 256 in
  Buffer.add_string buf (Printf.sprintf "let %s =\n  [| " name);
  List.iteri
    (fun i v ->
      if i > 0 then
        Buffer.add_string buf (if i mod 16 = 0 then ";\n     " else "; ");
      Buffer.add_string buf (string_of_int v))
    values;
  Buffer.add_string buf " |]\n";
  Buffer.contents buf

let emit_ocaml_string_array ~name values =
  let buf = Buffer.create 256 in
  Buffer.add_string buf (Printf.sprintf "let %s =\n  [| " name);
  List.iteri
    (fun i v ->
      if i > 0 then Buffer.add_string buf ";\n     ";
      Buffer.add_string buf (Printf.sprintf "%S" v))
    values;
  Buffer.add_string buf " |]\n";
  Buffer.contents buf

let generated_file_header source =
  Printf.sprintf
    "(* GENERATED by mechanical extraction from %s %s %s.\n\
    \   Do not hand-edit; re-run the extractor in\n\
    \   Codex_tree_sitter_lr and re-validate with\n\
    \   validate_language + diff_*_node_types. *)\n"
    source.crate_name source.crate_version source.parser_c_path

(* Byte-verification checklist, as data: every item must pass
   before extracted tables replace host injection. *)
let byte_verify_checklist =
  [ "LANGUAGE_VERSION within 13..15 and equal to generated_abi";
    "validate_language returns no violations";
    "symbol_names length = SYMBOL_COUNT; every codex-referenced \
     kind present (round 6/7 allowlists)";
    "node-types.json parses, validate_node_types clean, \
     diff vs round 7 tables empty or differences reviewed";
    "bash external token order equals bash_external_tokens";
    "powershell scanner.c presence and external token order \
     resolved (powershell_scanner_status)";
    "field_names contain every field codex reads (name, value)";
    "render_node_types_json round-trips the file's entries";
    "conflict cells classified; reduce/reduce forks reviewed \
     against grammar.js conflicts declarations" ]

(* ---- host injection contract ---- *)

(* What a host parser must provide for codex semantics to hold,
   derived from every call site (bash.rs, powershell_tree_sitter
   .rs, invocation.rs, parse_command.rs, shell_snapshot_
   literals.rs): a fresh Parser per parse (codex never reuses
   one across inputs, never sets a timeout, never sets included
   ranges, never passes old_tree, never installs a logger or
   progress callback). Consequences:
   - parse is total over byte strings: None only from
     no-language / cancellation codex never triggers, so the
     no-tree consumer rejections (round 7) are defensive;
   - no incremental reuse: primary_state_ids and InputEdit
     machinery are unobservable to codex;
   - determinism: same bytes + same grammar version = same
     tree, including ERROR/MISSING placement; a host that
     recovers differently changes consumer behaviour (fail
     closed vs literal lowering) and is a contract violation;
   - thread confinement: a Parser is not Sync; codex creates
     it on the calling thread. The Language object itself is
     immutable and shareable. *)
type host_parser_config = {
  grammar : grammar;
  fresh_parser_per_parse : bool;
  timeout_micros : int option;
  included_ranges : (int * int) list;
  incremental_old_tree : bool;
  logger_installed : bool;
  progress_callback : bool;
}

let codex_host_parser_config grammar =
  { grammar;
    fresh_parser_per_parse = true;
    timeout_micros = None;
    included_ranges = [];
    incremental_old_tree = false;
    logger_installed = false;
    progress_callback = false }

type host_contract_violation =
  | Reused_parser
  | Timeout_set
  | Included_ranges_set
  | Incremental_reparse
  | Logger_or_progress_installed
  | Grammar_version_mismatch of string * string (* expected, got *)

let host_contract_violation_to_string = function
  | Reused_parser -> "parser reused across parses"
  | Timeout_set -> "timeout set; codex parses unbounded"
  | Included_ranges_set -> "included ranges set; codex parses whole input"
  | Incremental_reparse -> "old_tree passed; codex always parses fresh"
  | Logger_or_progress_installed -> "logger/progress callback installed"
  | Grammar_version_mismatch (expected, got) ->
      Printf.sprintf "grammar version %s, expected %s" got expected

let check_host_config config =
  let violations = ref [] in
  if not config.fresh_parser_per_parse then
    violations := Reused_parser :: !violations;
  if config.timeout_micros <> None then
    violations := Timeout_set :: !violations;
  if config.included_ranges <> [] then
    violations := Included_ranges_set :: !violations;
  if config.incremental_old_tree then
    violations := Incremental_reparse :: !violations;
  if config.logger_installed || config.progress_callback then
    violations := Logger_or_progress_installed :: !violations;
  List.rev !violations

let expected_grammar_version = function
  | Grammar_bash -> tree_sitter_bash_version
  | Grammar_powershell -> tree_sitter_powershell_version

let check_grammar_version grammar reported =
  let expected = expected_grammar_version grammar in
  (* The powershell pin is "=0.26.4" in Cargo.toml; a host
     reporting "0.26.4" satisfies it. *)
  let strip_eq s =
    if String.length s > 0 && s.[0] = '=' then
      String.sub s 1 (String.length s - 1)
    else s
  in
  if strip_eq reported = strip_eq expected then Ok ()
  else Error (Grammar_version_mismatch (expected, reported))

(* set_language failure wording per call site (round 6/7):
   the ABI check above is the only realistic failure, and each
   consumer surfaces it differently. *)
let set_language_failure_wording = function
  | Grammar_bash -> "load bash grammar"
  | Grammar_powershell -> "load grammar: {error}"

(* Tree lifetime: nodes borrow the tree; codex copies out
   strings/byte ranges before dropping it. Node identity is
   by tree position (id = subtree pointer), so equality of
   two nodes from different parses is meaningless -- lowering
   code must compare kinds/ranges, never identity. *)
type node_identity = { tree_generation : int; node_id : int }

let node_identity_equal a b =
  a.tree_generation = b.tree_generation && a.node_id = b.node_id

(* ---- grammar structural expectations (no invented counts) ---- *)

(* Facts about each grammar's tables that are derivable from
   codex-local evidence (kind/field strings codex references,
   round 7 tables) without the crate sources. State/symbol
   counts are deliberately absent: they exist only in the
   generated parser.c and inventing them would poison the
   extraction diff. *)
type grammar_table_expectations = {
  grammar : grammar;
  root_kind : string;
  extra_kinds : string list;
  external_tokens : string list;
  word_token_kind : string option;
  fields_codex_reads : string list;
  named_kind_count_transcribed : int;
  anonymous_token_count_transcribed : int;
}

let bash_table_expectations =
  { grammar = Grammar_bash;
    root_kind = "program";
    extra_kinds = [ "comment" ];
    external_tokens = G.bash_external_tokens;
    word_token_kind = Some "word";
    fields_codex_reads = [ "name"; "value" ];
    named_kind_count_transcribed = List.length G.bash_node_types;
    anonymous_token_count_transcribed =
      List.length G.bash_anonymous_tokens }

let powershell_table_expectations =
  { grammar = Grammar_powershell;
    root_kind = "program";
    extra_kinds = [ "comment" ];
    external_tokens = [];
    (* unverified, see powershell_scanner_status *)
    word_token_kind = None;
    fields_codex_reads = [];
    named_kind_count_transcribed = List.length G.powershell_node_types;
    anonymous_token_count_transcribed =
      List.length G.powershell_anonymous_tokens }

let expectations_of_grammar = function
  | Grammar_bash -> bash_table_expectations
  | Grammar_powershell -> powershell_table_expectations

(* Cross-check extracted language metadata against the
   expectations: root kind present and named, extras named,
   every transcribed named kind present in symbol_names,
   codex-read fields present in field_names, external count
   matches the transcribed order list (bash only until
   powershell is verified). *)
type expectation_violation =
  | Root_kind_missing of string
  | Transcribed_kind_missing of string
  | Codex_field_missing of string
  | External_count_mismatch of int * int

let expectation_violation_to_string = function
  | Root_kind_missing k -> "root kind missing from symbol_names: " ^ k
  | Transcribed_kind_missing k -> "transcribed kind missing: " ^ k
  | Codex_field_missing f -> "field codex reads missing: " ^ f
  | External_count_mismatch (expected, got) ->
      Printf.sprintf "external token count %d, expected %d" got expected

let check_expectations lang expectations transcribed_kinds =
  let violations = ref [] in
  let symbol_names = Array.to_list lang.symbol_names in
  if not (List.mem expectations.root_kind symbol_names) then
    violations := Root_kind_missing expectations.root_kind :: !violations;
  List.iter
    (fun kind ->
      if not (List.mem kind symbol_names) then
        violations := Transcribed_kind_missing kind :: !violations)
    transcribed_kinds;
  let field_names = Array.to_list lang.field_names in
  List.iter
    (fun field ->
      if not (List.mem field field_names) then
        violations := Codex_field_missing field :: !violations)
    expectations.fields_codex_reads;
  (match expectations.grammar with
   | Grammar_bash ->
       let expected = List.length expectations.external_tokens in
       if lang.external_token_count <> expected then
         violations :=
           External_count_mismatch (expected, lang.external_token_count)
           :: !violations
   | Grammar_powershell -> ());
  List.rev !violations

(* Summary identity for diagnostics, extending round 7's
   grammar_identity with the table-structure facts this round
   adds. *)
let lr_round_identity grammar =
  let expectations = expectations_of_grammar grammar in
  let source = extraction_source_of_grammar grammar in
  ( source.crate_name,
    source.crate_version,
    expectations.root_kind,
    expectations.named_kind_count_transcribed,
    expectations.anonymous_token_count_transcribed,
    List.length expectations.external_tokens )
