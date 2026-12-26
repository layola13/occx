(* Execpolicy policy engine + PolicyParser (unit-test
   round 20, 2026-12-27).  Upstream 52baeae:
   execpolicy/src/parser.rs (Starlark globals
   prefix_rule / network_rule / host_executable) over
   execpolicy-rules/src/{decision,error,executable_name,
   policy,rule}.rs.  Previously this partition carried
   only validation fragments (codex_cli_execpolicy_bodies)
   and classified matched rules as integrator inputs; the
   matching engine itself now lives here so the basic.rs
   parser/engine cases run for real.

   Starlark surface: the three policy globals with
   positional/keyword arguments, string/list/bool/None/
   int literals, comments, trailing commas, f-strings
   without interpolation.  General Starlark programs
   (assignments, control flow, other builtins) are
   rejected fail-closed rather than evaluated; upstream
   evaluates them under the standard globals.  That is a
   registered residual, never a silent accept: a policy
   file using them errors here instead of loading with
   different rules.  Semantic validation order, error
   wording, example validation after each parse call
   (not_match before match, host declarations from the
   same file visible), first-token alias expansion,
   exact-before-host resolution, canonical matching
   (NFD, full case folding, NFD) and managed-requirement
   preservation follow upstream 1:1.  Windows executable
   lookup folding is a cfg arm not executable on Linux,
   matching upstream. *)

module B = Codex_cli_execpolicy_bodies

type decision = B.decision =
  | Allow
  | Prompt
  | Prompt_user
  | Forbidden

type pattern_token = Single of string | Alts of string list

type prefix_rule = {
  pr_canonical_matching : bool;
  pr_first : string;
  pr_rest : pattern_token list;
  pr_decision : decision;
  pr_justification : string option;
}

type network_rule = {
  nr_host : string;
  nr_protocol : B.network_protocol;
  nr_decision : decision;
  nr_justification : string option;
}

type rule_match =
  | Prefix_rule_match of {
      matched_prefix : string list;
      match_decision : decision;
      resolved_program : string option;
      match_justification : string option;
    }
  | Heuristics_rule_match of {
      command : string list;
      match_decision : decision;
    }

type evaluation = {
  eval_decision : decision;
  matched_rules : rule_match list;
}

type policy = {
  (* Insertion-ordered program -> rules (MultiMap). *)
  pol_rules : (string * prefix_rule list) list;
  pol_network_rules : network_rule list;
  pol_host_executables : (string * string list) list;
}

type parse_error = {
  pe_message : string;
  pe_location : B.error_location option;
}

let error message = Error { pe_message = message; pe_location = None }

let decision_rank = B.decision_rank

(* ---- UTF-8 codec (invalid bytes pass through as
   single-byte codepoints; upstream tokens are valid
   UTF-8 by construction) ---- *)

let utf8_decode s =
  let n = String.length s in
  let rec loop i acc =
    if i >= n then List.rev acc
    else
      let b = Char.code s.[i] in
      let cont j =
        j < n && Char.code s.[j] land 0xC0 = 0x80
      in
      let byte j = Char.code s.[j] land 0x3F in
      if b < 0x80 then loop (i + 1) (b :: acc)
      else if b land 0xE0 = 0xC0 && cont (i + 1) then
        let cp = ((b land 0x1F) lsl 6) lor byte (i + 1) in
        if cp >= 0x80 then loop (i + 2) (cp :: acc)
        else loop (i + 1) (b :: acc)
      else if
        b land 0xF0 = 0xE0 && cont (i + 1) && cont (i + 2)
      then
        let cp =
          ((b land 0x0F) lsl 12)
          lor (byte (i + 1) lsl 6) lor byte (i + 2)
        in
        if cp >= 0x800 && not (cp >= 0xD800 && cp <= 0xDFFF)
        then loop (i + 3) (cp :: acc)
        else loop (i + 1) (b :: acc)
      else if
        b land 0xF8 = 0xF0 && cont (i + 1) && cont (i + 2)
        && cont (i + 3)
      then
        let cp =
          ((b land 0x07) lsl 18)
          lor (byte (i + 1) lsl 12)
          lor (byte (i + 2) lsl 6) lor byte (i + 3)
        in
        if cp >= 0x10000 && cp <= 0x10FFFF then
          loop (i + 4) (cp :: acc)
        else loop (i + 1) (b :: acc)
      else loop (i + 1) (b :: acc)
  in
  loop 0 []

