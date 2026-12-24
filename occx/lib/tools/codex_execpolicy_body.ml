(* execpolicy + execpolicy-rules body, round 20
   (tools side).  Semantic transcription of upstream
   codex-rs execpolicy-rules/src/{lib,decision,error,
   executable_name,rule,policy}.rs and execpolicy/src/
   {lib,error,main,execpolicycheck,parser,amend,
   sandbox_migration}.rs.  Starlark evaluation itself is
   an injected oracle (builtins, validation order and
   every wording are transcribed); policy evaluation,
   amend line rendering and migration stripping are
   pure here.  No fs/spawn effect (hard rule to
   2026-12-24 07:36 CST).
   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_shell_snapshot_body shlex_split/shlex_try_quote,
   Codex_json string encoding, Codex_ansi_ids_diagnostics_attachment_body
   trim/replace_all, Codex_utils_path_body lexical
   helpers reused unchanged.  ococ permission shapes are
   opencode-shaped and not carried. *)

module Json = Codex_json
module Small = Codex_ansi_ids_diagnostics_attachment_body
module Snapshot = Codex_shell_snapshot_body

let trim = Small.trim
let starts_with = Small.starts_with
let ends_with = Small.ends_with

(* ============================================================ *)
(* decision.rs: order Allow < Prompt < PromptUser < Forbidden  *)
(* (derived Ord; Evaluation takes the max).                     *)
(* ============================================================ *)

type decision = Allow | Prompt | Prompt_user | Forbidden

let decision_rank = function
  | Allow -> 0
  | Prompt -> 1
  | Prompt_user -> 2
  | Forbidden -> 3

let decision_max a b =
  if decision_rank a >= decision_rank b then a else b

(* serde rename_all camelCase + explicit prompt-user. *)
let decision_serde_name = function
  | Allow -> "allow"
  | Prompt -> "prompt"
  | Prompt_user -> "prompt-user"
  | Forbidden -> "forbidden"

let decision_debug_name = function
  | Allow -> "Allow"
  | Prompt -> "Prompt"
  | Prompt_user -> "PromptUser"
  | Forbidden -> "Forbidden"

(* ============================================================ *)
(* error.rs (rules): locations are one-based.                   *)
(* ============================================================ *)

type text_position = { pos_line : int; pos_column : int }
type text_range = { range_start : text_position; range_end : text_position }

type error_location = {
  location_path : string;
  location_range : text_range;
}

type rule_error =
  | Invalid_decision of string
  | Invalid_pattern of string
  | Invalid_example of string
  | Invalid_rule of string
  | Example_did_not_match of {
      rules_debug : string list;
      examples : string list;
      location : error_location option;
    }
  | Example_did_match of {
      rule_debug : string;
      example : string;
      location : error_location option;
    }

let debug_string_list items =
  "["
  ^ String.concat ", " (List.map (fun s -> Printf.sprintf "%S" s) items)
  ^ "]"

let rule_error_display = function
  | Invalid_decision raw -> "invalid decision: " ^ raw
  | Invalid_pattern raw -> "invalid pattern element: " ^ raw
  | Invalid_example raw -> "invalid example: " ^ raw
  | Invalid_rule raw -> "invalid rule: " ^ raw
  | Example_did_not_match { rules_debug; examples; _ } ->
      Printf.sprintf
        "expected every example to match at least one rule. \
         rules: %s; unmatched examples: %s"
        (debug_string_list rules_debug)
        (debug_string_list examples)
  | Example_did_match { rule_debug; example; _ } ->
      Printf.sprintf "expected example to not match rule `%s`: %s"
        rule_debug example

(* with_location only fills an absent location on the two
   example errors; other errors pass through unchanged. *)
let rule_error_with_location error location =
  match error with
  | Example_did_not_match ({ location = None; _ } as fields) ->
      Example_did_not_match { fields with location = Some location }
  | Example_did_match ({ location = None; _ } as fields) ->
      Example_did_match { fields with location = Some location }
  | other -> other

let rule_error_location = function
  | Example_did_not_match { location; _ } -> location
  | Example_did_match { location; _ } -> location
  | _ -> None

(* Decision::parse: prompt-user is NOT parseable here
   (managed rules construct it directly). *)
let decision_parse raw =
  match raw with
  | "allow" -> Ok Allow
  | "prompt" -> Ok Prompt
  | "forbidden" -> Ok Forbidden
  | other -> Error (Invalid_decision other)

(* ============================================================ *)
(* executable_name.rs                                           *)
(* ============================================================ *)

let windows_executable_suffixes = [ ".exe"; ".cmd"; ".bat"; ".com" ]

(* Windows: ASCII-lowercase, strip one recognized suffix
   (first matching in list order).  Else identity. *)
let executable_lookup_key ~windows raw =
  if not windows then raw
  else
    let lowered = String.lowercase_ascii raw in
    let rec go = function
      | [] -> lowered
      | suffix :: rest ->
          if ends_with lowered suffix then
            String.sub lowered 0
              (String.length lowered - String.length suffix)
          else go rest
    in
    go windows_executable_suffixes

let path_file_name path =
  let trimmed = Small.trim_end_chars path "/" in
  match String.rindex_opt trimmed '/' with
  | None -> if trimmed = "" then None else Some trimmed
  | Some i ->
      let name =
        String.sub trimmed (i + 1) (String.length trimmed - i - 1)
      in
      if name = "" || name = "." || name = ".." then None
      else Some name

let executable_path_lookup_key ~windows path =
  Option.map (executable_lookup_key ~windows) (path_file_name path)

(* ============================================================ *)
(* rule.rs: pattern tokens, prefix pattern, network rule        *)
(* ============================================================ *)

(* canonical_key: NFD, full case folding, NFD.  Modelled
   with ASCII + Latin-1 folding and combining-mark
   stripping for the common precomposed range; full
   unicode tables are a registered precision differential
   (small-crates-policy scan), equality structure is exact. *)
let canonical_key token =
  let buf = Buffer.create (String.length token) in
  let len = String.length token in
  let rec go i =
    if i < len then begin
      let c = token.[i] in
      let code = Char.code c in
      if code < 0x80 then begin
        Buffer.add_char buf (Char.lowercase_ascii c);
        go (i + 1)
      end
      else if code = 0xCC && i + 1 < len then
        (* combining diacritical U+0300..U+036F lead byte:
           dropped, matching NFD-then-compare only when the
           base was precomposed-folded the same way *)
        go (i + 2)
      else if code = 0xC3 && i + 1 < len then begin
        (* Latin-1 supplement letters: fold A-grave..Thorn
           capitals (0x80..0x9E except multiplication sign)
           to lowercase by +0x20 on the second byte. *)
        let second = Char.code token.[i + 1] in
        let second =
          if second >= 0x80 && second <= 0x9E && second <> 0x97
          then second + 0x20
          else second
        in
        Buffer.add_char buf c;
        Buffer.add_char buf (Char.chr second);
        go (i + 2)
      end
      else begin
        Buffer.add_char buf c;
        go (i + 1)
      end
    end
  in
  go 0;
  Buffer.contents buf

