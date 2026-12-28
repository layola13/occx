(* Completeness deepening round 59 (sandbox line):
   execpolicy-rules evaluation + sandboxing bwrap candidate /
   warning + guardian decision-constraint boundary, semantic
   1:1 against upstream 52baeae.  Census: remaining plan-only
   0 (round 4, re-verified), absent-by-name 0 (round 53),
   guardian absent-by-name 0 (round 43); this round
   re-embodies the shallow production projections at those
   boundaries under upstream names with the exact control
   flow, and fixes the production deviations listed in
   COVERAGE.md round 59.  52 bodies:
   - execpolicy-rules/src/{decision,executable_name,rule,
     policy}.rs (30): Decision::parse / Ord / serde name,
     executable_lookup_key (Windows + non-Windows arms),
     executable_path_lookup_key, canonical_key pipeline,
     PatternToken::alternatives, PrefixPattern::tokens_equal /
     matches_prefix, RuleMatch::decision /
     with_resolved_program, NetworkRuleProtocol::parse /
     as_policy_string, normalize_network_rule_host,
     PrefixRule::program / matches, validate_match_examples,
     validate_not_match_examples, MatchOptions::default,
     Policy::from_parts insensitive index,
     get_allowed_prefixes, add_prefix_rule, add_network_rule,
     set_host_executable_paths, merge_overlay,
     compiled_network_domains, candidates, match_exact_rules,
     host_executable_rules, match_host_executable_rules,
     matches_for_command_with_options, check / check_multiple,
     Evaluation::is_match / from_matches,
     preserves_managed_requirements, can_weaken_fallback,
     contains_prefix_rule, RequirementsExecPolicy::fingerprint
     / eq, upsert_domain, render_pattern_token;
   - sandboxing/src/bwrap.rs (14): warning constants,
     should_warn_about_system_bwrap,
     system_bwrap_warning_for_path, proc_version_indicates_wsl1,
     is_user_namespace_failure, user-namespace probe outcome,
     find_executable_in_search_paths join/split gate,
     candidate selection order, ExecutableCandidate::
     host_modifiable aggregation, host_writable,
     host_can_replace_entry, sticky_directory_allows_
     replacement, current_user_can_modify,
     current_user_can_replace_child, both_allow ordering,
     policy_can_write / read-only determination, checkout
     rejection;
   - core/src/guardian/decision.rs (8):
     spawn_approval_decision, timing call-id attribution,
     review-blocker condition, MCP requirements gate,
     require_guardian derivation, full_access / encrypted
     review, require_synchronous_review derivation,
     cancellation-abort override.
   Upstream allowances kept exactly, never tightened:
   Decision::parse rejects the serde-only "prompt-user"
   spelling; an exact-program match suppresses host-executable
   fallback entirely; a Prompt network rule neither grants
   nor denies in compiled domains and a later Allow overrides
   an earlier Forbidden for the same host; the bwrap
   user-namespace probe reports access on spawn error,
   timeout, and unrelated failures; a failed policy resolution
   disqualifies the whole candidate lookup; guardian None is
   never an implicit allow and full access suppresses the
   attached reviewer unless encrypted review is required.
   platform_verified = false.  ococ overlap registered only:
   no ococ execpolicy-evaluation, bwrap-candidate, or guardian
   decision code. *)

let platform_verified = false
let deepened_count = 52

module E = Codex_execpolicy
module B = Codex_bwrap
module P = Codex_sandbox_policy

(* ================= execpolicy-rules ================= *)

type decision = E.decision

(* decision.rs: Ord is declaration order; serde renames
   PromptUser to "prompt-user" but parse does not accept it. *)
let decision_rank = E.decision_rank

let decision_max a b = if decision_rank a >= decision_rank b then a else b

let decision_serde_name = E.decision_to_string

let decision_parse raw =
  match raw with
  | "allow" -> Ok E.Allow
  | "prompt" -> Ok E.Prompt
  | "forbidden" -> Ok E.Forbidden
  | other -> Error (E.Invalid_decision other)

(* executable_name.rs: Windows folds ASCII case and strips one
   recognized suffix (empty stem kept); elsewhere identity. *)
let windows_executable_suffixes = [ ".exe"; ".cmd"; ".bat"; ".com" ]

let executable_lookup_key_windows raw =
  let raw = String.lowercase_ascii raw in
  let rec go = function
    | [] -> raw
    | suffix :: rest ->
        let lr = String.length raw and ls = String.length suffix in
        if lr >= ls && String.sub raw (lr - ls) ls = suffix then
          String.sub raw 0 (lr - ls)
        else go rest
  in
  go windows_executable_suffixes

let executable_lookup_key raw = raw

(* Path::file_name + to_str, then the lookup key. *)
let executable_path_lookup_key = E.executable_path_lookup_key

(* rule.rs canonical_key: NFD, full case folding, NFD.  The
   fold/decomposition tables live in production; codepoints
   outside them pass through unchanged. *)
let canonical_key = E.canonical_key

let pattern_token_alternatives = E.pattern_token_alternatives

let tokens_equal (pattern : E.prefix_pattern) a b =
  if pattern.E.canonical_matching then canonical_key a = canonical_key b
  else a = b

let matches_prefix (pattern : E.prefix_pattern) cmd =
  let pattern_length = List.length pattern.E.rest + 1 in
  if List.length cmd < pattern_length then None
  else
    match cmd with
    | [] -> None
    | first :: _ ->
        if not (tokens_equal pattern first pattern.E.first) then None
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
              pattern.E.rest cmd_rest
          then Some (List.filteri (fun i _ -> i < pattern_length) cmd)
          else None

let rule_match_decision = E.rule_match_decision

let rule_match_with_resolved_program = E.rule_match_with_resolved_program

let network_rule_protocol_parse raw =
  match raw with
  | "http" -> Ok E.Http
  | "https" | "https_connect" | "http-connect" -> Ok E.Https
  | "socks5_tcp" -> Ok E.Socks5_tcp
  | "socks5_udp" -> Ok E.Socks5_udp
  | other ->
      Error
        (E.Invalid_rule
           (Printf.sprintf
              "network_rule protocol must be one of http, https, \
               socks5_tcp, socks5_udp (got %s)"
              other))

let network_rule_protocol_as_policy_string = function
  | E.Http -> "http"
  | E.Https -> "https"
  | E.Socks5_tcp -> "socks5_tcp"
  | E.Socks5_udp -> "socks5_udp"

(* rule.rs normalize_network_rule_host: trim, reject scheme /
   path shapes, drop bracketed-IPv6 brackets and a single
   numeric port, strip trailing dots, trim again, ASCII
   lowercase; wildcards and interior whitespace rejected.  An
   unbracketed multi-colon literal is kept as-is. *)
let normalize_network_rule_host raw =
  let host = E.trim raw in
  if host = "" then Error (E.Invalid_rule "network_rule host cannot be empty")
  else if
    B.contains host "://" || String.contains host '/'
    || String.contains host '?' || String.contains host '#'
  then
    Error
      (E.Invalid_rule
         "network_rule host must be a hostname or IP literal (without \
          scheme or path)")
  else
    let host_result =
      if host.[0] = '[' then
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
              String.length rest > 1
              && rest.[0] = ':'
              && E.is_all_digits (String.sub rest 1 (String.length rest - 1))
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
              if candidate <> "" && E.is_all_digits port then Ok candidate
              else Ok host
          | None -> Ok host
        else Ok host
    in
    match host_result with
    | Error _ as e -> e
    | Ok host ->
        let rec strip_dots s =
          if s <> "" && s.[String.length s - 1] = '.' then
            strip_dots (String.sub s 0 (String.length s - 1))
          else s
        in
        let normalized =
          String.lowercase_ascii (E.trim (strip_dots host))
        in
        if normalized = "" then
          Error (E.Invalid_rule "network_rule host cannot be empty")
        else if String.contains normalized '*' then
          Error
            (E.Invalid_rule
               "network_rule host must be a specific host; wildcards are \
                not allowed")
        else if E.contains_unicode_whitespace normalized then
          Error (E.Invalid_rule "network_rule host cannot contain whitespace")
        else Ok normalized

