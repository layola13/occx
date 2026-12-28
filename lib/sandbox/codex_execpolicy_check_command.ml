(* execpolicy check command: load .rules policy files, evaluate a
   command, render the matched-rules JSON.

   Upstream: codex-rs/execpolicy/src/execpolicycheck.rs
   (ExecPolicyCheckCommand, load_policies, format_matches_json),
   codex-rs/execpolicy/src/main.rs (codex-execpolicy check), and
   the `codex execpolicy check` arm in codex-rs/cli/src/main.rs.
   Baseline: openai/codex HEAD 52baeae.

   The cli line owns the flattened global flags (-c/--config,
   --enable/--disable) and the subcommand dispatch; this module is
   the sandbox-side command body it calls with the arguments after
   `check`. Evaluation itself is Codex_execpolicy (execpolicy-rules
   policy.rs/rule.rs + parser.rs transcription); ococ has no
   execpolicy code to reuse. *)

module E = Codex_execpolicy

type exec_policy_check_command = {
  rules : string list;
  pretty : bool;
  resolve_host_executables : bool;
  command : string list;
}

(* load_policies: one parser across all files, in argument order;
   read/parse failures carry the upstream anyhow context wording. *)
let load_policies policy_paths =
  let builder = E.new_policy_builder () in
  let read_file path =
    try
      let ic =
        Unix.in_channel_of_descr (Unix.openfile path [ Unix.O_RDONLY ] 0)
      in
      let buf = Buffer.create 4096 in
      (try
         while true do
           Buffer.add_channel buf ic 4096
         done
       with End_of_file -> ());
      close_in ic;
      Ok (Buffer.contents buf)
    with Unix.Unix_error (error, _, _) ->
      Error
        (Printf.sprintf "failed to read policy at %s\n\nCaused by:\n    %s \
                         (os error %d)"
           path (Unix.error_message error) (Codex_managed_proxy_bridge.errno_of_unix_error error))
  in
  let rec go = function
    | [] -> Ok (E.builder_build builder)
    | path :: rest -> (
        match read_file path with
        | Error _ as e -> e
        | Ok contents -> (
            match E.parse_into builder ~policy_identifier:path contents with
            | Ok () -> go rest
            | Error e ->
                Error
                  (Printf.sprintf
                     "failed to parse policy at %s\n\nCaused by:\n    %s"
                     path (E.error_to_string e))))
  in
  go policy_paths

(* Minimal serde_json::Value rendering for the check output:
   compact (to_string) and 2-space pretty (to_string_pretty),
   field order as declared. *)
type json =
  | JString of string
  | JArray of json list
  | JObject of (string * json) list

let rec render_json_compact = function
  | JString s -> E.json_string s
  | JArray items ->
      "[" ^ String.concat "," (List.map render_json_compact items) ^ "]"
  | JObject fields ->
      "{"
      ^ String.concat ","
          (List.map
             (fun (k, v) -> E.json_string k ^ ":" ^ render_json_compact v)
             fields)
      ^ "}"

let render_json_pretty json =
  let indent n = String.make (2 * n) ' ' in
  let rec go depth = function
    | JString s -> E.json_string s
    | JArray [] -> "[]"
    | JArray items ->
        "[\n"
        ^ String.concat ",\n"
            (List.map (fun v -> indent (depth + 1) ^ go (depth + 1) v) items)
        ^ "\n" ^ indent depth ^ "]"
    | JObject [] -> "{}"
    | JObject fields ->
        "{\n"
        ^ String.concat ",\n"
            (List.map
               (fun (k, v) ->
                 indent (depth + 1) ^ E.json_string k ^ ": "
                 ^ go (depth + 1) v)
               fields)
        ^ "\n" ^ indent depth ^ "}"
  in
  go 0 json

(* RuleMatch serde shape (execpolicy-rules/src/rule.rs,
   rename_all camelCase; resolvedProgram/justification skipped
   when absent). *)
let rule_match_json = function
  | E.Prefix_rule_match { matched_prefix; decision; resolved_program;
                          justification } ->
      let fields =
        [ ("matchedPrefix",
           JArray (List.map (fun s -> JString s) matched_prefix));
          ("decision", JString (E.decision_to_string decision)) ]
      in
      let fields =
        match resolved_program with
        | Some path -> fields @ [ ("resolvedProgram", JString path) ]
        | None -> fields
      in
      let fields =
        match justification with
        | Some text -> fields @ [ ("justification", JString text) ]
        | None -> fields
      in
      JObject [ ("prefixRuleMatch", JObject fields) ]
  | E.Heuristics_rule_match { command; decision } ->
      JObject
        [ ( "heuristicsRuleMatch",
            JObject
              [ ("command", JArray (List.map (fun s -> JString s) command));
                ("decision", JString (E.decision_to_string decision)) ] )
        ]

(* format_matches_json: matchedRules plus the maximum decision,
   omitted when nothing matched. *)
let format_matches_json matched_rules pretty =
  let decision =
    List.fold_left
      (fun acc m ->
        let d = E.rule_match_decision m in
        match acc with
        | None -> Some d
        | Some current ->
            if E.decision_rank d > E.decision_rank current then Some d
            else acc)
      None matched_rules
  in
  let fields =
    [ ("matchedRules", JArray (List.map rule_match_json matched_rules)) ]
  in
  let fields =
    match decision with
    | Some d -> fields @ [ ("decision", JString (E.decision_to_string d)) ]
    | None -> fields
  in
  let json = JObject fields in
  if pretty then render_json_pretty json else render_json_compact json

