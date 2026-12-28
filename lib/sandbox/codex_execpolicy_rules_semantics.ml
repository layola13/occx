(* Completeness deepening round 46 (sandbox), execpolicy-rules
   half: see codex_seatbelt_terminal_semantics.ml for the round
   census, constraint probes and production deviations fixed
   (candidates order, file_name semantics, Debug renderings,
   host-executable retain filter, Unicode whitespace).
   platform_verified = false; no platform arms.  Approximations:
   paths are plain strings, canonical_key delegates to the
   verified Codex_execpolicy table implementation, the policy
   projection is Codex_execpolicy.policy.  ococ overlap
   registered only: no ococ execpolicy code. *)

let platform_verified = false
let deepened_count = 55

module E = Codex_execpolicy

let is_absolute path = String.length path > 0 && path.[0] = '/'

(* ================= execpolicy-rules ================= *)

type decision = E.decision =
  | Allow
  | Prompt
  | Prompt_user
  | Forbidden

let decision_rank = E.decision_rank

(* Decision::parse: prompt-user is serde-only, not parseable. *)
let decision_parse raw =
  match raw with
  | "allow" -> Ok Allow
  | "prompt" -> Ok Prompt
  | "forbidden" -> Ok Forbidden
  | other -> Error (E.Invalid_decision other)

(* serde rename_all = camelCase with prompt-user rename. *)
let decision_serialize = function
  | Allow -> "allow"
  | Prompt -> "prompt"
  | Prompt_user -> "prompt-user"
  | Forbidden -> "forbidden"

let decision_deserialize raw =
  match raw with
  | "allow" -> Ok Allow
  | "prompt" -> Ok Prompt
  | "prompt-user" -> Ok Prompt_user
  | "forbidden" -> Ok Forbidden
  | other -> Error ("unknown variant `" ^ other ^ "`")

(* Rust Debug for String: quoted with escapes, control
   characters as unicode escapes. *)
let debug_string text =
  let buf = Buffer.create (String.length text + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\x00' -> Buffer.add_string buf "\\0"
      | c when Char.code c < 0x20 || Char.code c = 0x7f ->
          Buffer.add_string buf
            (Printf.sprintf "\\u{%x}" (Char.code c))
      | c -> Buffer.add_char buf c)
    text;
  Buffer.add_char buf '"';
  Buffer.contents buf

let debug_string_list items =
  "[" ^ String.concat ", " (List.map debug_string items) ^ "]"

let decision_debug = function
  | Allow -> "Allow"
  | Prompt -> "Prompt"
  | Prompt_user -> "PromptUser"
  | Forbidden -> "Forbidden"

(* Error Display (thiserror) + with_location/location: only the
   example errors carry a location, and only when unset. *)
let error_display = function
  | E.Invalid_decision s -> "invalid decision: " ^ s
  | E.Invalid_pattern s -> "invalid pattern element: " ^ s
  | E.Invalid_example s -> "invalid example: " ^ s
  | E.Invalid_rule s -> "invalid rule: " ^ s
  | E.Example_did_not_match { rules; examples; _ } ->
      Printf.sprintf
        "expected every example to match at least one rule. rules: %s; \
         unmatched examples: %s"
        (debug_string_list rules) (debug_string_list examples)
  | E.Example_did_match { rule; example; _ } ->
      Printf.sprintf "expected example to not match rule `%s`: %s" rule
        example

let error_with_location err location =
  match err with
  | E.Example_did_not_match ({ location = None; _ } as r) ->
      E.Example_did_not_match { r with location = Some location }
  | E.Example_did_match ({ location = None; _ } as r) ->
      E.Example_did_match { r with location = Some location }
  | other -> other

let error_location = function
  | E.Example_did_not_match { location; _ } -> location
  | E.Example_did_match { location; _ } -> location
  | _ -> None

(* executable_name.rs: Windows folds ASCII case and ignores a
   recognized executable suffix; other platforms are identity. *)
let windows_executable_suffixes = [ ".exe"; ".cmd"; ".bat"; ".com" ]

let executable_lookup_key_windows raw =
  let raw = String.lowercase_ascii raw in
  match
    List.find_opt
      (fun suffix ->
        String.length raw >= String.length suffix
        && String.sub raw
             (String.length raw - String.length suffix)
             (String.length suffix)
           = suffix)
      windows_executable_suffixes
  with
  | Some suffix ->
      String.sub raw 0 (String.length raw - String.length suffix)
  | None -> raw