let prefix_rule_program (rule : E.prefix_rule) = rule.E.pattern.E.first

let prefix_rule_matches (rule : E.prefix_rule) cmd =
  match matches_prefix rule.E.pattern cmd with
  | None -> None
  | Some matched_prefix ->
      Some
        (E.Prefix_rule_match
           { matched_prefix;
             decision = rule.E.decision;
             resolved_program = None;
             justification = rule.E.justification })

(* policy.rs Policy: rules are keyed by program in a multimap;
   the key and the pattern's first token usually agree, but
   candidates() consults the key for exact matches and the
   canonical index (built from keys of canonical-matching
   rules) for folded spellings.  Production collapses key and
   first token; this model keeps both. *)
type keyed_policy = {
  entries : (string * E.prefix_rule) list;
  network_rules : E.network_rule list;
  host_executables_by_name : (string * string list) list;
}

let empty_keyed_policy =
  { entries = []; network_rules = []; host_executables_by_name = [] }

let policy_from_parts ~entries ~network_rules ~host_executables_by_name =
  { entries; network_rules; host_executables_by_name }

(* from_parts insensitive index: canonical-matching rules
   under canonical_key(program key). *)
let insensitive_entries policy =
  List.filter_map
    (fun (program, (rule : E.prefix_rule)) ->
      if rule.E.pattern.E.canonical_matching then
        Some (canonical_key program, rule)
      else None)
    policy.entries

let render_pattern_token = function
  | E.Single value -> value
  | E.Alts alternatives -> "[" ^ String.concat "|" alternatives ^ "]"

let get_allowed_prefixes policy =
  let prefixes =
    List.filter_map
      (fun (_program, (rule : E.prefix_rule)) ->
        if rule.E.decision <> E.Allow then None
        else
          Some
            (rule.E.pattern.E.first
             :: List.map render_pattern_token rule.E.pattern.E.rest))
      policy.entries
  in
  let sorted = List.sort compare prefixes in
  let rec dedup = function
    | a :: (b :: _ as rest) -> if a = b then dedup rest else a :: dedup rest
    | l -> l
  in
  dedup sorted

let add_prefix_rule policy prefix decision =
  match prefix with
  | [] -> Error (E.Invalid_pattern "prefix cannot be empty")
  | first_token :: rest ->
      let rule : E.prefix_rule =
        { pattern =
            { canonical_matching = false;
              first = first_token;
              rest = List.map (fun t -> E.Single t) rest };
          decision;
          justification = None }
      in
      Ok { policy with entries = policy.entries @ [ (first_token, rule) ] }

let add_network_rule policy ~host ~protocol ~decision ~justification =
  match normalize_network_rule_host host with
  | Error _ as e -> e
  | Ok host -> (
      match justification with
      | Some raw when E.trim raw = "" ->
          Error (E.Invalid_rule "justification cannot be empty")
      | _ ->
          Ok
            { policy with
              network_rules =
                policy.network_rules
                @ [ { E.host; protocol; decision; justification } ] })

let set_host_executable_paths policy name paths =
  { policy with
    host_executables_by_name =
      (name, paths) :: List.remove_assoc name policy.host_executables_by_name }

let merge_overlay policy overlay =
  { entries = policy.entries @ overlay.entries;
    network_rules = policy.network_rules @ overlay.network_rules;
    host_executables_by_name =
      List.fold_left
        (fun acc (name, paths) -> (name, paths) :: List.remove_assoc name acc)
        policy.host_executables_by_name overlay.host_executables_by_name }

let upsert_domain entries host =
  List.filter (fun e -> e <> host) entries @ [ host ]

(* compiled_network_domains: last Allow/Forbidden for a host
   wins by removing it from the opposite list; Prompt and
   PromptUser are no-ops. *)
let compiled_network_domains policy =
  List.fold_left
    (fun (allowed, denied) (rule : E.network_rule) ->
      match rule.E.decision with
      | E.Allow ->
          (upsert_domain allowed rule.E.host,
           List.filter (fun e -> e <> rule.E.host) denied)
      | E.Forbidden ->
          (List.filter (fun e -> e <> rule.E.host) allowed,
           upsert_domain denied rule.E.host)
      | E.Prompt | E.Prompt_user -> (allowed, denied))
    ([], []) policy.network_rules

(* candidates: exact-key rules first, then canonical-index
   rules whose program differs from the queried spelling. *)
let candidates policy program =
  let exact =
    List.filter_map
      (fun (key, rule) -> if key = program then Some rule else None)
      policy.entries
  in
  let insensitive = insensitive_entries policy in
  if insensitive = [] then exact
  else
    exact
    @ List.filter_map
        (fun (folded, (rule : E.prefix_rule)) ->
          if folded = canonical_key program && prefix_rule_program rule <> program
          then Some rule
          else None)
        insensitive

let match_exact_rules policy cmd =
  match cmd with
  | [] -> None
  | first :: _ ->
      Some
        (List.filter_map
           (fun rule -> prefix_rule_matches rule cmd)
           (candidates policy first))

(* host_executable_rules: the basename declaration, when
   present, restricts which absolute paths may fall back;
   canonical rules under a different name keep their own
   declaration restriction. *)
let host_executable_rules policy path =
  match executable_path_lookup_key path with
  | None -> None
  | Some basename -> (
      match List.assoc_opt basename policy.host_executables_by_name with
      | Some paths when not (List.mem path paths) -> None
      | _ ->
          let rules =
            List.filter
              (fun (rule : E.prefix_rule) ->
                prefix_rule_program rule = basename
                ||
                match
                  List.assoc_opt
                    (executable_lookup_key (prefix_rule_program rule))
                    policy.host_executables_by_name
                with
                | None -> true
                | Some paths -> List.mem path paths)
              (candidates policy basename)
          in
          Some (basename, rules))

let match_host_executable_rules policy cmd =
  match cmd with
  | [] -> []
  | first :: rest ->
      let program = E.absolutize_path first in
      (match host_executable_rules policy program with
       | None -> []
       | Some (basename, rules) ->
           List.filter_map
             (fun rule ->
               match prefix_rule_matches rule (basename :: rest) with
               | None -> None
               | Some m -> Some (rule_match_with_resolved_program m program))
             rules)

type match_options = { resolve_host_executables : bool }

let default_match_options = { resolve_host_executables = false }

(* matches_for_command_with_options: exact matches suppress
   host fallback; heuristics only when nothing matched. *)
let matches_for_command_with_options policy cmd ~heuristics_fallback options =
  let matched =
    match match_exact_rules policy cmd with
    | Some (_ :: _ as matched) -> matched
    | _ ->
        if options.resolve_host_executables then
          match_host_executable_rules policy cmd
        else []
  in
  if matched = [] then
    match heuristics_fallback with
    | Some fallback ->
        [ E.Heuristics_rule_match { command = cmd; decision = fallback cmd } ]
    | None -> []
  else matched

type evaluation = { decision : decision; matched_rules : E.rule_match list }

let evaluation_is_match ev =
  List.exists
    (function
      | E.Heuristics_rule_match _ -> false
      | E.Prefix_rule_match _ -> true)
    ev.matched_rules

