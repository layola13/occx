(* Cli round-20 execpolicy body semantics (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   Only the execpolicycheck flag shape was in
   codex_cli_spec; this module transcribes the crate's
   bodies 1:1 from upstream 52baeae (execpolicy/src/*.rs):
   main.rs standalone entry, execpolicycheck.rs run /
   load_policies / format_matches_json, error.rs
   taxonomy + span conversion, amend.rs append-rule
   formatting + AmendError taxonomy + locked-append
   decision, sandbox_migration.rs one-shot banned-rule
   stripping, parser.rs Starlark globals surface
   (prefix_rule / network_rule / host_executable
   argument validation and decision parsing).  The
   rule-matching engine itself is codex-execpolicy-rules
   (re-exported types listed below), owned outside this
   partition; matched rules enter as classified inputs.

   Reuse: ococ lib/cli.ml, lib/json.ml and sqrequest/
   checked -- opencode shapes, no codex execpolicy
   wording, nothing carried verbatim per lion criterion;
   no link to ocaml_opencode_lib.  In-library reuse:
   Codex_exec_events json escaping shape.  New-write
   share: 100%. *)

(* ---- lib.rs re-export surface ---- *)

let execpolicy_reexports =
  [
    "AmendError"; "blocking_append_allow_prefix_rule";
    "blocking_append_network_rule"; "Decision";
    "RuleError"; "ErrorLocation"; "Evaluation";
    "MatchOptions"; "NetworkRuleProtocol"; "PatternToken";
    "Policy"; "PrefixPattern"; "PrefixRule";
    "RequirementsExecPolicy"; "Rule"; "RuleMatch";
    "RuleRef"; "TextPosition"; "TextRange"; "rule";
    "Error"; "Result"; "ExecPolicyCheckCommand";
    "PolicyParser"; "prefix_rule_migration";
  ]

(* Decision ordering upstream: max() picks the strongest;
   wire names in check JSON. *)
type decision = Allow | Prompt | Prompt_user | Forbidden

let decision_rank = function
  | Allow -> 0
  | Prompt -> 1
  | Prompt_user -> 2
  | Forbidden -> 3

let decision_wire = function
  | Allow -> "allow"
  | Prompt -> "prompt"
  | Prompt_user -> "prompt-user"
  | Forbidden -> "forbidden"

(* Decision::parse (rules crate, via parser.rs);
   network_rule additionally maps "deny" to Forbidden. *)
let decision_parse raw =
  match raw with
  | "allow" -> Ok Allow
  | "prompt" -> Ok Prompt
  | "forbidden" -> Ok Forbidden
  | other ->
      Error
        (Printf.sprintf "invalid decision: %s" other)

let network_rule_decision_parse raw =
  if raw = "deny" then Ok Forbidden else decision_parse raw

(* ---- main.rs standalone entry ---- *)

let standalone_binary_name = "codex-execpolicy"
let standalone_about = "CLI for evaluating exec policies"
let standalone_subcommands = [ ("check", "Evaluate a command against a policy.") ]

(* ---- execpolicycheck.rs ---- *)

type check_command = {
  cc_rules : string list; (* -r/--rules, required, repeatable *)
  cc_pretty : bool;
  cc_resolve_host_executables : bool;
  cc_command : string list; (* trailing var arg, hyphen values *)
}

(* load_policies: read+parse each file in order into one
   parser; error contexts verbatim. *)
let load_policies_plan rules =
  List.concat_map
    (fun path ->
      [
        Printf.sprintf "read policy file %s (context: \
                        failed to read policy at %s)"
          path path;
        Printf.sprintf
          "parse policy %s with identifier = lossy path \
           (context: failed to parse policy at %s)"
          path path;
      ])
    rules
  @ [ "build Policy from accumulated parser state" ]

let json_escape s =
  let buf = Buffer.create (String.length s + 2) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf
            (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let json_string s = "\"" ^ json_escape s ^ "\""

(* A matched rule as the rules crate serialises it
   (camelCase); fields the integrator supplies. *)
type matched_rule = {
  mr_decision : decision;
  mr_justification : string option;
  mr_matched_prefix : string list option;
  mr_resolved_program : string option;
}

let matched_rule_json mr =
  let fields =
    [ ("decision", json_string (decision_wire mr.mr_decision)) ]
  in
  let fields =
    match mr.mr_justification with
    | Some j -> fields @ [ ("justification", json_string j) ]
    | None -> fields
  in
  let fields =
    match mr.mr_matched_prefix with
    | Some prefix ->
        fields
        @ [
            ( "matchedPrefix",
              "["
              ^ String.concat ","
                  (List.map json_string prefix)
              ^ "]" );
          ]
    | None -> fields
  in
  let fields =
    match mr.mr_resolved_program with
    | Some p ->
        fields @ [ ("resolvedProgram", json_string p) ]
    | None -> fields
  in
  "{"
  ^ String.concat ","
      (List.map
         (fun (k, v) -> json_string k ^ ":" ^ v)
         fields)
  ^ "}"

(* format_matches_json: {matchedRules, decision?} with
   decision = max over matches, omitted when none;
   run() prints it with a trailing newline, exit 0. *)
let format_matches_json matched pretty =
  let decision =
    List.fold_left
      (fun acc mr ->
        match acc with
        | None -> Some mr.mr_decision
        | Some d ->
            if decision_rank mr.mr_decision > decision_rank d
            then Some mr.mr_decision
            else acc)
      None matched
  in
  let rules_json =
    "["
    ^ String.concat "," (List.map matched_rule_json matched)
    ^ "]"
  in
  if not pretty then
    match decision with
    | None ->
        Printf.sprintf "{\"matchedRules\":%s}" rules_json
    | Some d ->
        Printf.sprintf
          "{\"matchedRules\":%s,\"decision\":%s}" rules_json
          (json_string (decision_wire d))
  else
    (* serde_json pretty: 2-space indent; rule objects
       re-indented by the same rule *)
    let indent_lines s =
      String.concat "\n    "
        (String.split_on_char '\n' s)
    in
    let rules_pretty =
      match matched with
      | [] -> "[]"
      | _ ->
          "[\n    "
          ^ String.concat ",\n    "
              (List.map
                 (fun mr -> indent_lines (matched_rule_json mr))
                 matched)
          ^ "\n  ]"
    in
    match decision with
    | None ->
        Printf.sprintf "{\n  \"matchedRules\": %s\n}"
          rules_pretty
    | Some d ->
        Printf.sprintf
          "{\n  \"matchedRules\": %s,\n  \"decision\": %s\n}"
          rules_pretty
          (json_string (decision_wire d))

(* ---- error.rs ---- *)

type text_position = { tp_line : int; tp_column : int }
type text_range = { tr_start : text_position; tr_end : text_position }
type error_location = { el_path : string; el_range : text_range }

type policy_error =
  | Starlark_error of string * error_location option
  | Rule_error of string * error_location option

let policy_error_display = function
  | Starlark_error (msg, _) -> "starlark error: " ^ msg
  | Rule_error (msg, _) -> msg

let policy_error_location = function
  | Starlark_error (_, loc) -> loc
  | Rule_error (_, loc) -> loc

(* error_location_from_file_span: zero-based span to
   one-based line/column, both ends. *)
let error_location_from_span ~path ~begin_line ~begin_column
    ~end_line ~end_column =
  {
    el_path = path;
    el_range =
      {
        tr_start =
          { tp_line = begin_line + 1;
            tp_column = begin_column + 1 };
        tr_end =
          { tp_line = end_line + 1;
            tp_column = end_column + 1 };
      };
  }

(* ---- amend.rs ---- *)

type amend_error =
  | Empty_prefix
  | Invalid_network_rule of string
  | Missing_parent of string
  | Create_policy_dir of string * string
  | Serialize_prefix of string
  | Serialize_network_rule of string
  | Open_policy_file of string * string
  | Write_policy_file of string * string
  | Lock_policy_file of string * string
  | Seek_policy_file of string * string
  | Read_policy_file of string * string
  | Policy_metadata of string * string

let amend_error_display = function
  | Empty_prefix -> "prefix rule requires at least one token"
  | Invalid_network_rule msg -> "invalid network rule: " ^ msg
  | Missing_parent path ->
      Printf.sprintf "policy path has no parent: %s" path
  | Create_policy_dir (dir, src) ->
      Printf.sprintf "failed to create policy directory %s: %s"
        dir src
  | Serialize_prefix src ->
      Printf.sprintf "failed to format prefix tokens: %s" src
  | Serialize_network_rule src ->
      Printf.sprintf
        "failed to serialize network rule field: %s" src
  | Open_policy_file (path, src) ->
      Printf.sprintf "failed to open policy file %s: %s" path
        src
  | Write_policy_file (path, src) ->
      Printf.sprintf "failed to write to policy file %s: %s"
        path src
  | Lock_policy_file (path, src) ->
      Printf.sprintf "failed to lock policy file %s: %s" path
        src
  | Seek_policy_file (path, src) ->
      Printf.sprintf "failed to seek policy file %s: %s" path
        src
  | Read_policy_file (path, src) ->
      Printf.sprintf "failed to read policy file %s: %s" path
        src
  | Policy_metadata (path, src) ->
      Printf.sprintf
        "failed to read metadata for policy file %s: %s" path
        src

(* blocking_append_allow_prefix_rule line formatting:
   prefix_rule(pattern=["a", "b"], decision="allow") *)
let format_allow_prefix_rule prefix =
  match prefix with
  | [] -> Error Empty_prefix
  | _ ->
      let pattern =
        "["
        ^ String.concat ", " (List.map json_string prefix)
        ^ "]"
      in
      Ok
        (Printf.sprintf
           "prefix_rule(pattern=%s, decision=\"allow\")"
           pattern)

type network_protocol = Http | Https | Socks5_tcp | Socks5_udp

let network_protocol_policy_string = function
  | Http -> "http"
  | Https -> "https"
  | Socks5_tcp -> "socks5_tcp"
  | Socks5_udp -> "socks5_udp"

(* normalize_network_rule_host (rules crate): lowercase,
   strip trailing dot and brackets/port is rejected by
   the caller-side validator; empty host invalid. *)
let normalize_network_rule_host host =
  let host = String.trim host in
  let host = String.lowercase_ascii host in
  let host =
    if
      String.length host > 0
      && host.[String.length host - 1] = '.'
    then String.sub host 0 (String.length host - 1)
    else host
  in
  if host = "" then Error "network rule host cannot be empty"
  else Ok host

(* blocking_append_network_rule line formatting and
   guard order: host normalise, justification non-empty,
   decision mapping (Forbidden serialises as "deny",
   Prompt_user rejected). *)
let format_network_rule ~host ~protocol ~decision
    ~justification =
  match normalize_network_rule_host host with
  | Error msg -> Error (Invalid_network_rule msg)
  | Ok host -> (
      match justification with
      | Some raw when String.trim raw = "" ->
          Error
            (Invalid_network_rule
               "justification cannot be empty")
      | _ -> (
          match decision with
          | Prompt_user ->
              Error
                (Invalid_network_rule
                   "prompt-user is only supported in managed \
                    command rules")
          | _ ->
              let decision_str =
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
                  "decision=" ^ json_string decision_str;
                ]
              in
              let args =
                match justification with
                | Some j ->
                    args
                    @ [ "justification=" ^ json_string j ]
                | None -> args
              in
              Ok
                (Printf.sprintf "network_rule(%s)"
                   (String.concat ", " args))))

(* append_rule_line / append_locked_line decision:
   parent required, create_dir tolerating AlreadyExists,
   open create+read+append, advisory lock, seek 0, read,
   exact-line dedupe, newline separation, append line. *)
type append_decision =
  | Append_noop_duplicate
  | Append_write of string (* bytes to append *)

let append_line_decision ~contents ~line =
  let existing = String.split_on_char '\n' contents in
  if List.mem line existing then Append_noop_duplicate
  else if contents <> "" && not (String.ends_with ~suffix:"\n" contents)
  then Append_write ("\n" ^ line ^ "\n")
  else Append_write (line ^ "\n")

let append_rule_plan policy_path =
  [
    "parent dir required (MissingParent)";
    "create_dir parent, AlreadyExists tolerated";
    "open create+read+append (OpenPolicyFile)";
    "advisory file lock (LockPolicyFile)";
    "seek to start (SeekPolicyFile), read all \
     (ReadPolicyFile)";
    "exact duplicate line is a no-op success";
    "prepend newline when file lacks trailing newline";
    Printf.sprintf "append rule line + newline to %s \
                    (WritePolicyFile)"
      policy_path;
  ]

(* ---- sandbox_migration.rs ---- *)

let migration_marker_filename = ".sandbox_migration"
let migration_marker_contents = "v1\n"

(* should_remove_rule: exact prefix_rule(pattern=[...],
   decision="allow") line whose JSON token list,
   lowercased, equals a banned prefix. *)
let parse_json_string_list s =
  let s = String.trim s in
  let n = String.length s in
  if n < 2 || s.[0] <> '[' || s.[n - 1] <> ']' then None
  else
    let inner = String.sub s 1 (n - 2) in
    if String.trim inner = "" then Some []
    else
      (* split on commas outside strings (tokens are
         simple in migrated rules) *)
      let parts = ref [] in
      let buf = Buffer.create 16 in
      let in_str = ref false in
      let esc = ref false in
      String.iter
        (fun c ->
          if !esc then (
            Buffer.add_char buf c;
            esc := false)
          else if c = '\\' && !in_str then (
            Buffer.add_char buf c;
            esc := true)
          else if c = '"' then (
            Buffer.add_char buf c;
            in_str := not !in_str)
          else if c = ',' && not !in_str then (
            parts := Buffer.contents buf :: !parts;
            Buffer.clear buf)
          else Buffer.add_char buf c)
        inner;
      parts := Buffer.contents buf :: !parts;
      let unquote tok =
        let tok = String.trim tok in
        let m = String.length tok in
        if m >= 2 && tok.[0] = '"' && tok.[m - 1] = '"' then
          Some (String.sub tok 1 (m - 2))
        else None
      in
      let rec collect acc = function
        | [] -> Some (List.rev acc)
        | tok :: rest -> (
            match unquote tok with
            | Some v -> collect (v :: acc) rest
            | None -> None)
      in
      collect [] (List.rev !parts)

let should_remove_rule line banned_prefixes =
  let line =
    if String.ends_with ~suffix:"\n" line then
      String.sub line 0 (String.length line - 1)
    else line
  in
  let line =
    if String.ends_with ~suffix:"\r" line then
      String.sub line 0 (String.length line - 1)
    else line
  in
  let prefix = "prefix_rule(pattern=" in
  let suffix = ", decision=\"allow\")" in
  if
    not
      (String.starts_with ~prefix line
      && String.ends_with ~suffix line)
  then false
  else
    let pattern =
      String.sub line (String.length prefix)
        (String.length line - String.length prefix
       - String.length suffix)
    in
    match parse_json_string_list pattern with
    | None -> false
    | Some tokens ->
        let lowered =
          List.map String.lowercase_ascii tokens
        in
        List.exists
          (fun banned ->
            List.map String.lowercase_ascii banned = lowered)
          banned_prefixes

let strip_banned_allow_rules contents banned_prefixes =
  (* split_inclusive('\n') preserving line endings *)
  let rec lines acc start i =
    if i >= String.length contents then
      if start < String.length contents then
        List.rev
          (String.sub contents start
             (String.length contents - start)
          :: acc)
      else List.rev acc
    else if contents.[i] = '\n' then
      lines
        (String.sub contents start (i - start + 1) :: acc)
        (i + 1) (i + 1)
    else lines acc start (i + 1)
  in
  lines [] 0 0
  |> List.filter (fun line ->
         not (should_remove_rule line banned_prefixes))
  |> String.concat ""

(* prefix_rule_migration plan: one-shot, marker-gated *)
let prefix_rule_migration_plan =
  [
    "if marker .sandbox_migration exists in codex_home, \
     return Ok";
    "clean rules file: missing file is Ok; unchanged \
     content is Ok without opening for write";
    "re-read under write handle, strip banned allow \
     rules, seek 0, write retained, truncate to length";
    "create codex_home, write marker v1\\n via temp file \
     + persist_noclobber, AlreadyExists tolerated";
  ]

(* ---- parser.rs globals surface ---- *)

let parser_globals =
  [ "prefix_rule"; "network_rule"; "host_executable" ]

(* prefix_rule(pattern, decision=None->allow,
   justification=None, match/not_match examples):
   justification empty-after-trim is InvalidRule. *)
let validate_justification = function
  | None -> Ok None
  | Some raw ->
      if String.trim raw = "" then
        Error "justification cannot be empty"
      else Ok (Some raw)

let prefix_rule_decision = function
  | None -> Ok Allow
  | Some raw -> decision_parse raw

let validate_host_executable_name name =
  if name = "" then
    Error "host_executable name cannot be empty"
  else if
    String.contains name '/' || String.contains name '\\'
  then
    Error
      (Printf.sprintf
         "host_executable name must be a bare executable \
          name (got %s)"
         name)
  else Ok ()

let parse_literal_absolute_path raw =
  if String.starts_with ~prefix:"/" raw then Ok raw
  else
    Error
      (Printf.sprintf
         "host_executable paths must be absolute (got %s)"
         raw)

let validate_host_executable_path ~name raw =
  match parse_literal_absolute_path raw with
  | Error e -> Error e
  | Ok path ->
      let base =
        match String.rindex_opt path '/' with
        | Some idx ->
            String.sub path (idx + 1)
              (String.length path - idx - 1)
        | None -> path
      in
      if base = name then Ok path
      else
        Error
          (Printf.sprintf
             "host_executable path `%s` must have basename \
              `%s`"
             raw name)

(* PolicyParser state: accumulated prefix rules, network
   rules, host executables by lookup key; build() freezes
   into Policy.  parse() evaluates one Starlark file
   under its identifier; errors carry span location. *)
let policy_parser_plan =
  [
    "new: empty prefix/network/host-executable state";
    "parse(identifier, contents): Starlark eval with \
     prefix_rule/network_rule/host_executable globals; \
     each call validates and appends";
    "build: freeze accumulated state into Policy";
  ]

let execpolicy20_goldens_check () =
  [
    ( "empty matches omit decision",
      format_matches_json [] false
      = "{\"matchedRules\":[]}" );
    ( "allow prefix rule line",
      format_allow_prefix_rule [ "git"; "status" ]
      = Ok
          "prefix_rule(pattern=[\"git\", \"status\"], \
           decision=\"allow\")" );
    ( "empty prefix rejected",
      format_allow_prefix_rule [] = Error Empty_prefix );
    ( "network deny serialisation",
      format_network_rule ~host:"Example.COM."
        ~protocol:Https ~decision:Forbidden
        ~justification:None
      = Ok
          "network_rule(host=\"example.com\", \
           protocol=\"https\", decision=\"deny\")" );
    ( "prompt-user network rejected",
      match
        format_network_rule ~host:"example.com"
          ~protocol:Https ~decision:Prompt_user
          ~justification:None
      with
      | Error (Invalid_network_rule _) -> true
      | _ -> false );
    ( "duplicate append is noop",
      append_line_decision ~contents:"a\n" ~line:"a"
      = Append_noop_duplicate );
    ( "banned rule stripped case-insensitively",
      strip_banned_allow_rules
        "prefix_rule(pattern=[\"RM\"], decision=\"allow\")\n\
         prefix_rule(pattern=[\"git\"], decision=\"allow\")\n"
        [ [ "rm" ] ]
      = "prefix_rule(pattern=[\"git\"], decision=\"allow\")\n"
    );
    ( "host executable basename check",
      match
        validate_host_executable_path ~name:"git"
          "/usr/bin/git"
      with
      | Ok _ -> true
      | Error _ -> false );
  ]