type pattern_token = Single of string | Alts of string list

let pattern_token_alternatives = function
  | Single expected -> [ expected ]
  | Alts alternatives -> alternatives

type prefix_pattern = {
  canonical_matching : bool;
  pattern_first : string;
  pattern_rest : pattern_token list;
}

let pattern_tokens_equal pattern a b =
  if pattern.canonical_matching then canonical_key a = canonical_key b
  else a = b

(* matches_prefix: cmd at least pattern length, first
   token equal, each rest token matches any alternative;
   returns the matched prefix slice of cmd (original
   spellings). *)
let pattern_matches_prefix pattern cmd =
  let pattern_length = List.length pattern.pattern_rest + 1 in
  if List.length cmd < pattern_length then None
  else
    match cmd with
    | [] -> None
    | first :: _ ->
        if not (pattern_tokens_equal pattern first pattern.pattern_first)
        then None
        else
          let rec check tokens cmd_tokens =
            match (tokens, cmd_tokens) with
            | [], _ -> true
            | token :: rest, cmd_token :: cmd_rest ->
                List.exists
                  (fun alt ->
                    pattern_tokens_equal pattern alt cmd_token)
                  (pattern_token_alternatives token)
                && check rest cmd_rest
            | _ :: _, [] -> false
          in
          let cmd_rest =
            List.filteri (fun i _ -> i >= 1 && i < pattern_length) cmd
          in
          if check pattern.pattern_rest cmd_rest then
            Some (List.filteri (fun i _ -> i < pattern_length) cmd)
          else None

type rule_match =
  | Prefix_rule_match of {
      matched_prefix : string list;
      match_decision : decision;
      resolved_program : string option;
      justification : string option;
    }
  | Heuristics_rule_match of {
      heuristics_command : string list;
      heuristics_decision : decision;
    }

let rule_match_decision = function
  | Prefix_rule_match { match_decision; _ } -> match_decision
  | Heuristics_rule_match { heuristics_decision; _ } ->
      heuristics_decision

(* with_resolved_program only rewrites prefix matches. *)
let rule_match_with_resolved_program match_ program =
  match match_ with
  | Prefix_rule_match fields ->
      Prefix_rule_match
        { fields with resolved_program = Some program }
  | other -> other

(* RuleMatch serde: rename_all camelCase variant names,
   matchedPrefix/resolvedProgram renames, options skipped
   when None; justification has no rename. *)
let rule_match_to_json = function
  | Prefix_rule_match
      { matched_prefix; match_decision; resolved_program; justification } ->
      let fields =
        [
          ( "matchedPrefix",
            Json.Array (List.map (fun s -> Json.String s) matched_prefix) );
          ("decision", Json.String (decision_serde_name match_decision));
        ]
      in
      let fields =
        match resolved_program with
        | None -> fields
        | Some program ->
            fields @ [ ("resolvedProgram", Json.String program) ]
      in
      let fields =
        match justification with
        | None -> fields
        | Some text -> fields @ [ ("justification", Json.String text) ]
      in
      Json.Object [ ("prefixRuleMatch", Json.Object fields) ]
  | Heuristics_rule_match { heuristics_command; heuristics_decision } ->
      Json.Object
        [
          ( "heuristicsRuleMatch",
            Json.Object
              [
                ( "command",
                  Json.Array
                    (List.map (fun s -> Json.String s) heuristics_command) );
                ( "decision",
                  Json.String (decision_serde_name heuristics_decision) );
              ] );
        ]

type prefix_rule = {
  rule_pattern : prefix_pattern;
  rule_decision : decision;
  rule_justification : string option;
}

let prefix_rule_program rule = rule.rule_pattern.pattern_first

let prefix_rule_matches rule cmd =
  Option.map
    (fun matched_prefix ->
      Prefix_rule_match
        {
          matched_prefix;
          match_decision = rule.rule_decision;
          resolved_program = None;
          justification = rule.rule_justification;
        })
    (pattern_matches_prefix rule.rule_pattern cmd)

(* Debug render of a PrefixRule, used in fingerprints and
   example-validation errors: derived Debug shape. *)
let pattern_token_debug = function
  | Single value -> Printf.sprintf "Single(%S)" value
  | Alts alternatives ->
      Printf.sprintf "Alts(%s)" (debug_string_list alternatives)

let prefix_rule_debug rule =
  Printf.sprintf
    "PrefixRule { pattern: PrefixPattern { canonical_matching: %b, \
     first: %S, rest: [%s] }, decision: %s, justification: %s }"
    rule.rule_pattern.canonical_matching
    rule.rule_pattern.pattern_first
    (String.concat ", "
       (List.map pattern_token_debug rule.rule_pattern.pattern_rest))
    (decision_debug_name rule.rule_decision)
    (match rule.rule_justification with
     | None -> "None"
     | Some text -> Printf.sprintf "Some(%S)" text)

type network_rule_protocol = Http | Https | Socks5_tcp | Socks5_udp

let network_protocol_parse raw =
  match raw with
  | "http" -> Ok Http
  | "https" | "https_connect" | "http-connect" -> Ok Https
  | "socks5_tcp" -> Ok Socks5_tcp
  | "socks5_udp" -> Ok Socks5_udp
  | other ->
      Error
        (Invalid_rule
           (Printf.sprintf
              "network_rule protocol must be one of http, https, \
               socks5_tcp, socks5_udp (got %s)"
              other))

let network_protocol_policy_string = function
  | Http -> "http"
  | Https -> "https"
  | Socks5_tcp -> "socks5_tcp"
  | Socks5_udp -> "socks5_udp"

type network_rule = {
  network_host : string;
  network_protocol : network_rule_protocol;
  network_decision : decision;
  network_justification : string option;
}

let count_char s target =
  let count = ref 0 in
  String.iter (fun c -> if c = target then incr count) s;
  !count

let all_ascii_digits s =
  s <> "" && String.for_all (fun c -> c >= '0' && c <= '9') s

(* normalize_network_rule_host: trim; reject empty, scheme/
   path/query/fragment; bracketed IPv6 with optional
   :digits port; single-colon host:digits drops the port
   (multi-colon bare IPv6 kept whole); strip trailing
   dots, trim again, ASCII-lowercase; reject empty,
   wildcard, whitespace.  Error wordings verbatim. *)
