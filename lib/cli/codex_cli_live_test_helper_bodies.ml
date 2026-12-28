(* Cli completeness deepening round 85: live-test
   helper bodies embodied (2026-12-26; upstream
   52baeae).

   Rounds 20-84 transcribed the 141 live-test helpers
   as surfaces (definitions, bodies as token counts,
   usage, signature, layout); none of them could run.
   This round embodies the self-contained helpers as
   executable OCaml with the same semantics: the
   command-spec builders (program, env set/remove,
   cwd, in builder order), the filesystem fixture
   writers (exact bytes and directory shape), the
   pure formatters and config-update constructors,
   and the rollout scanners.  Embodied here: 32
   helper definitions over 17 files (registry below,
   cross-checked against the round-84 layout rows).
   Helpers needing a live server, a spawned binary or
   wiremock stay surface-only and are not faked.
   Goldens execute the bodies against fresh temp
   dirs and pin exact bytes, env order and scan
   results, including negative cases (missing
   sessions dir, invalid UTF-8 body, marker only in
   the meta line, non-user image entries).

   Semantic notes: assert_cmd::Command becomes a
   command_spec record (nothing is spawned);
   cargo_bin("codex") is the literal program name;
   read_auth_json returns the file bytes (JSON
   parsing stays with the protocol track);
   find_session_file_containing_marker matches the
   type/payload/message fields and the marker inside
   the serialized content, as upstream does.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper semantics copied 1:1). *)

(* ---- command specs ---- *)

type command_spec = {
  program : string;
  env_set : (string * string) list;
  env_remove : string list;
  cwd : string option;
  args : string list;
}

let spec program =
  { program; env_set = []; env_remove = []; cwd = None;
    args = [] }

let env_set spec key value =
  { spec with env_set = spec.env_set @ [ (key, value) ] }

let env_remove spec key =
  { spec with env_remove = spec.env_remove @ [ key ] }

let with_cwd spec dir = { spec with cwd = Some dir }

let with_args spec args = { spec with args = spec.args @ args }

(* codex_command, plain form: app_server_daemon
   aside, used by debug_clear_memories, debug_models,
   exec_server, features, login, marketplace_add,
   marketplace_remove, marketplace_upgrade,
   mcp_add_remove, mcp_list and update. *)
let codex_command codex_home =
  env_set (spec "codex") "CODEX_HOME" codex_home

(* codex_command in cli/tests/app_server.rs: also
   strips every ambient credential variable. *)
let codex_command_app_server codex_home =
  List.fold_left env_remove
    (codex_command codex_home)
    [ "CODEX_ACCESS_TOKEN"; "CODEX_API_KEY";
      "OPENAI_API_KEY"; "OPENAI_FEDERATION_RULE_ID";
      "OPENAI_IDENTITY_TOKEN_FILE";
      "OPENAI_WORKLOAD_IDENTITY_CONTEXT" ]

(* codex_command in cli/tests/plugin_cli.rs: HOME is
   pinned to the same temp home. *)
let codex_command_plugin codex_home =
  env_set (codex_command codex_home) "HOME" codex_home

(* codex_command_in in cli/tests/plugin_cli.rs. *)
let codex_command_in codex_home current_dir =
  with_cwd (codex_command_plugin codex_home) current_dir

(* workload_identity_command in cli/tests/login.rs. *)
let workload_identity_command codex_home token_file =
  let cmd = codex_command codex_home in
  let cmd = env_remove cmd "CODEX_ACCESS_TOKEN" in
  let cmd = env_remove cmd "OPENAI_SPIFFE_AUDIENCE" in
  let cmd = env_remove cmd "OPENAI_SPIFFE_ID" in
  let cmd =
    env_set cmd "OPENAI_IDENTITY_TOKEN_SOURCE" "file"
  in
  let cmd =
    env_set cmd "OPENAI_IDENTITY_TOKEN_FILE" token_file
  in
  env_set cmd "OPENAI_FEDERATION_RULE_ID" "rule-test"

(* ---- pure constructors and formatters ---- *)

type marketplace_config_update = {
  source_type : string;
  source : string;
  ref_name : string option;
  sparse_paths : string list;
}

(* configured_local_marketplace, plugin_cli.rs. *)
let configured_local_marketplace source =
  { source_type = "local"; source; ref_name = None;
    sparse_paths = [] }

(* configured_marketplace_update,
   marketplace_remove.rs. *)