let utf8_encode cps =
  let buf = Buffer.create 32 in
  List.iter
    (fun cp ->
      if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
      else if cp < 0x800 then begin
        Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
        Buffer.add_char buf
          (Char.chr (0x80 lor (cp land 0x3F)))
      end
      else if cp < 0x10000 then begin
        Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
        Buffer.add_char buf
          (Char.chr (0x80 lor (cp land 0x3F)))
      end
      else begin
        Buffer.add_char buf (Char.chr (0xF0 lor (cp lsr 18)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
        Buffer.add_char buf
          (Char.chr (0x80 lor (cp land 0x3F)))
      end)
    cps;
  Buffer.contents buf

(* ---- canonical matching: NFD, full case fold, NFD
   (rule.rs canonical_key) ---- *)

let parse_packed packed =
  let table = Hashtbl.create 4096 in
  if packed <> "" then
    List.iter
      (fun entry ->
        match String.index_opt entry ':' with
        | None -> ()
        | Some idx ->
            let key =
              int_of_string
                ("0x" ^ String.sub entry 0 idx)
            in
            let rest =
              String.sub entry (idx + 1)
                (String.length entry - idx - 1)
            in
            let values =
              List.map
                (fun hex -> int_of_string ("0x" ^ hex))
                (String.split_on_char ',' rest)
            in
            Hashtbl.replace table key values)
      (String.split_on_char ';' packed);
  table

let decomposition_table =
  lazy
    (parse_packed
       Codex_cli_execpolicy_canonical_tables
       .decomposition_packed)

let case_folding_table =
  lazy
    (parse_packed
       Codex_cli_execpolicy_canonical_tables
       .case_folding_packed)

let combining_class_table =
  lazy
    (parse_packed
       Codex_cli_execpolicy_canonical_tables
       .combining_class_packed)

let combining_class cp =
  match
    Hashtbl.find_opt (Lazy.force combining_class_table) cp
  with
  | Some (ccc :: _) -> ccc
  | _ -> 0

let rec decompose_cp cp =
  if cp >= 0xAC00 && cp < 0xAC00 + 11172 then begin
    let s_index = cp - 0xAC00 in
    let lead = 0x1100 + (s_index / 588) in
    let vowel = 0x1161 + (s_index mod 588 / 28) in
    let trail = s_index mod 28 in
    if trail = 0 then [ lead; vowel ]
    else [ lead; vowel; 0x11A7 + trail ]
  end
  else
    match
      Hashtbl.find_opt (Lazy.force decomposition_table) cp
    with
    | Some parts -> List.concat_map decompose_cp parts
    | None -> [ cp ]

let canonical_order cps =
  let arr = Array.of_list cps in
  for i = 1 to Array.length arr - 1 do
    let ccc = combining_class arr.(i) in
    if ccc <> 0 then begin
      let j = ref i in
      while
        !j > 0
        && combining_class arr.(!j - 1) > ccc
      do
        let tmp = arr.(!j - 1) in
        arr.(!j - 1) <- arr.(!j);
        arr.(!j) <- tmp;
        decr j
      done
    end
  done;
  Array.to_list arr

let nfd cps =
  canonical_order (List.concat_map decompose_cp cps)

let canonical_key token =
  let folded =
    List.concat_map
      (fun cp ->
        match
          Hashtbl.find_opt (Lazy.force case_folding_table)
            cp
        with
        | Some parts -> parts
        | None -> [ cp ])
      (nfd (utf8_decode token))
  in
  utf8_encode (nfd folded)

let tokens_equal canonical a b =
  if canonical then canonical_key a = canonical_key b
  else a = b

(* ---- absolute paths (utils/absolute-path: lexical
   normalization, relative resolved against cwd) ---- *)

let normalize_absolute_components components =
  let rec loop acc = function
    | [] -> List.rev acc
    | ("" | ".") :: rest -> loop acc rest
    | ".." :: rest -> (
        match acc with
        | _ :: tail -> loop tail rest
        | [] -> loop [] rest)
    | part :: rest -> loop (part :: acc) rest
  in
  "/" ^ String.concat "/" (loop [] components)

let absolutize path =
  let absolute =
    if String.starts_with ~prefix:"/" path then path
    else
      let cwd =
        try Sys.getcwd () with Sys_error _ -> "/"
      in
      cwd ^ "/" ^ path
  in
  normalize_absolute_components
    (String.split_on_char '/' absolute)

let path_basename path =
  let normalized = absolutize path in
  match String.rindex_opt normalized '/' with
  | Some idx when idx + 1 < String.length normalized ->
      Some
        (String.sub normalized (idx + 1)
           (String.length normalized - idx - 1))
  | _ -> None

(* executable_name.rs, non-Windows arm. *)
let executable_lookup_key raw = raw

let executable_path_lookup_key path = path_basename path

(* ---- policy construction ---- *)

let empty_policy =
  {
    pol_rules = [];
    pol_network_rules = [];
    pol_host_executables = [];
  }

let rules_for_program policy program =
  match List.assoc_opt program policy.pol_rules with
  | Some rules -> rules
  | None -> []

let insert_rule rules rule =
  let program = rule.pr_first in
  let rec loop = function
    | [] -> [ (program, [ rule ]) ]
    | (name, existing) :: rest when name = program ->
        (name, existing @ [ rule ]) :: rest
    | entry :: rest -> entry :: loop rest
  in
  loop rules

let add_prefix_rule policy prefix decision =
  match prefix with
  | [] ->
      Error
        {
          pe_message =
            "invalid pattern element: prefix cannot be \
             empty";
          pe_location = None;
        }
  | first :: rest ->
      let rule =
        {
          pr_canonical_matching = false;
          pr_first = first;
          pr_rest = List.map (fun t -> Single t) rest;
          pr_decision = decision;
          pr_justification = None;
        }
      in
      Ok
        {
          policy with
          pol_rules = insert_rule policy.pol_rules rule;
        }

let network_protocol_parse raw =
  match raw with
  | "http" -> Ok B.Http
  | "https" | "https_connect" | "http-connect" -> Ok B.Https
  | "socks5_tcp" -> Ok B.Socks5_tcp
  | "socks5_udp" -> Ok B.Socks5_udp
  | other ->
      error
        (Printf.sprintf
           "invalid rule: network_rule protocol must be \
            one of http, https, socks5_tcp, socks5_udp \
            (got %s)"
           other)

let add_network_rule policy ~host ~protocol ~decision
    ~justification =
  match B.normalize_network_rule_host host with
  | Error msg -> error msg
  | Ok host -> (
      match justification with
      | Some raw when B.trim_unicode_whitespace raw = "" ->
          error "invalid rule: justification cannot be empty"
      | _ ->
          Ok
            {
              policy with
              pol_network_rules =
                policy.pol_network_rules
                @ [
                    {
                      nr_host = host;
                      nr_protocol = protocol;
                      nr_decision = decision;
                      nr_justification = justification;
                    };
                  ];
            })

let set_host_executable_paths policy name paths =
  let rec loop = function
    | [] -> [ (name, paths) ]
    | (existing, _) :: rest when existing = name ->
        (name, paths) :: rest
    | entry :: rest -> entry :: loop rest
  in
  {
    policy with
    pol_host_executables =
      loop policy.pol_host_executables;
  }

let render_pattern_token = function
  | Single value -> value
  | Alts alternatives ->
      "[" ^ String.concat "|" alternatives ^ "]"

let get_allowed_prefixes policy =
  let prefixes =
    List.concat_map
      (fun (_program, rules) ->
        List.filter_map
          (fun rule ->
            if rule.pr_decision <> Allow then None
            else
              Some
                (rule.pr_first
                :: List.map render_pattern_token
                     rule.pr_rest))
          rules)
      policy.pol_rules
  in
  List.sort_uniq compare prefixes

let compiled_network_domains policy =
  let upsert entries host =
    List.filter (fun e -> e <> host) entries @ [ host ]
  in
  List.fold_left
    (fun (allowed, denied) rule ->
      match rule.nr_decision with
      | Allow ->
          ( upsert allowed rule.nr_host,
            List.filter (fun e -> e <> rule.nr_host) denied )
      | Forbidden ->
          ( List.filter (fun e -> e <> rule.nr_host) allowed,
            upsert denied rule.nr_host )
      | Prompt | Prompt_user -> (allowed, denied))
    ([], []) policy.pol_network_rules

let merge_overlay base overlay =
  let rules =
    List.fold_left
      (fun acc (_program, rules) ->
        List.fold_left insert_rule acc rules)
      base.pol_rules overlay.pol_rules
  in
  let hosts =
    List.fold_left
      (fun acc (name, paths) ->
        let rec loop = function
          | [] -> [ (name, paths) ]
          | (existing, _) :: rest when existing = name ->
              (name, paths) :: rest
          | entry :: rest -> entry :: loop rest
        in
        loop acc)
      base.pol_host_executables
      overlay.pol_host_executables
  in
  {
    pol_rules = rules;
    pol_network_rules =
      base.pol_network_rules @ overlay.pol_network_rules;
    pol_host_executables = hosts;
  }

(* ---- matching (policy.rs / rule.rs) ---- *)

let pattern_alternatives = function
  | Single expected -> [ expected ]
  | Alts alternatives -> alternatives

let matches_prefix rule cmd =
  let pattern_length = List.length rule.pr_rest + 1 in
  if List.length cmd < pattern_length then None
  else
    match cmd with
    | [] -> None
    | first :: rest ->
        if
          not
            (tokens_equal rule.pr_canonical_matching first
               rule.pr_first)
        then None
        else
          let rec loop tokens args =
            match (tokens, args) with
            | [], _ -> true
            | token :: tokens, arg :: args ->
                List.exists
                  (fun alt ->
                    tokens_equal
                      rule.pr_canonical_matching alt arg)
                  (pattern_alternatives token)
                && loop tokens args
            | _ :: _, [] -> false
          in
          if loop rule.pr_rest rest then
            Some
              (List.filteri
                 (fun i _ -> i < pattern_length)
                 cmd)
          else None

let rule_matches rule cmd =
  match matches_prefix rule cmd with
  | None -> None
  | Some matched_prefix ->
      Some
        (Prefix_rule_match
           {
             matched_prefix;
             match_decision = rule.pr_decision;
             resolved_program = None;
             match_justification = rule.pr_justification;
           })

let match_decision_of = function
  | Prefix_rule_match { match_decision; _ } -> match_decision
  | Heuristics_rule_match { match_decision; _ } ->
      match_decision

(* candidates: exact program rules first, then canonical
   rules keyed by a different spelling of the program. *)
let candidates policy program =
  let exact = rules_for_program policy program in
  let key = canonical_key program in
  let insensitive =
    List.concat_map
      (fun (name, rules) ->
        if name = program then []
        else if canonical_key name = key then
          List.filter
            (fun rule -> rule.pr_canonical_matching)
            rules
        else [])
      policy.pol_rules
  in
  exact @ insensitive

let host_executable_rules policy path =
  match executable_path_lookup_key path with
  | None -> None
  | Some basename -> (
      match
        List.assoc_opt basename policy.pol_host_executables
      with
      | Some paths when not (List.mem path paths) -> None
      | _ ->
          let rules =
            List.filter
              (fun rule ->
                rule.pr_first = basename
                ||
                match
                  List.assoc_opt
                    (executable_lookup_key rule.pr_first)
                    policy.pol_host_executables
                with
                | None -> true
                | Some paths -> List.mem path paths)
              (candidates policy basename)
          in
          Some (basename, rules))

let with_resolved_program resolved = function
  | Prefix_rule_match fields ->
      Prefix_rule_match
        { fields with resolved_program = Some resolved }
  | other -> other

let matches_for_command policy cmd heuristics_fallback
    ~resolve_host_executables =
  let exact =
    match cmd with
    | [] -> []
    | first :: _ ->
        List.filter_map
          (fun rule -> rule_matches rule cmd)
          (candidates policy first)
  in
  let matched =
    if exact <> [] then exact
    else if not resolve_host_executables then []
    else
      match cmd with
      | [] -> []
      | first :: rest -> (
          let program = absolutize first in
          match host_executable_rules policy program with
          | None -> []
          | Some (basename, rules) ->
              List.filter_map
                (fun rule ->
                  match
                    rule_matches rule (basename :: rest)
                  with
                  | None -> None
                  | Some m ->
                      Some (with_resolved_program program m))
                rules)
  in
  if matched = [] then
    match heuristics_fallback with
    | None -> []
    | Some fallback ->
        [
          Heuristics_rule_match
            { command = cmd; match_decision = fallback cmd };
        ]
  else matched

let evaluation_of_matches matched =
  match matched with
  | [] ->
      failwith
        "invariant failed: matched_rules must be non-empty"
  | _ ->
      let decision =
        List.fold_left
          (fun acc m ->
            if
              decision_rank (match_decision_of m)
              > decision_rank acc
            then match_decision_of m
            else acc)
          Allow matched
      in
      { eval_decision = decision; matched_rules = matched }

let check policy cmd fallback =
  evaluation_of_matches
    (matches_for_command policy cmd (Some fallback)
       ~resolve_host_executables:false)

let check_with_options policy cmd fallback
    ~resolve_host_executables =
  evaluation_of_matches
    (matches_for_command policy cmd (Some fallback)
       ~resolve_host_executables)

let check_multiple policy commands fallback =
  evaluation_of_matches
    (List.concat_map
       (fun cmd ->
         matches_for_command policy cmd (Some fallback)
           ~resolve_host_executables:false)
       commands)

let evaluation_is_match evaluation =
  List.exists
    (function
      | Prefix_rule_match _ -> true
      | Heuristics_rule_match _ -> false)
    evaluation.matched_rules

(* ---- managed requirements preservation ---- *)

let debug_string s = Printf.sprintf "%S" s

let debug_decision = function
  | Allow -> "Allow"
  | Prompt -> "Prompt"
  | Prompt_user -> "PromptUser"
  | Forbidden -> "Forbidden"

let debug_pattern_token = function
  | Single value ->
      Printf.sprintf "Single(%s)" (debug_string value)
  | Alts alternatives ->
      Printf.sprintf "Alts([%s])"
        (String.concat ", "
           (List.map debug_string alternatives))

let debug_prefix_rule rule =
  Printf.sprintf
    "PrefixRule { pattern: PrefixPattern { \
     canonical_matching: %b, first: %s, rest: [%s] }, \
     decision: %s, justification: %s }"
    rule.pr_canonical_matching
    (debug_string rule.pr_first)
    (String.concat ", "
       (List.map debug_pattern_token rule.pr_rest))
    (debug_decision rule.pr_decision)
    (match rule.pr_justification with
     | None -> "None"
     | Some j -> "Some(" ^ debug_string j ^ ")")

let debug_rule_match = function
  | Prefix_rule_match fields ->
      Printf.sprintf
        "PrefixRuleMatch { matched_prefix: [%s], \
         decision: %s, resolved_program: %s, \
         justification: %s }"
        (String.concat ", "
           (List.map debug_string fields.matched_prefix))
        (debug_decision fields.match_decision)
        (match fields.resolved_program with
         | None -> "None"
         | Some p -> "Some(" ^ debug_string p ^ ")")
        (match fields.match_justification with
         | None -> "None"
         | Some j -> "Some(" ^ debug_string j ^ ")")
  | Heuristics_rule_match fields ->
      Printf.sprintf
        "HeuristicsRuleMatch { command: [%s], decision: \
         %s }"
        (String.concat ", "
           (List.map debug_string fields.command))
        (debug_decision fields.match_decision)

let requirements_fingerprint policy =
  List.sort compare
    (List.concat_map
       (fun (program, rules) ->
         List.map
           (fun rule ->
             program ^ ":" ^ debug_prefix_rule rule)
           rules)
       policy.pol_rules)

let contains_prefix_rule policy program rule =
  List.mem rule (rules_for_program policy program)

let can_weaken_fallback exact fallback path_rules =
  if
    decision_rank exact.pr_decision
    >= decision_rank fallback.pr_decision
  then false
  else
    let length =
      max (List.length exact.pr_rest)
        (List.length fallback.pr_rest)
    in
    let overlap_at i =
      let source, filter =
        if
          i >= List.length exact.pr_rest
          || (i < List.length fallback.pr_rest
             && exact.pr_canonical_matching
             && not fallback.pr_canonical_matching)
        then (fallback, exact)
        else (exact, fallback)
      in
      List.filter_map
        (fun arg ->
          let matches =
            match List.nth_opt filter.pr_rest i with
            | None -> true
            | Some token ->
                List.exists
                  (fun alt ->
                    tokens_equal
                      filter.pr_canonical_matching alt arg)
                  (pattern_alternatives token)
          in
          if matches then
            Some (arg, source.pr_canonical_matching)
          else None)
        (pattern_alternatives (List.nth source.pr_rest i))
    in
    let rec any_empty i =
      i < length && (overlap_at i = [] || any_empty (i + 1))
    in
    if any_empty 0 then false
    else
      not
        (List.exists
           (fun rule ->
             decision_rank rule.pr_decision
             >= decision_rank fallback.pr_decision
             && ((not exact.pr_canonical_matching)
                || rule.pr_canonical_matching)
             && List.length rule.pr_rest <= length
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
                        || rule.pr_canonical_matching)
                        && List.exists
                             (fun alt ->
                               tokens_equal
                                 rule.pr_canonical_matching alt
                                 arg)
                             (pattern_alternatives token))
                      (overlap_at i))
                  (List.mapi
                     (fun i token -> (i, token))
                     rule.pr_rest))
           path_rules)

