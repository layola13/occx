(* Cli completeness deepening round 86: live-test
   helper bodies embodied, next face (2026-12-26;
   upstream 52baeae).

   Round 85 embodied 32 self-contained helper
   definitions.  This round embodies the next 28
   over 10 files (registry below, cross-checked
   against the round-84 layout rows and disjoint
   from the round-85 registry): the plugin_cli
   marketplace setup family and its failure
   predicates, the remote-installation expectation
   and local curated marketplace writer, the queue
   socket test home, the doctor local command, the
   seatbelt workspace/permission-profile fixtures,
   the unix socketpair body, the daybreak and
   exec-worktree started-thread scanners, both
   worktree git command builders, the terminal
   query feeder, the cloud user-config guard and
   the final-answer event constructor.  Cumulative
   embodied: 60 of 141; the remaining 81 need a
   live server, a spawned binary, wiremock or a
   platform sandbox and stay surface-only, not
   faked.  Goldens execute the bodies in fresh
   temp dirs and pin exact bytes, env order and
   negative cases.

   Semantic notes: TempDir becomes a created temp
   path the caller removes; assert_cmd predicates
   become bool functions over (success, stderr);
   record_user_marketplace (config crate) is
   reproduced at the byte level for the shapes
   these helpers produce -- append or replace the
   [marketplaces.<name>] section, preserving the
   rest of the document (config-track overlap
   registered in COVERAGE.md, no link);
   PermissionProfile becomes its entry list plus
   the restricted network marker; ThreadEvent
   becomes the two constructor shapes.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper semantics copied 1:1). *)

module B = Codex_cli_live_test_helper_bodies

let join = B.join
let contains = B.contains

(* ---- temp dirs (TempDir::new) ---- *)

let make_temp_dir () =
  let base = Filename.temp_file "occx-cli86-" "" in
  Sys.remove base;
  Unix.mkdir base 0o755;
  base

(* socket_test_home, queue.rs: non-macOS arm is a
   plain TempDir (macOS pins /tmp for the socket
   path limit; that arm stays surface-only). *)
let socket_test_home = make_temp_dir

(* workspace_fixture, seatbelt.rs: <temp>/workspace,
   canonicalized. *)
let workspace_fixture () =
  let temp_dir = make_temp_dir () in
  let workspace = join temp_dir "workspace" in
  Unix.mkdir workspace 0o755;
  (temp_dir, Unix.realpath workspace)

(* ---- record_user_marketplace byte shape ---- *)

let toml_bare_key name =
  name <> ""
  && String.for_all
       (fun c ->
         (c >= 'A' && c <= 'Z')
         || (c >= 'a' && c <= 'z')
         || (c >= '0' && c <= '9')
         || c = '_' || c = '-')
       name

let toml_key name =
  if toml_bare_key name then name
  else "\"" ^ name ^ "\""

let toml_string value =
  let buf = Buffer.create (String.length value + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      if c = '"' || c = '\\' then Buffer.add_char buf '\\';
      Buffer.add_char buf c)
    value;
  Buffer.add_char buf '"';
  Buffer.contents buf

let marketplace_section name
    (update : B.marketplace_config_update) =
  let lines =
    [ "[marketplaces." ^ toml_key name ^ "]";
      "source_type = " ^ toml_string update.source_type;
      "source = " ^ toml_string update.source ]
  in
  let lines =
    match update.ref_name with
    | Some ref_name ->
        lines @ [ "ref = " ^ toml_string ref_name ]
    | None -> lines
  in
  let lines =
    if update.sparse_paths = [] then lines
    else
      lines
      @ [ "sparse_paths = ["
          ^ String.concat ", "
              (List.map toml_string update.sparse_paths)
          ^ "]" ]
  in
  String.concat "\n" lines ^ "\n"

(* Replace the [marketplaces.<name>] section in
   place, or append it after a blank line, exactly
   as toml_edit renders the upsert for the document
   shapes these helpers build. *)