let configured_marketplace_update =
  { source_type = "git";
    source = "https://github.com/owner/repo.git";
    ref_name = Some "main"; sparse_paths = [] }

let marketplace_header = "MARKETPLACE"
let marketplace_list_header = "MARKETPLACE  ROOT"

(* marketplace_list_row, plugin_cli.rs: name padded
   to the header width, two spaces, root. *)
let marketplace_list_row marketplace_name root =
  let width = String.length marketplace_header in
  let padded =
    if String.length marketplace_name >= width then
      marketplace_name
    else
      marketplace_name
      ^ String.make
          (width - String.length marketplace_name)
          ' '
  in
  padded ^ "  " ^ root

(* body_contains, completion_backfill_tests.rs:
   invalid UTF-8 never contains. *)
let valid_utf8 s =
  let n = String.length s in
  let cont i =
    i < n && Char.code s.[i] land 0xC0 = 0x80
  in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else if c >= 0xC2 && c <= 0xDF then
        cont (i + 1) && go (i + 2)
      else if c >= 0xE0 && c <= 0xEF then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if c >= 0xF0 && c <= 0xF4 then
        cont (i + 1) && cont (i + 2) && cont (i + 3)
        && go (i + 4)
      else false
  in
  go 0

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    i + n <= h
    && (String.sub hay i n = needle || go (i + 1))
  in
  n = 0 || go 0

let body_contains body text =
  valid_utf8 body && contains body text

(* sandbox_unavailable, sandbox_network_proxy.rs,
   Linux arm (the macOS arm probes sandbox-exec and
   stays surface-only). *)
let sandbox_unavailable_linux stderr =
  contains stderr "bubblewrap is unavailable"
  || contains stderr
       "bwrap: Failed to make / slave: Permission denied"

(* ---- filesystem fixture writers ---- *)

let join dir name =
  if dir = "" then name
  else if dir.[String.length dir - 1] = '/' then dir ^ name
  else dir ^ "/" ^ name

let rec mkdir_all path =
  if path = "" || path = "." || path = "/" then ()
  else if Sys.file_exists path then ()
  else (
    mkdir_all (Filename.dirname path);
    Unix.mkdir path 0o755)

let write_file path content =
  let oc = open_out_bin path in
  output_string oc content;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let buf = Bytes.create len in
  really_input ic buf 0 len;
  close_in ic;
  Bytes.to_string buf

let config_toml_file = "config.toml"

(* write_file_auth_config, login.rs. *)
let write_file_auth_config codex_home =
  write_file
    (join codex_home config_toml_file)
    "cli_auth_credentials_store = \"file\"\n"

(* read_auth_json, login.rs (bytes; see header). *)
let read_auth_json codex_home =
  read_file (join codex_home "auth.json")

(* write_plugins_enabled_config, plugin_cli.rs. *)
let write_plugins_enabled_config codex_home =
  write_file
    (join codex_home config_toml_file)
    "[features]\nplugins = true\n"

let sample_plugin_json =
  "{\"name\":\"sample\",\"version\":\"1.2.3\",\
   \"description\":\"Sample plugin\"}"

(* write_marketplace_source_with_manifest,
   plugin_cli.rs. *)
let write_marketplace_source_with_manifest source
    marketplace_manifest =
  mkdir_all (join source ".agents/plugins");
  mkdir_all (join source "plugins/sample/.codex-plugin");
  write_file
    (join source ".agents/plugins/marketplace.json")
    marketplace_manifest;
  write_file
    (join source "plugins/sample/.codex-plugin/plugin.json")
    sample_plugin_json

let debug_marketplace_manifest =
  "{\n  \"name\": \"debug\",\n  \"plugins\": [\n    {\n      \
   \"name\": \"sample\",\n      \"source\": {\n        \
   \"source\": \"local\",\n        \"path\": \
   \"./plugins/sample\"\n      }\n    }\n  ]\n}"

(* write_marketplace_source, plugin_cli.rs. *)
let write_marketplace_source source =
  write_marketplace_source_with_manifest source
    debug_marketplace_manifest

(* write_marketplace_source_with_explicit_empty_products,
   plugin_cli.rs. *)