let preserves_managed_requirements policy managed =
  let hosts_equal =
    List.sort compare policy.pol_host_executables
    = List.sort compare managed.pol_host_executables
  in
  if not hosts_equal then false
  else if
    List.exists
      (fun (program, rules) ->
        List.exists
          (fun rule ->
            not (contains_prefix_rule policy program rule))
          rules)
      managed.pol_rules
  then false
  else
    let weakened =
      List.exists
        (fun (program, rules) ->
          let path = absolutize program in
          let canonical_shadow =
            List.exists
              (fun rule -> rule.pr_canonical_matching)
              rules
            &&
            match executable_path_lookup_key path with
            | None -> false
            | Some name ->
                List.exists
                  (fun (managed_program, fallbacks) ->
                    canonical_key managed_program
                    = canonical_key name
                    && List.exists
                         (fun rule ->
                           rule.pr_canonical_matching
                           && not
                                (contains_prefix_rule managed
                                   rule.pr_first rule)
                           && List.exists
                                (fun fallback ->
                                  can_weaken_fallback rule
                                    fallback rules)
                                fallbacks)
                         rules)
                  managed.pol_rules
          in
          let host_shadow =
            match host_executable_rules managed path with
            | None -> false
            | Some (_basename, fallback_rules) ->
                List.exists
                  (fun rule ->
                    (not
                       (contains_prefix_rule managed program
                          rule))
                    && List.exists
                         (fun fallback ->
                           can_weaken_fallback rule fallback
                             rules)
                         fallback_rules)
                  rules
          in
          canonical_shadow || host_shadow)
        policy.pol_rules
    in
    if weakened then false
    else
      let _, required_denials =
        compiled_network_domains managed
      in
      let _, snapshot_denials =
        compiled_network_domains policy
      in
      List.for_all
        (fun host -> List.mem host snapshot_denials)
        required_denials