let record_user_marketplace codex_home name update =
  let config_path = join codex_home B.config_toml_file in
  let existing =
    try B.read_file config_path with _ -> ""
  in
  let header = "[marketplaces." ^ toml_key name ^ "]" in
  let section = marketplace_section name update in
  let lines = B.lines_of existing in
  let rec split before = function
    | [] -> None
    | line :: rest when line = header ->
        let rec drop = function
          | [] -> []
          | (next :: _) as all
            when String.length next > 0 && next.[0] = '[' ->
              all
          | _ :: tail -> drop tail
        in
        Some (List.rev before, drop rest)
    | line :: rest -> split (line :: before) rest
  in
  let rendered =
    match split [] lines with
    | Some (before, after) ->
        String.concat "\n" before
        ^ (if before = [] then "" else "\n")
        ^ section
        ^ String.concat "\n" after
    | None ->
        if existing = "" then section
        else if B.ends_with existing "\n\n" then
          existing ^ section
        else if B.ends_with existing "\n" then
          existing ^ "\n" ^ section
        else existing ^ "\n\n" ^ section
  in
  B.mkdir_all codex_home;
  B.write_file config_path rendered

let record_debug codex_home source =
  record_user_marketplace codex_home "debug"
    (B.configured_local_marketplace source)

(* ---- plugin_cli setup family ---- *)

let setup_local_marketplace () =
  let codex_home = make_temp_dir () in
  let source = make_temp_dir () in
  B.write_plugins_enabled_config codex_home;
  B.write_marketplace_source source;
  record_debug codex_home source;
  (codex_home, source)

let setup_unconfigured_local_marketplace () =
  let codex_home = make_temp_dir () in
  let source = make_temp_dir () in
  B.write_plugins_enabled_config codex_home;
  B.write_marketplace_source source;
  (codex_home, source)

let setup_local_marketplace_with_explicit_empty_products ()
    =
  let codex_home = make_temp_dir () in
  let source = make_temp_dir () in
  B.write_plugins_enabled_config codex_home;
  B.write_marketplace_source_with_explicit_empty_products
    source;
  record_debug codex_home source;
  (codex_home, source)

let setup_configured_marketplace_without_manifest () =
  let codex_home = make_temp_dir () in
  let source = make_temp_dir () in
  B.write_plugins_enabled_config codex_home;
  record_debug codex_home source;
  (codex_home, source)

let setup_configured_marketplace_with_malformed_manifest ()
    =
  let codex_home = make_temp_dir () in
  let source = make_temp_dir () in
  B.write_plugins_enabled_config codex_home;
  B.mkdir_all (join source ".agents/plugins");
  B.write_file
    (join source ".agents/plugins/marketplace.json")
    "{not valid json";
  record_debug codex_home source;
  (codex_home, source)

let setup_local_marketplace_with_implicit_system_roots () =
  let codex_home, source = setup_local_marketplace () in
  let bundled_root =
    join codex_home ".tmp/bundled-marketplaces/openai-bundled"
  in
  B.mkdir_all bundled_root;
  record_user_marketplace codex_home "openai-bundled"
    (B.configured_local_marketplace bundled_root);
  let cache_home = make_temp_dir () in
  let runtime_root =
    join cache_home
      ".cache/codex-runtimes/codex-primary-runtime/plugins/\
       openai-primary-runtime"
  in
  B.mkdir_all runtime_root;
  record_user_marketplace codex_home
    "openai-primary-runtime"
    (B.configured_local_marketplace runtime_root);
  (codex_home, source, cache_home)

let setup_custom_marketplace_under_implicit_system_root () =
  let codex_home = make_temp_dir () in
  B.write_plugins_enabled_config codex_home;
  let custom_root =
    join codex_home
      ".tmp/bundled-marketplaces/custom-marketplace"
  in
  B.mkdir_all custom_root;
  record_user_marketplace codex_home "custom-marketplace"
    (B.configured_local_marketplace custom_root);
  (codex_home, custom_root)

(* remove_installed_plugin_config, plugin_cli.rs:
   drop the [plugins."<key>"] section, keep every
   other line, always end with one newline. *)
