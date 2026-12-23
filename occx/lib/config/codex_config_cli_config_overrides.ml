(* CLI config overrides and shared CLI option semantics.

   Upstream sources (codex-rs/utils/cli/src/): lib.rs
   (re-export surface), config_override.rs
   (CliConfigOverrides, collect_config_overrides,
   localize_config_arg), override_usage.rs (OverrideUsage),
   conversation_flag.rs (ConversationFlag), cloud_options.rs
   (CloudOptions), shared_options.rs (SharedCliOptions),
   server_startup.rs (ServerStartupOptions, tui_migration_hint,
   warn_about_server_options), approval_mode_cli_arg.rs,
   sandbox_mode_cli_arg.rs, format_env_display.rs,
   resume_command.rs (shlex_join from
   shell-command/src/parse_command.rs), terminal_text.rs
   (sanitize_terminal_text).  Frozen field names live in
   Codex_config_cli_override_vocabulary (legacy_fields.rs).

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): TOML value model, parser and
   value rendering from Codex_toml (its parse_value_str note
   already cites this upstream file); sorted-key set style
   from Codex_config_merge; redaction spelling from
   Codex_config_headers_helper_keyring.  ococ has no
   -c/--config legacy gate, override-usage accounting,
   conversation-flag migration, cloud-option validation,
   shared-option inheritance or server-startup expansion;
   those bodies are new, transcribed from upstream.
   Filesystem/clap/stderr effects are injected or returned
   as values so the decision semantics stay pure. *)

module Vocabulary = Codex_config_cli_override_vocabulary

let cli_config_overrides_coverage =
  [ ("CliConfigOverrides entries",
     "first-= split, trim, TOML-or-literal fallback, quote strip");
    ("legacy_keys gate",
     "frozen vocabulary walk, masking, alias coalescing, wording");
    ("guardian positional naming",
     "validating vs loading arms, profiles.* prefix stripping");
    ("collect_config_overrides",
     "localize global arg, scope successor flatten order");
    ("OverrideUsage record",
     "analytics gate, launch/key counters, wildcard masking");
    ("ConversationFlag",
     "keys table, deprecation warning, apply/select");
    ("CloudOptions validate/inherit",
     "every rejection arm in upstream order");
    ("SharedCliOptions",
     "auto-review expansion, inherit/apply merge rules");
    ("ServerStartupOptions",
     "option order, warnings, credential stores, startup path");
    ("approval/sandbox CLI args",
     "kebab-case value spellings and protocol mapping");
    ("format_env_display / resume / terminal text",
     "redacted env display, resume hints, CSI/OSC8 sanitize") ]

(* ---------- small string helpers (Rust str semantics) ---------- *)

let is_ascii_ws = function
  | ' ' | '\t' | '\n' | '\r' | '\x0c' -> true
  | _ -> false

(* Rust str::trim is Unicode-whitespace; ASCII arm here, the
   Unicode table is a registered differential (cfg-174). *)
let trim s =
  let n = String.length s in
  let lo = ref 0 and hi = ref n in
  while !lo < n && is_ascii_ws s.[!lo] do incr lo done;
  while !hi > !lo && is_ascii_ws s.[!hi - 1] do decr hi done;
  String.sub s !lo (!hi - !lo)

let split_once s c =
  match String.index_opt s c with
  | None -> None
  | Some i ->
      Some
        ( String.sub s 0 i,
          String.sub s (i + 1) (String.length s - i - 1) )

let starts_with s prefix =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let split_ascii_whitespace s =
  let n = String.length s in
  let rec skip i =
    if i < n && is_ascii_ws s.[i] then skip (i + 1) else i
  in
  let rec take i j =
    if j < n && not (is_ascii_ws s.[j]) then take i (j + 1)
    else (String.sub s i (j - i), j)
  in
  let rec go i acc =
    let i = skip i in
    if i >= n then List.rev acc
    else
      let word, j = take i i in
      go j (word :: acc)
  in
  go 0 []

let sort_uniq strings =
  List.sort_uniq String.compare strings

(* ---------- config_override.rs ---------- *)

type cli_config_overrides = { raw_overrides : string list }

let empty_overrides = { raw_overrides = [] }

let canonicalize_override_key key =
  if key = "use_legacy_landlock" then "features.use_legacy_landlock"
  else key

(* parse_toml_value: wrap in the sentinel assignment exactly
   as upstream, so trailing comments/newlines behave alike. *)
let parse_toml_value raw =
  match Codex_toml.parse ("_x_ = " ^ raw) with
  | Error _ -> Error "toml parse error"
  | Ok table -> (
      match Codex_toml.get "_x_" table with
      | Some value -> Ok value
      | None -> Error "missing sentinel key")

let legacy_field parent segment =
  let fields = Vocabulary.legacy_fields parent in
  if fields = "**" then Ok parent
  else
    let separator = if parent = "" then "" else "." in
    let names = split_ascii_whitespace fields in
    let name =
      match List.find_opt (fun n -> n = segment) names with
      | Some _ as found -> found
      | None -> List.find_opt (fun n -> n = "*") names
    in
    match name with
    | Some name -> Ok (parent ^ separator ^ name)
    | None ->
        Error
          (Printf.sprintf
             "unknown configuration field `%s%s%s` for \
              -c/--config. Use a dedicated flag or set the key \
              in config.toml."
             parent separator segment)