(* ---- shlex (example strings, error rendering) ---- *)

let shlex_split raw =
  let n = String.length raw in
  let rec loop i current tokens in_token quote =
    if i >= n then
      match quote with
      | Some _ -> None
      | None ->
          Some
            (List.rev
               (if in_token then
                  Buffer.contents current :: tokens
                else tokens))
    else
      let c = raw.[i] in
      match quote with
      | Some '\'' ->
          if c = '\'' then
            loop (i + 1) current tokens true None
          else begin
            Buffer.add_char current c;
            loop (i + 1) current tokens true quote
          end
      | Some '"' ->
          if c = '"' then
            loop (i + 1) current tokens true None
          else if
            c = '\\' && i + 1 < n
            && List.mem raw.[i + 1]
                 [ '"'; '\\'; '$'; '`'; '\n' ]
          then begin
            if raw.[i + 1] <> '\n' then
              Buffer.add_char current raw.[i + 1];
            loop (i + 2) current tokens true quote
          end
          else begin
            Buffer.add_char current c;
            loop (i + 1) current tokens true quote
          end
      | _ -> (
          match c with
          | ' ' | '\t' | '\n' | '\r' ->
              if in_token then
                loop (i + 1) (Buffer.create 16)
                  (Buffer.contents current :: tokens)
                  false None
              else loop (i + 1) current tokens false None
          | '\'' | '"' ->
              loop (i + 1) current tokens true (Some c)
          | '\\' ->
              if i + 1 >= n then None
              else if raw.[i + 1] = '\n' then
                loop (i + 2) current tokens in_token None
              else begin
                Buffer.add_char current raw.[i + 1];
                loop (i + 2) current tokens true None
              end
          | _ ->
              Buffer.add_char current c;
              loop (i + 1) current tokens true None)
  in
  loop 0 (Buffer.create 16) [] false None