let normalize_network_rule_host raw =
  let host = trim raw in
  if host = "" then
    Error (Invalid_rule "network_rule host cannot be empty")
  else if
    Small.contains_sub host "://" || String.contains host '/'
    || String.contains host '?' || String.contains host '#'
  then
    Error
      (Invalid_rule
         "network_rule host must be a hostname or IP literal \
          (without scheme or path)")
  else
    let host_result =
      if starts_with host "[" then
        let stripped =
          String.sub host 1 (String.length host - 1)
        in
        match String.index_opt stripped ']' with
        | None ->
            Error
              (Invalid_rule
                 "network_rule host has an invalid bracketed IPv6 \
                  literal")
        | Some close ->
            let inside = String.sub stripped 0 close in
            let rest =
              String.sub stripped (close + 1)
                (String.length stripped - close - 1)
            in
            let port_ok =
              starts_with rest ":"
              && all_ascii_digits
                   (String.sub rest 1 (String.length rest - 1))
            in
            if rest <> "" && not port_ok then
              Error
                (Invalid_rule
                   (Printf.sprintf
                      "network_rule host contains an unsupported \
                       suffix: %s"
                      raw))
            else Ok inside
      else if count_char host ':' = 1 then
        match String.rindex_opt host ':' with
        | Some i ->
            let candidate = String.sub host 0 i in
            let port =
              String.sub host (i + 1) (String.length host - i - 1)
            in
            if candidate <> "" && all_ascii_digits port then
              Ok candidate
            else Ok host
        | None -> Ok host
      else Ok host
    in
    match host_result with
    | Error e -> Error e
    | Ok host ->
        let normalized =
          String.lowercase_ascii (trim (Small.trim_end_chars host "."))
        in
        if normalized = "" then
          Error (Invalid_rule "network_rule host cannot be empty")
        else if String.contains normalized '*' then
          Error
            (Invalid_rule
               "network_rule host must be a specific host; \
                wildcards are not allowed")
        else if
          String.exists
            (fun c -> c = ' ' || c = '\t' || c = '\n' || c = '\r')
            normalized
        then
          Error
            (Invalid_rule "network_rule host cannot contain whitespace")
        else Ok normalized

(* ============================================================ *)
(* policy.rs                                                    *)
(* ============================================================ *)

type match_options = { resolve_host_executables : bool }
let match_options_default = { resolve_host_executables = false }

(* MultiMap<String, RuleRef> modelled as association list
   preserving insertion order per program; iter_all order
   is hash order upstream (fingerprints sort, allowed
   prefixes sort+dedup, matches keep candidate order). *)
type policy = {
  rules_by_program : (string * prefix_rule list) list;
  network_rules : network_rule list;
  host_executables_by_name : (string * string list) list;
}

let policy_empty =
  {
    rules_by_program = [];
    network_rules = [];
    host_executables_by_name = [];
  }

let multimap_insert map key value =
  let rec go = function
    | [] -> [ (key, [ value ]) ]
    | (k, values) :: rest ->
        if k = key then (k, values @ [ value ]) :: rest
        else (k, values) :: go rest
  in
  go map

let multimap_get map key =
  match List.assoc_opt key map with Some values -> values | None -> []

let policy_from_parts rules_by_program network_rules host_executables =
  {
    rules_by_program;
    network_rules;
    host_executables_by_name = host_executables;
  }

let policy_new rules_by_program =
  policy_from_parts rules_by_program [] []

(* insensitive_rules index: canonical-matching rules keyed
   by canonical_key(program), rebuilt in from_parts. *)
let policy_insensitive_rules policy =
  List.concat_map
    (fun (program, rules) ->
      List.filter_map
        (fun rule ->
          if rule.rule_pattern.canonical_matching then
            Some (canonical_key program, rule)
          else None)
        rules)
    policy.rules_by_program

(* candidates: exact-program rules first, then canonical
   matches whose program spelling differs. *)
let policy_candidates policy program =
  let exact = multimap_get policy.rules_by_program program in
  let insensitive =
    List.filter_map
      (fun (key, rule) ->
        if key = canonical_key program
           && prefix_rule_program rule <> program
        then Some rule
        else None)
      (policy_insensitive_rules policy)
  in
  exact @ insensitive

let render_pattern_token = function
  | Single value -> value
  | Alts alternatives -> "[" ^ String.concat "|" alternatives ^ "]"

(* get_allowed_prefixes: Allow rules only, alts rendered
   [a|b], sorted + deduped. *)
let policy_allowed_prefixes policy =
  let prefixes =
    List.concat_map
      (fun (_program, rules) ->
        List.filter_map
          (fun rule ->
            if rule.rule_decision <> Allow then None
            else
              Some
                (rule.rule_pattern.pattern_first
                 :: List.map render_pattern_token
                      rule.rule_pattern.pattern_rest))
          rules)
      policy.rules_by_program
  in
  List.sort_uniq compare prefixes

(* add_prefix_rule: empty prefix is InvalidPattern
   "prefix cannot be empty"; canonical_matching false,
   justification None. *)
let policy_add_prefix_rule policy prefix decision =
  match prefix with
  | [] -> Error (Invalid_pattern "prefix cannot be empty")
  | first :: rest ->
      let rule =
        {
          rule_pattern =
            {
              canonical_matching = false;
              pattern_first = first;
              pattern_rest = List.map (fun t -> Single t) rest;
            };
          rule_decision = decision;
          rule_justification = None;
        }
      in
      Ok
        {
          policy with
          rules_by_program =
            multimap_insert policy.rules_by_program first rule;
        }

(* add_network_rule: host normalized first, then blank
   justification rejected. *)
let policy_add_network_rule policy host protocol decision justification =
  match normalize_network_rule_host host with
  | Error e -> Error e
  | Ok host ->
      (match justification with
       | Some raw when trim raw = "" ->
           Error (Invalid_rule "justification cannot be empty")
       | _ ->
           Ok
             {
               policy with
               network_rules =
                 policy.network_rules
                 @ [
                     {
                       network_host = host;
                       network_protocol = protocol;
                       network_decision = decision;
                       network_justification = justification;
                     };
                   ];
             })

let policy_set_host_executable_paths policy name paths =
  {
    policy with
    host_executables_by_name =
      (name, paths)
      :: List.remove_assoc name policy.host_executables_by_name;
  }

(* RequirementsExecPolicy fingerprint: "program:RuleDebug"
   per rule, sorted; equality is fingerprint equality
   (network/host-executable state excluded). *)
let requirements_fingerprint policy =
  let entries =
    List.concat_map
      (fun (program, rules) ->
        List.map
          (fun rule -> program ^ ":" ^ prefix_rule_debug rule)
          rules)
      policy.rules_by_program
  in
  List.sort String.compare entries