let evaluation_from_matches matched_rules =
  match matched_rules with
  | [] -> failwith "invariant failed: matched_rules must be non-empty"
  | _ ->
      let decision =
        List.fold_left
          (fun acc m -> decision_max acc (rule_match_decision m))
          E.Allow matched_rules
      in
      { decision; matched_rules }

let check_with_options policy cmd ~heuristics_fallback options =
  evaluation_from_matches
    (matches_for_command_with_options policy cmd
       ~heuristics_fallback:(Some heuristics_fallback) options)

let check policy cmd ~heuristics_fallback =
  check_with_options policy cmd ~heuristics_fallback default_match_options

let check_multiple_with_options policy commands ~heuristics_fallback options =
  evaluation_from_matches
    (List.concat_map
       (fun cmd ->
         matches_for_command_with_options policy cmd
           ~heuristics_fallback:(Some heuristics_fallback) options)
       commands)

let validate_match_examples policy rules matches =
  let options = { resolve_host_executables = true } in
  let unmatched =
    List.filter
      (fun example ->
        matches_for_command_with_options policy example
          ~heuristics_fallback:None options
        = [])
      matches
  in
  if unmatched = [] then Ok ()
  else
    Error
      (E.Example_did_not_match
         { rules = List.map E.prefix_rule_debug rules;
           examples = List.map E.render_example unmatched;
           location = None })

let validate_not_match_examples policy not_matches =
  let options = { resolve_host_executables = true } in
  let rec go = function
    | [] -> Ok ()
    | example :: rest -> (
        match
          matches_for_command_with_options policy example
            ~heuristics_fallback:None options
        with
        | [] -> go rest
        | rule :: _ ->
            Error
              (E.Example_did_match
                 { rule = E.rule_match_debug rule;
                   example = E.render_example example;
                   location = None }))
  in
  go not_matches

let contains_prefix_rule policy program (rule : E.prefix_rule) =
  List.exists
    (fun (key, candidate) -> key = program && candidate = rule)
    policy.entries

(* can_weaken_fallback, as in policy.rs. *)
let can_weaken_fallback (exact : E.prefix_rule) (fallback : E.prefix_rule)
    path_rules =
  if decision_rank exact.E.decision >= decision_rank fallback.E.decision then
    false
  else
    let exact_pat = exact.E.pattern and fallback_pat = fallback.E.pattern in
    let length =
      max (List.length exact_pat.E.rest) (List.length fallback_pat.E.rest)
    in
    let overlap_at i =
      let source, filter =
        if
          i >= List.length exact_pat.E.rest
          || (i < List.length fallback_pat.E.rest
              && exact_pat.E.canonical_matching
              && not fallback_pat.E.canonical_matching)
        then (fallback_pat, exact_pat)
        else (exact_pat, fallback_pat)
      in
      match List.nth_opt source.E.rest i with
      | None -> []
      | Some token ->
          pattern_token_alternatives token
          |> List.filter_map (fun arg ->
                 let matches =
                   match List.nth_opt filter.E.rest i with
                   | None -> true
                   | Some filter_token ->
                       List.exists
                         (fun alt -> tokens_equal filter alt arg)
                         (pattern_token_alternatives filter_token)
                 in
                 if matches then Some (arg, source.E.canonical_matching)
                 else None)
    in
    let rec any_empty i =
      i < length && (overlap_at i = [] || any_empty (i + 1))
    in
    if any_empty 0 then false
    else
      not
        (List.exists
           (fun (rule : E.prefix_rule) ->
             decision_rank rule.E.decision
             >= decision_rank fallback.E.decision
             && ((not exact_pat.E.canonical_matching)
                 || rule.E.pattern.E.canonical_matching)
             && List.length rule.E.pattern.E.rest <= length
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
                        ((not needs_fold)
                         || rule.E.pattern.E.canonical_matching)
                        && List.exists
                             (fun alt -> tokens_equal rule.E.pattern alt arg)
                             (pattern_token_alternatives token))
                      (overlap_at i))
                  (List.mapi (fun i t -> (i, t)) rule.E.pattern.E.rest))
           path_rules)

(* preserves_managed_requirements: declarations identical,
   every managed rule present, no exact-path (or differently
   cased canonical) rule weakens a managed basename fallback,
   managed network denials still denied.  Snapshot program
   keys pass through AbsolutePathBuf::try_from, so relative
   spellings absolutize against the cwd too. *)
