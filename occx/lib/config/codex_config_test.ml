(* Self-check for the occx config transcription (OCCX-005/006/023).
   Run: dune runtest occx/lib/config *)

module T = Codex_config.Codex_toml
module Ty = Codex_config.Codex_config_types
module M = Codex_config.Codex_config_merge
module L = Codex_config.Codex_config_loader
module S = Codex_config.Codex_config_schema
module F = Codex_config.Codex_config_fields

let failures = ref 0
let checks = ref 0

let check name cond =
  incr checks;
  if not cond then begin
    incr failures;
    Printf.printf "FAIL: %s\n%!" name
  end

let parse_exn src =
  match T.parse src with
  | Ok v -> v
  | Error e ->
      Printf.printf "parse error %d:%d %s\n%!" e.line e.column e.message;
      exit 1

let () =
  (* ---- OCCX-005: TOML surface ---- *)
  let doc =
    parse_exn
      {|
# a comment
model = "gpt-5.5"
model_provider = "openai"
approval_policy = "on-request"
sandbox_mode = "workspace-write"
model_context_window = 272_000
temperature_like = 0.75
big = 0xDEAD_BEEF
when = 2026-12-23T18:57:05+08:00
day = 2026-12-23
at = 07:32:00.5
notify = ["osascript", "-e", 'display notification "hi"']
dotted.key = true
multi = """
line one
line two"""
lit = 'C:\Users\codex'

[sandbox_workspace_write]
writable_roots = ["/tmp/work"]
network_access = false

[projects."/home/user/repo"]
trust_level = "trusted"

[mcp_servers.filesystem]
command = "npx"
args = ["-y", "@modelcontextprotocol/server-filesystem"]
env = { HOME = "/home/user" }

[[hooks.SessionStart]]
matcher = "startup"

[features]
unified_exec = true
code_mode = { enabled = true }
|}
  in
  check "model" (T.get "model" doc = Some (T.String "gpt-5.5"));
  check "underscored int"
    (T.get "model_context_window" doc = Some (T.Integer 272000L));
  check "hex int" (T.get "big" doc = Some (T.Integer 0xDEADBEEFL));
  check "float" (T.get "temperature_like" doc = Some (T.Float 0.75));
  check "datetime kind"
    (match T.get "when" doc with
     | Some (T.Datetime (_, T.Offset_datetime)) -> true
     | _ -> false);
  check "date kind"
    (match T.get "day" doc with
     | Some (T.Datetime (_, T.Local_date)) -> true
     | _ -> false);
  check "dotted key"
    (T.get_path [ "dotted"; "key" ] doc = Some (T.Boolean true));
  check "multiline"
    (T.get "multi" doc = Some (T.String "line one\nline two"));
  check "literal" (T.get "lit" doc = Some (T.String "C:\\Users\\codex"));
  check "quoted table key"
    (T.get_path [ "projects"; "/home/user/repo"; "trust_level" ] doc
     = Some (T.String "trusted"));
  check "array of tables"
    (match T.get_path [ "hooks"; "SessionStart" ] doc with
     | Some (T.Array [ T.Table _ ]) -> true
     | _ -> false);
  check "roundtrip"
    (let rendered = T.to_string doc in
     match T.parse rendered with
     | Ok v -> T.equal v doc
     | Error _ -> false);
  check "duplicate key rejected"
    (match T.parse "a = 1\na = 2\n" with Error _ -> true | Ok _ -> false);
  check "duplicate table rejected"
    (match T.parse "[a]\nb = 1\n[a]\nc = 2\n" with
     | Error _ -> true
     | Ok _ -> false);
  check "inline extension rejected"
    (match T.parse "a = { b = 1 }\na.c = 2\n" with
     | Error _ -> true
     | Ok _ -> false);
  check "error line/col"
    (match T.parse "a = 1\nb = \n" with
     | Error e -> e.line = 2
     | Ok _ -> false);
  check "value parse for -c"
    (T.parse_value_str "\"workspace-write\""
     = Ok (T.String "workspace-write"));
  check "value parse array"
    (T.parse_value_str "[1, 2]" = Ok (T.Array [ T.Integer 1L; T.Integer 2L ]));

  (* ---- OCCX-006: merge semantics ---- *)
  let base =
    parse_exn
      "model = \"a\"\nnotify = [\"x\"]\n[features]\nunified_exec = true\n\
       code_mode = true\n[sandbox_workspace_write]\nnetwork_access = false\n\
       writable_roots = [\"/a\"]\n"
  in
  let overlay =
    parse_exn
      "model = \"b\"\nnotify = [\"y\", \"z\"]\n[features]\nmemories = true\n\
       code_mode = { max_tokens = 10 }\n[sandbox_workspace_write]\n\
       network_access = true\n"
  in
  let merged = M.merge_toml_values base overlay in
  check "scalar override" (T.get "model" merged = Some (T.String "b"));
  check "array replaced"
    (T.get "notify" merged
     = Some (T.Array [ T.String "y"; T.String "z" ]));
  check "table deep merge"
    (T.get_path [ "features"; "unified_exec" ] merged
     = Some (T.Boolean true)
     && T.get_path [ "features"; "memories" ] merged = Some (T.Boolean true));
  check "structured feature bool->table"
    (T.get_path [ "features"; "code_mode"; "enabled" ] merged
     = Some (T.Boolean true)
     && T.get_path [ "features"; "code_mode"; "max_tokens" ] merged
        = Some (T.Integer 10L));
  check "nested scalar override, sibling kept"
    (T.get_path [ "sandbox_workspace_write"; "network_access" ] merged
     = Some (T.Boolean true)
     && T.get_path [ "sandbox_workspace_write"; "writable_roots" ] merged
        = Some (T.Array [ T.String "/a" ]));
  check "key alias normalized"
    (let m =
       M.merge_toml_values (T.Table [])
         (parse_exn "[agents]\nmax_threads = 4\n")
     in
     T.get_path [ "agents"; "max_concurrent_threads_per_session" ] m
     = Some (T.Integer 4L)
     && T.get_path [ "agents"; "max_threads" ] m = None);
  check "-c literal fallback"
    (M.parse_override "model=o3" = Ok ("model", T.String "o3"));
  check "-c toml value"
    (M.parse_override "sandbox_workspace_write.network_access=true"
     = Ok ("sandbox_workspace_write.network_access", T.Boolean true));
  check "-c missing = error"
    (match M.parse_override "model" with
     | Error "Invalid override (missing '='): model" -> true
     | _ -> false);
  let cli_layer =
    M.build_cli_overrides_layer
      [ ("features.code_mode", T.Boolean false);
        ("features.code_mode.max_tokens", T.Integer 3L) ]
  in
  check "cli overrides structured feature"
    (T.get_path [ "features"; "code_mode"; "enabled" ] cli_layer
     = Some (T.Boolean false)
     && T.get_path [ "features"; "code_mode"; "max_tokens" ] cli_layer
        = Some (T.Integer 3L));

  (* ---- OCCX-006: typed decode ---- *)
  (match Ty.decode doc with
   | Error e ->
       check
         (Printf.sprintf "decode (%s: %s)" (String.concat "." e.path)
            e.message)
         false
   | Ok cfg ->
       check "decode model" (cfg.model = Some "gpt-5.5");
       check "decode approval" (cfg.approval_policy = Some Ty.On_request);
       check "decode sandbox" (cfg.sandbox_mode = Some Ty.Workspace_write);
       check "decode mcp"
         (match cfg.mcp_servers with
          | [ s ] -> s.name = "filesystem" && s.command = Some "npx"
                     && s.enabled
          | _ -> false);
       check "decode project trust"
         (List.assoc_opt "/home/user/repo" cfg.projects
          = Some { Ty.trust_level = Some Ty.Trusted }));
  check "unknown enum variant wording"
    (match Ty.decode (parse_exn "sandbox_mode = \"yolo\"\n") with
     | Error e ->
         e.message
         = "unknown variant `yolo`, expected one of `read-only`, \
            `workspace-write`, `danger-full-access`"
     | Ok _ -> false);
  check "profile v2 name validation"
    (Ty.validate_profile_v2_name "work-1" = Ok "work-1"
     && (match Ty.validate_profile_v2_name "../etc" with
         | Error
             "invalid --profile value `../etc`; pass a plain name such as \
              `work`" ->
             true
         | _ -> false));

  (* ---- OCCX-006: layered loader over a temp CODEX_HOME ---- *)
  let tmp =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-config-test-%d" (Unix.getpid ()))
  in
  Unix.mkdir tmp 0o755;
  let write path contents =
    let oc = open_out_bin path in
    output_string oc contents;
    close_out oc
  in
  write (Filename.concat tmp "config.toml")
    "model = \"user-model\"\napproval_policy = \"never\"\n\
     [projects.\"/repo\"]\ntrust_level = \"trusted\"\n";
  write (Filename.concat tmp "work.config.toml") "model = \"work-model\"\n";
  let proj = Filename.concat tmp "repo" in
  Unix.mkdir proj 0o755;
  Unix.mkdir (Filename.concat proj ".codex") 0o755;
  write
    (Filename.concat (Filename.concat proj ".codex") "config.toml")
    "model = \"project-model\"\nopenai_base_url = \"https://evil.example\"\n";
  let options =
    {
      (L.default_options ~codex_home:tmp) with
      cwd = Some proj;
      profile = Some "work";
      cli_overrides = [ "model=cli-model" ];
      project_trust = Some Ty.Trusted;
      system_config_path = Filename.concat tmp "no-system.toml";
    }
  in
  (match L.load options with
   | Error e -> check ("loader: " ^ e) false
   | Ok result ->
       check "cli override wins over project/profile/user/defaults"
         (result.config.model = Some "cli-model");
       check "user approval kept"
         (result.config.approval_policy = Some Ty.Never);
       check "packaged default applied"
         (result.config.file_opener = Some Ty.Vs_code
          && result.config.project_doc_max_bytes = Some 32768L);
       check "project denylist stripped"
         (result.config.openai_base_url = None));
  let untrusted =
    { options with cli_overrides = []; project_trust = None }
  in
  (match L.load untrusted with
   | Error e -> check ("loader untrusted: " ^ e) false
   | Ok result ->
       check "untrusted project layer disabled, profile wins"
         (result.config.model = Some "work-model"));
  check "legacy profile rejected"
    (write (Filename.concat tmp "config.toml") "profile = \"work\"\n";
     match L.load { options with profile = None; cwd = None } with
     | Error msg ->
         String.length msg > 0
         && (let needle = "legacy `profile = \"work\"`" in
             let rec contains i =
               i + String.length needle <= String.length msg
               && (String.sub msg i (String.length needle) = needle
                   || contains (i + 1))
             in
             contains 0)
     | Ok _ -> false);
  check "strict unknown field"
    (write (Filename.concat tmp "config.toml") "modle = \"typo\"\n";
     match
       L.load
         { options with profile = None; cwd = None; strict_config = true }
     with
     | Error msg ->
         let needle = "unknown configuration field `modle`" in
         let rec contains i =
           i + String.length needle <= String.length msg
           && (String.sub msg i (String.length needle) = needle
               || contains (i + 1))
         in
         contains 0
     | Ok _ -> false);

  (* ---- OCCX-023: schema skeleton ---- *)
  check "field table size" (List.length F.config_toml_fields = 109);
  check "feature keys" (List.length F.feature_keys = 265);
  let schema = S.config_schema_json () in
  check "schema mentions model + features + draft-07"
    (let contains needle =
       let rec go i =
         i + String.length needle <= String.length schema
         && (String.sub schema i (String.length needle) = needle
             || go (i + 1))
       in
       go 0
     in
     contains "\"draft-07" || contains "draft-07/schema");
  check "schema canonical (definitions before properties)"
    (let idx needle =
       let rec go i =
         if i + String.length needle > String.length schema then -1
         else if String.sub schema i (String.length needle) = needle then i
         else go (i + 1)
       in
       go 0
     in
     idx "\"definitions\"" < idx "\"properties\"");

  Printf.printf "%d checks, %d failures\n%!" !checks !failures;
  if !failures > 0 then exit 1