let requirements_equal a b =
  requirements_fingerprint a = requirements_fingerprint b

(* merge_overlay: rules appended per program, network
   rules concatenated, host executables overwritten by
   overlay per name. *)
let policy_merge_overlay base overlay =
  let rules =
    List.fold_left
      (fun map (program, rules) ->
        List.fold_left
          (fun map rule -> multimap_insert map program rule)
          map rules)
      base.rules_by_program overlay.rules_by_program
  in
  let host_executables =
    List.fold_left
      (fun map (name, paths) ->
        (name, paths) :: List.remove_assoc name map)
      base.host_executables_by_name overlay.host_executables_by_name
  in
  policy_from_parts rules
    (base.network_rules @ overlay.network_rules)
    host_executables

let upsert_domain entries host =
  List.filter (fun entry -> entry <> host) entries @ [ host ]

(* compiled_network_domains: last Allow/Forbidden per host
   wins, moving the host to the end of its list and
   removing it from the other; Prompt/PromptUser are
   ignored entirely. *)
let policy_compiled_network_domains policy =
  List.fold_left
    (fun (allowed, denied) rule ->
      match rule.network_decision with
      | Allow ->
          ( upsert_domain allowed rule.network_host,
            List.filter (fun e -> e <> rule.network_host) denied )
      | Forbidden ->
          ( List.filter (fun e -> e <> rule.network_host) allowed,
            upsert_domain denied rule.network_host )
      | Prompt | Prompt_user -> (allowed, denied))
    ([], []) policy.network_rules

let is_absolute_program program = starts_with program "/"

(* host_executable_rules: basename lookup key; declared
   paths for the basename gate the exact path; canonical
   rules under a different name keep their own declared
   path gate. *)
let policy_host_executable_rules ~windows policy path =
  match executable_path_lookup_key ~windows path with
  | None -> None
  | Some basename ->
      let gated =
        match List.assoc_opt basename policy.host_executables_by_name with
        | Some paths -> not (List.mem path paths)
        | None -> false
      in
      if gated then None
      else
        let rules = policy_candidates policy basename in
        let rules =
          List.filter
            (fun rule ->
              prefix_rule_program rule = basename
              ||
              match
                List.assoc_opt
                  (executable_lookup_key ~windows
                     (prefix_rule_program rule))
                  policy.host_executables_by_name
              with
              | None -> true
              | Some paths -> List.mem path paths)
            rules
        in
        Some (basename, rules)

(* matches_for_command_with_options: exact rules first;
   only when they match nothing and the option is on,
   host-executable basename rules; only when still empty
   and a fallback exists, one HeuristicsRuleMatch. *)
let policy_matches_for_command ~windows policy cmd fallback options =
  let exact =
    match cmd with
    | [] -> []
    | first :: _ ->
        List.filter_map
          (fun rule -> prefix_rule_matches rule cmd)
          (policy_candidates policy first)
  in
  let matched =
    if exact <> [] then exact
    else if not options.resolve_host_executables then []
    else
      match cmd with
      | [] -> []
      | first :: rest ->
          if not (is_absolute_program first) then []
          else
            (match policy_host_executable_rules ~windows policy first with
             | None -> []
             | Some (basename, rules) ->
                 List.filter_map
                   (fun rule ->
                     Option.map
                       (fun m ->
                         rule_match_with_resolved_program m first)
                       (prefix_rule_matches rule (basename :: rest)))
                   rules)
  in
  match (matched, fallback) with
  | [], Some heuristics ->
      [
        Heuristics_rule_match
          {
            heuristics_command = cmd;
            heuristics_decision = heuristics cmd;
          };
      ]
  | _ -> matched

type evaluation = {
  evaluation_decision : decision;
  matched_rules : rule_match list;
}

(* from_matches: decision is the max; empty is an
   invariant panic upstream.  is_match: any non-heuristics
   match.  Serde: {decision, matchedRules}. *)
let evaluation_from_matches matched_rules =
  match matched_rules with
  | [] ->
      invalid_arg "invariant failed: matched_rules must be non-empty"
  | first :: rest ->
      {
        evaluation_decision =
          List.fold_left
            (fun acc m -> decision_max acc (rule_match_decision m))
            (rule_match_decision first) rest;
        matched_rules;
      }

let evaluation_is_match evaluation =
  List.exists
    (function Heuristics_rule_match _ -> false | _ -> true)
    evaluation.matched_rules

let policy_check ~windows policy cmd heuristics =
  evaluation_from_matches
    (policy_matches_for_command ~windows policy cmd (Some heuristics)
       match_options_default)

let policy_check_multiple ~windows policy commands heuristics options =
  evaluation_from_matches
    (List.concat_map
       (fun cmd ->
         policy_matches_for_command ~windows policy cmd
           (Some heuristics) options)
       commands)

(* can_weaken_fallback + preserves_managed_requirements:
   a snapshot preserves managed requirements when host
   executables are identical, every managed rule is
   present verbatim under its program, no extra
   exact-path (or differently-cased canonical) rule can
   weaken a managed basename fallback without a covering
   rule at least as strict, and every managed network
   denial survives compilation. *)
let policy_contains_prefix_rule policy program rule =
  List.exists (fun candidate -> candidate = rule)
    (multimap_get policy.rules_by_program program)

let can_weaken_fallback exact fallback path_rules =
  if decision_rank exact.rule_decision
     >= decision_rank fallback.rule_decision
  then false
  else
    let exact_pattern = exact.rule_pattern in
    let fallback_pattern = fallback.rule_pattern in
    let length =
      max (List.length exact_pattern.pattern_rest)
        (List.length fallback_pattern.pattern_rest)
    in
    let nth list i =
      if i < List.length list then Some (List.nth list i) else None
    in
    let overlap_at i =
      let source, filter =
        if
          i >= List.length exact_pattern.pattern_rest
          || (i < List.length fallback_pattern.pattern_rest
              && exact_pattern.canonical_matching
              && not fallback_pattern.canonical_matching)
        then (fallback_pattern, exact_pattern)
        else (exact_pattern, fallback_pattern)
      in
      match nth source.pattern_rest i with
      | None -> []
      | Some token ->
          List.filter_map
            (fun arg ->
              let matches =
                match nth filter.pattern_rest i with
                | None -> true
                | Some filter_token ->
                    List.exists
                      (fun alt ->
                        pattern_tokens_equal filter alt arg)
                      (pattern_token_alternatives filter_token)
              in
              if matches then Some (arg, source.canonical_matching)
              else None)
            (pattern_token_alternatives token)
    in
    let any_empty_overlap =
      List.exists
        (fun i -> overlap_at i = [])
        (List.init length (fun i -> i))
    in
    if any_empty_overlap then false
    else
      not
        (List.exists
           (fun rule ->
             decision_rank rule.rule_decision
             >= decision_rank fallback.rule_decision
             && ((not exact_pattern.canonical_matching)
                 || rule.rule_pattern.canonical_matching)
             && List.length rule.rule_pattern.pattern_rest <= length
             && List.for_all
                  (fun (i, token) ->
                    List.for_all
                      (fun (arg, insensitive) ->
                        let needs_fold =
                          insensitive
                          && (not
                                (String.for_all
                                   (fun c -> Char.code c < 0x80)
                                   arg)
                              || String.exists
                                   (fun c ->
                                     (c >= 'a' && c <= 'z')
                                     || (c >= 'A' && c <= 'Z'))
                                   arg)
                        in
                        ((not needs_fold)
                         || rule.rule_pattern.canonical_matching)
                        && List.exists
                             (fun alt ->
                               pattern_tokens_equal rule.rule_pattern
                                 alt arg)
                             (pattern_token_alternatives token))
                      (overlap_at i))
                  (List.mapi
                     (fun i token -> (i, token))
                     rule.rule_pattern.pattern_rest))
           path_rules)

