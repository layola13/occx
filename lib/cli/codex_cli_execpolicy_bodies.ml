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
      | '\x08' -> Buffer.add_string buf "\\b"
      | '\x0c' -> Buffer.add_string buf "\\f"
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

(* normalize_network_rule_host (rules crate rule.rs) 1:1:
   Unicode trim, scheme/path rejection, bracketed IPv6 with
   optional numeric port, single-colon numeric port dropped,
   trailing dots then trim, ASCII lowercase, empty /
   wildcard / interior-whitespace rejection.  Errors carry
   the rules-crate Display prefix "invalid rule: " because
   amend.rs wraps err.to_string() verbatim. *)
let utf8_decode_at s i =
  let n = String.length s in
  let b j = Char.code s.[j] in
  if i >= n then None
  else
    let c = b i in
    if c < 0x80 then Some (c, 1)
    else if c land 0xe0 = 0xc0 && i + 1 < n
            && b (i + 1) land 0xc0 = 0x80
    then
      let cp = ((c land 0x1f) lsl 6) lor (b (i + 1) land 0x3f) in
      if cp >= 0x80 then Some (cp, 2) else None
    else if c land 0xf0 = 0xe0 && i + 2 < n
            && b (i + 1) land 0xc0 = 0x80
            && b (i + 2) land 0xc0 = 0x80
    then
      let cp =
        ((c land 0x0f) lsl 12)
        lor ((b (i + 1) land 0x3f) lsl 6)
        lor (b (i + 2) land 0x3f)
      in
      if cp >= 0x800 && not (cp >= 0xd800 && cp <= 0xdfff)
      then Some (cp, 3)
      else None
    else if c land 0xf8 = 0xf0 && i + 3 < n
            && b (i + 1) land 0xc0 = 0x80
            && b (i + 2) land 0xc0 = 0x80
            && b (i + 3) land 0xc0 = 0x80
    then
      let cp =
        ((c land 0x07) lsl 18)
        lor ((b (i + 1) land 0x3f) lsl 12)
        lor ((b (i + 2) land 0x3f) lsl 6)
        lor (b (i + 3) land 0x3f)
      in
      if cp >= 0x10000 && cp <= 0x10ffff then Some (cp, 4)
      else None
    else None

let is_unicode_whitespace cp =
  (cp >= 0x09 && cp <= 0x0d) || cp = 0x20 || cp = 0x85
  || cp = 0xa0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200a)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202f
  || cp = 0x205f || cp = 0x3000

let trim_unicode_whitespace s =
  let n = String.length s in
  let rec lo i =
    match utf8_decode_at s i with
    | Some (cp, len) when is_unicode_whitespace cp ->
        lo (i + len)
    | _ -> i
  in
  let start = lo 0 in
  let rec hi i last =
    if i >= n then last
    else
      match utf8_decode_at s i with
      | Some (cp, len) ->
          hi (i + len)
            (if is_unicode_whitespace cp then last else i + len)
      | None -> hi (i + 1) (i + 1)
  in
  let stop = hi start start in
  if stop <= start then "" else String.sub s start (stop - start)

let contains_substring hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    i + n <= h && (String.sub hay i n = needle || go (i + 1))
  in
  n = 0 || go 0

let invalid_rule msg = Error ("invalid rule: " ^ msg)

