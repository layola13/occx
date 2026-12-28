(* Completeness deepening round 52 (sandbox): execpolicy
   parser/amend/error residual cluster, semantic 1:1 under
   upstream names.  Upstream: codex-rs/execpolicy/src/
   {parser,amend,error,lib,main}.rs at 52baeae.  This clears
   the residual ledger's "execpolicy parser/amend residual"
   entry: the bodies below execute (delegating to the
   verified Codex_execpolicy transcription where it already
   carries the semantics, own logic for builder/error/main
   shapes), and adversarial probes found production
   deviations fixed in Codex_execpolicy this round:
   host_executable name "." / ".." accepted (Path components/
   file_name reject both); shlex example splitting missed
   char::is_whitespace separators beyond ASCII space/tab/
   newline and accepted a trailing backslash shlex rejects;
   builtin calls silently ignored unknown/duplicate keywords,
   extra positionals, a non-bool canonical_matching, and a
   missing host_executable paths argument; amend created
   policy directories recursively where upstream create_dir
   is single-level (missing grandparent must fail), treated
   a bare file name as MissingParent and "/" as a directory
   (Path::parent is "" and None respectively), deduped
   without str::lines CR stripping, read invalid UTF-8
   happily where read_to_string fails, classified open
   failures as read failures, swallowed lock failures, and
   rendered io errors without "(os error N)"; serde_json
   \b / \f short escapes were missing from amend rendering;
   example-validation locations always claimed column 1.
   Registered residual: starlark call-error wording, the
   location end span, AbsolutePathBuf normalization of
   host_executable paths, shlex double-quote backslash and
   comment handling, SerializePrefix/SerializeNetworkRule/
   PolicyMetadata arms (unreachable for string fields /
   dead upstream).  platform_verified = false.
   ococ overlap registered only: no ococ execpolicy code. *)

let platform_verified = false

(* 54 bodies: parser.rs PolicyParser::{default,new,parse,
   build}, PolicyBuilder::{new,add_rule,add_network_rule,
   add_host_executable,add_pending_example_validation,
   validate_pending_examples_from,build},
   PendingExampleValidation construction, parse_pattern,
   parse_pattern_token, parse_examples,
   parse_literal_absolute_path, validate_host_executable_name,
   parse_network_rule_decision, attach_validation_location,
   parse_example, parse_string_example, parse_list_example,
   policy_builder, policy_builtins::{prefix_rule,
   network_rule,host_executable}, dialect f-string enable,
   globals registry, eval_module wrapper (29); amend.rs
   AmendError Display (12 arms),
   blocking_append_allow_prefix_rule,
   blocking_append_network_rule, append_rule_line,
   append_locked_line (16); error.rs Error Display (2 arms),
   Error::location, error_location_from_file_span (4);
   lib.rs re-export registry, main.rs Cli parse + dispatch
   (3); shlex split/join example helpers (2). *)
let deepened_count = 54

module E = Codex_execpolicy

type value = E.value
type rule_error = E.rule_error
type error_location = E.error_location

(* ================= parser.rs ================= *)

type policy_parser = { builder : E.policy_builder }

let policy_parser_new () = { builder = E.new_policy_builder () }
let policy_parser_default = policy_parser_new

(* Dialect::Extended.clone() with enable_f_strings = true. *)
type dialect = { extended : bool; enable_f_strings : bool }

let policy_dialect = { extended = true; enable_f_strings = true }

(* GlobalsBuilder::standard().with(policy_builtins). *)
let policy_globals =
  [ "prefix_rule"; "network_rule"; "host_executable" ]

(* Module::with_temp_heap + Evaluator::eval_module: parse
   evaluates the module, then validates only the pending
   examples added by this parse (pending_validation_count
   offset), so earlier parses are never revalidated. *)
let policy_parser_parse parser ~policy_identifier contents =
  E.parse_into parser.builder ~policy_identifier contents