let remove_installed_plugin_config codex_home plugin_key =
  let config_path = join codex_home B.config_toml_file in
  let plugin_header = "[plugins.\"" ^ plugin_key ^ "\"]" in
  let config = B.read_file config_path in
  let rewritten = ref [] in
  let skipping = ref false in
  let lines =
    if B.ends_with config "\n" then
      match List.rev (B.lines_of config) with
      | "" :: rest -> List.rev rest
      | all -> all
    else B.lines_of config
  in
  List.iter
    (fun line ->
      if line = plugin_header then skipping := true
      else (
        if !skipping
           && String.length line > 0 && line.[0] = '['
        then skipping := false;
        if not !skipping then rewritten := line :: !rewritten))
    lines;
  let kept = List.rev !rewritten in
  B.write_file config_path
    (String.concat "\n" kept ^ "\n")

let setup_configured_local_marketplace_with_missing_source
    () =
  let codex_home = make_temp_dir () in
  B.write_file
    (join codex_home B.config_toml_file)
    "[features]\nplugins = true\n\n[marketplaces.debug]\n\
     source_type = \"local\"\n";
  codex_home

let setup_configured_local_marketplace_with_invalid_name ()
    =
  let codex_home = make_temp_dir () in
  B.write_file
    (join codex_home B.config_toml_file)
    "[features]\nplugins = true\n\n\
     [marketplaces.\"bad/name\"]\nsource_type = \"local\"\n\
     source = \"/tmp/debug\"\n";
  codex_home

(* assert_configured_marketplace_snapshot_failure /
   assert_marketplace_failure: failure plus the
   three stderr fragments, in upstream order. *)
let assert_configured_marketplace_snapshot_failure success
    stderr source detail =
  (not success)
  && contains stderr
       "failed to load configured marketplace snapshot(s):"
  && contains stderr "`debug`"
  && contains stderr source
  && contains stderr detail

let assert_marketplace_failure success stderr
    marketplace_name source detail =
  (not success)
  && contains stderr "failed to load marketplace(s):"
  && contains stderr ("`" ^ marketplace_name ^ "`")
  && contains stderr source
  && contains stderr detail

(* ---- remote marketplace fixture pieces ---- *)

let remote_id = "b1234567-89ab-4cde-8f01-234567890abc"
let remote_marketplace = "openai-curated-remote"
let remote_plugin_key = "sample@openai-curated-remote"

(* expected_remote_installation, plugin_cli.rs, as
   the exact JSON value upstream builds. *)
let expected_remote_installation enabled =
  "{\"installed\":[{\"pluginId\":\"" ^ remote_plugin_key
  ^ "\",\"name\":\"sample\",\"marketplaceName\":\""
  ^ remote_marketplace
  ^ "\",\"version\":\"1.2.3\",\"installed\":true,\
     \"enabled\":"
  ^ (if enabled then "true" else "false")
  ^ ",\"source\":{\"source\":\"remote\",\"id\":\""
  ^ remote_id
  ^ "\"},\"installPolicy\":\"AVAILABLE\",\
     \"authPolicy\":\"ON_USE\"}],\"available\":[]}"

(* write_local_curated_marketplace (method on
   RemoteMarketplaceFixture): curated manifest under
   <home>/.tmp/plugins, sha marker, api manifest
   with the renamed marketplace; returns the
   expected plugin JSON value. *)
let write_local_curated_marketplace home =
  let source = join home ".tmp/plugins" in
  let manifest name =
    "{\"name\":\"" ^ name
    ^ "\",\"plugins\":[{\"name\":\"sample\",\"source\":\
       {\"source\":\"local\",\"path\":\
       \"./plugins/sample\"}}]}"
  in
  B.write_marketplace_source_with_manifest source
    (manifest "openai-curated");
  B.write_file (join home ".tmp/plugins.sha")
    "local-curated";
  B.write_file
    (join source ".agents/plugins/api_marketplace.json")
    (manifest "openai-api-curated");
  "{\"pluginId\":\"sample@openai-curated\",\
   \"name\":\"sample\",\
   \"marketplaceName\":\"openai-curated\",\
   \"version\":\"1.2.3\",\"installed\":false,\
   \"enabled\":false,\"source\":{\"source\":\"local\",\
   \"path\":\""
  ^ join source "plugins/sample"
  ^ "\"},\"installPolicy\":\"AVAILABLE\",\
     \"authPolicy\":\"ON_INSTALL\"}"