let policy_preserves_managed_requirements ~windows policy managed =
  if policy.host_executables_by_name
     <> managed.host_executables_by_name
  then false
  else if
    List.exists
      (fun (program, rules) ->
        List.exists
          (fun rule ->
            not (policy_contains_prefix_rule policy program rule))
          rules)
      managed.rules_by_program
  then false
  else
    let weakened =
      List.exists
        (fun (program, rules) ->
          if not (is_absolute_program program) then false
          else
            let canonical_shadow =
              List.exists
                (fun rule -> rule.rule_pattern.canonical_matching)
                rules
              &&
              match executable_path_lookup_key ~windows program with
              | None -> false
              | Some name ->
                  List.exists
                    (fun (managed_program, fallbacks) ->
                      canonical_key managed_program = canonical_key name
                      && List.exists
                           (fun rule ->
                             rule.rule_pattern.canonical_matching
                             && not
                                  (policy_contains_prefix_rule managed
                                     (prefix_rule_program rule) rule)
                             && List.exists
                                  (fun fallback ->
                                    can_weaken_fallback rule fallback
                                      rules)
                                  fallbacks)
                           rules)
                    managed.rules_by_program
            in
            let exact_shadow =
              match
                policy_host_executable_rules ~windows managed program
              with
              | None -> false
              | Some (_basename, fallback_rules) ->
                  List.exists
                    (fun rule ->
                      not
                        (policy_contains_prefix_rule managed program
                           rule)
                      && List.exists
                           (fun fallback ->
                             can_weaken_fallback rule fallback rules)
                           fallback_rules)
                    rules
            in
            canonical_shadow || exact_shadow)
        policy.rules_by_program
    in
    if weakened then false
    else
      let _allowed, required_denials =
        policy_compiled_network_domains managed
      in
      let _allowed, snapshot_denials =
        policy_compiled_network_domains policy
      in
      List.for_all
        (fun host -> List.mem host snapshot_denials)
        required_denials

(* validate_match_examples / validate_not_match_examples:
   host-executable resolution ON, no heuristics fallback;
   example rendering is shlex try_join, falling back to
   "unable to render example" (NUL token). *)
let render_example example =
  let quoted = List.map Snapshot.shlex_try_quote example in
  if List.exists Option.is_none quoted then
    "unable to render example"
  else
    String.concat " " (List.filter_map (fun x -> x) quoted)

let validate_match_examples ~windows policy rules matches =
  let options = { resolve_host_executables = true } in
  let unmatched =
    List.filter_map
      (fun example ->
        if
          policy_matches_for_command ~windows policy example None
            options
          = []
        then Some (render_example example)
        else None)
      matches
  in
  if unmatched = [] then Ok ()
  else
    Error
      (Example_did_not_match
         {
           rules_debug = List.map prefix_rule_debug rules;
           examples = unmatched;
           location = None;
         })

let validate_not_match_examples ~windows policy _rules not_matches =
  let options = { resolve_host_executables = true } in
  let rec go = function
    | [] -> Ok ()
    | example :: rest -> (
        match
          policy_matches_for_command ~windows policy example None
            options
        with
        | [] -> go rest
        | _first :: _ ->
            (* upstream renders the first RuleMatch Debug *)
            Error
              (Example_did_match
                 {
                   rule_debug =
                     (match
                        policy_matches_for_command ~windows policy
                          example None options
                      with
                      | Prefix_rule_match
                          {
                            matched_prefix;
                            match_decision;
                            resolved_program;
                            justification;
                          } :: _ ->
                          Printf.sprintf
                            "PrefixRuleMatch { matched_prefix: %s, \
                             decision: %s, resolved_program: %s, \
                             justification: %s }"
                            (debug_string_list matched_prefix)
                            (decision_debug_name match_decision)
                            (match resolved_program with
                             | None -> "None"
                             | Some p -> Printf.sprintf "Some(%S)" p)
                            (match justification with
                             | None -> "None"
                             | Some j -> Printf.sprintf "Some(%S)" j)
                      | _ -> "HeuristicsRuleMatch");
                   example = render_example example;
                   location = None;
                 }))
  in
  go not_matches

(* ============================================================ *)
(* execpolicy error.rs + parser.rs builtins                     *)
(* ============================================================ *)

type execpolicy_error =
  | Starlark_error of string * error_location option
  | Rule_error of rule_error

let execpolicy_error_display = function
  | Starlark_error (message, _) -> "starlark error: " ^ message
  | Rule_error error -> rule_error_display error

let execpolicy_error_location = function
  | Starlark_error (_, location) -> location
  | Rule_error error -> rule_error_location error

(* FileSpan resolve: zero-based begin/end become one-based
   line/column; path is the span filename. *)
let error_location_from_span filename (begin_line, begin_col)
    (end_line, end_col) =
  {
    location_path = filename;
    location_range =
      {
        range_start =
          { pos_line = begin_line + 1; pos_column = begin_col + 1 };
        range_end =
          { pos_line = end_line + 1; pos_column = end_col + 1 };
      };
  }

(* Starlark value at the builtin boundary. *)
type starlark_value =
  | Star_string of string
  | Star_list of starlark_value list
  | Star_other of string (* get_type() name *)

let starlark_type_name = function
  | Star_string _ -> "string"
  | Star_list _ -> "list"
  | Star_other name -> name

(* parse_pattern_token: string -> Single; list of strings
   -> [] error, [one] collapses to Single, else Alts;
   other types error with the type name. *)