(* ExecPolicyCheckCommand::run *)
let run_command cmd =
  match load_policies cmd.rules with
  | Error e -> Error e
  | Ok policy ->
      let matched_rules =
        E.matches_for_command_with_options policy cmd.command
          ~heuristics_fallback:None
          { E.resolve_host_executables = cmd.resolve_host_executables }
      in
      Ok (format_matches_json matched_rules cmd.pretty)

(* Integrator effect shape (cli subcommand driver): the cli arm
   reads each --rules file itself and hands (path, contents) pairs
   in argument order; evaluation and JSON rendering stay here.
   Parse failures carry the load_policies context wording minus
   the anyhow "Error: " head, which the driver adds. The cli
   effect record has no resolve-host-executables field yet, so
   [evaluate_execpolicy_effect] fixes it false; root/cli should
   thread the parsed --resolve-host-executables flag through
   [evaluate_execpolicy_effect_with_options] instead. *)
let evaluate_execpolicy_effect_with_options ~rules ~command ~pretty
    ~resolve_host_executables =
  let builder = E.new_policy_builder () in
  let rec go = function
    | [] -> Ok (E.builder_build builder)
    | (path, contents) :: rest -> (
        match E.parse_into builder ~policy_identifier:path contents with
        | Ok () -> go rest
        | Error e ->
            Error
              (Printf.sprintf "failed to parse policy at %s\n\nCaused by:\n    %s"
                 path (E.error_to_string e)))
  in
  match go rules with
  | Error _ as e -> e
  | Ok policy ->
      let matched_rules =
        E.matches_for_command_with_options policy command
          ~heuristics_fallback:None
          { E.resolve_host_executables }
      in
      Ok (format_matches_json matched_rules pretty)

let evaluate_execpolicy_effect ~rules ~command ~pretty =
  evaluate_execpolicy_effect_with_options ~rules ~command ~pretty
    ~resolve_host_executables:false

(* ---- clap surface (arguments after `execpolicy check`) ---- *)

let usage = "Usage: codex execpolicy check [OPTIONS] --rules <PATH> <COMMAND>..."

let help_short =
  "Check execpolicy files against a command\n\n" ^ usage
  ^ "\n\nArguments:\n  <COMMAND>...\n          Command tokens to check \
     against the policy\n\nOptions:\n  -r, --rules <PATH>\n          Paths \
     to execpolicy rule files to evaluate (repeatable)\n      --pretty\n    \
     \      Pretty-print the JSON output\n      \
     --resolve-host-executables\n          Resolve absolute program paths \
     against basename rules, gated by any\n          `host_executable()` \
     definitions in the loaded policy files\n  -h, --help\n          Print \
     help\n"

type parse_result =
  | Parsed of exec_policy_check_command
  | Help
  | Parse_error of string

let clap_error message =
  Parse_error
    (Printf.sprintf "error: %s\n\n%s\n\nFor more information, try \
                     '--help'.\n"
       message usage)

(* trailing_var_arg + allow_hyphen_values: the first positional (or
   everything after --) is the command, verbatim. *)
let parse_args args =
  let rec go rules pretty resolve = function
    | [] ->
        if rules = [] then
          clap_error
            "the following required arguments were not provided:\n  \
             --rules <PATH>"
        else
          clap_error
            "the following required arguments were not provided:\n  \
             <COMMAND>..."
    | ("-h" | "--help") :: _ -> Help
    | "--" :: command ->
        finish rules pretty resolve command
    | ("-r" | "--rules") :: path :: rest ->
        go (rules @ [ path ]) pretty resolve rest
    | [ ("-r" | "--rules") ] ->
        clap_error "a value is required for '--rules <PATH>' but none was \
                    supplied"
    | "--pretty" :: rest -> go rules true resolve rest
    | "--resolve-host-executables" :: rest -> go rules pretty true rest
    | arg :: rest
      when String.length arg > 8
           && String.sub arg 0 8 = "--rules=" ->
        go
          (rules @ [ String.sub arg 8 (String.length arg - 8) ])
          pretty resolve rest
    | arg :: _ when String.length arg > 1 && arg.[0] = '-' ->
        clap_error
          (Printf.sprintf "unexpected argument '%s' found" arg)
    | command -> finish rules pretty resolve command
  and finish rules pretty resolve command =
    if rules = [] then
      clap_error
        "the following required arguments were not provided:\n  --rules \
         <PATH>"
    else if command = [] then
      clap_error
        "the following required arguments were not provided:\n  \
         <COMMAND>..."
    else
      Parsed
        { rules; pretty; resolve_host_executables = resolve; command }
  in
  go [] false false args

(* Entry for the cli dispatch: prints the JSON (or the clap/anyhow
   error shape) and returns the process exit code. *)
let run args =
  match parse_args args with
  | Help ->
      print_string help_short;
      flush stdout;
      0
  | Parse_error message ->
      Printf.eprintf "%s%!" message;
      2
  | Parsed cmd -> (
      match run_command cmd with
      | Ok json ->
          print_endline json;
          0
      | Error e ->
          Printf.eprintf "Error: %s\n%!" e;
          1)