(* name_guardian_positions: serde positions depend on
   declaration order; name the frozen fields before loading
   so inserted fields cannot reinterpret a positional
   override.  Functional form of the upstream mutation. *)
let rec name_guardian_positions path value validating =
  let path =
    if starts_with path "profiles." then
      let profile =
        String.sub path 9 (String.length path - 9)
      in
      match split_once profile '.' with
      | Some (_, key) -> key
      | None -> ""
    else path
  in
  let guardian_path =
    path = "features.guardianv3"
    || path = "features.guardianv3.housekeeper"
    || path = "features.guardianv3.reviewer"
  in
  let value_result =
    if guardian_path then
      match value with
      | Codex_toml.Array items ->
          let fields =
            split_ascii_whitespace (Vocabulary.legacy_fields path)
          in
          if (not validating)
             && path <> "features.guardianv3.housekeeper"
          then
            (* Arrays replace lower layers.  Only the
               housekeeper layout changed. *)
            let rec zip items fields acc =
              match (items, fields) with
              | item :: rest, field :: frest -> (
                  match
                    name_guardian_positions
                      (path ^ "." ^ field) item validating
                  with
                  | Ok named -> zip rest frest (named :: acc)
                  | Error _ as e -> e)
              | rest, _ -> Ok (List.rev acc @ rest)
            in
            (match zip items fields [] with
             | Ok named -> Ok (Codex_toml.Array named)
             | Error _ as e -> e)
          else
            let rec take items fields acc =
              match (items, fields) with
              | [], _ -> Ok (Codex_toml.Table (List.rev acc))
              | _ :: _, [] ->
                  Error
                    (Printf.sprintf
                       "too many positional fields for `%s` in \
                        -c/--config"
                       path)
              | item :: rest, field :: frest ->
                  take rest frest ((field, item) :: acc)
            in
            take items fields []
      | _ -> Ok value
    else Ok value
  in
  match value_result with
  | Error _ as e -> e
  | Ok value -> (
      match value with
      | Codex_toml.Table entries ->
          let rec go acc = function
            | [] -> Ok (Codex_toml.Table (List.rev acc))
            | (name, child) :: rest ->
                let child_path =
                  match (path, name) with
                  | "profiles", _ -> Some ""
                  | "", "features" -> Some "features"
                  | "features", "guardianv3" ->
                      Some "features.guardianv3"
                  | "features.guardianv3", "housekeeper" ->
                      Some "features.guardianv3.housekeeper"
                  | "features.guardianv3", "reviewer" ->
                      Some "features.guardianv3.reviewer"
                  | _ -> None
                in
                (match child_path with
                 | None -> go ((name, child) :: acc) rest
                 | Some child_path -> (
                     match
                       name_guardian_positions child_path child
                         validating
                     with
                     | Ok named -> go ((name, named) :: acc) rest
                     | Error _ as e -> e))
          in
          go [] entries
      | _ -> Ok value)

let override_entries overrides validating =
  let kept =
    List.filter
      (fun s ->
        (not validating)
        ||
        match split_once s '=' with
        | Some (key, _) -> trim key <> ""
        | None -> false)
      overrides.raw_overrides
  in
  List.map
    (fun s ->
      match split_once s '=' with
      | None ->
          Error
            (Printf.sprintf "Invalid override (missing '='): %s" s)
      | Some (raw_key, raw_value) ->
          let key = trim raw_key in
          let value_str = trim raw_value in
          if key = "" then
            Error (Printf.sprintf "Empty key in override: %s" s)
          else
            let value =
              match parse_toml_value value_str with
              | Ok v -> v
              | Error _ ->
                  (* Strip leading/trailing quotes if present:
                     trim_matches removes any run of single/double quotes. *)
                  let t = trim value_str in
                  let n = String.length t in
                  let lo = ref 0 and hi = ref n in
                  while
                    !lo < n && (t.[!lo] = '"' || t.[!lo] = '\'')
                  do
                    incr lo
                  done;
                  while
                    !hi > !lo
                    && (t.[!hi - 1] = '"' || t.[!hi - 1] = '\'')
                  do
                    decr hi
                  done;
                  Codex_toml.String
                    (String.sub t !lo (!hi - !lo))
            in
            (match name_guardian_positions key value validating with
             | Ok named ->
                 Ok (canonicalize_override_key key, named)
             | Error _ as e -> e))
    kept

let parse_overrides overrides =
  let rec collect acc = function
    | [] -> Ok (List.rev acc)
    | Ok entry :: rest -> collect (entry :: acc) rest
    | Error _ as e :: _ -> e
  in
  collect [] (override_entries overrides false)

let prepend_root_overrides overrides root =
  { raw_overrides = root.raw_overrides @ overrides.raw_overrides }