let parse_pattern_token value =
  match value with
  | Star_string s -> Ok (Single s)
  | Star_list items ->
      let rec collect acc = function
        | [] -> Ok (List.rev acc)
        | Star_string s :: rest -> collect (s :: acc) rest
        | other :: _ ->
            Error
              (Invalid_pattern
                 (Printf.sprintf
                    "pattern alternative must be a string (got %s)"
                    (starlark_type_name other)))
      in
      (match collect [] items with
       | Error e -> Error e
       | Ok [] ->
           Error
             (Invalid_pattern "pattern alternatives cannot be empty")
       | Ok [ single ] -> Ok (Single single)
       | Ok tokens -> Ok (Alts tokens))
  | other ->
      Error
        (Invalid_pattern
           (Printf.sprintf
              "pattern element must be a string or list of strings \
               (got %s)"
              (starlark_type_name other)))

let parse_pattern values =
  let rec collect acc = function
    | [] -> Ok (List.rev acc)
    | value :: rest -> (
        match parse_pattern_token value with
        | Ok token -> collect (token :: acc) rest
        | Error e -> Error e)
  in
  match collect [] values with
  | Error e -> Error e
  | Ok [] -> Error (Invalid_pattern "pattern cannot be empty")
  | Ok tokens -> Ok tokens

(* parse_example: string via shlex split (invalid shell
   syntax / empty string errors), list of strings (empty
   list error), else type error. *)
let parse_example value =
  match value with
  | Star_string raw -> (
      match Snapshot.shlex_split raw with
      | None ->
          Error
            (Invalid_example "example string has invalid shell syntax")
      | Some [] ->
          Error (Invalid_example "example cannot be an empty string")
      | Some tokens -> Ok tokens)
  | Star_list items ->
      let rec collect acc = function
        | [] -> Ok (List.rev acc)
        | Star_string s :: rest -> collect (s :: acc) rest
        | other :: _ ->
            Error
              (Invalid_example
                 (Printf.sprintf
                    "example tokens must be strings (got %s)"
                    (starlark_type_name other)))
      in
      (match collect [] items with
       | Error e -> Error e
       | Ok [] ->
           Error (Invalid_example "example cannot be an empty list")
       | Ok tokens -> Ok tokens)
  | other ->
      Error
        (Invalid_example
           (Printf.sprintf
              "example must be a string or list of strings (got %s)"
              (starlark_type_name other)))

let parse_examples values =
  let rec collect acc = function
    | [] -> Ok (List.rev acc)
    | value :: rest -> (
        match parse_example value with
        | Ok example -> collect (example :: acc) rest
        | Error e -> Error e)
  in
  collect [] values

let validate_justification = function
  | Some raw when trim raw = "" ->
      Error (Invalid_rule "justification cannot be empty")
  | other -> Ok other

(* prefix_rule builtin: decision defaults Allow;
   justification validated BEFORE pattern parsing;
   pattern, match, not_match parsed in that order;
   first-token alternatives fan out into one rule each
   sharing rest/decision/justification; example
   validation is deferred until the whole file parses
   (pending list, validated from the count at parse
   start, not_match before match). *)
type pending_validation = {
  pending_rules : prefix_rule list;
  pending_matches : string list list;
  pending_not_matches : string list list;
  pending_location : error_location option;
}

type policy_builder = {
  builder_rules : (string * prefix_rule list) list;
  builder_network_rules : network_rule list;
  builder_host_executables : (string * string list) list;
  builder_pending : pending_validation list;
}

let policy_builder_new =
  {
    builder_rules = [];
    builder_network_rules = [];
    builder_host_executables = [];
    builder_pending = [];
  }

let builder_add_rule builder rule =
  {
    builder with
    builder_rules =
      multimap_insert builder.builder_rules
        (prefix_rule_program rule) rule;
  }

let builtin_prefix_rule builder ~pattern ~decision ~matches
    ~not_matches ~justification ~canonical_matching ~location =
  let decision_result =
    match decision with
    | Some raw -> decision_parse raw
    | None -> Ok Allow
  in
  match decision_result with
  | Error e -> Error e
  | Ok decision -> (
      match validate_justification justification with
      | Error e -> Error e
      | Ok justification -> (
          match parse_pattern pattern with
          | Error e -> Error e
          | Ok pattern_tokens -> (
              let matches_result =
                match matches with
                | None -> Ok []
                | Some values -> parse_examples values
              in
              match matches_result with
              | Error e -> Error e
              | Ok matches -> (
                  let not_matches_result =
                    match not_matches with
                    | None -> Ok []
                    | Some values -> parse_examples values
                  in
                  match not_matches_result with
                  | Error e -> Error e
                  | Ok not_matches -> (
                      match pattern_tokens with
                      | [] ->
                          Error
                            (Invalid_pattern "pattern cannot be empty")
                      | first_token :: rest ->
                          let rules =
                            List.map
                              (fun head ->
                                {
                                  rule_pattern =
                                    {
                                      canonical_matching =
                                        Option.value
                                          canonical_matching
                                          ~default:false;
                                      pattern_first = head;
                                      pattern_rest = rest;
                                    };
                                  rule_decision = decision;
                                  rule_justification = justification;
                                })
                              (pattern_token_alternatives first_token)
                          in
                          let builder =
                            {
                              builder with
                              builder_pending =
                                builder.builder_pending
                                @ [
                                    {
                                      pending_rules = rules;
                                      pending_matches = matches;
                                      pending_not_matches =
                                        not_matches;
                                      pending_location = location;
                                    };
                                  ];
                            }
                          in
                          Ok
                            (List.fold_left builder_add_rule builder
                               rules))))))

(* network_rule builtin: protocol parsed first, decision
   second ("deny" maps to Forbidden here only),
   justification third, host normalization last. *)
let parse_network_rule_decision raw =
  if raw = "deny" then Ok Forbidden else decision_parse raw

let builtin_network_rule builder ~host ~protocol ~decision
    ~justification =
  match network_protocol_parse protocol with
  | Error e -> Error e
  | Ok protocol -> (
      match parse_network_rule_decision decision with
      | Error e -> Error e
      | Ok decision -> (
          match validate_justification justification with
          | Error e -> Error e
          | Ok justification -> (
              match normalize_network_rule_host host with
              | Error e -> Error e
              | Ok host ->
                  Ok
                    {
                      builder with
                      builder_network_rules =
                        builder.builder_network_rules
                        @ [
                            {
                              network_host = host;
                              network_protocol = protocol;
                              network_decision = decision;
                              network_justification = justification;
                            };
                          ];
                    })))

(* host_executable builtin: bare-name validation, each
   path must be a string, absolute, and its basename
   lookup key must equal the name lookup key; duplicates
   removed keeping first occurrence; stored under the
   lookup key, replacing any earlier declaration. *)
