(* Hook dispatcher selection + matcher core (sandbox line,
   unit-test round 19).

   Transcribed from upstream hooks/src/engine/dispatcher.rs
   (select_handlers / matching_handlers, scope and label
   functions), hooks/src/engine/matcher.rs (HookMatcher) and
   hooks/src/events/common.rs (matcher_pattern_for_event,
   matches_matcher, matcher_inputs, text/failure helpers).

   Fail-closed notes: an invalid matcher pattern is rejected at
   construction, never admitted as match-all; exact matchers
   (alphanumeric/underscore/pipe only) match whole pipe
   alternatives only, never prefixes; regex matchers require a
   present input (None never matches exact/regex, only the
   empty/star all-matcher); each configured handler is checked
   once even when several alias inputs match, so a combined
   alias hook runs a single time per tool call; events that do
   not support matchers ignore the matcher entirely (upstream
   order), while supported events with no matcher input still
   evaluate the matcher against None.

   The regex engine is a backtracking evaluator for the
   pattern surface hook matchers use: literals, dot, classes
   (ranges, negation, POSIX-ish escapes), anchors, alternation,
   groups (capturing, non-capturing, named), greedy/lazy
   repetition including counted repeats, word boundaries and
   the (?i) case-insensitive flag.  Unsupported constructs
   (look-around, backreferences) are rejected at construction
   rather than silently approximated.

   ococ overlap registered only: ococ has no hook engine.
   platform_verified = false. *)

let platform_verified = false

type event = Codex_hook_discovery_trust.event

(* ---------- regex engine ---------- *)

type char_class = {
  negated : bool;
  ranges : (char * char) list;
  digit : bool;
  word : bool;
  space : bool;
  not_digit : bool;
  not_word : bool;
  not_space : bool;
}

let empty_class =
  { negated = false;
    ranges = [];
    digit = false;
    word = false;
    space = false;
    not_digit = false;
    not_word = false;
    not_space = false }

type ast =
  | Empty
  | Lit of char * bool (* char, case-insensitive *)
  | Any_char
  | Class of char_class * bool
  | Assert_start
  | Assert_end
  | Assert_word_boundary of bool (* true: \b, false: \B *)
  | Concat of ast list
  | Alt of ast list
  | Repeat of ast * int * int option (* min, max *)

exception Invalid_regex of string

let invalid msg = raise (Invalid_regex msg)

type parser = {
  pattern : string;
  len : int;
  mutable pos : int;
  mutable case_insensitive : bool;
}

let peek p = if p.pos < p.len then Some p.pattern.[p.pos] else None

let advance p =
  match peek p with
  | Some ch ->
      p.pos <- p.pos + 1;
      ch
  | None -> invalid "unexpected end of pattern"

let is_digit ch = ch >= '0' && ch <= '9'

let is_word_char ch =
  (ch >= 'a' && ch <= 'z')
  || (ch >= 'A' && ch <= 'Z')
  || is_digit ch || ch = '_'

let is_space_char ch =
  ch = ' ' || ch = '\t' || ch = '\n' || ch = '\r' || ch = '\012'

let class_matches cls ci ch =
  let lower = Char.lowercase_ascii ch in
  let upper = Char.uppercase_ascii ch in
  let in_ranges c =
    List.exists (fun (lo, hi) -> c >= lo && c <= hi) cls.ranges
  in
  let base =
    in_ranges ch
    || (ci && (in_ranges lower || in_ranges upper))
    || (cls.digit && is_digit ch)
    || (cls.word && is_word_char ch)
    || (cls.space && is_space_char ch)
    || (cls.not_digit && not (is_digit ch))
    || (cls.not_word && not (is_word_char ch))
    || (cls.not_space && not (is_space_char ch))
  in
  if cls.negated then not base else base

let rec parse_alt p =
  let first = parse_concat p in
  let rec collect acc =
    match peek p with
    | Some '|' ->
        p.pos <- p.pos + 1;
        collect (parse_concat p :: acc)
    | _ -> List.rev acc
  in
  match collect [ first ] with [ single ] -> single | many -> Alt many

and parse_concat p =
  let rec collect acc =
    match peek p with
    | None | Some '|' | Some ')' -> List.rev acc
    | Some _ -> collect (parse_repeat p :: acc)
  in
  match collect [] with
  | [] -> Empty
  | [ single ] -> single
  | many -> Concat many