let shlex_join tokens =
  let quote token =
    if token = "" then "''"
    else if
      String.for_all
        (fun c ->
          (c >= 'a' && c <= 'z')
          || (c >= 'A' && c <= 'Z')
          || (c >= '0' && c <= '9')
          || List.mem c
               [ '_'; '-'; '.'; '/'; ':'; '='; ','; '+';
                 '@' ])
        token
    then token
    else
      "'"
      ^ String.concat "'\\''"
          (String.split_on_char '\'' token)
      ^ "'"
  in
  String.concat " " (List.map quote tokens)

(* ---- PolicyParser: Starlark policy globals ---- *)

type starlark_value =
  | V_string of string
  | V_bytes of string
  | V_list of starlark_value list
  | V_tuple of starlark_value list
  | V_bool of bool
  | V_none
  | V_int of string

let value_type = function
  | V_string _ -> "string"
  | V_bytes _ -> "bytes"
  | V_list _ -> "list"
  | V_tuple _ -> "tuple"
  | V_bool _ -> "bool"
  | V_none -> "NoneType"
  | V_int _ -> "int"

type pending_validation = {
  pv_rules : prefix_rule list;
  pv_matches : string list list;
  pv_not_matches : string list list;
  pv_location : B.error_location option;
}

type parser_state = {
  mutable ps_policy : policy;
  mutable ps_pending : pending_validation list;
}

let new_parser () =
  { ps_policy = empty_policy; ps_pending = [] }

let parser_build state = state.ps_policy

exception Parse_fail of parse_error

let fail message =
  raise
    (Parse_fail { pe_message = message; pe_location = None })

let result_or_fail = function
  | Ok value -> value
  | Error e -> raise (Parse_fail e)

let string_result_or_fail = function
  | Ok value -> value
  | Error message -> fail message

type lexer = {
  lx_source : string;
  lx_identifier : string;
  mutable lx_pos : int;
}

let location_at lexer start_pos end_pos =
  let position pos =
    let line = ref 1 in
    let column = ref 1 in
    for i = 0 to min pos (String.length lexer.lx_source) - 1 do
      if lexer.lx_source.[i] = '\n' then begin
        incr line;
        column := 1
      end
      else incr column
    done;
    { B.tp_line = !line; B.tp_column = !column }
  in
  {
    B.el_path = lexer.lx_identifier;
    B.el_range =
      {
        B.tr_start = position start_pos;
        B.tr_end = position end_pos;
      };
  }

let peek lexer =
  if lexer.lx_pos < String.length lexer.lx_source then
    Some lexer.lx_source.[lexer.lx_pos]
  else None

let skip_space_and_comments lexer =
  let rec loop () =
    match peek lexer with
    | Some (' ' | '\t' | '\n' | '\r') ->
        lexer.lx_pos <- lexer.lx_pos + 1;
        loop ()
    | Some '#' ->
        while
          match peek lexer with
          | Some '\n' | None -> false
          | Some _ -> true
        do
          lexer.lx_pos <- lexer.lx_pos + 1
        done;
        loop ()
    | _ -> ()
  in
  loop ()

let is_ident_start c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z') || c = '_'

let is_ident_char c =
  is_ident_start c || (c >= '0' && c <= '9')

let parse_identifier lexer =
  skip_space_and_comments lexer;
  match peek lexer with
  | Some c when is_ident_start c ->
      let start = lexer.lx_pos in
      while
        match peek lexer with
        | Some c when is_ident_char c -> true
        | _ -> false
      do
        lexer.lx_pos <- lexer.lx_pos + 1
      done;
      String.sub lexer.lx_source start
        (lexer.lx_pos - start)
  | _ -> fail "starlark error: expected identifier"

let expect_char lexer expected =
  skip_space_and_comments lexer;
  match peek lexer with
  | Some c when c = expected ->
      lexer.lx_pos <- lexer.lx_pos + 1
  | _ ->
      fail
        (Printf.sprintf
           "starlark error: expected `%c` in %s" expected
           lexer.lx_identifier)