let write_marketplace_source_with_explicit_empty_products
    source =
  write_marketplace_source_with_manifest source
    "{\n  \"name\": \"debug\",\n  \"plugins\": [\n    {\n      \
     \"name\": \"sample\",\n      \"source\": {\n        \
     \"source\": \"local\",\n        \"path\": \
     \"./plugins/sample\"\n      },\n      \"policy\": {\n        \
     \"products\": []\n      }\n    }\n  ]\n}"

(* write_marketplace_source, marketplace_add.rs: same
   manifest, slimmer plugin.json, plus marker.txt. *)
let write_marketplace_source_marked source marker =
  mkdir_all (join source ".agents/plugins");
  mkdir_all (join source "plugins/sample/.codex-plugin");
  write_file
    (join source ".agents/plugins/marketplace.json")
    debug_marketplace_manifest;
  write_file
    (join source "plugins/sample/.codex-plugin/plugin.json")
    "{\"name\":\"sample\"}";
  write_file (join source "plugins/sample/marker.txt") marker

(* marketplace_install_root, core-plugins:
   <home>/.tmp/marketplaces. *)
let marketplace_install_root codex_home =
  join codex_home ".tmp/marketplaces"

(* write_installed_marketplace, marketplace_remove.rs. *)
let write_installed_marketplace codex_home marketplace_name =
  let root =
    join (marketplace_install_root codex_home)
      marketplace_name
  in
  mkdir_all (join root ".agents/plugins");
  write_file
    (join root ".agents/plugins/marketplace.json")
    "{}";
  write_file (join root "marker.txt") "installed"

(* ---- rollout scanners ---- *)

let ends_with s suffix =
  let n = String.length s and m = String.length suffix in
  n >= m && String.sub s (n - m) m = suffix

let rec walk_files dir acc =
  if not (Sys.file_exists dir) then acc
  else if not (Sys.is_directory dir) then dir :: acc
  else
    Array.fold_left
      (fun acc name -> walk_files (join dir name) acc)
      acc (Sys.readdir dir)

(* session_rollout_count, ephemeral.rs: 0 when the
   sessions dir does not exist. *)
let session_rollout_count home_path =
  let sessions_dir = join home_path "sessions" in
  if not (Sys.file_exists sessions_dir) then 0
  else
    List.length
      (List.filter
         (fun path -> ends_with path ".jsonl")
         (walk_files sessions_dir []))

(* First string value of "key" at or after [from]. *)
let json_string_field_from line key from =
  let needle = "\"" ^ key ^ "\"" in
  let n = String.length needle and h = String.length line in
  let rec find i =
    if i + n > h then None
    else if String.sub line i n = needle then Some i
    else find (i + 1)
  in
  match find from with
  | None -> None
  | Some i ->
      let rec colon j =
        if j >= h then None
        else if line.[j] = ':' then Some (j + 1)
        else if line.[j] = ' ' || line.[j] = '\t' then
          colon (j + 1)
        else None
      in
      (match colon (i + n) with
       | None -> None
       | Some j ->
           let rec quote k =
             if k >= h then None
             else if line.[k] = '"' then Some (k + 1)
             else if line.[k] = ' ' || line.[k] = '\t'
             then quote (k + 1)
             else None
           in
           (match quote j with
            | None -> None
            | Some start ->
                let rec stop k =
                  if k >= h then None
                  else if line.[k] = '"' then
                    Some (String.sub line start (k - start), k)
                  else if line.[k] = '\\' then stop (k + 2)
                  else stop (k + 1)
                in
                stop start))

let json_string_field line key =
  match json_string_field_from line key 0 with
  | Some (value, _) -> Some value
  | None -> None

let lines_of content =
  String.split_on_char '\n' content

let trim s =
  let n = String.length s in
  let rec lo i =
    if i < n && (s.[i] = ' ' || s.[i] = '\t' || s.[i] = '\r')
    then lo (i + 1)
    else i
  in
  let rec hi i =
    if i > 0
       && (s.[i - 1] = ' ' || s.[i - 1] = '\t'
           || s.[i - 1] = '\r')
    then hi (i - 1)
    else i
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

(* find_session_file_containing_marker, resume.rs:
   skips the meta line, blank lines and unparseable
   lines; a hit needs type=response_item, payload
   type=message and the marker in the content. *)