let preserves_managed_requirements snapshot managed =
  let host_executables_equal =
    List.sort compare snapshot.host_executables_by_name
    = List.sort compare managed.host_executables_by_name
  in
  if not host_executables_equal then false
  else if
    List.exists
      (fun (program, rule) -> not (contains_prefix_rule snapshot program rule))
      managed.entries
  then false
  else
    let programs =
      snapshot.entries |> List.map fst |> List.sort_uniq String.compare
    in
    let weakens =
      List.exists
        (fun program ->
          let path = E.absolutize_path program in
          let path_rules =
            List.filter_map
              (fun (key, rule) -> if key = program then Some rule else None)
              snapshot.entries
          in
          let canonical_shadow =
            List.exists
              (fun (r : E.prefix_rule) -> r.E.pattern.E.canonical_matching)
              path_rules
            &&
            match executable_path_lookup_key path with
            | None -> false
            | Some name ->
                List.exists
                  (fun (managed_program, fallbacks) ->
                    canonical_key managed_program = canonical_key name
                    && List.exists
                         (fun (rule : E.prefix_rule) ->
                           rule.E.pattern.E.canonical_matching
                           && (not
                                 (contains_prefix_rule managed
                                    (prefix_rule_program rule) rule))
                           && List.exists
                                (fun fallback ->
                                  can_weaken_fallback rule fallback path_rules)
                                fallbacks)
                         path_rules)
                  (List.fold_left
                     (fun acc (key, rule) ->
                       match List.assoc_opt key acc with
                       | Some rules ->
                           (key, rules @ [ rule ]) :: List.remove_assoc key acc
                       | None -> (key, [ rule ]) :: acc)
                     [] managed.entries)
          in
          let host_fallback =
            match host_executable_rules managed path with
            | None -> false
            | Some (_basename, fallbacks) ->
                List.exists
                  (fun rule ->
                    (not (contains_prefix_rule managed program rule))
                    && List.exists
                         (fun fallback ->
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
      List.for_all (fun host -> List.mem host snapshot_denials) required_denials

(* RequirementsExecPolicy fingerprint: sorted
   "program:{rule:?}" entries; equality is fingerprint
   equality, so insertion order does not matter. *)
let requirements_fingerprint policy =
  policy.entries
  |> List.map (fun (program, rule) ->
         Printf.sprintf "%s:%s" program (E.prefix_rule_debug rule))
  |> List.sort String.compare

let requirements_equal a b = requirements_fingerprint a = requirements_fingerprint b

(* ================= sandboxing bwrap.rs ================= *)

let system_bwrap_program = "bwrap"
let missing_bwrap_warning = B.missing_bwrap_warning
let user_namespace_warning = B.user_namespace_warning
let wsl1_bwrap_warning = B.wsl1_bwrap_warning
let user_namespace_failures = B.user_namespace_failures
let system_bwrap_probe_timeout_ms = 500
let system_bwrap_probe_poll_interval_ms = 50
let system_bwrap_probe_stderr_limit_bytes = 64 * 1024

let should_warn_about_system_bwrap ~requires_platform_sandbox =
  requires_platform_sandbox

(* system_bwrap_warning_for_path: WSL1 first, then missing,
   then user-namespace access. *)
let system_bwrap_warning_for_path ~wsl1 ~has_user_namespace_access path =
  if wsl1 then Some wsl1_bwrap_warning
  else
    match path with
    | None -> Some missing_bwrap_warning
    | Some _ ->
        if has_user_namespace_access then None
        else Some user_namespace_warning

let system_bwrap_warning ~requires_platform_sandbox ~find_system_bwrap ~wsl1
    ~has_user_namespace_access =
  if not (should_warn_about_system_bwrap ~requires_platform_sandbox) then None
  else
    system_bwrap_warning_for_path ~wsl1 ~has_user_namespace_access
      (find_system_bwrap ())

(* proc_version_indicates_wsl1: the first wsl<digits> marker
   decides; otherwise microsoft without microsoft-standard. *)
let proc_version_indicates_wsl1 proc_version =
  let lowered = String.lowercase_ascii proc_version in
  let n = String.length lowered in
  let rec find_wsl i =
    if i + 3 > n then None
    else if String.sub lowered i 3 = "wsl" then Some i
    else find_wsl (i + 1)
  in
  let rec scan start =
    match find_wsl start with
    | None -> None
    | Some marker ->
        let version_start = marker + 3 in
        let rec digits i =
          if i < n && lowered.[i] >= '0' && lowered.[i] <= '9' then
            digits (i + 1)
          else i
        in
        let version_end = digits version_start in
        if version_end = version_start then scan version_start
        else
          Some
            (int_of_string
               (String.sub lowered version_start (version_end - version_start))
             = 1)
  in
  match scan 0 with
  | Some verdict -> verdict
  | None ->
      B.contains lowered "microsoft"
      && not (B.contains lowered "microsoft-standard")

let is_user_namespace_failure stderr =
  List.exists (B.contains stderr) user_namespace_failures

(* system_bwrap_has_user_namespace_access outcome: spawn
   error, timeout kill, and try_wait error all report access;
   a finished probe reports access on success or when stderr
   carries no known namespace failure. *)
type probe_outcome =
  | Probe_spawn_error
  | Probe_timeout
  | Probe_try_wait_error
  | Probe_finished of { success : bool; stderr : string }

let probe_has_user_namespace_access = function
  | Probe_spawn_error | Probe_timeout | Probe_try_wait_error -> true
  | Probe_finished { success; stderr } ->
      success || not (is_user_namespace_failure stderr)

let user_namespace_probe_args =
  [ "--unshare-user"; "--unshare-net"; "--ro-bind"; "/"; "/"; "/bin/true" ]

(* find_candidate_in_search_paths gate: join_paths fails on a
   separator-containing entry and disqualifies the lookup;
   split_paths then yields the entries in order. *)
let join_search_paths entries =
  if List.exists (fun entry -> String.contains entry ':') entries then None
  else Some (String.concat ":" entries)

let split_search_paths joined = String.split_on_char ':' joined

(* Candidate selection order per PATH hit: lookup replaceable,
   alias under cwd / file-writable / replaceable, program
   under cwd / file-writable / replaceable, checkout bwrap.
   A failed policy resolution disqualifies the entire lookup
   even after a hit was selected. *)
type candidate_hit = {
  lookup_replaceable : bool;
  alias_under_cwd : bool;
  alias_file_writable : bool;
  alias_replaceable : bool;
  program_under_cwd : bool;
  program_file_writable : bool;
  program_replaceable : bool;
  checkout_bwrap : bool;
}

let candidate_accepted ~cwd_is_root hit =
  (not hit.lookup_replaceable)
  && (cwd_is_root || not hit.alias_under_cwd)
  && (not hit.alias_file_writable)
  && (not hit.alias_replaceable)
  && (cwd_is_root || not hit.program_under_cwd)
  && (not hit.program_file_writable)
  && (not hit.program_replaceable)
  && not hit.checkout_bwrap

let find_executable_in_search_paths ~search_paths ~cwd_is_root
    ~policy_resolution_failed hits =
  match join_search_paths search_paths with
  | None -> None
  | Some _joined ->
      if policy_resolution_failed then None
      else
        List.find_opt (fun (_path, hit) -> candidate_accepted ~cwd_is_root hit)
          hits
        |> Option.map fst

(* ExecutableCandidate::host_modifiable aggregation: any true
   wins immediately; errors are remembered (last one) and
   only surface when nothing proved modifiable. *)
let host_modifiable checks =
  let rec go unknown = function
    | [] -> (match unknown with None -> Ok false | Some err -> Error err)
    | Ok true :: _ -> Ok true
    | Ok false :: rest -> go unknown rest
    | Error err :: rest -> go (Some err) rest
  in
  go None checks

(* host_writable: not modifiable or a read-only mount is a
   plain no; immutable/append/verity attributes are
   Unsupported, not a no. *)
let host_writable ~can_modify ~mount_readonly ~immutable ~append ~verity =
  if (not can_modify) || mount_readonly then Ok false
  else if immutable || append || verity then Error "Unsupported"
  else Ok true

(* host_can_replace_entry: writable parent plus sticky rule;
   symlinks are replaceable; a mount root is not; unknown
   mount-root mask or immutable/append is Unsupported. *)
let host_can_replace_entry ~parent_writable ~sticky_allows ~is_symlink
    ~immutable ~append ~mount_root_mask_known ~is_mount_root =
  if (not parent_writable) || not sticky_allows then Ok false
  else if immutable || append then Error "Unsupported"
  else if is_symlink then Ok true
  else if not mount_root_mask_known then Error "Unsupported"
  else Ok (not is_mount_root)

let sticky_directory_allows_replacement ~euid ~parent_mode ~parent_uid
    ~child_uid =
  if euid = 0 then true
  else if parent_mode land 0o1000 = 0 || parent_uid = euid then true
  else child_uid = euid

(* current_user_can_modify: owner always; faccessat2 success
   yes; EACCES/EROFS no; anything else propagates. *)
type faccessat2_outcome = Faccess_ok | Faccess_eacces | Faccess_erofs
  | Faccess_other of string

let current_user_can_modify ~owner_uid ~euid ~faccessat2 =
  if owner_uid = euid then Ok true
  else
    match faccessat2 with
    | Faccess_ok -> Ok true
    | Faccess_eacces | Faccess_erofs -> Ok false
    | Faccess_other err -> Error err

let current_user_can_replace_child ~parent_can_modify ~sticky_allows =
  (match parent_can_modify with Ok v -> v | Error _ -> true)
  && (match sticky_allows with Ok v -> v | Error _ -> true)

(* both_allow: policy-first only once the policy is resolved
   or known read-only; short-circuits in that order. *)
let both_allow ~policy_first ~policy_allows ~host_allows =
  if policy_first then policy_allows () && host_allows ()
  else host_allows () && policy_allows ()

let policy_is_read_only ~kind_restricted ~entry_access_can_write =
  kind_restricted && not (List.exists (fun can_write -> can_write)
                            entry_access_can_write)

(* policy_can_write: unresolved policy counts as writable;
   full-disk, a previous project root, or any writable root
   covering the path grants. *)
let policy_can_write ~resolved ~full_disk_write ~previous_projects
    ~writable_roots path =
  match resolved with
  | None -> true
  | Some () ->
      full_disk_write
      || List.exists (fun root -> P.path_starts_with path root) previous_projects
      || List.exists
           (fun wr -> P.writable_root_is_path_writable wr path)
           writable_roots

(* Checkout rejection: only the system bwrap program, only
   when the resolved program is host-modifiable, and any
   ancestor carrying .git disqualifies. *)
let checkout_bwrap_rejected ~program ~program_can_modify ~ancestor_has_git =
  program = system_bwrap_program && program_can_modify && ancestor_has_git

(* ================= guardian decision.rs ================= *)

let approval_review_thread_name = "codex-approval-review"

(* spawn_approval_decision: a spawn failure is logged and the
   receiver is still returned; no decision ever arrives on
   it.  It is not converted into an allow or a user prompt. *)
type spawn_outcome = Spawned | Spawn_failed of string

let spawn_approval_decision ~spawn =
  match spawn () with
  | Ok () -> (Spawned, true)
  | Error err -> (Spawn_failed err, true)

type request_kind =
  | Req_exec_command
  | Req_write_stdin
  | Req_apply_patch
  | Req_mcp_tool_call
  | Req_native_tool_call
  | Req_request_permissions
  | Req_network_access

(* Timing attribution: network display identity differs from
   its owning tool invocation. *)
let decide_approval_timing_call_id ~request ~network_trigger_call_id
    ~tool_call_id =
  match request with
  | Ok Req_network_access -> network_trigger_call_id
  | Ok _ | Error _ -> tool_call_id

(* A network decision can outlive its tool timer; unattributed
   reviews are blocked for their full lifetime too. *)
let review_blocker_started ~request ~review_timing_present =
  (match request with Ok Req_network_access -> true | _ -> false)
  || not review_timing_present

(* MCP requirements: an MCP call, or a failed request in the
   MCP / computer-use category, keeps the issuing turn's
   requirements alongside the live ones. *)
let mcp_requirements_included ~request ~category_is_mcp_or_computer_use =
  match request with
  | Ok Req_mcp_tool_call -> true
  | Ok _ -> false
  | Error _ -> category_is_mcp_or_computer_use

let require_guardian ~options_require_guardian ~model_requires_review
    ~approvals_reviewer_can_set_user =
  options_require_guardian || model_requires_review
  || List.exists
       (fun can_set -> match can_set with Ok () -> false | Error _ -> true)
       approvals_reviewer_can_set_user

(* Full access suppresses the attached reviewer, unless
   encrypted review is required. *)
let guardian_full_access ~has_full_access ~require_guardian
    ~encrypted_mcp_call_present =
  has_full_access && not (require_guardian && encrypted_mcp_call_present)

let attached_reviewer_consulted ~full_access ~attached_present =
  (not full_access) && attached_present

(* require_synchronous_review: options, hook-rewritten input,
   or an attached reviewer force it; otherwise a serving
   assessment must still match retained context, permissions,
   current score authorization, and (for MCP) the owner
   environment permissions. *)
let require_synchronous_review ~options_require_synchronous
    ~hook_rewrote_input ~attached_reviewer_present ~assessment_present
    ~retained_context_complete ~permissions_match ~score_authorization_match
    ~mcp_owner_permissions_match =
  if
    options_require_synchronous || hook_rewrote_input
    || attached_reviewer_present
  then true
  else if not assessment_present then false
  else
    (not retained_context_complete)
    || (not permissions_match)
    || (not score_authorization_match)
    || not mcp_owner_permissions_match

(* Cancellation is enforced after extension callbacks too,
   including cached decisions: Abort overrides. *)
type review_decision = Approved | Denied | Abort_decision

let enforce_cancellation ~history_reset_cancelled ~cancellation_cancelled
    decision =
  if history_reset_cancelled || cancellation_cancelled then
    Some Abort_decision
  else decision

(* None requests the existing user flow; no contributor is
   never an implicit allow. *)
let no_contributor_decision = None

(* ================= negative probes ================= *)

type probe = { probe_name : string; probe_passed : bool }

let rule ?(canonical = false) ?(justification = None) first rest decision :
    E.prefix_rule =
  { pattern = { canonical_matching = canonical; first; rest };
    decision;
    justification }

let keyed entries =
  { empty_keyed_policy with entries }

let negative_probes =
  [ { probe_name = "decision-parse-rejects-prompt-user-spelling";
      probe_passed =
        decision_parse "prompt-user" = Error (E.Invalid_decision "prompt-user")
        && decision_serde_name E.Prompt_user = "prompt-user"
        && decision_parse "allow" = Ok E.Allow
        && E.decision_parse "prompt-user"
           = Error (E.Invalid_decision "prompt-user") };
    { probe_name = "decision-ord-max-forbidden-wins";
      probe_passed =
        decision_max E.Prompt_user E.Prompt = E.Prompt_user
        && decision_max E.Allow E.Forbidden = E.Forbidden
        && evaluation_from_matches
             [ E.Heuristics_rule_match { command = [ "x" ]; decision = E.Prompt };
               E.Prefix_rule_match
                 { matched_prefix = [ "x" ];
                   decision = E.Forbidden;
                   resolved_program = None;
                   justification = None } ]
           |> fun ev -> ev.decision = E.Forbidden && evaluation_is_match ev };
    { probe_name = "evaluation-empty-matches-panics";
      probe_passed =
        (try
           ignore (evaluation_from_matches []);
           false
         with Failure msg ->
           msg = "invariant failed: matched_rules must be non-empty") };
    { probe_name = "windows-lookup-key-suffix-and-case";
      probe_passed =
        executable_lookup_key_windows "Git.EXE" = "git"
        && executable_lookup_key_windows ".exe" = ""
        && executable_lookup_key_windows "tool.cmd.exe" = "tool.cmd"
        && executable_lookup_key_windows "tool.ps1" = "tool.ps1"
        && executable_lookup_key "Git.EXE" = "Git.EXE" };
    { probe_name = "path-lookup-key-file-name-edges";
      probe_passed =
        List.for_all
          (fun (path, expected) ->
            executable_path_lookup_key path = expected
            && E.executable_path_lookup_key path = expected)
          [ ("/usr/bin/git", Some "git");
            ("/usr/bin/git/", Some "git");
            ("a/.", Some "a");
            ("a/./", Some "a");
            ("./git", Some "git");
            (".hidden", Some ".hidden");
            ("a/..", None);
            ("..", None);
            (".", None);
            ("./", None);
            ("/", None);
            ("", None);
            ("/usr/bin/\xffgit", None) ] };
    { probe_name = "canonical-matching-folds-case-and-accents";
      probe_passed =
        (let policy =
           keyed [ ("GIT", rule ~canonical:true "GIT" [ E.Single "status" ]
                      E.Forbidden) ]
         in
         matches_for_command_with_options policy [ "git"; "STATUS" ]
           ~heuristics_fallback:None default_match_options
         <> []
         && matches_for_command_with_options policy [ "git"; "statusx" ]
              ~heuristics_fallback:None default_match_options
            = []) };
    { probe_name = "non-canonical-matching-is-exact";
      probe_passed =
        (let policy = keyed [ ("git", rule "git" [] E.Allow) ] in
         matches_for_command_with_options policy [ "GIT" ]
           ~heuristics_fallback:None default_match_options
         = []) };
    { probe_name = "alts-token-matches-any-alternative";
      probe_passed =
        matches_prefix
          { E.canonical_matching = false;
            first = "git";
            rest = [ E.Alts [ "status"; "diff" ] ] }
          [ "git"; "diff"; "extra" ]
        = Some [ "git"; "diff" ]
        && matches_prefix
             { E.canonical_matching = false;
               first = "git";
               rest = [ E.Alts [] ] }
             [ "git"; "diff" ]
           = None };
    { probe_name = "prefix-shorter-than-pattern-never-matches";
      probe_passed =
        matches_prefix
          { E.canonical_matching = false;
            first = "git";
            rest = [ E.Single "remote"; E.Single "add" ] }
          [ "git"; "remote" ]
        = None };
    { probe_name = "exact-match-suppresses-host-fallback";
      probe_passed =
        (let policy =
           { entries =
               [ ("/usr/bin/git", rule "/usr/bin/git" [] E.Allow);
                 ("git", rule "git" [] E.Forbidden) ];
             network_rules = [];
             host_executables_by_name = [] }
         in
         let matched =
           matches_for_command_with_options policy [ "/usr/bin/git" ]
             ~heuristics_fallback:None
             { resolve_host_executables = true }
         in
         List.length matched = 1
         && rule_match_decision (List.hd matched) = E.Allow) };
    { probe_name = "host-fallback-resolves-and-stamps-program";
      probe_passed =
        (let policy = keyed [ ("git", rule "git" [] E.Prompt) ] in
         match
           matches_for_command_with_options policy [ "/opt/tools/git" ]
             ~heuristics_fallback:None
             { resolve_host_executables = true }
         with
         | [ E.Prefix_rule_match { resolved_program = Some p; _ } ] ->
             p = "/opt/tools/git"
         | _ -> false) };
    { probe_name = "host-declaration-restricts-fallback-path";
      probe_passed =
        (let policy =
           { entries = [ ("git", rule "git" [] E.Allow) ];
             network_rules = [];
             host_executables_by_name = [ ("git", [ "/usr/bin/git" ]) ] }
         in
         matches_for_command_with_options policy [ "/tmp/git" ]
           ~heuristics_fallback:None { resolve_host_executables = true }
         = []
         && matches_for_command_with_options policy [ "/usr/bin/git" ]
              ~heuristics_fallback:None { resolve_host_executables = true }
            <> []) };
    { probe_name = "heuristics-only-when-nothing-matches";
      probe_passed =
        (let policy = keyed [ ("git", rule "git" [] E.Allow) ] in
         let fallback _ = E.Forbidden in
         (check policy [ "git" ] ~heuristics_fallback:fallback).decision
         = E.Allow
         && (check policy [ "rm" ] ~heuristics_fallback:fallback).decision
            = E.Forbidden
         && not
              (evaluation_is_match
                 (check policy [ "rm" ] ~heuristics_fallback:fallback))) };
    { probe_name = "check-multiple-aggregates-max";
      probe_passed =
        (let policy =
           keyed
             [ ("git", rule "git" [] E.Allow);
               ("rm", rule "rm" [] E.Prompt_user) ]
         in
         (check_multiple_with_options policy [ [ "git" ]; [ "rm" ] ]
            ~heuristics_fallback:(fun _ -> E.Allow) default_match_options)
           .decision
         = E.Prompt_user) };
    { probe_name = "allowed-prefixes-sorted-deduped-allow-only";
      probe_passed =
        get_allowed_prefixes
          (keyed
             [ ("git", rule "git" [ E.Alts [ "status"; "diff" ] ] E.Allow);
               ("git", rule "git" [ E.Alts [ "status"; "diff" ] ] E.Allow);
               ("rm", rule "rm" [] E.Forbidden);
               ("ls", rule "ls" [] E.Allow) ])
        = [ [ "git"; "[status|diff]" ]; [ "ls" ] ] };
    { probe_name = "add-prefix-rule-empty-rejected";
      probe_passed =
        add_prefix_rule empty_keyed_policy [] E.Allow
        = Error (E.Invalid_pattern "prefix cannot be empty") };
    { probe_name = "network-host-normalization-edges";
      probe_passed =
        List.for_all
          (fun (raw, expected) ->
            normalize_network_rule_host raw = expected
            && E.normalize_network_rule_host raw = expected)
          [ (" Example.COM.:443 ", Ok "example.com");
            ("[::1]:443", Ok "::1");
            ("::1", Ok "::1");
            ("example.com:0", Ok "example.com");
            ("example.com:ssh", Ok "example.com:ssh");
            ("*.example.com",
             Error
               (E.Invalid_rule
                  "network_rule host must be a specific host; wildcards \
                   are not allowed"));
            ("https://example.com",
             Error
               (E.Invalid_rule
                  "network_rule host must be a hostname or IP literal \
                   (without scheme or path)"));
            ("[::1",
             Error
               (E.Invalid_rule
                  "network_rule host has an invalid bracketed IPv6 literal"));
            ("  ", Error (E.Invalid_rule "network_rule host cannot be empty")) ] };
    { probe_name = "network-protocol-aliases-and-rejection";
      probe_passed =
        network_rule_protocol_parse "https_connect" = Ok E.Https
        && network_rule_protocol_parse "http-connect" = Ok E.Https
        && network_rule_protocol_as_policy_string E.Socks5_udp = "socks5_udp"
        && (match network_rule_protocol_parse "udp" with
            | Error (E.Invalid_rule msg) -> B.contains msg "(got udp)"
            | _ -> false) };
    { probe_name = "compiled-domains-last-wins-prompt-noop";
      probe_passed =
        (let policy =
           { empty_keyed_policy with
             network_rules =
               [ { E.host = "a.example"; protocol = E.Https;
                   decision = E.Forbidden; justification = None };
                 { E.host = "b.example"; protocol = E.Https;
                   decision = E.Prompt; justification = None };
                 { E.host = "a.example"; protocol = E.Https;
                   decision = E.Allow; justification = None } ] }
         in
         compiled_network_domains policy = ([ "a.example" ], [])
         && E.compiled_network_domains
              { E.empty_policy with
                E.network_rules = policy.network_rules }
            = ([ "a.example" ], [])) };
    { probe_name = "add-network-rule-blank-justification-rejected";
      probe_passed =
        (match
           add_network_rule empty_keyed_policy ~host:"a.example"
             ~protocol:E.Https ~decision:E.Allow ~justification:(Some "  ")
         with
         | Error (E.Invalid_rule "justification cannot be empty") -> true
         | _ -> false) };
    { probe_name = "merge-overlay-network-and-host-executables";
      probe_passed =
        (let base =
           { entries = [ ("git", rule "git" [] E.Allow) ];
             network_rules = [];
             host_executables_by_name = [ ("git", [ "/usr/bin/git" ]) ] }
         in
         let overlay =
           { entries = [ ("rm", rule "rm" [] E.Forbidden) ];
             network_rules =
               [ { E.host = "a.example"; protocol = E.Https;
                   decision = E.Forbidden; justification = None } ];
             host_executables_by_name = [ ("git", [ "/opt/git" ]) ] }
         in
         let merged = merge_overlay base overlay in
         List.length merged.entries = 2
         && List.assoc_opt "git" merged.host_executables_by_name
            = Some [ "/opt/git" ]
         && compiled_network_domains merged = ([], [ "a.example" ])) };
    { probe_name = "validate-examples-nul-unable-to-render";
      probe_passed =
        (let policy = keyed [ ("git", rule "git" [] E.Allow) ] in
         (match validate_match_examples policy [] [ [ "git\000x" ] ] with
          | Error (E.Example_did_not_match { examples; _ }) ->
              examples = [ "unable to render example" ]
          | _ -> false)
         && (match
               E.validate_match_examples
                 { E.empty_policy with
                   E.rules = [ rule "git" [] E.Allow ] }
                 [] [ [ "git\000x" ] ]
             with
             | Error (E.Example_did_not_match { examples; _ }) ->
                 examples = [ "unable to render example" ]
             | _ -> false)
         && E.shlex_try_join [ "a\000b" ] = None
         && E.render_example [ "git"; "status" ] = "git status") };
    { probe_name = "validate-not-match-first-match-errors";
      probe_passed =
        (let policy = keyed [ ("git", rule "git" [] E.Allow) ] in
         validate_not_match_examples policy [ [ "ls" ] ] = Ok ()
         && (match validate_not_match_examples policy [ [ "git" ] ] with
             | Error (E.Example_did_match { example; _ }) -> example = "git"
             | _ -> false)) };
    { probe_name = "preserves-managed-weakening-exact-path";
      probe_passed =
        (let managed = keyed [ ("git", rule "git" [] E.Forbidden) ] in
         let snapshot =
           keyed
             [ ("git", rule "git" [] E.Forbidden);
               ("/usr/bin/git", rule "/usr/bin/git" [] E.Allow) ]
         in
         not (preserves_managed_requirements snapshot managed)
         && preserves_managed_requirements managed managed) };
    { probe_name = "preserves-managed-network-denial-override";
      probe_passed =
        (let deny : E.network_rule =
           { host = "a.example"; protocol = E.Https;
             decision = E.Forbidden; justification = None }
         in
         let managed = { empty_keyed_policy with network_rules = [ deny ] } in
         let snapshot =
           { empty_keyed_policy with
             network_rules =
               [ deny; { deny with E.decision = E.Allow } ] }
         in
         not (preserves_managed_requirements snapshot managed)) };
    { probe_name = "requirements-fingerprint-order-independent";
      probe_passed =
        (let a =
           keyed
             [ ("git", rule "git" [] E.Allow);
               ("rm", rule "rm" [] E.Forbidden) ]
         in
         let b =
           keyed
             [ ("rm", rule "rm" [] E.Forbidden);
               ("git", rule "git" [] E.Allow) ]
         in
         requirements_equal a b
         && not
              (requirements_equal a
                 (keyed [ ("git", rule "git" [] E.Prompt) ]))) };
    { probe_name = "bwrap-warning-order-wsl1-missing-namespace";
      probe_passed =
        system_bwrap_warning_for_path ~wsl1:true
          ~has_user_namespace_access:false None
        = Some wsl1_bwrap_warning
        && system_bwrap_warning_for_path ~wsl1:false
             ~has_user_namespace_access:false None
           = Some missing_bwrap_warning
        && system_bwrap_warning_for_path ~wsl1:false
             ~has_user_namespace_access:false (Some "/usr/bin/bwrap")
           = Some user_namespace_warning
        && system_bwrap_warning_for_path ~wsl1:false
             ~has_user_namespace_access:true (Some "/usr/bin/bwrap")
           = None
        && system_bwrap_warning ~requires_platform_sandbox:false
             ~find_system_bwrap:(fun () -> None) ~wsl1:true
             ~has_user_namespace_access:false
           = None };
    { probe_name = "wsl1-first-marker-decides";
      probe_passed =
        proc_version_indicates_wsl1 "Linux microsoft WSL2" = false
        && proc_version_indicates_wsl1 "Linux WSL1 microsoft-standard" = true
        && proc_version_indicates_wsl1 "Linux microsoft" = true
        && proc_version_indicates_wsl1 "Linux microsoft-standard" = false
        && proc_version_indicates_wsl1 "Linux WSL" = false
        && proc_version_indicates_wsl1 "Linux wslx WSL1" = true };
    { probe_name = "probe-outcome-allowances-kept";
      probe_passed =
        probe_has_user_namespace_access Probe_spawn_error
        && probe_has_user_namespace_access Probe_timeout
        && probe_has_user_namespace_access Probe_try_wait_error
        && probe_has_user_namespace_access
             (Probe_finished { success = false; stderr = "unrelated" })
        && not
             (probe_has_user_namespace_access
                (Probe_finished
                   { success = false;
                     stderr = "bwrap: No permissions to create a new namespace" }))
        && user_namespace_probe_args
           = [ "--unshare-user"; "--unshare-net"; "--ro-bind"; "/"; "/";
               "/bin/true" ]
        && system_bwrap_probe_timeout_ms = 500
        && system_bwrap_probe_stderr_limit_bytes = 65536 };
    { probe_name = "join-search-paths-colon-disqualifies";
      probe_passed =
        join_search_paths [ "/a:b"; "/c" ] = None
        && join_search_paths [ "/a"; "/c" ] = Some "/a:/c"
        && split_search_paths "/a::/c" = [ "/a"; ""; "/c" ]
        && find_executable_in_search_paths ~search_paths:[ "/a:b" ]
             ~cwd_is_root:false ~policy_resolution_failed:false []
           = None };
    { probe_name = "candidate-selection-rejections-and-policy-failure";
      probe_passed =
        (let clean =
           { lookup_replaceable = false;
             alias_under_cwd = false;
             alias_file_writable = false;
             alias_replaceable = false;
             program_under_cwd = false;
             program_file_writable = false;
             program_replaceable = false;
             checkout_bwrap = false }
         in
         candidate_accepted ~cwd_is_root:false clean
         && not
              (candidate_accepted ~cwd_is_root:false
                 { clean with lookup_replaceable = true })
         && candidate_accepted ~cwd_is_root:true
              { clean with alias_under_cwd = true; program_under_cwd = true }
         && not
              (candidate_accepted ~cwd_is_root:false
                 { clean with checkout_bwrap = true })
         && find_executable_in_search_paths ~search_paths:[ "/usr/bin" ]
              ~cwd_is_root:false ~policy_resolution_failed:true
              [ ("/usr/bin/bwrap", clean) ]
            = None) };
    { probe_name = "host-modifiable-true-wins-over-unknown";
      probe_passed =
        host_modifiable [ Error "e1"; Ok true ] = Ok true
        && host_modifiable [ Error "e1"; Error "e2"; Ok false ] = Error "e2"
        && host_modifiable [ Ok false; Ok false ] = Ok false
        && host_modifiable [] = Ok false };
    { probe_name = "host-writable-and-replace-entry-unsupported";
      probe_passed =
        host_writable ~can_modify:false ~mount_readonly:false
          ~immutable:true ~append:false ~verity:false
        = Ok false
        && host_writable ~can_modify:true ~mount_readonly:true
             ~immutable:false ~append:false ~verity:false
           = Ok false
        && host_writable ~can_modify:true ~mount_readonly:false
             ~immutable:true ~append:false ~verity:false
           = Error "Unsupported"
        && host_can_replace_entry ~parent_writable:true ~sticky_allows:true
             ~is_symlink:true ~immutable:false ~append:false
             ~mount_root_mask_known:false ~is_mount_root:false
           = Ok true
        && host_can_replace_entry ~parent_writable:true ~sticky_allows:true
             ~is_symlink:false ~immutable:false ~append:false
             ~mount_root_mask_known:true ~is_mount_root:true
           = Ok false
        && host_can_replace_entry ~parent_writable:true ~sticky_allows:true
             ~is_symlink:false ~immutable:false ~append:false
             ~mount_root_mask_known:false ~is_mount_root:false
           = Error "Unsupported" };
    { probe_name = "sticky-and-owner-modify-rules";
      probe_passed =
        sticky_directory_allows_replacement ~euid:0 ~parent_mode:0o1755
          ~parent_uid:1 ~child_uid:2
        && sticky_directory_allows_replacement ~euid:1000 ~parent_mode:0o755
             ~parent_uid:1 ~child_uid:2
        && sticky_directory_allows_replacement ~euid:1000 ~parent_mode:0o1755
             ~parent_uid:1000 ~child_uid:2
        && sticky_directory_allows_replacement ~euid:1000 ~parent_mode:0o1755
             ~parent_uid:1 ~child_uid:1000
        && not
             (sticky_directory_allows_replacement ~euid:1000
                ~parent_mode:0o1755 ~parent_uid:1 ~child_uid:2)
        && current_user_can_modify ~owner_uid:1000 ~euid:1000
             ~faccessat2:Faccess_eacces
           = Ok true
        && current_user_can_modify ~owner_uid:1 ~euid:1000
             ~faccessat2:Faccess_erofs
           = Ok false
        && current_user_can_modify ~owner_uid:1 ~euid:1000
             ~faccessat2:(Faccess_other "EIO")
           = Error "EIO"
        && current_user_can_replace_child ~parent_can_modify:(Error "EIO")
             ~sticky_allows:(Ok true) };
    { probe_name = "both-allow-order-and-policy-can-write";
      probe_passed =
        (let order = ref [] in
         let policy () =
           order := !order @ [ "policy" ];
           false
         in
         let host () =
           order := !order @ [ "host" ];
           true
         in
         (not (both_allow ~policy_first:true ~policy_allows:policy
                 ~host_allows:host))
         && !order = [ "policy" ]
         && policy_can_write ~resolved:None ~full_disk_write:false
              ~previous_projects:[] ~writable_roots:[] "/anywhere"
         && policy_can_write ~resolved:(Some ()) ~full_disk_write:false
              ~previous_projects:[ "/old/project" ] ~writable_roots:[]
              "/old/project/bin/bwrap"
         && not
              (policy_can_write ~resolved:(Some ()) ~full_disk_write:false
                 ~previous_projects:[ "/old/project" ] ~writable_roots:[]
                 "/usr/bin/bwrap")
         && policy_is_read_only ~kind_restricted:true
              ~entry_access_can_write:[ false; false ]
         && not
              (policy_is_read_only ~kind_restricted:true
                 ~entry_access_can_write:[ false; true ])) };
    { probe_name = "checkout-rejection-scope";
      probe_passed =
        checkout_bwrap_rejected ~program:"bwrap" ~program_can_modify:true
          ~ancestor_has_git:true
        && not
             (checkout_bwrap_rejected ~program:"git" ~program_can_modify:true
                ~ancestor_has_git:true)
        && not
             (checkout_bwrap_rejected ~program:"bwrap"
                ~program_can_modify:false ~ancestor_has_git:true) };
    { probe_name = "guardian-spawn-failure-not-an-allow";
      probe_passed =
        spawn_approval_decision ~spawn:(fun () -> Error "EAGAIN")
        = (Spawn_failed "EAGAIN", true)
        && approval_review_thread_name = "codex-approval-review"
        && no_contributor_decision = None };
    { probe_name = "guardian-timing-and-blocker-attribution";
      probe_passed =
        decide_approval_timing_call_id ~request:(Ok Req_network_access)
          ~network_trigger_call_id:(Some "trigger") ~tool_call_id:(Some "tool")
        = Some "trigger"
        && decide_approval_timing_call_id ~request:(Ok Req_exec_command)
             ~network_trigger_call_id:(Some "trigger")
             ~tool_call_id:(Some "tool")
           = Some "tool"
        && decide_approval_timing_call_id ~request:(Error "bad")
             ~network_trigger_call_id:None ~tool_call_id:(Some "tool")
           = Some "tool"
        && review_blocker_started ~request:(Ok Req_network_access)
             ~review_timing_present:true
        && review_blocker_started ~request:(Ok Req_exec_command)
             ~review_timing_present:false
        && not
             (review_blocker_started ~request:(Ok Req_exec_command)
                ~review_timing_present:true) };
    { probe_name = "guardian-require-derivation";
      probe_passed =
        require_guardian ~options_require_guardian:false
          ~model_requires_review:true
          ~approvals_reviewer_can_set_user:[ Ok () ]
        && require_guardian ~options_require_guardian:false
             ~model_requires_review:false
             ~approvals_reviewer_can_set_user:[ Ok (); Error "locked" ]
        && not
             (require_guardian ~options_require_guardian:false
                ~model_requires_review:false
                ~approvals_reviewer_can_set_user:[ Ok () ])
        && mcp_requirements_included ~request:(Ok Req_mcp_tool_call)
             ~category_is_mcp_or_computer_use:false
        && mcp_requirements_included ~request:(Error "bad")
             ~category_is_mcp_or_computer_use:true
        && not
             (mcp_requirements_included ~request:(Ok Req_exec_command)
                ~category_is_mcp_or_computer_use:true) };
    { probe_name = "guardian-full-access-encrypted-review";
      probe_passed =
        guardian_full_access ~has_full_access:true ~require_guardian:false
          ~encrypted_mcp_call_present:true
        && not
             (guardian_full_access ~has_full_access:true
                ~require_guardian:true ~encrypted_mcp_call_present:true)
        && attached_reviewer_consulted ~full_access:false
             ~attached_present:true
        && not
             (attached_reviewer_consulted ~full_access:true
                ~attached_present:true) };
    { probe_name = "guardian-synchronous-review-assessment";
      probe_passed =
        (let base =
           require_synchronous_review ~options_require_synchronous:false
             ~hook_rewrote_input:false ~attached_reviewer_present:false
             ~assessment_present:true ~retained_context_complete:true
             ~permissions_match:true ~score_authorization_match:true
             ~mcp_owner_permissions_match:true
         in
         (not base)
         && require_synchronous_review ~options_require_synchronous:false
              ~hook_rewrote_input:true ~attached_reviewer_present:false
              ~assessment_present:false ~retained_context_complete:true
              ~permissions_match:true ~score_authorization_match:true
              ~mcp_owner_permissions_match:true
         && require_synchronous_review ~options_require_synchronous:false
              ~hook_rewrote_input:false ~attached_reviewer_present:false
              ~assessment_present:true ~retained_context_complete:true
              ~permissions_match:true ~score_authorization_match:false
              ~mcp_owner_permissions_match:true
         && require_synchronous_review ~options_require_synchronous:false
              ~hook_rewrote_input:false ~attached_reviewer_present:false
              ~assessment_present:true ~retained_context_complete:true
              ~permissions_match:true ~score_authorization_match:true
              ~mcp_owner_permissions_match:false
         && not
              (require_synchronous_review
                 ~options_require_synchronous:false ~hook_rewrote_input:false
                 ~attached_reviewer_present:false ~assessment_present:false
                 ~retained_context_complete:false ~permissions_match:false
                 ~score_authorization_match:false
                 ~mcp_owner_permissions_match:false)) };
    { probe_name = "guardian-cancellation-abort-overrides-cache";
      probe_passed =
        enforce_cancellation ~history_reset_cancelled:true
          ~cancellation_cancelled:false (Some Approved)
        = Some Abort_decision
        && enforce_cancellation ~history_reset_cancelled:false
             ~cancellation_cancelled:true None
           = Some Abort_decision
        && enforce_cancellation ~history_reset_cancelled:false
             ~cancellation_cancelled:false (Some Denied)
           = Some Denied
        && enforce_cancellation ~history_reset_cancelled:false
             ~cancellation_cancelled:false None
           = None };
    { probe_name = "production-agreement-evaluation-table";
      probe_passed =
        (let production =
           { E.empty_policy with
             E.rules =
               [ rule "git" [ E.Single "status" ] E.Allow;
                 rule "rm" [] E.Forbidden ] }
         in
         let keyed_policy =
           keyed
             [ ("git", rule "git" [ E.Single "status" ] E.Allow);
               ("rm", rule "rm" [] E.Forbidden) ]
         in
         List.for_all
           (fun cmd ->
             (check keyed_policy cmd ~heuristics_fallback:(fun _ -> E.Prompt))
               .decision
             = (E.check production cmd
                  ~heuristics_fallback:(fun _ -> E.Prompt))
                 .E.decision)
           [ [ "git"; "status" ]; [ "git"; "push" ]; [ "rm"; "-rf" ];
             [ "ls" ] ]) } ]

let negative_probes_pass =
  List.for_all (fun probe -> probe.probe_passed) negative_probes
  && not platform_verified