let parse_string_literal lexer prefix =
  let quote = lexer.lx_source.[lexer.lx_pos] in
  let triple =
    lexer.lx_pos + 2 < String.length lexer.lx_source
    && lexer.lx_source.[lexer.lx_pos + 1] = quote
    && lexer.lx_source.[lexer.lx_pos + 2] = quote
  in
  lexer.lx_pos <-
    lexer.lx_pos + if triple then 3 else 1;
  let buf = Buffer.create 32 in
  let raw = String.contains prefix 'r' in
  let rec loop () =
    if lexer.lx_pos >= String.length lexer.lx_source then
      fail "starlark error: unterminated string literal";
    let c = lexer.lx_source.[lexer.lx_pos] in
    if triple then begin
      if
        c = quote
        && lexer.lx_pos + 2 < String.length lexer.lx_source
        && lexer.lx_source.[lexer.lx_pos + 1] = quote
        && lexer.lx_source.[lexer.lx_pos + 2] = quote
      then lexer.lx_pos <- lexer.lx_pos + 3
      else begin
        if c = '\\' && not raw then escape ()
        else begin
          Buffer.add_char buf c;
          lexer.lx_pos <- lexer.lx_pos + 1
        end;
        loop ()
      end
    end
    else if c = quote then
      lexer.lx_pos <- lexer.lx_pos + 1
    else if c = '\n' then
      fail "starlark error: unterminated string literal"
    else begin
      if c = '\\' && not raw then escape ()
      else begin
        Buffer.add_char buf c;
        lexer.lx_pos <- lexer.lx_pos + 1
      end;
      loop ()
    end
  and escape () =
    lexer.lx_pos <- lexer.lx_pos + 1;
    if lexer.lx_pos >= String.length lexer.lx_source then
      fail "starlark error: unterminated string literal";
    let c = lexer.lx_source.[lexer.lx_pos] in
    lexer.lx_pos <- lexer.lx_pos + 1;
    match c with
    | 'n' -> Buffer.add_char buf '\n'
    | 'r' -> Buffer.add_char buf '\r'
    | 't' -> Buffer.add_char buf '\t'
    | 'a' -> Buffer.add_char buf '\x07'
    | 'b' -> Buffer.add_char buf '\x08'
    | 'f' -> Buffer.add_char buf '\x0c'
    | 'v' -> Buffer.add_char buf '\x0b'
    | '\\' -> Buffer.add_char buf '\\'
    | '\'' -> Buffer.add_char buf '\''
    | '"' -> Buffer.add_char buf '"'
    | '\n' -> ()
    | 'x' ->
        let hex = take_hex 2 in
        Buffer.add_char buf (Char.chr hex)
    | 'u' ->
        let cp =
          if peek lexer = Some '{' then begin
            lexer.lx_pos <- lexer.lx_pos + 1;
            let start = lexer.lx_pos in
            while
              match peek lexer with
              | Some c
                when (c >= '0' && c <= '9')
                     || (c >= 'a' && c <= 'f')
                     || (c >= 'A' && c <= 'F') ->
                  true
              | _ -> false
            do
              lexer.lx_pos <- lexer.lx_pos + 1
            done;
            let digits =
              String.sub lexer.lx_source start
                (lexer.lx_pos - start)
            in
            expect_char lexer '}';
            if digits = "" then
              fail "starlark error: invalid unicode escape";
            int_of_string ("0x" ^ digits)
          end
          else take_hex 4
        in
        Buffer.add_string buf (utf8_encode [ cp ])
    | 'U' ->
        let cp = take_hex 8 in
        Buffer.add_string buf (utf8_encode [ cp ])
    | '0' .. '7' ->
        let value = ref (Char.code c - Char.code '0') in
        for _ = 1 to 2 do
          match peek lexer with
          | Some ('0' .. '7' as digit) ->
              value :=
                (!value * 8) + Char.code digit
                - Char.code '0';
              lexer.lx_pos <- lexer.lx_pos + 1
          | _ -> ()
        done;
        Buffer.add_char buf (Char.chr (!value land 0xFF))
    | other ->
        fail
          (Printf.sprintf
             "starlark error: invalid escape sequence \\%c"
             other)
  and take_hex count =
    if lexer.lx_pos + count > String.length lexer.lx_source
    then fail "starlark error: invalid hex escape";
    let digits =
      String.sub lexer.lx_source lexer.lx_pos count
    in
    lexer.lx_pos <- lexer.lx_pos + count;
    match int_of_string_opt ("0x" ^ digits) with
    | Some value -> value
    | None -> fail "starlark error: invalid hex escape"
  in
  loop ();
  Buffer.contents buf

let rec parse_value lexer =
  skip_space_and_comments lexer;
  match peek lexer with
  | None -> fail "starlark error: expected value"
  | Some ('"' | '\'') ->
      V_string (parse_string_literal lexer "")
  | Some '[' ->
      lexer.lx_pos <- lexer.lx_pos + 1;
      let rec items acc =
        skip_space_and_comments lexer;
        match peek lexer with
        | Some ']' ->
            lexer.lx_pos <- lexer.lx_pos + 1;
            V_list (List.rev acc)
        | _ ->
            let value = parse_value lexer in
            skip_space_and_comments lexer;
            (match peek lexer with
             | Some ',' -> lexer.lx_pos <- lexer.lx_pos + 1
             | Some ']' -> ()
             | _ ->
                 fail
                   "starlark error: expected `,` or `]` \
                    in list");
            items (value :: acc)
      in
      items []
  | Some '(' ->
      lexer.lx_pos <- lexer.lx_pos + 1;
      let rec items acc =
        skip_space_and_comments lexer;
        match peek lexer with
        | Some ')' ->
            lexer.lx_pos <- lexer.lx_pos + 1;
            (match List.rev acc with
             | [ single ] -> single
             | values -> V_tuple values)
        | _ ->
            let value = parse_value lexer in
            skip_space_and_comments lexer;
            (match peek lexer with
             | Some ',' -> lexer.lx_pos <- lexer.lx_pos + 1
             | Some ')' -> ()
             | _ ->
                 fail
                   "starlark error: expected `,` or `)`");
            items (value :: acc)
      in
      items []
  | Some c when is_ident_start c -> (
      let start = lexer.lx_pos in
      let name = parse_identifier lexer in
      match name with
      | "True" -> V_bool true
      | "False" -> V_bool false
      | "None" -> V_none
      | _ ->
          (* String prefixes r/b/f and combinations. *)
          let lower = String.lowercase_ascii name in
          if
            String.length lower <= 2
            && String.for_all
                 (fun c -> List.mem c [ 'r'; 'b'; 'f' ])
                 lower
            && (match peek lexer with
                | Some ('"' | '\'') -> true
                | _ -> false)
          then
            let contents =
              parse_string_literal lexer lower
            in
            if String.contains lower 'f' then begin
              if
                String.contains contents '{'
                || String.contains contents '}'
              then
                fail
                  "starlark error: f-string interpolation \
                   is not supported in policy files"
            end;
            if String.contains lower 'b' then
              V_bytes contents
            else V_string contents
          else begin
            lexer.lx_pos <- start;
            fail
              (Printf.sprintf
                 "starlark error: variable `%s` not found"
                 name)
          end)
  | Some c
    when (c >= '0' && c <= '9')
         || (c = '-'
            && lexer.lx_pos + 1
               < String.length lexer.lx_source
            && lexer.lx_source.[lexer.lx_pos + 1] >= '0'
            && lexer.lx_source.[lexer.lx_pos + 1] <= '9') ->
      let start = lexer.lx_pos in
      if c = '-' then lexer.lx_pos <- lexer.lx_pos + 1;
      while
        match peek lexer with
        | Some c
          when (c >= '0' && c <= '9')
               || (c >= 'a' && c <= 'z')
               || (c >= 'A' && c <= 'Z') || c = '_' ->
            true
        | _ -> false
      do
        lexer.lx_pos <- lexer.lx_pos + 1
      done;
      V_int
        (String.sub lexer.lx_source start
           (lexer.lx_pos - start))
  | Some c ->
      fail
        (Printf.sprintf
           "starlark error: unexpected character `%c`" c)

(* Argument binding: positional in signature order,
   then keywords; duplicates and unknown names fail. *)
let bind_arguments function_name parameters positional
    keywords =
  if List.length positional > List.length parameters then
    fail
      (Printf.sprintf
         "starlark error: %s() takes at most %d arguments"
         function_name (List.length parameters));
  let bound =
    List.mapi
      (fun i value -> (List.nth parameters i, value))
      positional
  in
  List.fold_left
    (fun acc (name, value) ->
      if not (List.mem name parameters) then
        fail
          (Printf.sprintf
             "starlark error: %s() got an unexpected \
              keyword argument `%s`"
             function_name name);
      if List.mem_assoc name acc then
        fail
          (Printf.sprintf
             "starlark error: %s() got multiple values \
              for argument `%s`"
             function_name name);
      acc @ [ (name, value) ])
    bound keywords