let rec collect_legacy_keys path value keys =
  match value with
  | Codex_toml.Table entries
    when entries <> []
         && Vocabulary.legacy_fields path <> "**" ->
      let rec go keys = function
        | [] -> Ok keys
        | (name, child) :: rest -> (
            match legacy_field path name with
            | Error _ as e -> e
            | Ok field -> (
                match collect_legacy_keys field child keys with
                | Ok keys -> go keys rest
                | Error _ as e -> e))
      in
      go keys entries
  | Codex_toml.Array items when items <> [] ->
      let rec go keys = function
        | [] -> Ok keys
        | item :: rest -> (
            match collect_legacy_keys path item keys with
            | Ok keys -> go keys rest
            | Error _ as e -> e)
      in
      go keys items
  | _ ->
      (* Coalesce frozen loader and serde aliases only for
         key reporting. *)
      let key =
        match path with
        | "agents.max_threads" ->
            "agents.max_concurrent_threads_per_session"
        | "memories.no_memories_if_mcp_or_web_search" ->
            "memories.disable_on_external_context"
        | "tui.whimsy" -> "tui.effects.starfield"
        | "ghost_snapshot.ignore_untracked_files_over_bytes" ->
            "ghost_snapshot.ignore_large_untracked_files"
        | "ghost_snapshot.large_untracked_dir_warning_threshold" ->
            "ghost_snapshot.ignore_large_untracked_dirs"
        | _ -> path
      in
      Ok (key :: keys)

(* Validate explicit -c arguments before dedicated flags are
   expanded.  Returned names come from the frozen
   vocabulary, never from user data.  Syntax errors are left
   to each command's usual channel: entries without '=' or
   with an empty key are skipped while validating. *)
let legacy_keys overrides =
  let rec go keys = function
    | [] -> Ok (sort_uniq keys)
    | Error _ as e :: _ -> e
    | Ok (path, value) :: rest ->
        let segments = String.split_on_char '.' path in
        let rec fold field = function
          | [] -> Ok field
          | segment :: rest -> (
              match legacy_field field segment with
              | Ok field -> fold field rest
              | Error _ as e -> e)
        in
        (match fold "" segments with
         | Error _ as e -> e
         | Ok field -> (
             match collect_legacy_keys field value keys with
             | Ok keys -> go keys rest
             | Error _ as e -> e))
  in
  go [] (override_entries overrides true)

(* collect_config_overrides / localize_config_arg: clap keeps
   the deepest global argument's values instead of appending
   across scopes, so the arg is made local on every command
   and values are flattened root-to-leaf in argument order.
   The clap Command tree is modelled as data. *)
type clap_command = {
  command_name : string;
  has_raw_overrides_arg : bool;
  raw_overrides_global : bool;
  subcommands : clap_command list;
}

let rec localize_config_arg command =
  let command =
    if command.has_raw_overrides_arg then command
    else { command with has_raw_overrides_arg = true }
  in
  { command with
    raw_overrides_global = false;
    subcommands = List.map localize_config_arg command.subcommands
  }

(* scopes: matched raw_overrides values from the root scope
   down through each nested subcommand scope. *)
let collect_config_overrides scopes =
  { raw_overrides = List.concat scopes }

let cli_config_override_arg_spec =
  [ ("short", "c"); ("long", "config");
    ("value_name", "key=value"); ("action", "Append");
    ("global", "true");
    ( "help",
      "Deprecated. Override a legacy configuration key.\n\n\
       Prefer a dedicated flag or set the key in \
       `config.toml`. Use dotted paths for nested keys. \
       Values are parsed as TOML or, if parsing fails, as \
       literal strings." ) ]

(* ---------- override_usage.rs ---------- *)

type override_usage = {
  usage_keys : string list; (* BTreeSet: sorted, unique *)
  explicit_entries : int;
}

let empty_override_usage =
  { usage_keys = []; explicit_entries = 0 }

let capture_override_usage overrides =
  match legacy_keys overrides with
  | Error _ as e -> e
  | Ok keys ->
      Ok
        { usage_keys = keys;
          explicit_entries = List.length overrides.raw_overrides
        }

let override_usage_contains usage key =
  List.mem key usage.usage_keys

(* record: analytics opt-out (Some false) or no keys
   suppresses everything; None and Some true both record.
   Tag values never carry the schema wildcard. *)
let record_override_usage usage analytics_enabled command
    sole_exclusion counter =
  if analytics_enabled = Some false || usage.usage_keys = [] then
    ()
  else
    let tags =
      [ ("command", command);
        ("sole_daemon_exclusion", sole_exclusion);
        ( "keys",
          if List.length usage.usage_keys = 1 then "single"
          else "multiple" ) ]
    in
    counter "codex.cli.config_override.launch" tags;
    List.iter
      (fun key ->
        let key =
          String.map (fun c -> if c = '*' then '_' else c) key
        in
        counter "codex.cli.config_override.key"
          (tags @ [ ("key", key) ]))
      usage.usage_keys

(* ---------- conversation_flag.rs ---------- *)