(* ---- doctor local_command ---- *)

type doctor_command = {
  spec : B.command_spec;
  stdin_null : bool;
}

(* local_command, doctor_enterprise_network.rs. *)
let local_command home =
  let cmd = B.spec "codex" in
  let cmd = B.with_cwd cmd home in
  let cmd = B.env_set cmd "CODEX_HOME" home in
  let cmd =
    B.env_set cmd "NO_PROXY" "127.0.0.1,localhost"
  in
  let cmd =
    B.env_set cmd "no_proxy" "127.0.0.1,localhost"
  in
  let cmd =
    List.fold_left B.env_remove cmd
      [ "HTTP_PROXY"; "HTTPS_PROXY"; "ALL_PROXY";
        "http_proxy"; "https_proxy"; "all_proxy";
        "CODEX_ACCESS_TOKEN"; "CODEX_API_KEY";
        "OPENAI_API_KEY"; "CODEX_CA_CERTIFICATE";
        "SSL_CERT_FILE";
        "OPENAI_WORKLOAD_IDENTITY_CONTEXT";
        "OPENAI_IDENTITY_TOKEN_FILE";
        "OPENAI_FEDERATION_RULE_ID" ]
  in
  { spec = cmd; stdin_null = true }

(* ---- seatbelt permission profiles ---- *)

type fs_path =
  | Root_special
  | Path of string
  | Glob_pattern of string

type fs_access = Read | Write | Deny

type permission_profile = {
  entries : (fs_path * fs_access) list;
  network_restricted : bool;
}

(* permission_profile, seatbelt.rs: read-only base
   (root read), workspace write, then the
   restricted entries in order; network restricted. *)
let permission_profile workspace restricted_paths =
  { entries =
      (Root_special, Read) :: (Path workspace, Write)
      :: restricted_paths;
    network_restricted = true }

let denied_glob_profile workspace pattern =
  permission_profile workspace
    [ (Glob_pattern pattern, Deny) ]

(* assert_file_contents, seatbelt.rs. *)
let assert_file_contents path contents =
  B.read_file path = contents

(* ---- unix_sock_body, sandbox.rs ---- *)

(* DGRAM socketpair write/recvfrom, then STREAM
   socketpair write/recv, payload hello_unix both
   times; true only when both round-trip. *)
let unix_sock_body () =
  let round_trip sock_type =
    let a, b =
      Unix.socketpair Unix.PF_UNIX sock_type 0
    in
    let msg = Bytes.of_string "hello_unix" in
    let sent = Unix.write a msg 0 (Bytes.length msg) in
    let buf = Bytes.create 64 in
    let recvd = Unix.recv b buf 0 64 [] in
    Unix.close a;
    Unix.close b;
    sent = Bytes.length msg
    && Bytes.sub_string buf 0 recvd = "hello_unix"
  in
  round_trip Unix.SOCK_DGRAM
  && round_trip Unix.SOCK_STREAM

(* ---- started-thread scanners ---- *)

(* started_thread, daybreak.rs: unparseable lines
   are skipped, first thread.started wins. *)
let started_thread_daybreak success stdout =
  if not success then None
  else
    List.find_map
      (fun line ->
        if
          B.json_string_field line "type"
          = Some "thread.started"
        then B.json_string_field line "thread_id"
        else None)
      (B.lines_of stdout)

(* started_thread, exec suite worktree.rs: every
   non-empty line must parse, else no result. *)
let started_thread_worktree success stdout =
  if not success then None
  else
    let lines =
      List.filter
        (fun line -> B.trim line <> "")
        (B.lines_of stdout)
    in
    if
      List.exists
        (fun line ->
          not
            (String.length line > 0
            && line.[0] = '{'
            && B.ends_with (B.trim line) "}"))
        lines
    then None
    else started_thread_daybreak true stdout