let validate_host_executable_name name =
  if name = "" then
    Error (Invalid_rule "host_executable name cannot be empty")
  else if String.contains name '/' || name = "." || name = ".." then
    Error
      (Invalid_rule
         (Printf.sprintf
            "host_executable name must be a bare executable name \
             (got %s)"
            name))
  else Ok ()

let builtin_host_executable ~windows builder ~name ~paths =
  match validate_host_executable_name name with
  | Error e -> Error e
  | Ok () ->
      let rec collect acc = function
        | [] -> Ok (List.rev acc)
        | Star_string raw :: rest ->
            if not (is_absolute_program raw) then
              Error
                (Invalid_rule
                   (Printf.sprintf
                      "host_executable paths must be absolute (got %s)"
                      raw))
            else
              (match executable_path_lookup_key ~windows raw with
               | Some path_name
                 when path_name
                      = executable_lookup_key ~windows name ->
                   if List.mem raw acc then collect acc rest
                   else collect (raw :: acc) rest
               | _ ->
                   Error
                     (Invalid_rule
                        (Printf.sprintf
                           "host_executable path `%s` must have \
                            basename `%s`"
                           raw name)))
        | other :: _ ->
            Error
              (Invalid_rule
                 (Printf.sprintf
                    "host_executable paths must be strings (got %s)"
                    (starlark_type_name other)))
      in
      (match collect [] paths with
       | Error e -> Error e
       | Ok parsed ->
           Ok
             {
               builder with
               builder_host_executables =
                 (executable_lookup_key ~windows name, parsed)
                 :: List.remove_assoc
                      (executable_lookup_key ~windows name)
                      builder.builder_host_executables;
             })

(* validate_pending_examples_from: each pending entry is
   validated against a policy of ONLY its own rules (plus
   current host executables), not_match first, location
   attached to example errors. *)
let builder_validate_pending_from ~windows builder start =
  let pending =
    List.filteri (fun i _ -> i >= start) builder.builder_pending
  in
  let rec go = function
    | [] -> Ok ()
    | validation :: rest ->
        let rules_by_program =
          List.fold_left
            (fun map rule ->
              multimap_insert map (prefix_rule_program rule) rule)
            [] validation.pending_rules
        in
        let policy =
          policy_from_parts rules_by_program []
            builder.builder_host_executables
        in
        let attach error =
          match validation.pending_location with
          | Some location -> rule_error_with_location error location
          | None -> error
        in
        (match
           validate_not_match_examples ~windows policy
             validation.pending_rules validation.pending_not_matches
         with
         | Error e -> Error (attach e)
         | Ok () -> (
             match
               validate_match_examples ~windows policy
                 validation.pending_rules validation.pending_matches
             with
             | Error e -> Error (attach e)
             | Ok () -> go rest))
  in
  go pending

let builder_build builder =
  policy_from_parts builder.builder_rules builder.builder_network_rules
    builder.builder_host_executables

(* PolicyParser::parse: Extended dialect + f-strings,
   standard globals + policy builtins, temp heap module,
   builder in Evaluator.extra; pending validations from
   this file run after evaluation, before returning.
   Starlark errors keep their span location. *)
let policy_parser_dialect = "Extended+f_strings"
let policy_parser_globals = "standard+policy_builtins"

(* ============================================================ *)
(* amend.rs: append rule lines under advisory lock              *)
(* ============================================================ *)

type amend_error =
  | Amend_empty_prefix
  | Amend_invalid_network_rule of string
  | Amend_missing_parent of string
  | Amend_create_policy_dir of string * string
  | Amend_serialize_prefix of string
  | Amend_serialize_network_rule of string
  | Amend_open_policy_file of string * string
  | Amend_write_policy_file of string * string
  | Amend_lock_policy_file of string * string
  | Amend_seek_policy_file of string * string
  | Amend_read_policy_file of string * string
  | Amend_policy_metadata of string * string

let amend_error_display = function
  | Amend_empty_prefix -> "prefix rule requires at least one token"
  | Amend_invalid_network_rule message ->
      "invalid network rule: " ^ message
  | Amend_missing_parent path ->
      "policy path has no parent: " ^ path
  | Amend_create_policy_dir (dir, source) ->
      Printf.sprintf "failed to create policy directory %s: %s" dir
        source
  | Amend_serialize_prefix source ->
      "failed to format prefix tokens: " ^ source
  | Amend_serialize_network_rule source ->
      "failed to serialize network rule field: " ^ source
  | Amend_open_policy_file (path, source) ->
      Printf.sprintf "failed to open policy file %s: %s" path source
  | Amend_write_policy_file (path, source) ->
      Printf.sprintf "failed to write to policy file %s: %s" path
        source
  | Amend_lock_policy_file (path, source) ->
      Printf.sprintf "failed to lock policy file %s: %s" path source
  | Amend_seek_policy_file (path, source) ->
      Printf.sprintf "failed to seek policy file %s: %s" path source
  | Amend_read_policy_file (path, source) ->
      Printf.sprintf "failed to read policy file %s: %s" path source
  | Amend_policy_metadata (path, source) ->
      Printf.sprintf "failed to read metadata for policy file %s: %s"
        path source

let json_string value = Json.to_string (Json.String value)

(* blocking_append_allow_prefix_rule line shape:
   prefix_rule(pattern=["a", "b"], decision="allow") *)
let amend_allow_prefix_line prefix =
  match prefix with
  | [] -> Error Amend_empty_prefix
  | _ ->
      let tokens = List.map json_string prefix in
      Ok
        (Printf.sprintf "prefix_rule(pattern=[%s], decision=\"allow\")"
           (String.concat ", " tokens))

(* blocking_append_network_rule: host normalized,
   justification non-blank, Forbidden renders "deny",
   PromptUser rejected with pinned wording; args in
   host/protocol/decision[/justification] order. *)
let amend_network_rule_line host protocol decision justification =
  match normalize_network_rule_host host with
  | Error e ->
      Error (Amend_invalid_network_rule (rule_error_display e))
  | Ok host -> (
      match justification with
      | Some raw when trim raw = "" ->
          Error
            (Amend_invalid_network_rule
               "justification cannot be empty")
      | _ -> (
          match decision with
          | Prompt_user ->
              Error
                (Amend_invalid_network_rule
                   "prompt-user is only supported in managed command \
                    rules")
          | Allow | Prompt | Forbidden ->
              let decision_text =
                match decision with
                | Allow -> "allow"
                | Prompt -> "prompt"
                | Forbidden -> "deny"
                | Prompt_user -> assert false
              in
              let args =
                [
                  "host=" ^ json_string host;
                  "protocol="
                  ^ json_string
                      (network_protocol_policy_string protocol);
                  "decision=" ^ json_string decision_text;
                ]
              in
              let args =
                match justification with
                | None -> args
                | Some text ->
                    args @ [ "justification=" ^ json_string text ]
              in
              Ok ("network_rule(" ^ String.concat ", " args ^ ")")))