let executable_lookup_key ~windows raw =
  if windows then executable_lookup_key_windows raw else raw

(* Path::file_name: trailing separators are ignored; root, ".",
   and ".." have no file name. *)
let path_file_name path =
  let trimmed =
    let rec strip s =
      if String.length s > 1 && s.[String.length s - 1] = '/' then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip path
  in
  if trimmed = "" || trimmed = "/" || trimmed = "." || trimmed = ".." then
    None
  else
    let name =
      match String.rindex_opt trimmed '/' with
      | Some i ->
          String.sub trimmed (i + 1) (String.length trimmed - i - 1)
      | None -> trimmed
    in
    if name = "" || name = "." || name = ".." then None else Some name

let executable_path_lookup_key ~windows path =
  Option.map (executable_lookup_key ~windows) (path_file_name path)

(* rule.rs canonical_key: NFD + full case folding + NFD,
   delegated to the verified table implementation. *)
let canonical_key token = E.canonical_key token

type pattern_token = E.pattern_token = Single of string | Alts of string list

let pattern_token_alternatives = function
  | Single expected -> [ expected ]
  | Alts alternatives -> alternatives

let pattern_token_debug = function
  | Single value -> Printf.sprintf "Single(%s)" (debug_string value)
  | Alts alternatives ->
      Printf.sprintf "Alts(%s)" (debug_string_list alternatives)

type prefix_pattern = E.prefix_pattern = {
  canonical_matching : bool;
  first : string;
  rest : pattern_token list;
}

let tokens_equal pattern a b =
  if pattern.canonical_matching then canonical_key a = canonical_key b
  else a = b

let matches_prefix pattern cmd =
  let pattern_length = List.length pattern.rest + 1 in
  if List.length cmd < pattern_length then None
  else
    match cmd with
    | [] -> None
    | first :: _ ->
        if not (tokens_equal pattern first pattern.first) then None
        else
          let cmd_rest =
            List.filteri (fun i _ -> i >= 1 && i < pattern_length) cmd
          in
          if
            List.for_all2
              (fun token cmd_token ->
                List.exists
                  (fun alt -> tokens_equal pattern alt cmd_token)
                  (pattern_token_alternatives token))
              pattern.rest cmd_rest
          then Some (List.filteri (fun i _ -> i < pattern_length) cmd)
          else None

type rule_match = E.rule_match =
  | Prefix_rule_match of {
      matched_prefix : string list;
      decision : decision;
      resolved_program : string option;
      justification : string option;
    }
  | Heuristics_rule_match of { command : string list; decision : decision }

let rule_match_decision = function
  | Prefix_rule_match { decision; _ } -> decision
  | Heuristics_rule_match { decision; _ } -> decision

let rule_match_with_resolved_program m resolved_program =
  match m with
  | Prefix_rule_match r ->
      Prefix_rule_match { r with resolved_program = Some resolved_program }
  | other -> other

(* Derived Debug for RuleMatch / PrefixRule. *)
let rule_match_debug = function
  | Prefix_rule_match { matched_prefix; decision; resolved_program;
                        justification } ->
      Printf.sprintf
        "PrefixRuleMatch { matched_prefix: %s, decision: %s, \
         resolved_program: %s, justification: %s }"
        (debug_string_list matched_prefix)
        (decision_debug decision)
        (match resolved_program with
         | None -> "None"
         | Some path -> "Some(" ^ debug_string path ^ ")")
        (match justification with
         | None -> "None"
         | Some text -> "Some(" ^ debug_string text ^ ")")
  | Heuristics_rule_match { command; decision } ->
      Printf.sprintf "HeuristicsRuleMatch { command: %s, decision: %s }"
        (debug_string_list command) (decision_debug decision)

type prefix_rule = E.prefix_rule = {
  pattern : prefix_pattern;
  decision : decision;
  justification : string option;
}