type conversation_flag = {
  flag_key : string;
  flag_usage : string;
  flag_advice : string;
}

(* Bare keys get TUI guidance even before a headless flag
   exists: "model" is registered with no named constant. *)
let conversation_flag_keys =
  [ "agents.enabled"; "approvals_reviewer";
    "memories.use_memories"; "model"; "model_reasoning_effort";
    "model_reasoning_summary"; "model_verbosity"; "service_tier";
    "web_search" ]

let conversation_flag_subagents =
  { flag_key = "agents.enabled";
    flag_usage = "--subagents or --no-subagents";
    flag_advice = "" }

let conversation_flag_approvals_reviewer =
  { flag_key = "approvals_reviewer";
    flag_usage = "--approvals-reviewer <VALUE>";
    flag_advice = "" }

let conversation_flag_read_memories =
  { flag_key = "memories.use_memories";
    flag_usage = "--read-memories or --no-read-memories";
    flag_advice = "" }

let conversation_flag_effort =
  { flag_key = "model_reasoning_effort";
    flag_usage = "--effort <LEVEL>";
    flag_advice = "" }

let conversation_flag_reasoning_summary =
  { flag_key = "model_reasoning_summary";
    flag_usage = "--reasoning-summary <VALUE>";
    flag_advice = "" }

let conversation_flag_verbosity =
  { flag_key = "model_verbosity";
    flag_usage = "--verbosity <VALUE>";
    flag_advice = "" }

let conversation_flag_service_tier =
  { flag_key = "service_tier";
    flag_usage = "--service-tier <TIER>";
    flag_advice = "" }

let conversation_flag_web_search =
  { flag_key = "web_search";
    flag_usage = "--web-search <MODE>";
    flag_advice = "" }

(* select: warning text returned instead of written to
   stderr; the selected value passes through unchanged. *)
let conversation_flag_select flag used selected =
  let warning =
    if override_usage_contains used flag.flag_key then
      Some
        (Printf.sprintf
           "Warning: -c/--config for %s is deprecated. Use %s%s."
           flag.flag_key flag.flag_usage flag.flag_advice)
    else None
  in
  (warning, selected)

(* apply: push "key=<toml Display>" when a value is present. *)
let conversation_flag_apply flag used overrides value =
  let warning, value = conversation_flag_select flag used value in
  let overrides =
    match value with
    | Some value ->
        { raw_overrides =
            overrides.raw_overrides
            @ [ flag.flag_key ^ "="
                ^ Codex_toml.value_to_string value ] }
    | None -> overrides
  in
  (warning, overrides)

(* ---------- approval / sandbox CLI args ---------- *)

type approval_mode_cli_arg = Approval_on_request | Approval_never

let approval_mode_cli_arg_values =
  [ (Approval_on_request, "on-request",
     "The model decides when to ask the user for approval.");
    ( Approval_never, "never",
      "Never ask for user approval\nExecution failures are \
       immediately returned to the model." ) ]

let approval_mode_cli_arg_of_string = function
  | "on-request" -> Some Approval_on_request
  | "never" -> Some Approval_never
  | _ -> None

(* AskForApproval protocol spelling. *)
let approval_mode_to_protocol = function
  | Approval_on_request -> "OnRequest"
  | Approval_never -> "Never"

type sandbox_mode_cli_arg =
  | Sandbox_read_only
  | Sandbox_workspace_write
  | Sandbox_danger_full_access

let sandbox_mode_cli_arg_values =
  [ (Sandbox_read_only, "read-only");
    (Sandbox_workspace_write, "workspace-write");
    (Sandbox_danger_full_access, "danger-full-access") ]

let sandbox_mode_cli_arg_of_string = function
  | "read-only" -> Some Sandbox_read_only
  | "workspace-write" -> Some Sandbox_workspace_write
  | "danger-full-access" -> Some Sandbox_danger_full_access
  | _ -> None

let sandbox_mode_cli_arg_to_string mode =
  List.assoc mode sandbox_mode_cli_arg_values

(* SandboxMode protocol spelling. *)
let sandbox_mode_to_protocol = function
  | Sandbox_read_only -> "ReadOnly"
  | Sandbox_workspace_write -> "WorkspaceWrite"
  | Sandbox_danger_full_access -> "DangerFullAccess"

(* ---------- shared_options.rs ---------- *)

type shared_cli_options = {
  shared_override_usage : override_usage;
  images : string list;
  model : string option;
  oss : bool;
  oss_provider : string option;
  config_profile_v2 : string option;
  sandbox_mode : sandbox_mode_cli_arg option;
  auto_review : bool;
  dangerously_bypass_approvals_and_sandbox : bool;
  bypass_hook_trust : bool;
  cwd : string option;
  worktree : bool;
  add_dir : string list;
}

let default_shared_cli_options =
  { shared_override_usage = empty_override_usage;
    images = [];
    model = None;
    oss = false;
    oss_provider = None;
    config_profile_v2 = None;
    sandbox_mode = None;
    auto_review = false;
    dangerously_bypass_approvals_and_sandbox = false;
    bypass_hook_trust = false;
    cwd = None;
    worktree = false;
    add_dir = [] }