let required_arg function_name bound name =
  match List.assoc_opt name bound with
  | Some value -> value
  | None ->
      fail
        (Printf.sprintf
           "starlark error: %s() missing required argument \
            `%s`"
           function_name name)

let optional_string_arg bound name =
  match List.assoc_opt name bound with
  | None | Some V_none -> None
  | Some (V_string value) -> Some value
  | Some other ->
      fail
        (Printf.sprintf
           "starlark error: expected string for `%s`, got %s"
           name (value_type other))

let required_string_arg function_name bound name =
  match required_arg function_name bound name with
  | V_string value -> value
  | other ->
      fail
        (Printf.sprintf
           "starlark error: expected string for `%s`, got %s"
           name (value_type other))

let list_arg function_name bound name required =
  let value =
    if required then
      Some (required_arg function_name bound name)
    else List.assoc_opt name bound
  in
  match value with
  | None | Some V_none -> None
  | Some (V_list items) -> Some items
  | Some other ->
      fail
        (Printf.sprintf
           "starlark error: expected list for `%s`, got %s"
           name (value_type other))

let validate_justification_value = function
  | None -> None
  | Some raw ->
      if B.trim_unicode_whitespace raw = "" then
        fail "invalid rule: justification cannot be empty"
      else Some raw

let parse_pattern_token value =
  match value with
  | V_string s -> Single s
  | V_list items ->
      let tokens =
        List.map
          (function
            | V_string s -> s
            | other ->
                fail
                  (Printf.sprintf
                     "invalid pattern element: pattern \
                      alternative must be a string (got %s)"
                     (value_type other)))
          items
      in
      (match tokens with
       | [] ->
           fail
             "invalid pattern element: pattern \
              alternatives cannot be empty"
       | [ single ] -> Single single
       | _ -> Alts tokens)
  | other ->
      fail
        (Printf.sprintf
           "invalid pattern element: pattern element must \
            be a string or list of strings (got %s)"
           (value_type other))

let parse_example value =
  match value with
  | V_string raw -> (
      match shlex_split raw with
      | None ->
          fail
            "invalid example: example string has invalid \
             shell syntax"
      | Some [] ->
          fail
            "invalid example: example cannot be an empty \
             string"
      | Some tokens -> tokens)
  | V_list items ->
      let tokens =
        List.map
          (function
            | V_string s -> s
            | other ->
                fail
                  (Printf.sprintf
                     "invalid example: example tokens must \
                      be strings (got %s)"
                     (value_type other)))
          items
      in
      if tokens = [] then
        fail
          "invalid example: example cannot be an empty list"
      else tokens
  | other ->
      fail
        (Printf.sprintf
           "invalid example: example must be a string or \
            list of strings (got %s)"
           (value_type other))

let call_prefix_rule state bound location =
  let decision =
    match optional_string_arg bound "decision" with
    | None -> Allow
    | Some raw -> string_result_or_fail (B.decision_parse raw)
  in
  let justification =
    validate_justification_value
      (optional_string_arg bound "justification")
  in
  let pattern_items =
    match list_arg "prefix_rule" bound "pattern" true with
    | Some items -> items
    | None -> fail "starlark error: pattern is required"
  in
  let pattern_tokens = List.map parse_pattern_token pattern_items in
  if pattern_tokens = [] then
    fail "invalid pattern element: pattern cannot be empty";
  let matches =
    match list_arg "prefix_rule" bound "match" false with
    | None -> []
    | Some items -> List.map parse_example items
  in
  let not_matches =
    match list_arg "prefix_rule" bound "not_match" false with
    | None -> []
    | Some items -> List.map parse_example items
  in
  let canonical_matching =
    match List.assoc_opt "canonical_matching" bound with
    | None | Some V_none -> false
    | Some (V_bool value) -> value
    | Some other ->
        fail
          (Printf.sprintf
             "starlark error: expected bool for \
              `canonical_matching`, got %s"
             (value_type other))
  in
  match pattern_tokens with
  | [] -> assert false
  | first_token :: rest ->
      let rules =
        List.map
          (fun head ->
            {
              pr_canonical_matching = canonical_matching;
              pr_first = head;
              pr_rest = rest;
              pr_decision = decision;
              pr_justification = justification;
            })
          (pattern_alternatives first_token)
      in
      state.ps_pending <-
        state.ps_pending
        @ [
            {
              pv_rules = rules;
              pv_matches = matches;
              pv_not_matches = not_matches;
              pv_location = Some location;
            };
          ];
      List.iter
        (fun rule ->
          state.ps_policy <-
            {
              state.ps_policy with
              pol_rules =
                insert_rule state.ps_policy.pol_rules rule;
            })
        rules

let call_network_rule state bound =
  let host = required_string_arg "network_rule" bound "host" in
  let protocol_raw =
    required_string_arg "network_rule" bound "protocol"
  in
  let decision_raw =
    required_string_arg "network_rule" bound "decision"
  in
  let protocol = result_or_fail (network_protocol_parse protocol_raw) in
  let decision =
    string_result_or_fail
      (B.network_rule_decision_parse decision_raw)
  in
  let justification =
    validate_justification_value
      (optional_string_arg bound "justification")
  in
  let host =
    match B.normalize_network_rule_host host with
    | Ok host -> host
    | Error msg -> fail msg
  in
  state.ps_policy <-
    {
      state.ps_policy with
      pol_network_rules =
        state.ps_policy.pol_network_rules
        @ [
            {
              nr_host = host;
              nr_protocol = protocol;
              nr_decision = decision;
              nr_justification = justification;
            };
          ];
    }

let validate_host_name name =
  (* Path::components count == 1 and file_name == name,
     Unix arm: "." and ".." have no file_name, a trailing
     slash makes file_name differ from the raw name. *)
  if name = "" then
    fail "invalid rule: host_executable name cannot be empty";
  if
    String.contains name '/' || name = "." || name = ".."
  then
    fail
      (Printf.sprintf
         "invalid rule: host_executable name must be a \
          bare executable name (got %s)"
         name)