(* append_rule_line: parent must exist as a path
   component; create_dir (single level, AlreadyExists
   ok); then locked append. *)
let policy_path_parent path =
  match String.rindex_opt path '/' with
  | None -> None
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub path 0 i)

(* append_locked_line over existing contents: exact line
   already present (lines() comparison) -> no-op; missing
   trailing newline is inserted first; line + "\n"
   appended.  Returns new contents or None for no-op. *)
let append_locked_line_contents contents line =
  (* Rust lines() also strips a trailing \r per line. *)
  let lines =
    String.split_on_char '\n' contents
    |> List.map (fun existing ->
           if ends_with existing "\r" then
             String.sub existing 0 (String.length existing - 1)
           else existing)
  in
  if List.exists (fun existing -> existing = line) lines then None
  else
    let prefix =
      if contents <> "" && not (ends_with contents "\n") then "\n"
      else ""
    in
    Some (contents ^ prefix ^ line ^ "\n")

let amend_append_steps =
  [
    "create_dir_parent";
    "open_create_read_append";
    "lock_exclusive";
    "seek_start";
    "read_to_string";
    "dedupe_exact_line";
    "write_newline_if_needed";
    "write_line_newline";
  ]

(* ============================================================ *)
(* sandbox_migration.rs                                         *)
(* ============================================================ *)

let migration_marker_filename = ".sandbox_migration"
let migration_marker_contents = "v1\n"

(* should_remove_rule: exact single-line shape
   prefix_rule(pattern=<json string list>, decision="allow")
   with optional \r before \n; prefix ASCII-lowercased
   token-wise compared to the banned set (also
   lowercased).  Anything else is kept. *)
let should_remove_rule line banned_prefixes =
  let line =
    if ends_with line "\n" then
      String.sub line 0 (String.length line - 1)
    else line
  in
  let line =
    if ends_with line "\r" then
      String.sub line 0 (String.length line - 1)
    else line
  in
  let prefix = "prefix_rule(pattern=" in
  let suffix = ", decision=\"allow\")" in
  if
    not
      (starts_with line prefix && ends_with line suffix
       && String.length line
          >= String.length prefix + String.length suffix)
  then false
  else
    let pattern =
      String.sub line (String.length prefix)
        (String.length line - String.length prefix
         - String.length suffix)
    in
    match Json.of_string pattern with
    | Ok (Json.Array items) ->
        let tokens =
          List.map
            (function Json.String s -> Some s | _ -> None)
            items
        in
        if List.exists Option.is_none tokens then false
        else
          let lowered =
            List.map
              (fun token ->
                String.lowercase_ascii (Option.get token))
              tokens
          in
          List.mem lowered banned_prefixes
    | _ -> false

let strip_banned_allow_rules contents banned_prefixes =
  let banned =
    List.map (List.map String.lowercase_ascii) banned_prefixes
  in
  (* split_inclusive('\n') keeps line endings. *)
  let rec split_inclusive s =
    match String.index_opt s '\n' with
    | None -> if s = "" then [] else [ s ]
    | Some i ->
        String.sub s 0 (i + 1)
        :: split_inclusive
             (String.sub s (i + 1) (String.length s - i - 1))
  in
  String.concat ""
    (List.filter
       (fun line -> not (should_remove_rule line banned))
       (split_inclusive contents))

(* prefix_rule_migration: marker exists -> done; clean
   (missing policy file is fine, unchanged file is not
   rewritten, rewrite re-reads under the open handle
   then seek/write/set_len); marker written atomically
   via temp file + persist_noclobber, AlreadyExists ok,
   contents "v1\n", codex_home created first. *)
let migration_steps =
  [
    "try_exists_marker";
    "clean_rules_file";
    "create_dir_all_codex_home";
    "write_marker_temp_persist_noclobber";
  ]

(* ============================================================ *)
(* execpolicycheck.rs + main.rs                                 *)
(* ============================================================ *)

let execpolicy_cli_name = "codex-execpolicy"
let execpolicy_cli_subcommands = [ "check" ]

type exec_policy_check_command = {
  check_rules : string list; (* -r/--rules, required, repeatable *)
  check_pretty : bool; (* --pretty *)
  check_resolve_host_executables : bool;
  check_command : string list;
    (* trailing var arg, hyphen values allowed, required *)
}

(* load_policies: one parser accumulates all files in
   order; read/parse failures carry context wordings. *)
let load_policies_error ~phase path message =
  Printf.sprintf "failed to %s policy at %s: %s" phase path message

(* Output: {matchedRules, decision?} camelCase, decision
   skipped when no matches; pretty = 2-space indent.
   No heuristics fallback in check mode. *)
let format_matches_json matched_rules pretty =
  let decision =
    match matched_rules with
    | [] -> None
    | first :: rest ->
        Some
          (List.fold_left
             (fun acc m -> decision_max acc (rule_match_decision m))
             (rule_match_decision first) rest)
  in
  let fields =
    [
      ( "matchedRules",
        Json.Array (List.map rule_match_to_json matched_rules) );
    ]
  in
  let fields =
    match decision with
    | None -> fields
    | Some decision ->
        fields
        @ [ ("decision", Json.String (decision_serde_name decision)) ]
  in
  let value = Json.Object fields in
  if pretty then
    (* serde_json to_string_pretty: 2-space indent; exact
       layout via a small renderer over Codex_json. *)
    let rec render indent = function
      | Json.Object [] -> "{}"
      | Json.Object fields ->
          let inner =
            List.map
              (fun (name, value) ->
                indent ^ "  " ^ json_string name ^ ": "
                ^ render (indent ^ "  ") value)
              fields
          in
          "{\n" ^ String.concat ",\n" inner ^ "\n" ^ indent ^ "}"
      | Json.Array [] -> "[]"
      | Json.Array items ->
          let inner =
            List.map
              (fun item -> indent ^ "  " ^ render (indent ^ "  ") item)
              items
          in
          "[\n" ^ String.concat ",\n" inner ^ "\n" ^ indent ^ "]"
      | other -> Json.to_string other
    in
    render "" value
  else Json.to_string value

let exec_policy_check_run ~windows policy command =
  let matched =
    policy_matches_for_command ~windows policy command.check_command
      None
      { resolve_host_executables =
          command.check_resolve_host_executables }
  in
  format_matches_json matched command.check_pretty ^ "\n"