(* ---- worktree git builders ---- *)

(* git, cli/tests/worktree.rs and exec suite
   worktree.rs: same argv shape; the cli form also
   returns trimmed stdout. *)
let git_command cwd args =
  B.with_args
    (B.with_cwd (B.spec "git") cwd)
    ([ "-c"; "user.name=Worktree Test"; "-c";
       "user.email=test@example.invalid" ]
     @ args)

let git_trim_stdout stdout =
  let is_space c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r'
  in
  let n = String.length stdout in
  let rec lo i =
    if i < n && is_space stdout.[i] then lo (i + 1) else i
  in
  let rec hi i =
    if i > 0 && is_space stdout.[i - 1] then hi (i - 1)
    else i
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub stdout a (b - a)

(* feed / TerminalQueries, cli/tests/worktree.rs:
   retain only the unfinished terminal query. *)
type terminal_queries = { mutable pending : string }

let terminal_queries () = { pending = "" }

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let feed state bytes =
  let replies = Buffer.create 16 in
  String.iter
    (fun byte ->
      state.pending <- state.pending ^ String.make 1 byte;
      if state.pending = "\x1b[6n" then (
        Buffer.add_string replies "\x1b[1;1R";
        state.pending <- "")
      else if state.pending = "\x1b[c" then (
        Buffer.add_string replies "\x1b[?1;2c";
        state.pending <- "")
      else
        while
          not (starts_with "\x1b[6n" state.pending)
          && not (starts_with "\x1b[c" state.pending)
        do
          state.pending <-
            String.sub state.pending 1
              (String.length state.pending - 1)
        done)
    bytes;
  Buffer.contents replies

(* ---- cloud user-config guard ---- *)

(* assert_user_config_unchanged, cloud_config.rs. *)
let assert_user_config_unchanged codex_home user_config =
  B.read_file (join codex_home "config.toml") = user_config

(* ---- final-answer events ---- *)

type thread_event =
  | Item_completed_agent_message of {
      id : string;
      text : string;
      phase : string option;
    }
  | Turn_completed_default_usage

(* final_answer_events,
   event_processor_with_json_output.rs. *)
let final_answer_events id =
  [ Item_completed_agent_message
      { id; text = "final answer"; phase = None };
    Turn_completed_default_usage ]

(* ---- registry of embodied definitions ---- *)

let embodied_helpers =
  [ ("cli/tests/plugin_cli.rs", "setup_local_marketplace");
    ("cli/tests/plugin_cli.rs",
     "setup_unconfigured_local_marketplace");
    ("cli/tests/plugin_cli.rs",
     "setup_local_marketplace_with_explicit_empty_products");
    ("cli/tests/plugin_cli.rs",
     "setup_configured_marketplace_without_manifest");
    ("cli/tests/plugin_cli.rs",
     "setup_configured_marketplace_with_malformed_manifest");
    ("cli/tests/plugin_cli.rs",
     "setup_local_marketplace_with_implicit_system_roots");
    ("cli/tests/plugin_cli.rs",
     "setup_custom_marketplace_under_implicit_system_root");
    ("cli/tests/plugin_cli.rs",
     "remove_installed_plugin_config");
    ("cli/tests/plugin_cli.rs",
     "setup_configured_local_marketplace_with_missing_source");
    ("cli/tests/plugin_cli.rs",
     "setup_configured_local_marketplace_with_invalid_name");
    ("cli/tests/plugin_cli.rs",
     "assert_configured_marketplace_snapshot_failure");
    ("cli/tests/plugin_cli.rs", "assert_marketplace_failure");
    ("cli/tests/plugin_cli.rs",
     "write_local_curated_marketplace");
    ("cli/tests/plugin_cli.rs",
     "expected_remote_installation");
    ("cli/tests/queue.rs", "socket_test_home");
    ("cli/tests/doctor_enterprise_network.rs",
     "local_command");
    ("exec/tests/suite/seatbelt.rs", "workspace_fixture");
    ("exec/tests/suite/seatbelt.rs", "permission_profile");
    ("exec/tests/suite/seatbelt.rs", "denied_glob_profile");
    ("exec/tests/suite/seatbelt.rs",
     "assert_file_contents");
    ("exec/tests/suite/sandbox.rs", "unix_sock_body");
    ("exec/tests/suite/daybreak.rs", "started_thread");
    ("cli/tests/worktree.rs", "git");
    ("cli/tests/worktree.rs", "feed");
    ("exec/tests/suite/worktree.rs", "git");
    ("exec/tests/suite/worktree.rs", "started_thread");
    ("cli/tests/cloud_config.rs",
     "assert_user_config_unchanged");
    ("exec/tests/event_processor_with_json_output.rs",
     "final_answer_events") ]