let prefix_rule_debug (rule : prefix_rule) =
  Printf.sprintf
    "PrefixRule { pattern: PrefixPattern { canonical_matching: %b, \
     first: %s, rest: [%s] }, decision: %s, justification: %s }"
    rule.pattern.canonical_matching
    (debug_string rule.pattern.first)
    (String.concat ", " (List.map pattern_token_debug rule.pattern.rest))
    (decision_debug rule.decision)
    (match rule.justification with
     | None -> "None"
     | Some text -> "Some(" ^ debug_string text ^ ")")

type network_rule_protocol = E.network_rule_protocol =
  | Http
  | Https
  | Socks5_tcp
  | Socks5_udp

let network_rule_protocol_parse raw =
  match raw with
  | "http" -> Ok Http
  | "https" | "https_connect" | "http-connect" -> Ok Https
  | "socks5_tcp" -> Ok Socks5_tcp
  | "socks5_udp" -> Ok Socks5_udp
  | other ->
      Error
        (E.Invalid_rule
           (Printf.sprintf
              "network_rule protocol must be one of http, https, \
               socks5_tcp, socks5_udp (got %s)"
              other))

let network_rule_protocol_as_policy_string = function
  | Http -> "http"
  | Https -> "https"
  | Socks5_tcp -> "socks5_tcp"
  | Socks5_udp -> "socks5_udp"

(* Unicode White_Space (char::is_whitespace / str::trim). *)
let unicode_whitespace_prefix_len s i =
  let n = String.length s in
  if i >= n then 0
  else
    match s.[i] with
    | ' ' | '\t' | '\n' | '\x0b' | '\x0c' | '\r' -> 1
    | '\xc2' when i + 1 < n && s.[i + 1] = '\x85' -> 2 (* U+0085 *)
    | '\xc2' when i + 1 < n && s.[i + 1] = '\xa0' -> 2 (* U+00A0 *)
    | '\xe1' when i + 2 < n && s.[i + 1] = '\x9a' && s.[i + 2] = '\x80' ->
        3 (* U+1680 *)
    | '\xe2'
      when i + 2 < n && s.[i + 1] = '\x80'
           && ((s.[i + 2] >= '\x80' && s.[i + 2] <= '\x8a')
              || s.[i + 2] = '\xa8' || s.[i + 2] = '\xa9'
              || s.[i + 2] = '\xaf') ->
        3 (* U+2000..U+200A, U+2028, U+2029, U+202F *)
    | '\xe2' when i + 2 < n && s.[i + 1] = '\x81' && s.[i + 2] = '\x9f' ->
        3 (* U+205F *)
    | '\xe3' when i + 2 < n && s.[i + 1] = '\x80' && s.[i + 2] = '\x80' ->
        3 (* U+3000 *)
    | _ -> 0

let trim_unicode s =
  let n = String.length s in
  let i = ref 0 in
  let rec skip_prefix () =
    let len = unicode_whitespace_prefix_len s !i in
    if len > 0 then begin
      i := !i + len;
      skip_prefix ()
    end
  in
  skip_prefix ();
  let j = ref n in
  let rec skip_suffix () =
    let rec try_len len =
      if len = 0 then 0
      else if
        !j - len >= !i && unicode_whitespace_prefix_len s (!j - len) = len
      then len
      else try_len (len - 1)
    in
    let len = try_len 3 in
    if len > 0 then begin
      j := !j - len;
      skip_suffix ()
    end
  in
  skip_suffix ();
  if !j <= !i then "" else String.sub s !i (!j - !i)

let contains_unicode_whitespace s =
  let rec go i =
    i < String.length s
    && (unicode_whitespace_prefix_len s i > 0 || go (i + 1))
  in
  go 0

let is_all_digits s =
  s <> ""
  && String.for_all (fun c -> c >= '0' && c <= '9') s

(* normalize_network_rule_host: drop port and IPv6 brackets,
   trim trailing dots then whitespace, ASCII-lowercase. *)