let shared_cli_option_specs =
  [ ("images", "--image/-i FILE, comma delimiter, 1.. args",
     "Optional image(s) to attach to the initial prompt.");
    ("model", "--model/-m", "Model the agent should use.");
    ("oss", "--oss", "Use open-source provider.");
    ( "oss_provider", "--local-provider",
      "Specify which local provider to use (lmstudio or \
       ollama). If not specified with --oss, will use config \
       default or show selection." );
    ( "config_profile_v2", "--profile/-p",
      "Layer $CODEX_HOME/<name>.config.toml on top of the \
       base user config." );
    ( "sandbox_mode", "--sandbox/-s",
      "Select the sandbox policy to use when executing \
       model-generated shell commands." );
    ( "auto_review",
      "--approve-for-me, alias --not-so-yolo, conflicts with \
       sandbox_mode and \
       dangerously_bypass_approvals_and_sandbox",
      "Route approval requests through automatic review \
       using the workspace-write sandbox." );
    ( "dangerously_bypass_approvals_and_sandbox",
      "--dangerously-bypass-approvals-and-sandbox, alias --yolo",
      "Skip all confirmation prompts and execute commands \
       without sandboxing. EXTREMELY DANGEROUS. Intended \
       solely for running in environments that are \
       externally sandboxed." );
    ( "bypass_hook_trust", "--dangerously-bypass-hook-trust",
      "Run enabled hooks without requiring persisted hook \
       trust for this invocation. DANGEROUS. Intended only \
       for automation that already vets hook sources." );
    ( "cwd", "--cd/-C DIR",
      "Tell the agent to use the specified directory as its \
       working root." );
    ( "worktree", "--worktree",
      "Run the session in a new managed Git worktree." );
    ( "add_dir", "--add-dir DIR",
      "Additional directories that should be writable \
       alongside the primary workspace." ) ]

let take_auto_review_config_overrides options overrides =
  if options.auto_review then
    ( { options with auto_review = false },
      { raw_overrides =
          overrides.raw_overrides
          @ [ "approvals_reviewer=\"auto_review\"";
              "approval_policy=\"on-request\"";
              "sandbox_mode=\"workspace-write\"" ] } )
  else (options, overrides)

let selected_sandbox_mode options =
  options.sandbox_mode <> None || options.auto_review
  || options.dangerously_bypass_approvals_and_sandbox

let inherit_exec_root_options options root =
  let self_selected = selected_sandbox_mode options in
  { shared_override_usage = root.shared_override_usage;
    images =
      (if root.images = [] then options.images
       else root.images @ options.images);
    model =
      (match options.model with
       | Some _ as m -> m
       | None -> root.model);
    oss = options.oss || root.oss;
    oss_provider =
      (match options.oss_provider with
       | Some _ as p -> p
       | None -> root.oss_provider);
    config_profile_v2 =
      (match options.config_profile_v2 with
       | Some _ as p -> p
       | None -> root.config_profile_v2);
    sandbox_mode =
      (if self_selected then options.sandbox_mode
       else root.sandbox_mode);
    auto_review =
      (if self_selected then options.auto_review
       else root.auto_review);
    dangerously_bypass_approvals_and_sandbox =
      (if self_selected then
         options.dangerously_bypass_approvals_and_sandbox
       else root.dangerously_bypass_approvals_and_sandbox);
    bypass_hook_trust =
      options.bypass_hook_trust || root.bypass_hook_trust;
    cwd =
      (match options.cwd with
       | Some _ as c -> c
       | None -> root.cwd);
    worktree = options.worktree || root.worktree;
    add_dir =
      (if root.add_dir = [] then options.add_dir
       else root.add_dir @ options.add_dir) }

let apply_subcommand_overrides options subcommand =
  let sub_selected = selected_sandbox_mode subcommand in
  { options with
    images =
      (if subcommand.images = [] then options.images
       else subcommand.images);
    model =
      (match subcommand.model with
       | Some _ as m -> m
       | None -> options.model);
    oss = options.oss || subcommand.oss;
    oss_provider =
      (match subcommand.oss_provider with
       | Some _ as p -> p
       | None -> options.oss_provider);
    config_profile_v2 =
      (match subcommand.config_profile_v2 with
       | Some _ as p -> p
       | None -> options.config_profile_v2);
    sandbox_mode =
      (if sub_selected then subcommand.sandbox_mode
       else options.sandbox_mode);
    auto_review =
      (if sub_selected then subcommand.auto_review
       else options.auto_review);
    dangerously_bypass_approvals_and_sandbox =
      (if sub_selected then
         subcommand.dangerously_bypass_approvals_and_sandbox
       else options.dangerously_bypass_approvals_and_sandbox);
    bypass_hook_trust =
      options.bypass_hook_trust || subcommand.bypass_hook_trust;
    cwd =
      (match subcommand.cwd with
       | Some _ as c -> c
       | None -> options.cwd);
    worktree = options.worktree || subcommand.worktree;
    add_dir = options.add_dir @ subcommand.add_dir }