let call_host_executable state bound =
  let name =
    required_string_arg "host_executable" bound "name"
  in
  validate_host_name name;
  let path_items =
    match list_arg "host_executable" bound "paths" true with
    | Some items -> items
    | None -> fail "starlark error: paths is required"
  in
  let parsed =
    List.fold_left
      (fun acc value ->
        let raw =
          match value with
          | V_string s -> s
          | other ->
              fail
                (Printf.sprintf
                   "invalid rule: host_executable paths \
                    must be strings (got %s)"
                   (value_type other))
        in
        if not (String.starts_with ~prefix:"/" raw) then
          fail
            (Printf.sprintf
               "invalid rule: host_executable paths must \
                be absolute (got %s)"
               raw);
        let path = absolutize raw in
        (match executable_path_lookup_key path with
         | Some path_name
           when path_name = executable_lookup_key name ->
             ()
         | _ ->
             fail
               (Printf.sprintf
                  "invalid rule: host_executable path `%s` \
                   must have basename `%s`"
                  raw name));
        if List.mem path acc then acc else acc @ [ path ])
      [] path_items
  in
  state.ps_policy <-
    set_host_executable_paths state.ps_policy
      (executable_lookup_key name) parsed

let validate_pending state from_index =
  let pending =
    List.filteri (fun i _ -> i >= from_index) state.ps_pending
  in
  List.iter
    (fun validation ->
      let policy =
        {
          pol_rules =
            List.fold_left insert_rule [] validation.pv_rules;
          pol_network_rules = [];
          pol_host_executables =
            state.ps_policy.pol_host_executables;
        }
      in
      let attach message =
        raise
          (Parse_fail
             {
               pe_message = message;
               pe_location = validation.pv_location;
             })
      in
      List.iter
        (fun example ->
          match
            matches_for_command policy example None
              ~resolve_host_executables:true
          with
          | [] -> ()
          | first :: _ ->
              attach
                (Printf.sprintf
                   "expected example to not match rule `%s`: \
                    %s"
                   (debug_rule_match first)
                   (shlex_join example)))
        validation.pv_not_matches;
      let unmatched =
        List.filter
          (fun example ->
            matches_for_command policy example None
              ~resolve_host_executables:true
            = [])
          validation.pv_matches
      in
      if unmatched <> [] then
        attach
          (Printf.sprintf
             "expected every example to match at least one \
              rule. rules: [%s]; unmatched examples: [%s]"
             (String.concat ", "
                (List.map
                   (fun rule ->
                     debug_string (debug_prefix_rule rule))
                   validation.pv_rules))
             (String.concat ", "
                (List.map
                   (fun example ->
                     debug_string (shlex_join example))
                   unmatched))))
    pending

let parse_policy state identifier contents =
  let pending_start = List.length state.ps_pending in
  let lexer =
    { lx_source = contents; lx_identifier = identifier; lx_pos = 0 }
  in
  try
    let rec statements () =
      skip_space_and_comments lexer;
      match peek lexer with
      | None -> ()
      | Some ';' ->
          lexer.lx_pos <- lexer.lx_pos + 1;
          statements ()
      | Some _ ->
          let start_pos = lexer.lx_pos in
          let name = parse_identifier lexer in
          expect_char lexer '(';
          let rec arguments positional keywords seen_keyword =
            skip_space_and_comments lexer;
            match peek lexer with
            | Some ')' ->
                lexer.lx_pos <- lexer.lx_pos + 1;
                (List.rev positional, List.rev keywords)
            | _ ->
                let arg_start = lexer.lx_pos in
                let keyword =
                  match peek lexer with
                  | Some c when is_ident_start c ->
                      let ident = parse_identifier lexer in
                      skip_space_and_comments lexer;
                      if
                        peek lexer = Some '='
                        && not
                             (lexer.lx_pos + 1
                              < String.length contents
                             && contents.[lexer.lx_pos + 1]
                                = '=')
                      then begin
                        lexer.lx_pos <- lexer.lx_pos + 1;
                        Some ident
                      end
                      else begin
                        lexer.lx_pos <- arg_start;
                        None
                      end
                  | _ -> None
                in
                let value = parse_value lexer in
                let positional, keywords, seen_keyword =
                  match keyword with
                  | Some keyword ->
                      ( positional,
                        (keyword, value) :: keywords,
                        true )
                  | None ->
                      if seen_keyword then
                        fail
                          "starlark error: positional \
                           argument follows keyword argument";
                      (value :: positional, keywords, false)
                in
                skip_space_and_comments lexer;
                (match peek lexer with
                 | Some ',' ->
                     lexer.lx_pos <- lexer.lx_pos + 1
                 | Some ')' -> ()
                 | _ ->
                     fail
                       "starlark error: expected `,` or \
                        `)` in call");
                arguments positional keywords seen_keyword
          in
          let positional, keywords =
            arguments [] [] false
          in
          let location =
            location_at lexer start_pos lexer.lx_pos
          in
          (match name with
           | "prefix_rule" ->
               let bound =
                 bind_arguments name
                   [
                     "pattern";
                     "decision";
                     "match";
                     "not_match";
                     "justification";
                     "canonical_matching";
                   ]
                   positional keywords
               in
               call_prefix_rule state bound location
           | "network_rule" ->
               let bound =
                 bind_arguments name
                   [
                     "host";
                     "protocol";
                     "decision";
                     "justification";
                   ]
                   positional keywords
               in
               call_network_rule state bound
           | "host_executable" ->
               let bound =
                 bind_arguments name [ "name"; "paths" ]
                   positional keywords
               in
               call_host_executable state bound
           | other ->
               fail
                 (Printf.sprintf
                    "starlark error: variable `%s` not found"
                    other));
          (* Statement terminator: newline, semicolon,
             comment or EOF (no juxtaposed calls). *)
          let rec terminator () =
            match peek lexer with
            | None -> ()
            | Some (' ' | '\t' | '\r') ->
                lexer.lx_pos <- lexer.lx_pos + 1;
                terminator ()
            | Some ('\n' | ';') -> ()
            | Some '#' ->
                while
                  match peek lexer with
                  | Some '\n' | None -> false
                  | Some _ -> true
                do
                  lexer.lx_pos <- lexer.lx_pos + 1
                done
            | Some _ ->
                fail
                  "starlark error: expected newline after \
                   statement"
          in
          terminator ();
          statements ()
    in
    statements ();
    validate_pending state pending_start;
    Ok ()
  with Parse_fail e -> Error e