let normalize_network_rule_host raw =
  let host = trim_unicode raw in
  if host = "" then Error (E.Invalid_rule "network_rule host cannot be empty")
  else if
    (let rec contains i =
       i + 3 <= String.length host
       && (String.sub host i 3 = "://" || contains (i + 1))
     in
     contains 0)
    || String.contains host '/' || String.contains host '?'
    || String.contains host '#'
  then
    Error
      (E.Invalid_rule
         "network_rule host must be a hostname or IP literal (without \
          scheme or path)")
  else
    let host_result =
      if String.length host > 0 && host.[0] = '[' then
        match String.index_opt host ']' with
        | None ->
            Error
              (E.Invalid_rule
                 "network_rule host has an invalid bracketed IPv6 literal")
        | Some close ->
            let inside = String.sub host 1 (close - 1) in
            let rest =
              String.sub host (close + 1) (String.length host - close - 1)
            in
            let port_ok =
              String.length rest > 1 && rest.[0] = ':'
              && is_all_digits (String.sub rest 1 (String.length rest - 1))
            in
            if rest <> "" && not port_ok then
              Error
                (E.Invalid_rule
                   (Printf.sprintf
                      "network_rule host contains an unsupported suffix: %s"
                      raw))
            else Ok inside
      else
        let colons =
          String.fold_left (fun n c -> if c = ':' then n + 1 else n) 0 host
        in
        if colons = 1 then
          match String.rindex_opt host ':' with
          | Some i ->
              let candidate = String.sub host 0 i in
              let port =
                String.sub host (i + 1) (String.length host - i - 1)
              in
              if candidate <> "" && is_all_digits port then Ok candidate
              else Ok host
          | None -> Ok host
        else Ok host
    in
    match host_result with
    | Error _ as e -> e
    | Ok host ->
        let rec strip_trailing_dots s =
          if s <> "" && s.[String.length s - 1] = '.' then
            strip_trailing_dots (String.sub s 0 (String.length s - 1))
          else s
        in
        let normalized =
          String.lowercase_ascii (trim_unicode (strip_trailing_dots host))
        in
        if normalized = "" then
          Error (E.Invalid_rule "network_rule host cannot be empty")
        else if String.contains normalized '*' then
          Error
            (E.Invalid_rule
               "network_rule host must be a specific host; wildcards are \
                not allowed")
        else if contains_unicode_whitespace normalized then
          Error
            (E.Invalid_rule "network_rule host cannot contain whitespace")
        else Ok normalized

(* PrefixRule as Rule: program + matches. *)
let prefix_rule_program (rule : prefix_rule) = rule.pattern.first

let prefix_rule_matches (rule : prefix_rule) cmd =
  match matches_prefix rule.pattern cmd with
  | None -> None
  | Some matched_prefix ->
      Some
        (Prefix_rule_match
           { matched_prefix;
             decision = rule.decision;
             resolved_program = None;
             justification = rule.justification })

(* ---- policy.rs (over the verified E.policy projection) ---- *)

type policy = E.policy
type match_options = E.match_options = { resolve_host_executables : bool }

let policy_new rules =
  { E.rules; network_rules = []; host_executables_by_name = [] }

let policy_from_parts ~rules ~network_rules ~host_executables_by_name =
  { E.rules; network_rules; host_executables_by_name }

let policy_empty () = policy_new []
let policy_rules (policy : policy) = policy.E.rules
let policy_network_rules (policy : policy) = policy.E.network_rules
let policy_host_executables (policy : policy) = policy.E.host_executables_by_name
let render_pattern_token = function
  | Single value -> value
  | Alts alternatives -> "[" ^ String.concat "|" alternatives ^ "]"

let get_allowed_prefixes (policy : policy) =
  policy.E.rules
  |> List.filter_map (fun (rule : prefix_rule) ->
         if rule.decision <> Allow then None
         else
           Some
             (rule.pattern.first
             :: List.map render_pattern_token rule.pattern.rest))
  |> List.sort compare
  |> List.fold_left
       (fun acc prefix ->
         match acc with
         | last :: _ when last = prefix -> acc
         | _ -> prefix :: acc)
       []
  |> List.rev

let add_prefix_rule (policy : policy) prefix decision =
  match prefix with
  | [] -> Error (E.Invalid_pattern "prefix cannot be empty")
  | first :: rest ->
      Ok
        { policy with
          E.rules =
            policy.E.rules
            @ [ { pattern =
                    { canonical_matching = false;
                      first;
                      rest = List.map (fun t -> Single t) rest };
                  decision;
                  justification = None } ] }

let add_network_rule (policy : policy) ~host ~protocol ~decision ~justification =
  match normalize_network_rule_host host with
  | Error _ as e -> e
  | Ok host -> (
      match justification with
      | Some raw when trim_unicode raw = "" ->
          Error (E.Invalid_rule "justification cannot be empty")
      | _ ->
          Ok
            { policy with
              E.network_rules =
                policy.E.network_rules
                @ [ { E.host; protocol; decision; justification } ] })