(* ---- goldens: execute the bodies ---- *)

let cleanup dirs = List.iter B.remove_tree dirs

let live_helper_bodies_extended_goldens_check () =
  let layout_rows =
    List.map
      (fun c ->
        ( Codex_cli_live_test_helper_layout_surface.(
            c.hl_file),
          Codex_cli_live_test_helper_layout_surface.(
            c.hl_name) ))
      Codex_cli_live_test_helper_layout_surface
      .live_helper_layout_cases
  in
  [ ( "28 embodied definitions over 10 files, disjoint \
       from round 85, cumulative 60 of 141",
      List.length embodied_helpers = 28
      && List.length
           (List.sort_uniq compare
              (List.map fst embodied_helpers))
         = 10
      && List.for_all
           (fun row -> List.mem row layout_rows)
           embodied_helpers
      && List.for_all
           (fun row ->
             not (List.mem row B.embodied_helpers))
           embodied_helpers
      && List.length B.embodied_helpers
         + List.length embodied_helpers
         = 60 );
    ( "setup local marketplace records debug section",
      let home, source = setup_local_marketplace () in
      let config =
        B.read_file (join home "config.toml")
      in
      let manifest =
        B.read_file
          (join source ".agents/plugins/marketplace.json")
      in
      let ok =
        config
        = "[features]\nplugins = true\n\n\
           [marketplaces.debug]\nsource_type = \"local\"\n\
           source = \"" ^ source ^ "\"\n"
        && manifest = B.debug_marketplace_manifest
      in
      cleanup [ home; source ];
      ok );
    ( "setup unconfigured leaves config without section",
      let home, source =
        setup_unconfigured_local_marketplace ()
      in
      let ok =
        B.read_file (join home "config.toml")
        = "[features]\nplugins = true\n"
        && Sys.file_exists
             (join source
                "plugins/sample/.codex-plugin/plugin.json")
      in
      cleanup [ home; source ];
      ok );
    ( "setup explicit empty products records and marks",
      let home, source =
        setup_local_marketplace_with_explicit_empty_products
          ()
      in
      let ok =
        contains
          (B.read_file
             (join source
                ".agents/plugins/marketplace.json"))
          "\"products\": []"
        && contains
             (B.read_file (join home "config.toml"))
             "[marketplaces.debug]"
      in
      cleanup [ home; source ];
      ok );
    ( "setup without manifest has no source fixture",
      let home, source =
        setup_configured_marketplace_without_manifest ()
      in
      let ok =
        not (Sys.file_exists (join source ".agents"))
        && contains
             (B.read_file (join home "config.toml"))
             ("source = \"" ^ source ^ "\"")
      in
      cleanup [ home; source ];
      ok );
    ( "setup malformed manifest exact bytes",
      let home, source =
        setup_configured_marketplace_with_malformed_manifest
          ()
      in
      let ok =
        B.read_file
          (join source ".agents/plugins/marketplace.json")
        = "{not valid json"
        && contains
             (B.read_file (join home "config.toml"))
             "[marketplaces.debug]"
      in
      cleanup [ home; source ];
      ok );
    ( "implicit system roots record three marketplaces",
      let home, source, cache =
        setup_local_marketplace_with_implicit_system_roots ()
      in
      let config =
        B.read_file (join home "config.toml")
      in
      let ok =
        contains config "[marketplaces.debug]"
        && contains config "[marketplaces.openai-bundled]"
        && contains config
             "[marketplaces.openai-primary-runtime]"
        && Sys.is_directory
             (join home
                ".tmp/bundled-marketplaces/openai-bundled")
        && Sys.is_directory
             (join cache
                ".cache/codex-runtimes/\
                 codex-primary-runtime/plugins/\
                 openai-primary-runtime")
      in
      cleanup [ home; source; cache ];
      ok );
    ( "custom marketplace under implicit root",
      let home, custom =
        setup_custom_marketplace_under_implicit_system_root
          ()
      in
      let ok =
        custom
        = join home
            ".tmp/bundled-marketplaces/custom-marketplace"
        && contains
             (B.read_file (join home "config.toml"))
             "[marketplaces.custom-marketplace]"
      in
      cleanup [ home ];
      ok );
    ( "remove installed plugin config drops one section",
      B.with_temp_dir (fun dir ->
          B.write_file (join dir "config.toml")
            "[features]\nplugins = true\n\n\
             [plugins.\"sample@debug\"]\nenabled = true\n\n\
             [marketplaces.debug]\nsource_type = \"local\"\n";
          remove_installed_plugin_config dir "sample@debug";
          B.read_file (join dir "config.toml")
          = "[features]\nplugins = true\n\n\
             [marketplaces.debug]\nsource_type = \"local\"\n"
          && (remove_installed_plugin_config dir "absent@x";
              contains
                (B.read_file (join dir "config.toml"))
                "[marketplaces.debug]")) );
    ( "missing source and invalid name exact configs",
      let a =
        setup_configured_local_marketplace_with_missing_source
          ()
      in
      let b =
        setup_configured_local_marketplace_with_invalid_name
          ()
      in
      let ok =
        B.read_file (join a "config.toml")
        = "[features]\nplugins = true\n\n\
           [marketplaces.debug]\nsource_type = \"local\"\n"
        && B.read_file (join b "config.toml")
           = "[features]\nplugins = true\n\n\
              [marketplaces.\"bad/name\"]\n\
              source_type = \"local\"\n\
              source = \"/tmp/debug\"\n"
      in
      cleanup [ a; b ];
      ok );
    ( "marketplace failure predicates need all fragments",
      assert_configured_marketplace_snapshot_failure false
        "failed to load configured marketplace \
         snapshot(s): `debug` at /src: broken"
        "/src" "broken"
      && not
           (assert_configured_marketplace_snapshot_failure
              true
              "failed to load configured marketplace \
               snapshot(s): `debug` /src broken"
              "/src" "broken")
      && assert_marketplace_failure false
           "failed to load marketplace(s): `debug` /src \
            broken"
           "debug" "/src" "broken"
      && not
           (assert_marketplace_failure false
              "failed to load marketplace(s): `other`"
              "debug" "/src" "broken") );
    ( "expected remote installation both enabled states",
      contains (expected_remote_installation true)
        "\"enabled\":true"
      && contains (expected_remote_installation false)
           "\"enabled\":false"
      && contains (expected_remote_installation true)
           remote_plugin_key
      && contains (expected_remote_installation true)
           remote_id );
    ( "local curated marketplace shape and return value",
      B.with_temp_dir (fun dir ->
          let expected = write_local_curated_marketplace dir in
          B.read_file (join dir ".tmp/plugins.sha")
          = "local-curated"
          && contains
               (B.read_file
                  (join dir
                     ".tmp/plugins/.agents/plugins/\
                      marketplace.json"))
               "\"name\":\"openai-curated\""
          && contains
               (B.read_file
                  (join dir
                     ".tmp/plugins/.agents/plugins/\
                      api_marketplace.json"))
               "\"name\":\"openai-api-curated\""
          && contains expected
               "\"pluginId\":\"sample@openai-curated\""
          && contains expected "\"authPolicy\":\"ON_INSTALL\"")
    );
    ( "socket test home and workspace fixture create dirs",
      let home = socket_test_home () in
      let temp, workspace = workspace_fixture () in
      let ok =
        Sys.is_directory home
        && Sys.is_directory workspace
        && B.ends_with workspace "/workspace"
      in
      cleanup [ home; temp ];
      ok );
    ( "doctor local command env order and removals",
      let cmd = local_command "/home/doc" in
      cmd.stdin_null
      && cmd.spec.B.cwd = Some "/home/doc"
      && cmd.spec.B.env_set
         = [ ("CODEX_HOME", "/home/doc");
             ("NO_PROXY", "127.0.0.1,localhost");
             ("no_proxy", "127.0.0.1,localhost") ]
      && List.length cmd.spec.B.env_remove = 14
      && List.hd cmd.spec.B.env_remove = "HTTP_PROXY" );
    ( "permission profile entries and denied glob",
      permission_profile "/ws"
        [ (Path "/ws/secret", Deny) ]
      = { entries =
            [ (Root_special, Read); (Path "/ws", Write);
              (Path "/ws/secret", Deny) ];
          network_restricted = true }
      && (denied_glob_profile "/ws" "**/*.pem").entries
         = [ (Root_special, Read); (Path "/ws", Write);
             (Glob_pattern "**/*.pem", Deny) ] );
    ( "assert file contents exact and mismatch",
      B.with_temp_dir (fun dir ->
          let path = join dir "f.txt" in
          B.write_file path "hello";
          assert_file_contents path "hello"
          && not (assert_file_contents path "hell")) );
    ( "unix sock body dgram and stream round trip",
      unix_sock_body () );
    ( "started thread scanners skip and strict forms",
      let stdout =
        "not json\n{\"type\":\"thread.started\",\
         \"thread_id\":\"t-1\"}\n\
         {\"type\":\"thread.started\",\
         \"thread_id\":\"t-2\"}\n"
      in
      started_thread_daybreak true stdout = Some "t-1"
      && started_thread_daybreak false stdout = None
      && started_thread_worktree true stdout = None
      && started_thread_worktree true
           "{\"type\":\"thread.started\",\
            \"thread_id\":\"t-9\"}\n"
         = Some "t-9"
      && started_thread_daybreak true "{\"type\":\"x\"}\n"
         = None );
    ( "git command argv shape and trimmed stdout",
      let cmd = git_command "/repo" [ "status"; "--short" ] in
      cmd.B.program = "git" && cmd.B.cwd = Some "/repo"
      && cmd.B.args
         = [ "-c"; "user.name=Worktree Test"; "-c";
             "user.email=test@example.invalid"; "status";
             "--short" ]
      && git_trim_stdout "  abc\n" = "abc" );
    ( "terminal query feed replies once across splits",
      let whole = feed (terminal_queries ()) "noise\x1b[6n\x1b[c\x1b[6n" in
      let state = terminal_queries () in
      let part1 = feed state "noise\x1b[" in
      let part2 = feed state "6n\x1b" in
      let part3 = feed state "[c\x1b[6n" in
      let split = part1 ^ part2 ^ part3 in
      whole = "\x1b[1;1R\x1b[?1;2c\x1b[1;1R"
      && split = whole
      && feed state "more output" = "" );
    ( "cloud user config unchanged guard",
      B.with_temp_dir (fun dir ->
          B.write_file (join dir "config.toml") "a = 1\n";
          assert_user_config_unchanged dir "a = 1\n"
          && not (assert_user_config_unchanged dir "a = 2\n"))
    );
    ( "final answer events shape",
      final_answer_events "item_0"
      = [ Item_completed_agent_message
            { id = "item_0"; text = "final answer";
              phase = None };
          Turn_completed_default_usage ] );
    ( "record marketplace replaces section in place",
      B.with_temp_dir (fun dir ->
          B.write_plugins_enabled_config dir;
          record_debug dir "/old";
          record_debug dir "/new";
          let config = B.read_file (join dir "config.toml") in
          contains config "source = \"/new\""
          && not (contains config "/old")
          && B.count_occurrences config
               "[marketplaces.debug]"
             = 1) );
  ]