(* ---------- cloud_options.rs ---------- *)

type cloud_options = {
  cloud_enabled : bool;
  cloud_environment : string option;
}

let default_cloud_options =
  { cloud_enabled = false; cloud_environment = None }

let cloud_option_specs =
  [ ("cloud", "--cloud", "Open the session on Codex Cloud.");
    ( "cloud_env", "--env ENV_ID",
      "Use this saved Cloud environment when starting a \
       thread with --cloud." ) ]

let cloud_options_inherit options root =
  { cloud_enabled = options.cloud_enabled || root.cloud_enabled;
    cloud_environment =
      (match options.cloud_environment with
       | Some _ as e -> e
       | None -> root.cloud_environment) }

(* Reject explicit execution settings that the native Cloud
   backend cannot enforce.  Arm order is upstream order. *)
let cloud_options_validate cloud options overrides
    use_saved_settings =
  if not cloud.cloud_enabled then
    if cloud.cloud_environment <> None then
      Error "--env requires --cloud"
    else Ok ()
  else if
    options.oss || options.oss_provider <> None
    || options.config_profile_v2 <> None
    || options.sandbox_mode <> None || options.auto_review
    || options.dangerously_bypass_approvals_and_sandbox
    || options.bypass_hook_trust || options.worktree
    || options.add_dir <> []
  then
    Error
      "--cloud cannot apply local provider, profile, \
       permission, or worktree options"
  else if
    (match cloud.cloud_environment with
     | Some id -> trim id = ""
     | None -> false)
  then Error "--env requires a saved environment ID"
  else
    match parse_overrides overrides with
    | Error _ as e -> e
    | Ok parsed ->
        if
          use_saved_settings
          && (cloud.cloud_environment <> None
              || options.model <> None
              || List.exists (fun (key, _) -> key = "model") parsed)
        then
          Error
            "Cloud manages the environment and model when you \
             resume or fork"
        else
          let rec go = function
            | [] -> Ok ()
            | (key, _) :: rest -> (
                match key with
                | "model" | "forced_login_method"
                | "forced_chatgpt_workspace_id"
                | "cli_auth_credentials_store"
                | "features.tui_multi_backend" ->
                    go rest
                | _ when starts_with key "tui." -> go rest
                | _ ->
                    Error
                      (Printf.sprintf
                         "--cloud cannot enforce the local \
                          config override %s"
                         key))
          in
          go parsed

(* ---------- server_startup.rs ---------- *)

type server_startup_options = {
  auth_credentials_store : string option;
  startup_model_provider : string option;
  model_catalog_file : string option;
  forced_login_method : string option;
  log_dir : string option;
}

let default_server_startup_options =
  { auth_credentials_store = None;
    startup_model_provider = None;
    model_catalog_file = None;
    forced_login_method = None;
    log_dir = None }

let server_startup_option_specs =
  [ ( "auth_credentials_store", "--auth-credentials-store STORE",
      "Select where this server stores primary Codex account \
       credentials. Managed storage requirements take \
       precedence, including for ephemeral storage. In local \
       development builds, auto uses file storage." );
    ( "model_provider", "--model-provider ID (non-empty)",
      "Select a built-in or locally configured model \
       provider at server startup. A provider required by \
       managed policy takes precedence." );
    ( "model_catalog_file", "--model-catalog-file PATH",
      "Load the model catalog from a JSON file. Relative \
       paths resolve from the server's launch directory. \
       Keep the file available while the server is running." );
    ( "forced_login_method",
      "--forced-login-method METHOD (chatgpt|api)",
      "Select a login method, subject to managed login \
       restrictions. This server ignores saved credentials \
       that use a different method." );
    ( "log_dir", "--log-dir DIR",
      "Directory for this server's SQLite logs." ) ]

(* is_local_dev_build: CARGO_PKG_VERSION == "0.0.0". *)
let is_local_dev_build package_version =
  package_version = "0.0.0"

(* Core redirects keyring storage to a file in development
   builds; only offer explicit keyring when honor-able. *)
let credential_stores local_dev_build =
  if local_dev_build then [ "file"; "auto"; "ephemeral" ]
  else [ "file"; "keyring"; "auto"; "ephemeral" ]

(* startup_path: "~" as a whole path component is left for
   the config loader; anything else is made absolute once.
   [absolute] and the UTF-8 check are injected. *)