let set_host_executable_paths (policy : policy) name paths =
  { policy with
    E.host_executables_by_name =
      (name, paths) :: List.remove_assoc name policy.E.host_executables_by_name }

let merge_overlay (policy : policy) (overlay : policy) =
  policy_from_parts ~rules:(policy.E.rules @ overlay.E.rules)
    ~network_rules:(policy.E.network_rules @ overlay.E.network_rules)
    ~host_executables_by_name:
      (List.fold_left
         (fun acc (name, paths) -> (name, paths) :: List.remove_assoc name acc)
         policy.E.host_executables_by_name overlay.E.host_executables_by_name)

let upsert_domain entries host =
  List.filter (fun entry -> entry <> host) entries @ [ host ]

let compiled_network_domains (policy : policy) =
  List.fold_left
    (fun (allowed, denied) (rule : E.network_rule) ->
      match rule.decision with
      | Allow ->
          (upsert_domain allowed rule.host,
           List.filter (fun e -> e <> rule.host) denied)
      | Forbidden ->
          (List.filter (fun e -> e <> rule.host) allowed,
           upsert_domain denied rule.host)
      | Prompt | Prompt_user -> (allowed, denied))
    ([], []) policy.E.network_rules

(* candidates: exact-program rules first, then canonical-matching
   rules under other spellings of the folded program. *)
let candidates (policy : policy) program =
  let exact =
    List.filter (fun (rule : prefix_rule) -> rule.pattern.first = program) policy.E.rules
  in
  let insensitive =
    List.filter
      (fun (rule : prefix_rule) ->
        rule.pattern.canonical_matching && rule.pattern.first <> program
        && canonical_key rule.pattern.first = canonical_key program)
      policy.E.rules
  in
  exact @ insensitive

let match_exact_rules (policy : policy) cmd =
  match cmd with
  | [] -> None
  | first :: _ ->
      Some
        (List.filter_map
           (fun (rule : prefix_rule) -> prefix_rule_matches rule cmd)
           (candidates policy first))

(* host_executable_rules: basename lookup; a declaration for the
   basename restricts the path, and canonical rules under a
   different name keep their own declaration restriction. *)
let host_executable_rules ~windows (policy : policy) path =
  match executable_path_lookup_key ~windows path with
  | None -> None
  | Some basename -> (
      match List.assoc_opt basename policy.E.host_executables_by_name with
      | Some paths
        when not
               (List.mem path
                  (List.filter_map E.absolutize_path_opt paths)) ->
          None
      | _ ->
          let rules =
            List.filter
              (fun (rule : prefix_rule) ->
                rule.pattern.first = basename
                ||
                match
                  List.assoc_opt
                    (executable_lookup_key ~windows rule.pattern.first)
                    policy.E.host_executables_by_name
                with
                | None -> true
                | Some paths ->
                    List.mem path
                      (List.filter_map E.absolutize_path_opt paths))
              (candidates policy basename)
          in
          Some (basename, rules))

let match_host_executable_rules ~windows (policy : policy) cmd =
  match cmd with
  | [] -> []
  | first :: rest -> (
      (* AbsolutePathBuf::try_from absolutizes relative and
         home-relative spellings against the cwd; it does not
         reject them. *)
      match E.absolutize_path_opt first with
      | None -> []
      | Some first -> (
          match host_executable_rules ~windows policy first with
          | None -> []
          | Some (basename, rules) ->
              List.filter_map
                (fun (rule : prefix_rule) ->
                  match prefix_rule_matches rule (basename :: rest) with
                  | None -> None
                  | Some m ->
                      Some (rule_match_with_resolved_program m first))
                rules))

let matches_for_command_with_options ~windows (policy : policy) cmd
    ~heuristics_fallback options =
  let matched =
    match match_exact_rules policy cmd with
    | Some (_ :: _ as matched) -> matched
    | _ ->
        if options.resolve_host_executables then
          match_host_executable_rules ~windows policy cmd
        else []
  in
  if matched = [] then
    match heuristics_fallback with
    | Some fallback ->
        [ Heuristics_rule_match { command = cmd; decision = fallback cmd } ]
    | None -> []
  else matched