let find_session_file_containing_marker sessions_dir marker =
  let files =
    List.sort compare
      (List.filter
         (fun path -> ends_with path ".jsonl")
         (walk_files sessions_dir []))
  in
  let file_matches path =
    match (try Some (read_file path) with _ -> None) with
    | None -> false
    | Some content ->
        (match lines_of content with
         | [] -> false
         | _meta :: rest ->
             List.exists
               (fun line ->
                 trim line <> ""
                 && json_string_field line "type"
                    = Some "response_item"
                 &&
                 (match
                    json_string_field_from line "type" 1
                  with
                  | Some (_, at) ->
                      (match
                         json_string_field_from line "type"
                           (at + 1)
                       with
                       | Some (value, _) -> value = "message"
                       | None -> false)
                  | None -> false)
                 && contains line marker)
               rest)
  in
  List.find_opt file_matches files

(* extract_conversation_id, resume.rs: payload.id of
   the first (meta) line, "" when absent. *)
let extract_conversation_id path =
  match lines_of (read_file path) with
  | [] -> ""
  | meta :: _ ->
      (match json_string_field meta "id" with
       | Some id -> id
       | None -> "")

let count_occurrences hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i acc =
    if i + n > h then acc
    else if String.sub hay i n = needle then
      go (i + n) (acc + 1)
    else go (i + 1) acc
  in
  if n = 0 then 0 else go 0 0

(* last_user_image_count, resume.rs: input_image
   entries of the last user message win; earlier
   user messages and other roles are overwritten or
   skipped exactly as upstream. *)
let last_user_image_count path =
  let content =
    try read_file path with _ -> ""
  in
  List.fold_left
    (fun last line ->
      if trim line = "" then last
      else if
        json_string_field line "type"
        <> Some "response_item"
      then last
      else if
        (match json_string_field_from line "type" 1 with
         | Some (_, at) ->
             (match
                json_string_field_from line "type" (at + 1)
              with
              | Some (value, _) -> value <> "message"
              | None -> true)
         | None -> true)
      then last
      else if json_string_field line "role" <> Some "user"
      then last
      else
        count_occurrences line "\"input_image\"")
    0 (lines_of content)

(* ---- registry of embodied definitions ---- *)

let embodied_helpers =
  [ ("cli/tests/app_server.rs", "codex_command");
    ("cli/tests/debug_clear_memories.rs", "codex_command");
    ("cli/tests/debug_models.rs", "codex_command");
    ("cli/tests/exec_server.rs", "codex_command");
    ("cli/tests/features.rs", "codex_command");
    ("cli/tests/login.rs", "codex_command");
    ("cli/tests/login.rs", "workload_identity_command");
    ("cli/tests/login.rs", "write_file_auth_config");
    ("cli/tests/login.rs", "read_auth_json");
    ("cli/tests/marketplace_add.rs", "codex_command");
    ("cli/tests/marketplace_add.rs",
     "write_marketplace_source");
    ("cli/tests/marketplace_remove.rs", "codex_command");
    ("cli/tests/marketplace_remove.rs",
     "configured_marketplace_update");
    ("cli/tests/marketplace_remove.rs",
     "write_installed_marketplace");
    ("cli/tests/marketplace_upgrade.rs", "codex_command");
    ("cli/tests/mcp_add_remove.rs", "codex_command");
    ("cli/tests/mcp_list.rs", "codex_command");
    ("cli/tests/plugin_cli.rs", "marketplace_list_row");
    ("cli/tests/plugin_cli.rs", "codex_command");
    ("cli/tests/plugin_cli.rs", "codex_command_in");
    ("cli/tests/plugin_cli.rs",
     "configured_local_marketplace");
    ("cli/tests/plugin_cli.rs",
     "write_plugins_enabled_config");
    ("cli/tests/plugin_cli.rs",
     "write_marketplace_source_with_manifest");
    ("cli/tests/plugin_cli.rs", "write_marketplace_source");
    ("cli/tests/plugin_cli.rs",
     "write_marketplace_source_with_explicit_empty_products");
    ("cli/tests/sandbox_network_proxy.rs",
     "sandbox_unavailable");
    ("cli/tests/update.rs", "codex_command");
    ("exec/tests/suite/completion_backfill_tests.rs",
     "body_contains");
    ("exec/tests/suite/ephemeral.rs",
     "session_rollout_count");
    ("exec/tests/suite/resume.rs",
     "find_session_file_containing_marker");
    ("exec/tests/suite/resume.rs",
     "extract_conversation_id");
    ("exec/tests/suite/resume.rs", "last_user_image_count") ]