let normalize_network_rule_host raw =
  let host = trim_unicode_whitespace raw in
  if host = "" then
    invalid_rule "network_rule host cannot be empty"
  else if
    contains_substring host "://" || String.contains host '/'
    || String.contains host '?' || String.contains host '#'
  then
    invalid_rule
      "network_rule host must be a hostname or IP literal \
       (without scheme or path)"
  else
    let bracketed =
      if String.starts_with ~prefix:"[" host then
        match String.index_opt host ']' with
        | None ->
            Some
              (invalid_rule
                 "network_rule host has an invalid bracketed \
                  IPv6 literal")
        | Some close ->
            let inside = String.sub host 1 (close - 1) in
            let rest =
              String.sub host (close + 1)
                (String.length host - close - 1)
            in
            let port_ok =
              String.length rest > 1 && rest.[0] = ':'
              &&
              let port =
                String.sub rest 1 (String.length rest - 1)
              in
              String.length port > 0
              && String.for_all
                   (fun c -> c >= '0' && c <= '9')
                   port
            in
            if rest <> "" && not port_ok then
              Some
                (invalid_rule
                   (Printf.sprintf
                      "network_rule host contains an \
                       unsupported suffix: %s"
                      raw))
            else Some (Ok inside)
      else None
    in
    let host_result =
      match bracketed with
      | Some r -> r
      | None ->
          let colons =
            String.fold_left
              (fun acc c -> if c = ':' then acc + 1 else acc)
              0 host
          in
          if colons = 1 then
            match String.rindex_opt host ':' with
            | Some idx ->
                let candidate = String.sub host 0 idx in
                let port =
                  String.sub host (idx + 1)
                    (String.length host - idx - 1)
                in
                if
                  candidate <> "" && port <> ""
                  && String.for_all
                       (fun c -> c >= '0' && c <= '9')
                       port
                then Ok candidate
                else Ok host
            | None -> Ok host
          else Ok host
    in
    match host_result with
    | Error _ as e -> e
    | Ok host ->
        let rec strip_dots h =
          if String.ends_with ~suffix:"." h then
            strip_dots (String.sub h 0 (String.length h - 1))
          else h
        in
        let normalized =
          String.lowercase_ascii
            (trim_unicode_whitespace (strip_dots host))
        in
        if normalized = "" then
          invalid_rule "network_rule host cannot be empty"
        else if String.contains normalized '*' then
          invalid_rule
            "network_rule host must be a specific host; \
             wildcards are not allowed"
        else
          let rec has_ws i =
            if i >= String.length normalized then false
            else
              match utf8_decode_at normalized i with
              | Some (cp, len) ->
                  is_unicode_whitespace cp || has_ws (i + len)
              | None -> has_ws (i + 1)
          in
          if has_ws 0 then
            invalid_rule
              "network_rule host cannot contain whitespace"
          else Ok normalized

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
      | Some raw when trim_unicode_whitespace raw = "" ->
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

let rust_lines contents =
  if contents = "" then []
  else
    let parts = String.split_on_char '\n' contents in
    let parts =
      if String.ends_with ~suffix:"\n" contents then
        match List.rev parts with
        | "" :: rest -> List.rev rest
        | _ -> parts
      else parts
    in
    List.map
      (fun part ->
        if String.ends_with ~suffix:"\r" part then
          String.sub part 0 (String.length part - 1)
        else part)
      parts

let append_line_decision ~contents ~line =
  let existing = rust_lines contents in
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
(* serde_json::from_str::<Vec<String>> strictness: JSON
   whitespace only, full string escapes incl. surrogate
   pairs, unescaped control characters and trailing
   commas/content rejected. *)