let startup_path absolute value =
  if value = "~" || starts_with value "~/" then Ok value
  else
    match absolute value with
    | Error _ as e -> e
    | Ok path ->
        let rec utf8_ok i =
          if i >= String.length path then true
          else
            let c = Char.code path.[i] in
            if c < 0x80 then utf8_ok (i + 1)
            else if c >= 0xc2 && c <= 0xdf then
              i + 1 < String.length path
              && Char.code path.[i + 1] land 0xc0 = 0x80
              && utf8_ok (i + 2)
            else if c >= 0xe0 && c <= 0xef then
              i + 2 < String.length path
              && Char.code path.[i + 1] land 0xc0 = 0x80
              && Char.code path.[i + 2] land 0xc0 = 0x80
              && utf8_ok (i + 3)
            else if c >= 0xf0 && c <= 0xf4 then
              i + 3 < String.length path
              && Char.code path.[i + 1] land 0xc0 = 0x80
              && Char.code path.[i + 2] land 0xc0 = 0x80
              && Char.code path.[i + 3] land 0xc0 = 0x80
              && utf8_ok (i + 4)
            else false
        in
        if utf8_ok 0 then Ok path
        else Error "expected a UTF-8 path"

let server_log_dir_requested options = options.log_dir <> None

let server_startup_option_entries local_dev_build options =
  let string_value = Option.map (fun s -> Codex_toml.String s) in
  [ ("log_dir", "--log-dir <DIR>", string_value options.log_dir);
    ( "forced_login_method", "--forced-login-method <METHOD>",
      string_value options.forced_login_method );
    ( "model_catalog_json",
      "--model-catalog-file <PATH> to select a catalog from \
       the launch directory. For a trusted project's \
       threads, set model_catalog_json in its \
       .codex/config.toml instead (paths are relative to \
       .codex). By default, model/list uses the launch \
       catalog",
      string_value options.model_catalog_file );
    ( "model_provider", "--model-provider <ID>",
      string_value options.startup_model_provider );
    ( "cli_auth_credentials_store",
      (if local_dev_build then
         "--auth-credentials-store <STORE>. In this \
          development build, --auth-credentials-store file \
          preserves the file fallback for keyring"
       else "--auth-credentials-store <STORE>"),
      string_value options.auth_credentials_store ) ]

(* Apply options after explicit config overrides; return
   migration warnings for the server to log once tracing is
   ready.  A warning fires per key present in the raw
   overrides whether or not a flag value was supplied. *)
let server_startup_apply local_dev_build options overrides =
  let warnings = ref [] in
  let raw = ref overrides.raw_overrides in
  List.iter
    (fun (key, flag, value) ->
      if
        List.exists
          (fun entry ->
            match split_once entry '=' with
            | Some (name, _) -> trim name = key
            | None -> false)
          overrides.raw_overrides
      then
        warnings :=
          Printf.sprintf
            "-c/--config for %s is deprecated. Use %s." key flag
          :: !warnings;
      match value with
      | Some value ->
          raw :=
            !raw
            @ [ key ^ "=" ^ Codex_toml.value_to_string value ]
      | None -> ())
    (server_startup_option_entries local_dev_build options);
  (List.rev !warnings, { raw_overrides = !raw })

let server_path_keys = [ "log_dir"; "model_catalog_json" ]

(* Group explicit overrides being migrated into one
   client-local launch notice. *)
let tui_migration_hint usage =
  let server_keys =
    List.map
      (fun (key, _, _) -> key)
      (server_startup_option_entries false
         default_server_startup_options)
  in
  let keys =
    List.filter
      (override_usage_contains usage)
      (conversation_flag_keys @ server_keys)
  in
  if keys = [] then None
  else
    let hint =
      Printf.sprintf "-c/--config is deprecated for %s."
        (String.concat ", " keys)
    in
    let hint =
      if override_usage_contains usage "model" then
        hint ^ " Use --model <MODEL> for new conversations."
      else hint
    in
    let hint =
      if keys <> [ "model" ] then
        hint ^ " Save defaults in config.toml."
      else hint
    in
    let paths =
      String.concat " and "
        (List.filter (override_usage_contains usage)
           server_path_keys)
    in
    let hint =
      if paths <> "" then
        hint
        ^ Printf.sprintf
            " Use an absolute path for %s. Relative paths \
             start in the folder containing config.toml."
            paths
      else hint
    in
    Some hint

(* Warning lines returned instead of written to stderr. *)
let warn_about_server_options usage =
  List.filter_map
    (fun (key, _, _) ->
      if not (override_usage_contains usage key) then None
      else
        let path_hint =
          if List.mem key server_path_keys then
            " Use an absolute path to keep the same location. \
             Relative paths resolve from the directory \
             containing config.toml."
          else ""
        in
        let config_hint =
          if key = "model_catalog_json" then
            "config.toml. A trusted project's catalog takes \
             precedence over --profile NAME. To override \
             that catalog, keep using -c for now."
          else
            "config.toml on the client or server that uses \
             it. Restart a shared server after changing its \
             startup settings. For a separate local launch, \
             use a named profile (--profile NAME)."
        in
        Some
          (Printf.sprintf
             "Warning: -c/--config for %s is deprecated. Set \
              %s in %s%s"
             key key config_hint path_hint))
    (server_startup_option_entries false
       default_server_startup_options)

(* ---------- format_env_display.rs ---------- *)

(* NOTE: upstream tests in this file expect a different
   placeholder for env_vars than the implementation emits;
   the implementation body is transcribed here and the
   discrepancy is registered as cfg-185. *)