let matches_for_command ~windows (policy : policy) cmd ~heuristics_fallback =
  matches_for_command_with_options ~windows policy cmd ~heuristics_fallback
    { resolve_host_executables = false }

type evaluation = E.evaluation = {
  decision : decision;
  matched_rules : rule_match list;
}

let evaluation_is_match evaluation =
  List.exists
    (function Heuristics_rule_match _ -> false | Prefix_rule_match _ -> true)
    evaluation.matched_rules

(* Caller ensures matched_rules is non-empty. *)
let evaluation_from_matches matched_rules =
  match matched_rules with
  | [] -> invalid_arg "invariant failed: matched_rules must be non-empty"
  | _ ->
      let decision =
        List.fold_left
          (fun acc m ->
            let d = rule_match_decision m in
            if decision_rank d > decision_rank acc then d else acc)
          Allow matched_rules
      in
      { decision; matched_rules }

let check_with_options ~windows (policy : policy) cmd ~heuristics_fallback options =
  evaluation_from_matches
    (matches_for_command_with_options ~windows policy cmd
       ~heuristics_fallback:(Some heuristics_fallback) options)

let check ~windows (policy : policy) cmd ~heuristics_fallback =
  check_with_options ~windows policy cmd ~heuristics_fallback
    { resolve_host_executables = false }

let check_multiple_with_options ~windows (policy : policy) commands
    ~heuristics_fallback options =
  evaluation_from_matches
    (List.concat_map
       (fun cmd ->
         matches_for_command_with_options ~windows policy cmd
           ~heuristics_fallback:(Some heuristics_fallback) options)
       commands)

let check_multiple ~windows (policy : policy) commands ~heuristics_fallback =
  check_multiple_with_options ~windows policy commands ~heuristics_fallback
    { resolve_host_executables = false }

(* validate_match_examples / validate_not_match_examples:
   host-executable resolution on, shlex-rendered examples, Rust
   Debug rule renderings. *)
let validate_match_examples ~windows (policy : policy) rules matches =
  let options = { resolve_host_executables = true } in
  let unmatched =
    List.filter
      (fun example ->
        matches_for_command_with_options ~windows policy example
          ~heuristics_fallback:None options
        = [])
      matches
  in
  if unmatched = [] then Ok ()
  else
    Error
      (E.Example_did_not_match
         { rules = List.map prefix_rule_debug rules;
           examples = List.map E.shlex_join unmatched;
           location = None })

let validate_not_match_examples ~windows (policy : policy) not_matches =
  let options = { resolve_host_executables = true } in
  let rec go = function
    | [] -> Ok ()
    | example :: rest -> (
        match
          matches_for_command_with_options ~windows policy example
            ~heuristics_fallback:None options
        with
        | [] -> go rest
        | rule :: _ ->
            Error
              (E.Example_did_match
                 { rule = rule_match_debug rule;
                   example = E.shlex_join example;
                   location = None }))
  in
  go not_matches

(* RequirementsExecPolicy: order-independent fingerprint. *)
type requirements_exec_policy = { policy : policy }

let requirements_exec_policy_new policy = { policy }

let requirements_fingerprint requirements =
  requirements.policy.E.rules
  |> List.map (fun (rule : prefix_rule) ->
         Printf.sprintf "%s:%s" rule.pattern.first (prefix_rule_debug rule))
  |> List.sort String.compare

let requirements_eq a b =
  requirements_fingerprint a = requirements_fingerprint b

let requirements_as_ref requirements = requirements.policy

let contains_prefix_rule (policy : policy) program rule =
  List.exists
    (fun (candidate : prefix_rule) -> candidate.pattern.first = program && candidate = rule)
    policy.E.rules