and parse_repeat p =
  let atom = parse_atom p in
  let rec apply atom =
    match peek p with
    | Some '*' ->
        p.pos <- p.pos + 1;
        skip_lazy p;
        apply (Repeat (atom, 0, None))
    | Some '+' ->
        p.pos <- p.pos + 1;
        skip_lazy p;
        apply (Repeat (atom, 1, None))
    | Some '?' ->
        p.pos <- p.pos + 1;
        skip_lazy p;
        apply (Repeat (atom, 0, Some 1))
    | Some '{' -> (
        match try_parse_counted p with
        | Some (lo, hi) ->
            skip_lazy p;
            apply (Repeat (atom, lo, hi))
        | None -> atom)
    | _ -> atom
  in
  apply atom

and skip_lazy p =
  match peek p with Some '?' -> p.pos <- p.pos + 1 | _ -> ()

and try_parse_counted p =
  (* At '{'.  Only a counted repeat when it parses as
     {n}, {n,} or {n,m}; otherwise the brace is a literal in
     the upstream regex crate too. *)
  let save = p.pos in
  p.pos <- p.pos + 1;
  let read_number () =
    let start = p.pos in
    while p.pos < p.len && is_digit p.pattern.[p.pos] do
      p.pos <- p.pos + 1
    done;
    if p.pos = start then None
    else
      Some
        (int_of_string (String.sub p.pattern start (p.pos - start)))
  in
  match read_number () with
  | None ->
      p.pos <- save;
      None
  | Some lo -> (
      match peek p with
      | Some '}' ->
          p.pos <- p.pos + 1;
          Some (lo, Some lo)
      | Some ',' -> (
          p.pos <- p.pos + 1;
          match peek p with
          | Some '}' ->
              p.pos <- p.pos + 1;
              Some (lo, None)
          | _ -> (
              match read_number () with
              | Some hi when peek p = Some '}' ->
                  if hi < lo then
                    invalid "repetition count range is invalid";
                  p.pos <- p.pos + 1;
                  Some (lo, Some hi)
              | _ ->
                  p.pos <- save;
                  None))
      | _ ->
          p.pos <- save;
          None)

and parse_atom p =
  match advance p with
  | '(' -> parse_group p
  | '[' -> parse_class p
  | '.' -> Any_char
  | '^' -> Assert_start
  | '$' -> Assert_end
  | '\\' -> parse_escape p
  | ('*' | '+' | '?') as ch ->
      invalid
        (Printf.sprintf "repetition operator %c missing expression" ch)
  | ch -> Lit (ch, p.case_insensitive)

and parse_group p =
  (* '(' already consumed. *)
  let finish () =
    let inner = parse_alt p in
    (match peek p with
     | Some ')' -> p.pos <- p.pos + 1
     | _ -> invalid "unclosed group");
    inner
  in
  match peek p with
  | Some '?' -> (
      p.pos <- p.pos + 1;
      match peek p with
      | Some ':' ->
          p.pos <- p.pos + 1;
          finish ()
      | Some 'P' ->
          p.pos <- p.pos + 1;
          (match peek p with
           | Some '<' ->
               p.pos <- p.pos + 1;
               while
                 p.pos < p.len && p.pattern.[p.pos] <> '>'
               do
                 p.pos <- p.pos + 1
               done;
               if p.pos >= p.len then invalid "unclosed capture name";
               p.pos <- p.pos + 1;
               finish ()
           | _ -> invalid "unsupported group construct")
      | Some '<' -> invalid "look-around is not supported"
      | Some ('=' | '!') -> invalid "look-around is not supported"
      | Some _ ->
          (* Inline flags such as (?i) or (?i:...). *)
          let negated = ref false in
          let rec flags () =
            match peek p with
            | Some 'i' ->
                p.pos <- p.pos + 1;
                if not !negated then p.case_insensitive <- true
                else p.case_insensitive <- false;
                flags ()
            | Some ('m' | 's' | 'x' | 'U' | 'R') ->
                (* Accepted upstream; dot/anchor semantics for
                   these flags are outside the matcher surface
                   and not approximated silently for matching
                   beyond accepting the spelling. *)
                p.pos <- p.pos + 1;
                flags ()
            | Some '-' ->
                p.pos <- p.pos + 1;
                negated := true;
                flags ()
            | Some ')' ->
                p.pos <- p.pos + 1;
                Empty
            | Some ':' ->
                p.pos <- p.pos + 1;
                finish ()
            | _ -> invalid "unsupported group flags"
          in
          flags ()
      | None -> invalid "unclosed group")
  | _ -> finish ()