let parse_json_string_list s =
  let n = String.length s in
  let pos = ref 0 in
  let fail = ref false in
  let peek () = if !pos < n then Some s.[!pos] else None in
  let skip_ws () =
    while
      !pos < n
      && (s.[!pos] = ' ' || s.[!pos] = '\t'
         || s.[!pos] = '\n' || s.[!pos] = '\r')
    do
      incr pos
    done
  in
  let expect c =
    skip_ws ();
    if peek () = Some c then incr pos else fail := true
  in
  let hex4 () =
    if !pos + 4 > n then (
      fail := true;
      0)
    else
      let v = ref 0 in
      for k = 0 to 3 do
        let c = s.[!pos + k] in
        let d =
          if c >= '0' && c <= '9' then Char.code c - 48
          else if c >= 'a' && c <= 'f' then Char.code c - 87
          else if c >= 'A' && c <= 'F' then Char.code c - 55
          else (
            fail := true;
            0)
        in
        v := (!v lsl 4) lor d
      done;
      pos := !pos + 4;
      !v
  in
  let add_utf8 buf cp =
    if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
    else if cp < 0x800 then (
      Buffer.add_char buf (Char.chr (0xc0 lor (cp lsr 6)));
      Buffer.add_char buf
        (Char.chr (0x80 lor (cp land 0x3f))))
    else if cp < 0x10000 then (
      Buffer.add_char buf (Char.chr (0xe0 lor (cp lsr 12)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
      Buffer.add_char buf
        (Char.chr (0x80 lor (cp land 0x3f))))
    else (
      Buffer.add_char buf (Char.chr (0xf0 lor (cp lsr 18)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((cp lsr 12) land 0x3f)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
      Buffer.add_char buf
        (Char.chr (0x80 lor (cp land 0x3f))))
  in
  let parse_string () =
    skip_ws ();
    if peek () <> Some '"' then (
      fail := true;
      "")
    else (
      incr pos;
      let buf = Buffer.create 16 in
      let closed = ref false in
      while (not !fail) && not !closed do
        if !pos >= n then fail := true
        else
          let c = s.[!pos] in
          if c = '"' then (
            incr pos;
            closed := true)
          else if c = '\\' then (
            incr pos;
            if !pos >= n then fail := true
            else
              match s.[!pos] with
              | '"' -> Buffer.add_char buf '"'; incr pos
              | '\\' -> Buffer.add_char buf '\\'; incr pos
              | '/' -> Buffer.add_char buf '/'; incr pos
              | 'b' -> Buffer.add_char buf '\x08'; incr pos
              | 'f' -> Buffer.add_char buf '\x0c'; incr pos
              | 'n' -> Buffer.add_char buf '\n'; incr pos
              | 'r' -> Buffer.add_char buf '\r'; incr pos
              | 't' -> Buffer.add_char buf '\t'; incr pos
              | 'u' ->
                  incr pos;
                  let cp = hex4 () in
                  if cp >= 0xd800 && cp <= 0xdbff then
                    if
                      !pos + 1 < n && s.[!pos] = '\\'
                      && s.[!pos + 1] = 'u'
                    then (
                      pos := !pos + 2;
                      let lo = hex4 () in
                      if lo >= 0xdc00 && lo <= 0xdfff then
                        add_utf8 buf
                          (0x10000
                          + ((cp - 0xd800) lsl 10)
                          + (lo - 0xdc00))
                      else fail := true)
                    else fail := true
                  else if cp >= 0xdc00 && cp <= 0xdfff then
                    fail := true
                  else add_utf8 buf cp
              | _ -> fail := true)
          else if Char.code c < 0x20 then fail := true
          else (
            (* copy one UTF-8 unit; invalid bytes fail *)
            match utf8_decode_at s !pos with
            | Some (_, len) ->
                Buffer.add_substring buf s !pos len;
                pos := !pos + len
            | None -> fail := true)
      done;
      Buffer.contents buf)
  in
  expect '[';
  skip_ws ();
  let items = ref [] in
  if peek () = Some ']' then incr pos
  else (
    let rec loop () =
      let item = parse_string () in
      if not !fail then items := item :: !items;
      skip_ws ();
      match peek () with
      | Some ',' ->
          incr pos;
          loop ()
      | Some ']' -> incr pos
      | _ -> fail := true
    in
    loop ());
  skip_ws ();
  if !fail || !pos <> n then None
  else Some (List.rev !items)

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
      if trim_unicode_whitespace raw = "" then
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
    || name = "." || name = ".."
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

(* ---- amend.rs / sandbox_migration.rs real filesystem
   bodies (unit-test round 19).  Upstream is blocking /
   tokio async; semantics identical synchronously here.
   Advisory locking uses Unix.lockf (POSIX fcntl) where
   upstream File::lock is flock: cross-process exclusion
   is the same, same-process second-fd exclusion is not
   (registered seam difference, not pinned). ---- *)

let errno_number = function
  | Unix.EPERM -> 1
  | Unix.ENOENT -> 2
  | Unix.EINTR -> 4
  | Unix.EIO -> 5
  | Unix.EACCES -> 13
  | Unix.EEXIST -> 17
  | Unix.ENOTDIR -> 20
  | Unix.EISDIR -> 21
  | Unix.EINVAL -> 22
  | Unix.ENOSPC -> 28
  | Unix.EROFS -> 30
  | Unix.ENAMETOOLONG -> 36
  | Unix.ELOOP -> 40
  | _ -> 0

(* Rust io::Error Display: "{strerror} (os error {errno})" *)
let io_error_display err =
  let msg = Unix.error_message err in
  let msg =
    if String.length msg > 0 then
      String.make 1 (Char.uppercase_ascii msg.[0])
      ^ String.sub msg 1 (String.length msg - 1)
    else msg
  in
  match errno_number err with
  | 0 -> msg
  | code -> Printf.sprintf "%s (os error %d)" msg code

let valid_utf8 s =
  let rec go i =
    i >= String.length s
    ||
    match utf8_decode_at s i with
    | Some (_, len) -> go (i + len)
    | None -> false
  in
  go 0

let invalid_utf8_display =
  "stream did not contain valid UTF-8"

(* Rust Path::parent *)
let path_parent path =
  if path = "" then None
  else
    let rec strip_end i =
      if i > 1 && path.[i - 1] = '/' then strip_end (i - 1)
      else i
    in
    let len = strip_end (String.length path) in
    let trimmed = String.sub path 0 len in
    if trimmed = "/" then None
    else
      match String.rindex_opt trimmed '/' with
      | None -> Some ""
      | Some 0 -> Some "/"
      | Some idx ->
          let rec strip_dir_end i =
            if i > 1 && trimmed.[i - 1] = '/' then
              strip_dir_end (i - 1)
            else i
          in
          Some (String.sub trimmed 0 (strip_dir_end idx))

let read_all_fd fd =
  let buf = Buffer.create 4096 in
  let chunk = Bytes.create 8192 in
  let rec go () =
    let read = Unix.read fd chunk 0 (Bytes.length chunk) in
    if read > 0 then (
      Buffer.add_subbytes buf chunk 0 read;
      go ())
  in
  go ();
  Buffer.contents buf

let write_all_fd fd contents =
  let bytes = Bytes.of_string contents in
  let rec go offset =
    if offset < Bytes.length bytes then
      let written =
        Unix.write fd bytes offset (Bytes.length bytes - offset)
      in
      go (offset + written)
  in
  go 0

(* append_locked_line: open create+read+append, lock,
   seek 0, read_to_string, exact-line dedupe, newline
   separation, append. *)
let append_locked_line policy_path line =
  match
    Unix.openfile policy_path
      [ Unix.O_CREAT; Unix.O_RDWR; Unix.O_APPEND ]
      0o666
  with
  | exception Unix.Unix_error (err, _, _) ->
      Error (Open_policy_file (policy_path, io_error_display err))
  | fd ->
      let finish result =
        (try Unix.close fd with Unix.Unix_error _ -> ());
        result
      in
      (match Unix.lockf fd Unix.F_LOCK 0 with
       | exception Unix.Unix_error (err, _, _) ->
           finish
             (Error
                (Lock_policy_file
                   (policy_path, io_error_display err)))
       | () -> (
           match Unix.lseek fd 0 Unix.SEEK_SET with
           | exception Unix.Unix_error (err, _, _) ->
               finish
                 (Error
                    (Seek_policy_file
                       (policy_path, io_error_display err)))
           | _ -> (
               match read_all_fd fd with
               | exception Unix.Unix_error (err, _, _) ->
                   finish
                     (Error
                        (Read_policy_file
                           (policy_path, io_error_display err)))
               | contents ->
                   if not (valid_utf8 contents) then
                     finish
                       (Error
                          (Read_policy_file
                             (policy_path, invalid_utf8_display)))
                   else
                     match
                       append_line_decision ~contents ~line
                     with
                     | Append_noop_duplicate -> finish (Ok ())
                     | Append_write bytes -> (
                         match write_all_fd fd bytes with
                         | exception Unix.Unix_error (err, _, _) ->
                             finish
                               (Error
                                  (Write_policy_file
                                     ( policy_path,
                                       io_error_display err )))
                         | () -> finish (Ok ())))))

(* append_rule_line: parent required, single-level
   create_dir tolerating AlreadyExists (a missing
   grandparent or a bare filename parent "" fails,
   upstream 1:1). *)
let append_rule_line policy_path rule =
  match path_parent policy_path with
  | None -> Error (Missing_parent policy_path)
  | Some dir -> (
      match Unix.mkdir dir 0o777 with
      | () -> append_locked_line policy_path rule
      | exception Unix.Unix_error (Unix.EEXIST, _, _) ->
          append_locked_line policy_path rule
      | exception Unix.Unix_error (err, _, _) ->
          Error (Create_policy_dir (dir, io_error_display err)))

let blocking_append_allow_prefix_rule policy_path prefix =
  match format_allow_prefix_rule prefix with
  | Error _ as e -> e
  | Ok rule -> append_rule_line policy_path rule

let blocking_append_network_rule policy_path ~host ~protocol
    ~decision ~justification =
  match format_network_rule ~host ~protocol ~decision ~justification with
  | Error _ as e -> e
  | Ok rule -> append_rule_line policy_path rule

(* ---- sandbox_migration.rs real body ---- *)

let rec create_dir_all path =
  if path = "" then Ok ()
  else
  match Unix.mkdir path 0o777 with
  | () -> Ok ()
  | exception Unix.Unix_error (Unix.EEXIST, _, _) -> (
      match Unix.stat path with
      | stats when stats.Unix.st_kind = Unix.S_DIR -> Ok ()
      | _ ->
          Error
            (io_error_display Unix.EEXIST)
      | exception Unix.Unix_error (err, _, _) ->
          Error (io_error_display err))
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> (
      match path_parent path with
      | Some parent when parent <> "" && parent <> path -> (
          match create_dir_all parent with
          | Error _ as e -> e
          | Ok () -> create_dir_all path)
      | _ -> Error (io_error_display Unix.ENOENT))
  | exception Unix.Unix_error (err, _, _) ->
      Error (io_error_display err)

let try_exists path =
  match Unix.stat path with
  | _ -> Ok true
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok false
  | exception Unix.Unix_error (err, _, _) ->
      Error (io_error_display err)

let read_file_string path =
  match Unix.openfile path [ Unix.O_RDONLY ] 0 with
  | exception Unix.Unix_error (err, _, _) -> Error err
  | fd ->
      let result =
        match read_all_fd fd with
        | contents -> Ok contents
        | exception Unix.Unix_error (err, _, _) -> Error err
      in
      (try Unix.close fd with Unix.Unix_error _ -> ());
      result

(* clean_rules_file: missing file Ok, unchanged content
   Ok without opening for write, otherwise re-read under
   the write handle, strip, seek 0, write, truncate. *)
let clean_rules_file policy_path banned_prefixes =
  match read_file_string policy_path with
  | Error Unix.ENOENT -> Ok ()
  | Error err -> Error (io_error_display err)
  | Ok contents ->
      if not (valid_utf8 contents) then
        Error invalid_utf8_display
      else if strip_banned_allow_rules contents banned_prefixes
              = contents
      then Ok ()
      else
        match
          Unix.openfile policy_path [ Unix.O_RDWR ] 0
        with
        | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok ()
        | exception Unix.Unix_error (err, _, _) ->
            Error (io_error_display err)
        | fd ->
            let finish result =
              (try Unix.close fd with Unix.Unix_error _ -> ());
              result
            in
            (match read_all_fd fd with
             | exception Unix.Unix_error (err, _, _) ->
                 finish (Error (io_error_display err))
             | contents ->
                 if not (valid_utf8 contents) then
                   finish (Error invalid_utf8_display)
                 else
                   let retained =
                     strip_banned_allow_rules contents
                       banned_prefixes
                   in
                   if retained = contents then finish (Ok ())
                   else
                     match
                       Unix.lseek fd 0 Unix.SEEK_SET |> ignore;
                       write_all_fd fd retained;
                       Unix.ftruncate fd
                         (String.length retained)
                     with
                     | () -> finish (Ok ())
                     | exception Unix.Unix_error (err, _, _) ->
                         finish
                           (Error (io_error_display err)))

let migration_temp_counter = ref 0

(* write_migration_marker: create_dir_all home, temp file
   in home with v1\n, persist_noclobber (hard link),
   AlreadyExists tolerated. *)
let write_migration_marker codex_home marker_path =
  match create_dir_all codex_home with
  | Error _ as e -> e
  | Ok () ->
      let rec attempt tries =
        if tries <= 0 then
          Error (io_error_display Unix.EEXIST)
        else (
          incr migration_temp_counter;
          let temp_path =
            Filename.concat codex_home
              (Printf.sprintf ".tmp-migration-%d-%d"
                 (Unix.getpid ()) !migration_temp_counter)
          in
          match
            Unix.openfile temp_path
              [ Unix.O_CREAT; Unix.O_EXCL; Unix.O_WRONLY ]
              0o600
          with
          | exception Unix.Unix_error (Unix.EEXIST, _, _) ->
              attempt (tries - 1)
          | exception Unix.Unix_error (err, _, _) ->
              Error (io_error_display err)
          | fd ->
              let written =
                match
                  write_all_fd fd migration_marker_contents
                with
                | () -> Ok ()
                | exception Unix.Unix_error (err, _, _) ->
                    Error (io_error_display err)
              in
              (try Unix.close fd with Unix.Unix_error _ -> ());
              let result =
                match written with
                | Error _ as e -> e
                | Ok () -> (
                    match Unix.link temp_path marker_path with
                    | () -> Ok ()
                    | exception
                        Unix.Unix_error (Unix.EEXIST, _, _) ->
                        Ok ()
                    | exception Unix.Unix_error (err, _, _) ->
                        Error (io_error_display err))
              in
              (try Unix.unlink temp_path
               with Unix.Unix_error _ -> ());
              result)
      in
      attempt 16

(* prefix_rule_migration: one-shot, marker-gated; clean
   first, marker only after a successful clean. *)
let prefix_rule_migration codex_home policy_path
    banned_prefixes =
  let marker_path =
    Filename.concat codex_home migration_marker_filename
  in
  match try_exists marker_path with
  | Error _ as e -> e
  | Ok true -> Ok ()
  | Ok false -> (
      match clean_rules_file policy_path banned_prefixes with
      | Error _ as e -> e
      | Ok () -> write_migration_marker codex_home marker_path)