(* can_weaken_fallback: see header constraint probes. *)
let can_weaken_fallback (exact : prefix_rule) (fallback : prefix_rule)
    (path_rules : prefix_rule list) =
  if decision_rank exact.decision >= decision_rank fallback.decision then
    false
  else
    let exact_pat = exact.pattern and fallback_pat = fallback.pattern in
    let length =
      max (List.length exact_pat.rest) (List.length fallback_pat.rest)
    in
    let overlap_at i =
      let source, filter =
        if
          i >= List.length exact_pat.rest
          || (i < List.length fallback_pat.rest
              && exact_pat.canonical_matching
              && not fallback_pat.canonical_matching)
        then (fallback_pat, exact_pat)
        else (exact_pat, fallback_pat)
      in
      match List.nth_opt source.rest i with
      | None -> []
      | Some token ->
          pattern_token_alternatives token
          |> List.filter_map (fun arg ->
                 let matches =
                   match List.nth_opt filter.rest i with
                   | None -> true
                   | Some filter_token ->
                       List.exists
                         (fun alt -> tokens_equal filter alt arg)
                         (pattern_token_alternatives filter_token)
                 in
                 if matches then Some (arg, source.canonical_matching)
                 else None)
    in
    let rec any_empty i =
      i < length && (overlap_at i = [] || any_empty (i + 1))
    in
    if any_empty 0 then false
    else
      not
        (List.exists
           (fun (rule : prefix_rule) ->
             decision_rank rule.decision
             >= decision_rank fallback.decision
             && ((not exact_pat.canonical_matching)
                 || rule.pattern.canonical_matching)
             && List.length rule.pattern.rest <= length
             && List.for_all
                  (fun (i, token) ->
                    List.for_all
                      (fun (arg, insensitive) ->
                        let needs_fold =
                          insensitive
                          && ((not
                                 (String.for_all
                                    (fun c -> Char.code c < 0x80)
                                    arg))
                              || String.exists
                                   (fun c ->
                                     (c >= 'a' && c <= 'z')
                                     || (c >= 'A' && c <= 'Z'))
                                   arg)
                        in
                        ((not needs_fold) || rule.pattern.canonical_matching)
                        && List.exists
                             (fun alt -> tokens_equal rule.pattern alt arg)
                             (pattern_token_alternatives token))
                      (overlap_at i))
                  (List.mapi (fun i t -> (i, t)) rule.pattern.rest))
           path_rules)

(* preserves_managed_requirements: declarations identical, every
   managed rule present, no exact-path rule weakens a managed
   basename fallback, managed network denials still denied. *)
let preserves_managed_requirements ~windows (snapshot : policy) requirements =
  let managed = requirements_as_ref requirements in
  let host_executables_equal =
    List.sort compare snapshot.E.host_executables_by_name
    = List.sort compare managed.E.host_executables_by_name
  in
  if not host_executables_equal then false
  else if
    List.exists
      (fun (rule : prefix_rule) ->
        not (contains_prefix_rule snapshot rule.pattern.first rule))
      managed.E.rules
  then false
  else
    let programs =
      snapshot.E.rules
      |> List.map (fun (rule : prefix_rule) -> rule.pattern.first)
      |> List.sort_uniq String.compare
    in
    let weakens =
      List.exists
        (fun program ->
          match E.absolutize_path_opt program with
          | None -> false
          | Some path ->
            let path_rules =
              List.filter
                (fun (rule : prefix_rule) -> rule.pattern.first = program)
                snapshot.E.rules
            in
            let canonical_shadow =
              List.exists
                (fun (rule : prefix_rule) -> rule.pattern.canonical_matching)
                path_rules
              &&
              match executable_path_lookup_key ~windows path with
              | None -> false
              | Some name ->
                  List.exists
                    (fun (fallback : prefix_rule) ->
                      canonical_key fallback.pattern.first
                      = canonical_key name
                      && List.exists
                           (fun (rule : prefix_rule) ->
                             rule.pattern.canonical_matching
                             && (not
                                   (contains_prefix_rule managed
                                      rule.pattern.first rule))
                             && can_weaken_fallback rule fallback path_rules)
                           path_rules)
                    managed.E.rules
            in
            let host_fallback =
              match host_executable_rules ~windows managed path with
              | None -> false
              | Some (_, fallbacks) ->
                  List.exists
                    (fun (rule : prefix_rule) ->
                      (not (contains_prefix_rule managed program rule))
                      && List.exists
                           (fun (fallback : prefix_rule) ->
                             can_weaken_fallback rule fallback path_rules)
                           fallbacks)
                    path_rules
            in
            canonical_shadow || host_fallback)
        programs
    in
    if weakens then false
    else
      let _, required_denials = compiled_network_domains managed in
      let _, snapshot_denials = compiled_network_domains snapshot in
      List.for_all (fun host -> List.mem host snapshot_denials)
        required_denials