and parse_escape p =
  if p.pos >= p.len then invalid "trailing backslash";
  match advance p with
  | 'd' -> Class ({ empty_class with digit = true }, false)
  | 'D' -> Class ({ empty_class with not_digit = true }, false)
  | 'w' -> Class ({ empty_class with word = true }, false)
  | 'W' -> Class ({ empty_class with not_word = true }, false)
  | 's' -> Class ({ empty_class with space = true }, false)
  | 'S' -> Class ({ empty_class with not_space = true }, false)
  | 'b' -> Assert_word_boundary true
  | 'B' -> Assert_word_boundary false
  | 'A' -> Assert_start
  | 'z' -> Assert_end
  | 'n' -> Lit ('\n', false)
  | 'r' -> Lit ('\r', false)
  | 't' -> Lit ('\t', false)
  | 'f' -> Lit ('\012', false)
  | 'v' -> Lit ('\011', false)
  | '0' -> Lit ('\000', false)
  | ('1' .. '9') -> invalid "backreferences are not supported"
  | ch when is_word_char ch ->
      invalid (Printf.sprintf "unrecognized escape \\%c" ch)
  | ch -> Lit (ch, p.case_insensitive)

and parse_class p =
  (* '[' already consumed. *)
  let cls = ref empty_class in
  (match peek p with
   | Some '^' ->
       p.pos <- p.pos + 1;
       cls := { !cls with negated = true }
   | _ -> ());
  let first = ref true in
  let read_char () =
    if p.pos >= p.len then invalid "unclosed character class";
    match advance p with
    | '\\' -> (
        if p.pos >= p.len then invalid "trailing backslash in class";
        match advance p with
        | 'd' ->
            cls := { !cls with digit = true };
            None
        | 'D' ->
            cls := { !cls with not_digit = true };
            None
        | 'w' ->
            cls := { !cls with word = true };
            None
        | 'W' ->
            cls := { !cls with not_word = true };
            None
        | 's' ->
            cls := { !cls with space = true };
            None
        | 'S' ->
            cls := { !cls with not_space = true };
            None
        | 'n' -> Some '\n'
        | 'r' -> Some '\r'
        | 't' -> Some '\t'
        | ch when is_word_char ch ->
            invalid (Printf.sprintf "unrecognized escape \\%c" ch)
        | ch -> Some ch)
    | ch -> Some ch
  in
  let rec loop () =
    match peek p with
    | None -> invalid "unclosed character class"
    | Some ']' when not !first ->
        p.pos <- p.pos + 1;
        ()
    | Some _ ->
        first := false;
        (match read_char () with
         | None -> ()
         | Some lo -> (
             match peek p with
             | Some '-' ->
                 let save = p.pos in
                 p.pos <- p.pos + 1;
                 (match peek p with
                  | Some ']' | None ->
                      p.pos <- save;
                      cls :=
                        { !cls with ranges = (lo, lo) :: !cls.ranges }
                  | Some _ -> (
                      match read_char () with
                      | Some hi ->
                          if hi < lo then
                            invalid "invalid character class range";
                          cls :=
                            { !cls with
                              ranges = (lo, hi) :: !cls.ranges }
                      | None -> invalid "invalid character class range"))
             | _ ->
                 cls := { !cls with ranges = (lo, lo) :: !cls.ranges }));
        loop ()
  in
  loop ();
  Class (!cls, p.case_insensitive)

let compile_regex pattern =
  let p =
    { pattern; len = String.length pattern; pos = 0;
      case_insensitive = false }
  in
  try
    let ast = parse_alt p in
    if p.pos <> p.len then invalid "unopened group";
    Ok ast
  with Invalid_regex msg -> Error msg