let format_env_display env env_vars =
  let parts =
    (match env with
     | None -> []
     | Some pairs ->
         List.map
           (fun (key, _) -> key ^ "=*****")
           (List.sort
              (fun (a, _) (b, _) -> String.compare a b)
              pairs))
    @ List.map (fun var -> var ^ "=*****") env_vars
  in
  if parts = [] then "-" else String.concat ", " parts

(* ---------- resume_command.rs ---------- *)

(* shlex try_join for one token (shlex crate quoting):
   NUL fails the whole join upstream. *)
let shlex_join_single target =
  if String.contains target '\x00' then
    "<command included NUL byte>"
  else if target = "" then "''"
  else
    let safe c =
      (c >= 'a' && c <= 'z')
      || (c >= 'A' && c <= 'Z')
      || (c >= '0' && c <= '9')
      || List.mem c
           [ '_'; '-'; '.'; ','; ':'; '/'; '@'; '%'; '+'; '=' ]
    in
    if String.for_all safe target then target
    else if
      String.contains target '\''
      && not (String.contains target '"')
      && not
           (String.exists
              (fun c -> List.mem c [ '$'; '`'; '!'; '\\'; '\n' ])
              target)
    then "\"" ^ target ^ "\""
    else
      "'"
      ^ String.concat "'\\''"
          (String.split_on_char '\'' target)
      ^ "'"

let resume_command thread_name thread_id =
  let target =
    match thread_name with
    | Some name when name <> "" -> Some name
    | _ -> thread_id
  in
  Option.map
    (fun target ->
      let escaped = shlex_join_single target in
      if starts_with target "-" then
        "codex resume -- " ^ escaped
      else "codex resume " ^ escaped)
    target

let resume_hint thread_name thread_id =
  match thread_id with
  | None -> None
  | Some id -> (
      match thread_name with
      | Some name when name <> "" ->
          Some
            (Printf.sprintf
               "codex resume, then select %s (%s)" name id)
      | _ -> resume_command None (Some id))

(* ---------- terminal_text.rs ---------- *)

(* Decode one UTF-8 codepoint; invalid bytes decode as
   their byte value with width 1 (upstream input is &str,
   so this arm is unreachable for valid text). *)
let decode_utf8 s i =
  let n = String.length s in
  let b j = Char.code s.[j] in
  let cont j = j < n && b j land 0xc0 = 0x80 in
  let c = b i in
  if c < 0x80 then (c, 1)
  else if c >= 0xc2 && c <= 0xdf && cont (i + 1) then
    (((c land 0x1f) lsl 6) lor (b (i + 1) land 0x3f), 2)
  else if c >= 0xe0 && c <= 0xef && cont (i + 1) && cont (i + 2)
  then
    ( ((c land 0x0f) lsl 12)
      lor ((b (i + 1) land 0x3f) lsl 6)
      lor (b (i + 2) land 0x3f),
      3 )
  else if
    c >= 0xf0 && c <= 0xf4 && cont (i + 1) && cont (i + 2)
    && cont (i + 3)
  then
    ( ((c land 0x07) lsl 18)
      lor ((b (i + 1) land 0x3f) lsl 12)
      lor ((b (i + 2) land 0x3f) lsl 6)
      lor (b (i + 3) land 0x3f),
      4 )
  else (c, 1)

let is_control_codepoint cp =
  cp < 0x20 || (cp >= 0x7f && cp <= 0x9f)

(* Strip CSI formatting, OSC 8 hyperlink markup, and
   controls except tabs and newlines.  An unterminated CSI
   or OSC 8 swallows the rest of the string. *)
let sanitize_terminal_text text =
  let n = String.length text in
  let buf = Buffer.create n in
  let rec find_osc8_end i =
    if i >= n then n
    else
      let cp, width = decode_utf8 text i in
      if cp = 0x07 || cp = 0x9c then i + width
      else if cp = 0x1b && i + 1 < n && text.[i + 1] = '\\' then
        i + 2
      else find_osc8_end (i + width)
  in
  let rec find_csi_end i =
    if i >= n then n
    else
      let cp, width = decode_utf8 text i in
      if cp >= 0x40 && cp <= 0x7e then i + width
      else find_csi_end (i + width)
  in
  let rec go i =
    if i < n then
      let cp, width = decode_utf8 text i in
      if is_control_codepoint cp && cp <> 0x0a && cp <> 0x09 then
        if cp = 0x1b && i + 1 < n && text.[i + 1] = '[' then
          go (find_csi_end (i + 2))
        else if cp = 0x9b then go (find_csi_end (i + width))
        else if
          cp = 0x1b && i + 3 < n && text.[i + 1] = ']'
          && text.[i + 2] = '8' && text.[i + 3] = ';'
        then go (find_osc8_end (i + 4))
        else if
          cp = 0x9d && i + width + 1 < n
          && text.[i + width] = '8'
          && text.[i + width + 1] = ';'
        then go (find_osc8_end (i + width + 2))
        else go (i + width)
      else (
        Buffer.add_substring buf text i width;
        go (i + width))
  in
  go 0;
  Buffer.contents buf