let policy_parser_build parser = E.builder_build parser.builder

let policy_builder_new = E.new_policy_builder

let policy_builder_add_rule builder rule =
  builder.E.b_rules <- builder.E.b_rules @ [ rule ]

let policy_builder_add_network_rule builder rule =
  builder.E.b_network_rules <- builder.E.b_network_rules @ [ rule ]

(* insert replaces any previous entry for the name. *)
let policy_builder_add_host_executable builder name paths =
  builder.E.b_host_executables <-
    (name, paths) :: List.remove_assoc name builder.E.b_host_executables

let pending_example_validation_new ~rules ~matches ~not_matches ~location
    : E.pending_validation =
  { E.rules; matches; not_matches; location }

let policy_builder_add_pending_example_validation builder ~rules ~matches
    ~not_matches ~location =
  builder.E.b_pending <-
    builder.E.b_pending
    @ [ pending_example_validation_new ~rules ~matches ~not_matches
          ~location ]

let policy_builder_validate_pending_examples_from builder start =
  E.validate_pending_from builder start

let policy_builder_build = E.builder_build

let parse_pattern = E.parse_pattern
let parse_pattern_token = E.parse_pattern_token
let parse_examples = E.parse_examples

(* parse_literal_absolute_path: literal absolute paths only;
   AbsolutePathBuf normalization is registered residual. *)
let parse_literal_absolute_path raw =
  if not (Codex_sandbox_policy.is_absolute raw) then
    Error
      (E.Invalid_rule
         (Printf.sprintf "host_executable paths must be absolute (got %s)"
            raw))
  else Ok raw

let validate_host_executable_name = E.validate_host_executable_name
let parse_network_rule_decision = E.parse_network_rule_decision

let attach_validation_location error = function
  | Some location -> E.rule_error_with_location error location
  | None -> error

let parse_example = E.parse_example

let parse_string_example raw = E.parse_example (E.VString raw)

let parse_list_example items = E.parse_example (E.VList items)

(* policy_builder(eval): the two expect messages, verbatim. *)
type evaluator_extra =
  | No_extra
  | Wrong_extra
  | Builder_extra of E.policy_builder

let policy_builder = function
  | Builder_extra builder -> builder
  | No_extra ->
      failwith "policy_builder requires Evaluator.extra to be populated"
  | Wrong_extra -> failwith "Evaluator.extra must contain a PolicyBuilder"

(* policy_builtins: the three Starlark builtins. *)
let builtin_prefix_rule builder ~location positional keyword =
  E.apply_prefix_rule builder ~location positional keyword

let builtin_network_rule builder positional keyword =
  E.apply_network_rule builder positional keyword

let builtin_host_executable builder positional keyword =
  E.apply_host_executable builder positional keyword

(* shlex helpers behind string examples and their rendering. *)
let shlex_split = E.shlex_split
let shlex_join = E.shlex_join

(* ================= amend.rs ================= *)

type amend_error = E.amend_error

let amend_error_display = E.amend_error_to_string

let blocking_append_allow_prefix_rule = E.blocking_append_allow_prefix_rule
let blocking_append_network_rule = E.blocking_append_network_rule
let append_rule_line = E.append_rule_line
let append_locked_line = E.append_locked_line

(* ================= error.rs ================= *)

type file_span = {
  filename : string;
  begin_line : int; (* zero-based, as resolved upstream *)
  begin_column : int;
  end_line : int;
  end_column : int;
}

(* error_location_from_file_span: one-based coordinates. *)
let error_location_from_file_span span : error_location =
  { E.path = span.filename;
    range =
      { E.start =
          { E.line = span.begin_line + 1;
            column = span.begin_column + 1 };
        end_ =
          { E.line = span.end_line + 1; column = span.end_column + 1 } } }

type error =
  | Starlark of { message : string; span : file_span option }
  | Rule of rule_error

let error_display = function
  | Starlark { message; _ } -> "starlark error: " ^ message
  | Rule error -> E.rule_error_to_string error