(* ---- goldens: execute the bodies ---- *)

let rec remove_tree path =
  if Sys.file_exists path then
    if Sys.is_directory path then (
      Array.iter
        (fun name -> remove_tree (join path name))
        (Sys.readdir path);
      Unix.rmdir path)
    else Sys.remove path

let with_temp_dir f =
  let base =
    Filename.temp_file "occx-cli85-" ""
  in
  Sys.remove base;
  Unix.mkdir base 0o755;
  let result = try f base with e -> remove_tree base; raise e in
  remove_tree base;
  result

let live_helper_bodies_goldens_check () =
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
  [ ( "32 embodied definitions over 17 files, all in \
       the round-84 layout rows",
      List.length embodied_helpers = 32
      && List.length
           (List.sort_uniq compare
              (List.map fst embodied_helpers))
         = 17
      && List.for_all
           (fun row -> List.mem row layout_rows)
           embodied_helpers );
    ( "plain codex_command sets only CODEX_HOME",
      let cmd = codex_command "/home/x" in
      cmd.program = "codex"
      && cmd.env_set = [ ("CODEX_HOME", "/home/x") ]
      && cmd.env_remove = [] && cmd.cwd = None
      && cmd.args = [] );
    ( "app_server codex_command strips six credential \
       vars in order",
      (codex_command_app_server "/h").env_remove
      = [ "CODEX_ACCESS_TOKEN"; "CODEX_API_KEY";
          "OPENAI_API_KEY"; "OPENAI_FEDERATION_RULE_ID";
          "OPENAI_IDENTITY_TOKEN_FILE";
          "OPENAI_WORKLOAD_IDENTITY_CONTEXT" ] );
    ( "plugin codex_command pins HOME, _in sets cwd",
      (codex_command_plugin "/h").env_set
      = [ ("CODEX_HOME", "/h"); ("HOME", "/h") ]
      && (codex_command_in "/h" "/work").cwd = Some "/work"
      && (codex_command_in "/h" "/work").env_set
         = [ ("CODEX_HOME", "/h"); ("HOME", "/h") ] );
    ( "workload identity command env order and values",
      let cmd = workload_identity_command "/h" "/tok" in
      cmd.env_remove
      = [ "CODEX_ACCESS_TOKEN";
          "OPENAI_SPIFFE_AUDIENCE"; "OPENAI_SPIFFE_ID" ]
      && cmd.env_set
         = [ ("CODEX_HOME", "/h");
             ("OPENAI_IDENTITY_TOKEN_SOURCE", "file");
             ("OPENAI_IDENTITY_TOKEN_FILE", "/tok");
             ("OPENAI_FEDERATION_RULE_ID", "rule-test") ] );
    ( "marketplace config updates local and git",
      configured_local_marketplace "/src"
      = { source_type = "local"; source = "/src";
          ref_name = None; sparse_paths = [] }
      && configured_marketplace_update.source_type = "git"
      && configured_marketplace_update.ref_name
         = Some "main"
      && configured_marketplace_update.source
         = "https://github.com/owner/repo.git" );
    ( "marketplace list row pads to header width",
      marketplace_list_row "debug" "/root"
      = "debug        /root"
      && marketplace_list_row "a-very-long-name" "/r"
         = "a-very-long-name  /r"
      && marketplace_list_header = "MARKETPLACE  ROOT" );
    ( "body_contains rejects invalid utf8",
      body_contains "{\"a\":\"hi\"}" "hi"
      && not (body_contains "\xff\xfehi" "hi")
      && not (body_contains "hello" "bye")
      && body_contains "caf\xc3\xa9" "caf" );
    ( "sandbox unavailable linux markers",
      sandbox_unavailable_linux
        "x bubblewrap is unavailable y"
      && sandbox_unavailable_linux
           "bwrap: Failed to make / slave: Permission \
            denied"
      && not (sandbox_unavailable_linux "all good") );
    ( "file auth config and plugins config exact bytes",
      with_temp_dir (fun dir ->
          write_file_auth_config dir;
          let a = read_file (join dir "config.toml") in
          write_plugins_enabled_config dir;
          let b = read_file (join dir "config.toml") in
          a = "cli_auth_credentials_store = \"file\"\n"
          && b = "[features]\nplugins = true\n") );
    ( "read_auth_json returns auth.json bytes",
      with_temp_dir (fun dir ->
          write_file (join dir "auth.json") "{\"k\":1}";
          read_auth_json dir = "{\"k\":1}") );
    ( "marketplace source fixture shape and bytes",
      with_temp_dir (fun dir ->
          write_marketplace_source dir;
          read_file
            (join dir ".agents/plugins/marketplace.json")
          = debug_marketplace_manifest
          && read_file
               (join dir
                  "plugins/sample/.codex-plugin/plugin.json")
             = sample_plugin_json) );
    ( "explicit empty products manifest carries policy",
      with_temp_dir (fun dir ->
          write_marketplace_source_with_explicit_empty_products
            dir;
          contains
            (read_file
               (join dir ".agents/plugins/marketplace.json"))
            "\"products\": []") );
    ( "marked marketplace source writes marker",
      with_temp_dir (fun dir ->
          write_marketplace_source_marked dir "git source";
          read_file (join dir "plugins/sample/marker.txt")
          = "git source"
          && read_file
               (join dir
                  "plugins/sample/.codex-plugin/plugin.json")
             = "{\"name\":\"sample\"}") );
    ( "installed marketplace root shape",
      with_temp_dir (fun dir ->
          write_installed_marketplace dir "debug";
          let root =
            join (marketplace_install_root dir) "debug"
          in
          marketplace_install_root dir
          = join dir ".tmp/marketplaces"
          && read_file
               (join root ".agents/plugins/marketplace.json")
             = "{}"
          && read_file (join root "marker.txt")
             = "installed") );
    ( "session rollout count missing dir and nested",
      with_temp_dir (fun dir ->
          session_rollout_count dir = 0
          && (mkdir_all (join dir "sessions/2026/01");
              write_file (join dir "sessions/a.jsonl") "";
              write_file
                (join dir "sessions/2026/01/b.jsonl") "";
              write_file (join dir "sessions/c.txt") "";
              session_rollout_count dir = 2)) );
    ( "find session file skips meta line marker",
      with_temp_dir (fun dir ->
          let sessions = join dir "sessions" in
          mkdir_all sessions;
          write_file (join sessions "meta.jsonl")
            "{\"type\":\"session_meta\",\"payload\":\
             {\"id\":\"x\",\"content\":\"MARK\"}}\n\
             {\"type\":\"response_item\",\"payload\":\
             {\"type\":\"message\",\"content\":\"other\"}}\n";
          write_file (join sessions "hit.jsonl")
            "{\"type\":\"session_meta\",\"payload\":\
             {\"id\":\"y\"}}\n\nnot json\n\
             {\"type\":\"response_item\",\"payload\":\
             {\"type\":\"message\",\"content\":\
             [{\"type\":\"input_text\",\"text\":\"MARK\"}]}}\n";
          find_session_file_containing_marker sessions "MARK"
          = Some (join sessions "hit.jsonl")
          && find_session_file_containing_marker sessions
               "ABSENT"
             = None) );
    ( "extract conversation id and absent id",
      with_temp_dir (fun dir ->
          let path = join dir "r.jsonl" in
          write_file path
            "{\"type\":\"session_meta\",\"payload\":\
             {\"id\":\"abc-123\"}}\n{}\n";
          let a = extract_conversation_id path in
          write_file path "{\"type\":\"session_meta\"}\n";
          a = "abc-123"
          && extract_conversation_id path = "") );
    ( "last user image count last message wins",
      with_temp_dir (fun dir ->
          let path = join dir "r.jsonl" in
          write_file path
            ("{\"type\":\"session_meta\",\"payload\":{}}\n"
             ^ "{\"type\":\"response_item\",\"payload\":\
                {\"type\":\"message\",\"role\":\"user\",\
                \"content\":[{\"type\":\"input_image\"},\
                {\"type\":\"input_image\"},\
                {\"type\":\"input_text\"}]}}\n"
             ^ "{\"type\":\"response_item\",\"payload\":\
                {\"type\":\"message\",\"role\":\"assistant\",\
                \"content\":[{\"type\":\"input_image\"},\
                {\"type\":\"input_image\"},\
                {\"type\":\"input_image\"}]}}\n"
             ^ "{\"type\":\"response_item\",\"payload\":\
                {\"type\":\"message\",\"role\":\"user\",\
                \"content\":[{\"type\":\"input_image\"}]}}\n");
          last_user_image_count path = 1
          && last_user_image_count (join dir "missing")
             = 0) );
  ]