let regex_is_match ast input =
  let n = String.length input in
  let rec matches ast pos k =
    match ast with
    | Empty -> k pos
    | Lit (ch, ci) ->
        pos < n
        && (input.[pos] = ch
           || (ci
              && Char.lowercase_ascii input.[pos]
                 = Char.lowercase_ascii ch))
        && k (pos + 1)
    | Any_char -> pos < n && input.[pos] <> '\n' && k (pos + 1)
    | Class (cls, ci) ->
        pos < n && class_matches cls ci input.[pos] && k (pos + 1)
    | Assert_start -> pos = 0 && k pos
    | Assert_end -> pos = n && k pos
    | Assert_word_boundary want ->
        let before = pos > 0 && is_word_char input.[pos - 1] in
        let after = pos < n && is_word_char input.[pos] in
        (before <> after) = want && k pos
    | Concat parts ->
        let rec go parts pos =
          match parts with
          | [] -> k pos
          | part :: rest -> matches part pos (fun pos' -> go rest pos')
        in
        go parts pos
    | Alt options -> List.exists (fun opt -> matches opt pos k) options
    | Repeat (inner, lo, hi) ->
        let rec rep count pos =
          let can_more =
            match hi with None -> true | Some max -> count < max
          in
          (can_more
           && matches inner pos (fun pos' ->
                  if pos' = pos then
                    (* Empty iteration: only useful to satisfy
                       the minimum, never loop. *)
                    count + 1 >= lo && k pos
                  else rep (count + 1) pos'))
          || (count >= lo && k pos)
        in
        rep 0 pos
  in
  let rec search start =
    start <= n && (matches ast start (fun _ -> true) || search (start + 1))
  in
  search 0

(* ---------- HookMatcher (engine/matcher.rs) ---------- *)

type matcher =
  | Match_all of string
  | Match_exact of string
  | Match_regex of string * ast

let matcher_new pattern =
  if pattern = "" || pattern = "*" then Ok (Match_all pattern)
  else if
    String.for_all
      (fun ch ->
        (ch >= 'a' && ch <= 'z')
        || (ch >= 'A' && ch <= 'Z')
        || is_digit ch || ch = '_' || ch = '|')
      pattern
  then Ok (Match_exact pattern)
  else
    match compile_regex pattern with
    | Ok ast -> Ok (Match_regex (pattern, ast))
    | Error msg -> Error msg

let matcher_as_str = function
  | Match_all pattern | Match_exact pattern -> pattern
  | Match_regex (pattern, _) -> pattern

let matcher_matches matcher input =
  match matcher with
  | Match_all _ -> true
  | Match_exact pattern -> (
      match input with
      | None -> false
      | Some input ->
          List.exists
            (fun candidate -> candidate = input)
            (String.split_on_char '|' pattern))
  | Match_regex (_, ast) -> (
      match input with
      | None -> false
      | Some input -> regex_is_match ast input)

(* events/common.rs *)
let matches_matcher matcher input =
  match matcher with
  | None -> true
  | Some matcher -> matcher_matches matcher input

let matcher_pattern_for_event event matcher =
  Codex_hook_discovery_trust.matcher_pattern_for_event event matcher

let matcher_inputs tool_name aliases = tool_name :: aliases

(* ---------- dispatcher selection ---------- *)

type configured_handler = {
  event_name : event;
  matcher : matcher option;
  command : string;
  display_order : int;
}

let make_handler event_name matcher_pattern command display_order =
  match matcher_pattern with
  | None -> Ok { event_name; matcher = None; command; display_order }
  | Some pattern -> (
      match matcher_new pattern with
      | Ok matcher ->
          Ok
            { event_name; matcher = Some matcher; command;
              display_order }
      | Error msg -> Error msg)

let event_supports_matcher event =
  match event with
  | Codex_hook_discovery_trust.Pre_tool_use
  | Permission_request | Post_tool_use | Session_start | Session_end
  | Subagent_start | Subagent_stop | Pre_compact | Post_compact ->
      true
  | Pre_model_request | Post_model_request | User_prompt_submit | Stop
  | Interrupt ->
      false

let matching_handlers handlers event_name matcher_inputs =
  List.filter
    (fun handler ->
      handler.event_name = event_name
      &&
      if event_supports_matcher event_name then
        if matcher_inputs = [] then
          matches_matcher handler.matcher None
        else
          List.exists
            (fun input -> matches_matcher handler.matcher (Some input))
            matcher_inputs
      else true)
    handlers

let select_handlers_for_matcher_inputs handlers event_name inputs =
  matching_handlers handlers event_name inputs

let select_handlers handlers event_name matcher_input =
  let inputs =
    match matcher_input with None -> [] | Some input -> [ input ]
  in
  select_handlers_for_matcher_inputs handlers event_name inputs

(* ---------- scope / labels (dispatcher.rs) ---------- *)

type hook_scope = Thread_scope | Turn_scope

let scope_for_event event =
  match event with
  | Codex_hook_discovery_trust.Session_start | Session_end
  | Subagent_start ->
      Thread_scope
  | Pre_tool_use | Permission_request | Post_tool_use | Pre_compact
  | Post_compact | User_prompt_submit | Subagent_stop | Stop
  | Pre_model_request | Post_model_request | Interrupt ->
      Turn_scope

let hook_event_name_label event =
  Codex_hook_discovery_trust.event_label event

type execution_mode = Sync_mode | Async_mode

let hook_execution_mode_label = function
  | Sync_mode -> "sync"
  | Async_mode -> "async"

type handler_type = Command_type | Mcp_tool_type | Prompt_type | Agent_type

let hook_handler_type_label = function
  | Command_type -> "command"
  | Mcp_tool_type -> "mcp_tool"
  | Prompt_type -> "prompt"
  | Agent_type -> "agent"

let hook_scope_label = function
  | Thread_scope -> "thread"
  | Turn_scope -> "turn"

let hook_source_label source =
  let open Codex_hook_discovery_trust in
  match source with
  | Source_system -> "system"
  | Source_user -> "user"
  | Source_project -> "project"
  | Source_mdm -> "mdm"
  | Source_session_flags -> "session_flags"
  | Source_plugin -> "plugin"
  | Source_cloud_requirements -> "cloud_requirements"
  | Source_cloud_managed_config -> "cloud_managed_config"
  | Source_legacy_managed_config_file -> "legacy_managed_config_file"
  | Source_legacy_managed_config_mdm -> "legacy_managed_config_mdm"
  | Source_unknown -> "unknown"

(* record_timing gate: builtin hooks and fast successful hooks
   are not recorded; slow or failed hooks are. *)
type run_status = Running | Completed | Failed | Blocked | Stopped

let slow_hook_ms = 2_000

let should_record_timing ~builtin ~duration_ms ~status ~has_error_entry =
  match duration_ms with
  | None -> false
  | Some ms ->
      let failed =
        status = Failed || (status = Blocked && has_error_entry)
      in
      not (builtin || (ms < slow_hook_ms && not failed))

(* Executor-scoped handlers run only when no local handler
   blocked without also stopping (dispatcher completion rule). *)
let executor_handlers_run ~should_stop ~should_block =
  should_stop || not should_block

(* ---------- events/common.rs helpers ---------- *)

let join_text_chunks chunks =
  match chunks with [] -> None | _ -> Some (String.concat "\n\n" chunks)

let trimmed_non_empty text =
  let trimmed = String.trim text in
  if trimmed = "" then None else Some trimmed

type output_entry_kind = Context_entry | Feedback_entry | Error_entry

type output_entry = { kind : output_entry_kind; text : string }

(* apply_failure_policy: only a Failed run with an opt-in
   blocking reason becomes Blocked, with the reason appended
   as feedback; diagnostics already present are preserved. *)
let apply_failure_policy ~failure_block_reason status entries =
  if status <> Failed then (status, entries, None)
  else
    match failure_block_reason with
    | None -> (status, entries, None)
    | Some reason ->
        ( Blocked,
          entries @ [ { kind = Feedback_entry; text = reason } ],
          Some reason )

let failure_block_reason_of_events events =
  let rec find = function
    | [] -> None
    | (status, entries) :: rest ->
        if status <> Blocked then find rest
        else (
          match
            List.find_opt (fun e -> e.kind = Feedback_entry) entries
          with
          | Some entry -> Some entry.text
          | None -> find rest)
  in
  find events

let hook_run_id_for_tool_use run_id tool_use_id =
  run_id ^ ":" ^ tool_use_id