let error_location = function
  | Starlark { span; _ } -> Option.map error_location_from_file_span span
  | Rule error -> E.rule_error_location error

(* ================= lib.rs / main.rs ================= *)

let lib_reexports =
  [ "AmendError"; "blocking_append_allow_prefix_rule";
    "blocking_append_network_rule"; "Decision"; "RuleError";
    "ErrorLocation"; "Evaluation"; "MatchOptions";
    "NetworkRuleProtocol"; "PatternToken"; "Policy";
    "PrefixPattern"; "PrefixRule"; "RequirementsExecPolicy";
    "Rule"; "RuleMatch"; "RuleRef"; "TextPosition"; "TextRange";
    "rule"; "Error"; "Result"; "ExecPolicyCheckCommand";
    "PolicyParser"; "prefix_rule_migration" ]

type cli = Check of string list

(* Cli::Check(ExecPolicyCheckCommand): clap subcommand shape;
   argument parsing itself is the check command's surface. *)
let cli_parse = function
  | "check" :: rest -> Ok (Check rest)
  | [] -> Error "a subcommand is required"
  | other :: _ -> Error ("unrecognized subcommand `" ^ other ^ "`")

let cli_run run_check = function Check args -> run_check args

(* ================= probes ================= *)

type probe = { probe_name : string; probe_passed : bool }

let scratch_base =
  Filename.concat (Filename.get_temp_dir_name ())
    (Printf.sprintf "occx-sandbox-execpolicy52-%d" (Unix.getpid ()))

let scratch_counter = ref 0

let fresh_dir () =
  incr scratch_counter;
  let dir =
    Filename.concat scratch_base (string_of_int !scratch_counter)
  in
  let rec mkdir_p path =
    if path <> "/" && path <> "." && not (Sys.file_exists path) then begin
      mkdir_p (Filename.dirname path);
      Unix.mkdir path 0o755
    end
  in
  mkdir_p dir;
  dir

let read_file path =
  let ic = open_in_bin path in
  let contents = really_input_string ic (in_channel_length ic) in
  close_in ic;
  contents

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let is_error_with fragment = function
  | Error error ->
      let text = E.rule_error_to_string error in
      let rec contains i =
        i + String.length fragment <= String.length text
        && (String.sub text i (String.length fragment) = fragment
            || contains (i + 1))
      in
      contains 0
  | Ok _ -> false

let parse_ok contents =
  match E.parse_policy ~policy_identifier:"t.rules" contents with
  | Ok _ -> true
  | Error _ -> false

let parse_error_text contents =
  match E.parse_policy ~policy_identifier:"t.rules" contents with
  | Ok _ -> ""
  | Error error -> E.error_to_string error

let contains text fragment =
  let rec go i =
    i + String.length fragment <= String.length text
    && (String.sub text i (String.length fragment) = fragment
        || go (i + 1))
  in
  go 0

let location_a : error_location =
  { E.path = "a.rules";
    range =
      { E.start = { E.line = 1; column = 1 };
        end_ = { E.line = 1; column = 5 } } }

let location_b : error_location =
  { E.path = "b.rules";
    range =
      { E.start = { E.line = 2; column = 1 };
        end_ = { E.line = 2; column = 5 } } }

let negative_probes =
  [ { probe_name = "pattern-empty-rejected";
      probe_passed =
        is_error_with "pattern cannot be empty"
          (parse_pattern (E.VList [])) };
    { probe_name = "pattern-alternatives-empty-rejected";
      probe_passed =
        is_error_with "pattern alternatives cannot be empty"
          (parse_pattern (E.VList [ E.VList [] ])) };
    { probe_name = "pattern-alternative-non-string-rejected";
      probe_passed =
        is_error_with "pattern alternative must be a string (got int)"
          (parse_pattern (E.VList [ E.VList [ E.VInt 1 ] ])) };
    { probe_name = "pattern-element-non-string-rejected";
      probe_passed =
        is_error_with
          "pattern element must be a string or list of strings (got bool)"
          (parse_pattern (E.VList [ E.VBool true ])) };
    { probe_name = "pattern-single-alternative-collapses";
      probe_passed =
        parse_pattern_token (E.VList [ E.VString "git" ])
        = Ok (E.Single "git")
        && parse_pattern_token
             (E.VList [ E.VString "git"; E.VString "svn" ])
           = Ok (E.Alts [ "git"; "svn" ]) };
    { probe_name = "example-invalid-shell-syntax-rejected";
      probe_passed =
        is_error_with "example string has invalid shell syntax"
          (parse_string_example "git 'status") };
    { probe_name = "example-empty-string-rejected";
      probe_passed =
        is_error_with "example cannot be an empty string"
          (parse_string_example "") };
    { probe_name = "example-whitespace-only-rejected";
      probe_passed =
        is_error_with "example cannot be an empty string"
          (parse_string_example "  \t\n ") };
    { probe_name = "example-empty-list-rejected";
      probe_passed =
        is_error_with "example cannot be an empty list"
          (parse_list_example []) };
    { probe_name = "example-token-non-string-rejected";
      probe_passed =
        is_error_with "example tokens must be strings (got bool)"
          (parse_list_example [ E.VBool false ]) };
    { probe_name = "example-non-string-non-list-rejected";
      probe_passed =
        is_error_with
          "example must be a string or list of strings (got int)"
          (parse_example (E.VInt 3)) };
    { probe_name = "example-trailing-backslash-rejected";
      probe_passed =
        shlex_split "git status\\" = None
        && is_error_with "example string has invalid shell syntax"
             (parse_string_example "git status\\") };
    { probe_name = "example-vt-ff-separators-split";
      probe_passed =
        shlex_split "git\x0bstatus\x0c--short"
        = Some [ "git"; "status"; "--short" ] };
    { probe_name = "example-nbsp-separator-splits";
      probe_passed =
        shlex_split "git\xc2\xa0status" = Some [ "git"; "status" ] };
    { probe_name = "example-quoted-empty-token-kept";
      probe_passed = shlex_split "git ''" = Some [ "git"; "" ] };
    { probe_name = "host-executable-name-empty-rejected";
      probe_passed =
        is_error_with "host_executable name cannot be empty"
          (validate_host_executable_name "") };
    { probe_name = "host-executable-name-dot-rejected";
      probe_passed =
        is_error_with "must be a bare executable name (got .)"
          (validate_host_executable_name ".") };
    { probe_name = "host-executable-name-dotdot-rejected";
      probe_passed =
        is_error_with "must be a bare executable name (got ..)"
          (validate_host_executable_name "..") };
    { probe_name = "host-executable-name-slash-rejected";
      probe_passed =
        is_error_with "must be a bare executable name (got a/b)"
          (validate_host_executable_name "a/b")
        && validate_host_executable_name "git" = Ok () };
    { probe_name = "host-executable-relative-path-rejected";
      probe_passed =
        is_error_with "host_executable paths must be absolute (got bin/git)"
          (parse_literal_absolute_path "bin/git") };
    { probe_name = "network-decision-deny-is-forbidden";
      probe_passed =
        parse_network_rule_decision "deny" = Ok E.Forbidden
        && parse_network_rule_decision "allow" = Ok E.Allow };
    { probe_name = "network-decision-prompt-user-rejected";
      probe_passed =
        is_error_with "invalid decision: prompt-user"
          (parse_network_rule_decision "prompt-user") };
    { probe_name = "network-decision-bogus-rejected";
      probe_passed =
        is_error_with "invalid decision: bogus"
          (parse_network_rule_decision "bogus") };
    { probe_name = "attach-validation-location-none-passthrough";
      probe_passed =
        attach_validation_location (E.Invalid_rule "x") None
        = E.Invalid_rule "x" };
    { probe_name = "attach-validation-location-first-wins";
      probe_passed =
        let error =
          E.Example_did_match
            { rule = "r"; example = "e"; location = None }
        in
        E.rule_error_location
          (attach_validation_location
             (attach_validation_location error (Some location_a))
             (Some location_b))
        = Some location_a };
    { probe_name = "prefix-rule-unknown-keyword-rejected";
      probe_passed =
        not
          (parse_ok
             "prefix_rule(pattern=[\"git\"], bogus=1)\n") };
    { probe_name = "prefix-rule-extra-positional-rejected";
      probe_passed =
        not
          (parse_ok
             "prefix_rule([\"git\"], \"allow\", [], [], \"why\", true, 1)\n") };
    { probe_name = "prefix-rule-duplicate-argument-rejected";
      probe_passed =
        not
          (parse_ok
             "prefix_rule([\"git\"], pattern=[\"svn\"])\n") };
    { probe_name = "canonical-matching-non-bool-rejected";
      probe_passed =
        contains
          (parse_error_text
             "prefix_rule(pattern=[\"git\"], canonical_matching=\"yes\")\n")
          "canonical_matching must be a bool (got string)" };
    { probe_name = "host-executable-missing-paths-rejected";
      probe_passed =
        not (parse_ok "host_executable(name=\"git\")\n")
        && not (parse_ok "host_executable(\"git\", None)\n") };
    { probe_name = "host-executable-basename-mismatch-rejected";
      probe_passed =
        contains
          (parse_error_text
             "host_executable(name=\"git\", paths=[\"/usr/bin/svn\"])\n")
          "must have basename `git`" };
    { probe_name = "host-executable-paths-deduped";
      probe_passed =
        (match
           E.parse_policy ~policy_identifier:"t.rules"
             "host_executable(name=\"git\", \
              paths=[\"/usr/bin/git\", \"/usr/bin/git\"])\n"
         with
         | Ok policy ->
             List.assoc_opt "git" policy.E.host_executables_by_name
             = Some [ "/usr/bin/git" ]
         | Error _ -> false) };
    { probe_name = "justification-whitespace-only-rejected";
      probe_passed =
        contains
          (parse_error_text
             "prefix_rule(pattern=[\"git\"], justification=\"  \")\n")
          "justification cannot be empty" };
    { probe_name = "justification-unicode-space-only-rejected";
      probe_passed =
        contains
          (parse_error_text
             "network_rule(host=\"example.com\", protocol=\"https\", \
              decision=\"allow\", justification=\"\xe3\x80\x80\")\n")
          "justification cannot be empty" };
    { probe_name = "validate-not-match-before-match";
      probe_passed =
        contains
          (parse_error_text
             "prefix_rule(pattern=[\"git\"], match=[[\"svn\"]], \
              not_match=[[\"git\"]])\n")
          "expected example to not match" };
    { probe_name = "pending-validation-offset-not-revalidated";
      probe_passed =
        let parser = policy_parser_new () in
        policy_builder_add_pending_example_validation parser.builder
          ~rules:[] ~matches:[ [ "git" ] ] ~not_matches:[] ~location:None;
        policy_parser_parse parser ~policy_identifier:"t.rules" ""
        = Ok () };
    { probe_name = "host-executable-after-rule-resolves-in-validation";
      probe_passed =
        parse_ok
          "prefix_rule(pattern=[\"git\"], match=[[\"/usr/bin/git\"]])\n\
           host_executable(name=\"git\", paths=[\"/usr/bin/git\"])\n" };
    { probe_name = "policy-builder-expect-messages";
      probe_passed =
        (try
           ignore (policy_builder No_extra);
           false
         with Failure message ->
           message
           = "policy_builder requires Evaluator.extra to be populated")
        && (try
              ignore (policy_builder Wrong_extra);
              false
            with Failure message ->
              message = "Evaluator.extra must contain a PolicyBuilder") };
    { probe_name = "error-location-from-file-span-one-based";
      probe_passed =
        error_location_from_file_span
          { filename = "t.rules"; begin_line = 0; begin_column = 0;
            end_line = 2; end_column = 4 }
        = { E.path = "t.rules";
            range =
              { E.start = { E.line = 1; column = 1 };
                end_ = { E.line = 3; column = 5 } } } };
    { probe_name = "error-location-arms";
      probe_passed =
        error_location
          (Starlark
             { message = "boom";
               span =
                 Some
                   { filename = "t.rules"; begin_line = 4;
                     begin_column = 2; end_line = 4; end_column = 9 } })
        = Some
            { E.path = "t.rules";
              range =
                { E.start = { E.line = 5; column = 3 };
                  end_ = { E.line = 5; column = 10 } } }
        && error_location (Rule (E.Invalid_rule "x")) = None
        && error_display (Starlark { message = "boom"; span = None })
           = "starlark error: boom" };
    { probe_name = "amend-empty-prefix-rejected";
      probe_passed =
        blocking_append_allow_prefix_rule
          ~policy_path:"/nonexistent-dir-52/default.rules" []
        = Error E.Empty_prefix };
    { probe_name = "amend-missing-grandparent-create-dir-fails";
      probe_passed =
        let dir = fresh_dir () in
        let path =
          Filename.concat dir "a/b/default.rules"
        in
        (match
           blocking_append_allow_prefix_rule ~policy_path:path [ "git" ]
         with
         | Error error ->
             contains (amend_error_display error)
               "failed to create policy directory"
             && contains (amend_error_display error) "(os error 2)"
             && not (Sys.file_exists path)
         | Ok () -> false) };
    { probe_name = "amend-bare-filename-parent-is-empty";
      probe_passed =
        match
          blocking_append_allow_prefix_rule
            ~policy_path:"default.rules" [ "git" ]
        with
        | Error (E.Create_policy_dir { dir = ""; _ }) -> true
        | _ -> false };
    { probe_name = "amend-root-path-missing-parent";
      probe_passed =
        blocking_append_allow_prefix_rule ~policy_path:"/" [ "git" ]
        = Error (E.Missing_parent "/") };
    { probe_name = "amend-parent-dir-table";
      probe_passed =
        E.parent_dir "default.rules" = Some ""
        && E.parent_dir "a/default.rules" = Some "a"
        && E.parent_dir "/default.rules" = Some "/"
        && E.parent_dir "a/" = Some ""
        && E.parent_dir "a//default.rules" = Some "a"
        && E.parent_dir "" = None
        && E.parent_dir "/" = None };
    { probe_name = "amend-crlf-line-deduped";
      probe_passed =
        let dir = fresh_dir () in
        let path = Filename.concat dir "default.rules" in
        let rule =
          "prefix_rule(pattern=[\"git\"], decision=\"allow\")"
        in
        write_file path (rule ^ "\r\n");
        blocking_append_allow_prefix_rule ~policy_path:path [ "git" ]
        = Ok ()
        && read_file path = rule ^ "\r\n" };
    { probe_name = "amend-invalid-utf8-read-rejected";
      probe_passed =
        let dir = fresh_dir () in
        let path = Filename.concat dir "default.rules" in
        write_file path "\xff\xfe\n";
        (match
           blocking_append_allow_prefix_rule ~policy_path:path [ "git" ]
         with
         | Error error ->
             contains (amend_error_display error)
               "failed to read policy file"
             && contains (amend_error_display error)
                  "stream did not contain valid UTF-8"
         | Ok () -> false) };
    { probe_name = "amend-policy-path-directory-open-fails";
      probe_passed =
        let dir = fresh_dir () in
        let path = Filename.concat dir "default.rules" in
        Unix.mkdir path 0o755;
        (match
           blocking_append_allow_prefix_rule ~policy_path:path [ "git" ]
         with
         | Error error ->
             contains (amend_error_display error)
               "failed to open policy file"
         | Ok () -> false) };
    { probe_name = "amend-json-short-escapes";
      probe_passed =
        E.render_allow_prefix_rule [ "a\x08b\x0cc\x01d" ]
        = "prefix_rule(pattern=[\"a\\bb\\fc\\u0001d\"], \
           decision=\"allow\")" };
    { probe_name = "amend-network-prompt-user-rejected";
      probe_passed =
        let dir = fresh_dir () in
        let path = Filename.concat dir "default.rules" in
        (match
           blocking_append_network_rule ~policy_path:path
             ~host:"example.com" ~protocol:E.Https
             ~decision:E.Prompt_user ~justification:None
         with
         | Error error ->
             amend_error_display error
             = "invalid network rule: prompt-user is only supported in \
                managed command rules"
         | Ok () -> false) };
    { probe_name = "amend-network-host-normalized-before-justification";
      probe_passed =
        let dir = fresh_dir () in
        let path = Filename.concat dir "default.rules" in
        (match
           blocking_append_network_rule ~policy_path:path
             ~host:"*.example.com" ~protocol:E.Https ~decision:E.Allow
             ~justification:(Some "  ")
         with
         | Error error ->
             contains (amend_error_display error) "wildcards are not allowed"
         | Ok () -> false) };
    { probe_name = "amend-append-newline-discipline";
      probe_passed =
        let dir = fresh_dir () in
        let path = Filename.concat dir "default.rules" in
        write_file path "prefix_rule(pattern=[\"ls\"], decision=\"allow\")";
        blocking_append_allow_prefix_rule ~policy_path:path [ "git" ]
        = Ok ()
        && read_file path
           = "prefix_rule(pattern=[\"ls\"], decision=\"allow\")\n\
              prefix_rule(pattern=[\"git\"], decision=\"allow\")\n" };
    { probe_name = "amend-error-display-table";
      probe_passed =
        amend_error_display E.Empty_prefix
        = "prefix rule requires at least one token"
        && amend_error_display (E.Invalid_network_rule "x")
           = "invalid network rule: x"
        && amend_error_display (E.Missing_parent "/")
           = "policy path has no parent: /"
        && amend_error_display
             (E.Create_policy_dir { dir = "d"; source = "s" })
           = "failed to create policy directory d: s"
        && amend_error_display (E.Serialize_prefix "s")
           = "failed to format prefix tokens: s"
        && amend_error_display (E.Serialize_network_rule "s")
           = "failed to serialize network rule field: s"
        && amend_error_display
             (E.Open_policy_file { path = "p"; source = "s" })
           = "failed to open policy file p: s"
        && amend_error_display
             (E.Write_policy_file { path = "p"; source = "s" })
           = "failed to write to policy file p: s"
        && amend_error_display
             (E.Lock_policy_file { path = "p"; source = "s" })
           = "failed to lock policy file p: s"
        && amend_error_display
             (E.Seek_policy_file { path = "p"; source = "s" })
           = "failed to seek policy file p: s"
        && amend_error_display
             (E.Read_policy_file { path = "p"; source = "s" })
           = "failed to read policy file p: s"
        && amend_error_display
             (E.Policy_metadata { path = "p"; source = "s" })
           = "failed to read metadata for policy file p: s" };
    { probe_name = "amend-dedupe-exact-line-only";
      probe_passed =
        let dir = fresh_dir () in
        let path = Filename.concat dir "default.rules" in
        let rule =
          "prefix_rule(pattern=[\"git\"], decision=\"allow\")"
        in
        write_file path (rule ^ " \n");
        blocking_append_allow_prefix_rule ~policy_path:path [ "git" ]
        = Ok ()
        && read_file path = rule ^ " \n" ^ rule ^ "\n" } ]

let negative_probes_pass =
  List.for_all (fun probe -> probe.probe_passed) negative_probes
  && not platform_verified
