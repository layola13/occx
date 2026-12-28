(* Sandbox config surface probes (sandbox full-logic scan,
   config line).  Upstream correspondence:
   - SandboxMode three spellings: protocol/src/config_types.rs
   - AskForApproval four arms + GranularApprovalConfig required
     vs defaulted fields: protocol/src/protocol.rs
   - SandboxWorkspaceWrite fields/defaults: config/src/types.rs
   - AbsolutePathBuf resolution (relative roots against the
     layer base, "~" expansion, lexical normalization, typed
     round trip all-or-nothing): utils/absolute-path/src/lib.rs,
     config/src/loader/mod.rs resolve_layer_paths
   - Layer precedence + SessionFlags (-c and session overrides
     in one layer above project, below legacy managed):
     config/src/loader/mod.rs
   - Permission profile resolve_profile metadata/domains:
     config/src/permissions_toml.rs
   - exec-policy config folders (enabled layers, --ignore-rules
     skips user/project): core/src/exec_policy.rs policy_files,
     config/src/state.rs config_folder
   Negative probes: an invalid sandbox_mode/approval_policy
   errors instead of failing open to a default; only a higher
   valid override rescues it. *)

module T = Codex_config.Codex_toml
module Ty = Codex_config.Codex_config_toml_types
module L = Codex_config.Codex_config_loader
module LS = Codex_config.Codex_config_layer_source
module Perm = Codex_config.Codex_config_permissions

let failures = ref 0
let checks = ref 0

let check name cond =
  incr checks;
  if not cond then begin
    incr failures;
    Printf.printf "FAIL: %s\n%!" name
  end

let parse src =
  match T.parse src with
  | Ok v -> v
  | Error e ->
      Printf.printf "parse error %d:%d %s\n%!" e.line e.column e.message;
      exit 1

let decode src = Ty.decode (parse src)

let tmp_counter = ref 0

let make_tmp () =
  incr tmp_counter;
  let dir =
    Printf.sprintf "%s/occx-sandbox-config-probe-%d-%d"
      (Filename.get_temp_dir_name ()) (Unix.getpid ()) !tmp_counter
  in
  Unix.mkdir dir 0o755;
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let load_in home ?cwd ?profile ?(cli = []) ?(session = []) ?trust
    ?(ignore_rules = false) ?packaged () =
  L.load
    {
      (L.default_options ~codex_home:home) with
      cwd;
      profile;
      cli_overrides = cli;
      session_overrides = session;
      project_trust = trust;
      ignore_user_and_project_exec_policy_rules = ignore_rules;
      packaged_defaults_path = packaged;
      system_config_path = Filename.concat home "no-system.toml";
      system_requirements_path =
        Filename.concat home "no-requirements.toml";
      legacy_managed_config_path =
        Filename.concat home "no-managed.toml";
    }

let sandbox_of result =
  match result with
  | Ok loaded -> loaded.L.config.Ty.sandbox_mode
  | Error _ -> None

let approval_of result =
  match result with
  | Ok loaded -> loaded.L.config.Ty.approval_policy
  | Error _ -> None

let workspace_write_of result =
  match result with
  | Ok loaded -> loaded.L.config.Ty.sandbox_workspace_write
  | Error _ -> None

let () =
  (* ---- sandbox_mode three spellings ---- *)
  List.iter
    (fun (spelling, mode) ->
      check ("sandbox_mode " ^ spelling)
        (match decode ("sandbox_mode = '" ^ spelling ^ "'\n") with
        | Ok cfg -> cfg.Ty.sandbox_mode = Some mode
        | Error _ -> false))
    [
      ("read-only", Ty.Read_only);
      ("workspace-write", Ty.Workspace_write);
      ("danger-full-access", Ty.Danger_full_access);
    ];
  (* negative: invalid values error, never fail open *)
  List.iter
    (fun bad ->
      check ("sandbox_mode invalid " ^ bad)
        (match decode ("sandbox_mode = '" ^ bad ^ "'\n") with
        | Error e ->
            e.Ty.path = [ "sandbox_mode" ]
            && String.length e.Ty.message > 0
        | Ok _ -> false))
    [ "full-access"; "workspace_write"; "ReadOnly"; ""; "external-sandbox" ];
  check "sandbox_mode non-string errors"
    (match decode "sandbox_mode = true\n" with
    | Error _ -> true
    | Ok _ -> false);
  check "sandbox_mode absent is None (no guessed default)"
    (match decode "" with
    | Ok cfg -> cfg.Ty.sandbox_mode = None
    | Error _ -> false);

  (* ---- approval_policy four arms ---- *)
  check "approval untrusted decodes (internal arm)"
    (match decode "approval_policy = 'untrusted'\n" with
    | Ok cfg -> cfg.Ty.approval_policy = Some Ty.Unless_trusted
    | Error _ -> false);
  check "approval on-request"
    (match decode "approval_policy = 'on-request'\n" with
    | Ok cfg -> cfg.Ty.approval_policy = Some Ty.On_request
    | Error _ -> false);
  check "approval on-failure alias"
    (match decode "approval_policy = 'on-failure'\n" with
    | Ok cfg -> cfg.Ty.approval_policy = Some Ty.On_request
    | Error _ -> false);
  check "approval never"
    (match decode "approval_policy = 'never'\n" with
    | Ok cfg -> cfg.Ty.approval_policy = Some Ty.Never
    | Error _ -> false);
  check "approval bare granular string errors (externally tagged)"
    (match decode "approval_policy = 'granular'\n" with
    | Error _ -> true
    | Ok _ -> false);
  check "approval invalid errors"
    (match decode "approval_policy = 'sometimes'\n" with
    | Error _ -> true
    | Ok _ -> false);
  (* granular sub-fields: sandbox_approval/rules/mcp_elicitations
     required, skill_approval/request_permissions default false *)
  check "granular full table"
    (match
       decode
         "[approval_policy.granular]\nsandbox_approval = true\n\
          rules = false\nskill_approval = true\n\
          request_permissions = true\nmcp_elicitations = false\n"
     with
    | Ok cfg ->
        cfg.Ty.approval_policy
        = Some
            (Ty.Granular
               {
                 Ty.sandbox_approval = true;
                 rules = false;
                 skill_approval = true;
                 request_permissions = true;
                 mcp_elicitations = false;
               })
    | Error _ -> false);
  check "granular optional fields default false"
    (match
       decode
         "[approval_policy.granular]\nsandbox_approval = false\n\
          rules = true\nmcp_elicitations = true\n"
     with
    | Ok cfg ->
        cfg.Ty.approval_policy
        = Some
            (Ty.Granular
               {
                 Ty.sandbox_approval = false;
                 rules = true;
                 skill_approval = false;
                 request_permissions = false;
                 mcp_elicitations = true;
               })
    | Error _ -> false);
  List.iter
    (fun missing ->
      let fields =
        List.filter
          (fun f -> f <> missing)
          [ "sandbox_approval"; "rules"; "mcp_elicitations" ]
      in
      let src =
        "[approval_policy.granular]\n"
        ^ String.concat ""
            (List.map (fun f -> f ^ " = true\n") fields)
      in
      check ("granular missing " ^ missing ^ " errors")
        (match decode src with Error _ -> true | Ok _ -> false))
    [ "sandbox_approval"; "rules"; "mcp_elicitations" ];
  check "granular non-bool sub-field errors"
    (match
       decode
         "[approval_policy.granular]\nsandbox_approval = 'yes'\n\
          rules = true\nmcp_elicitations = true\n"
     with
    | Error _ -> true
    | Ok _ -> false);
  (* untrusted from public config is rejected at load *)
  check "approval untrusted rejected at load"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml") "approval_policy = 'untrusted'\n";
     match load_in home () with Error _ -> true | Ok _ -> false);
  check "approval untrusted via -c rejected at load"
    (let home = make_tmp () in
     match load_in home ~cli:[ "approval_policy='untrusted'" ] () with
     | Error _ -> true
     | Ok _ -> false);

  check "profiles sandbox_mode invalid errors"
    (match decode "[profiles.dev]\nsandbox_mode = 'bogus'\n" with
    | Error _ -> true
    | Ok _ -> false);
  check "profiles granular missing field errors"
    (match
       decode
         "[profiles.dev.approval_policy.granular]\n\
          sandbox_approval = true\n"
     with
    | Error _ -> true
    | Ok _ -> false);

  (* ---- sandbox_workspace_write fields/defaults ---- *)
  check "workspace_write defaults"
    (match decode "[sandbox_workspace_write]\n" with
    | Ok cfg ->
        cfg.Ty.sandbox_workspace_write
        = Some Ty.default_sandbox_workspace_write
    | Error _ -> false);
  check "workspace_write all fields"
    (match
       decode
         "[sandbox_workspace_write]\nwritable_roots = ['/a', '/b']\n\
          network_access = true\nexclude_tmpdir_env_var = true\n\
          exclude_slash_tmp = true\n"
     with
    | Ok cfg ->
        cfg.Ty.sandbox_workspace_write
        = Some
            {
              Ty.writable_roots = [ "/a"; "/b" ];
              network_access = true;
              exclude_tmpdir_env_var = true;
              exclude_slash_tmp = true;
            }
    | Error _ -> false);
  check "workspace_write non-bool network_access errors"
    (match
       decode "[sandbox_workspace_write]\nnetwork_access = 'yes'\n"
     with
    | Error _ -> true
    | Ok _ -> false);
  check "workspace_write non-string root errors"
    (match
       decode "[sandbox_workspace_write]\nwritable_roots = [1]\n"
     with
    | Error _ -> true
    | Ok _ -> false);

  (* ---- writable_roots relative resolution per layer base ---- *)
  check "user layer relative root resolves against codex_home"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml")
       "sandbox_mode = 'workspace-write'\n[sandbox_workspace_write]\n\
        writable_roots = ['rel', './a/../b', '../up']\n";
     match workspace_write_of (load_in home ()) with
     | Some w ->
         w.Ty.writable_roots
         = [ home ^ "/rel"; home ^ "/b"; Filename.dirname home ^ "/up" ]
     | None -> false);
  check "tilde root expands, tilde-name stays relative"
    (let home = make_tmp () in
     let user_home = Sys.getenv "HOME" in
     write_file (home ^ "/config.toml")
       "[sandbox_workspace_write]\nwritable_roots = ['~', '~/x', \
        '~nobody/x']\n";
     match workspace_write_of (load_in home ()) with
     | Some w ->
         w.Ty.writable_roots
         = [ user_home; user_home ^ "/x"; home ^ "/~nobody/x" ]
     | None -> false);
  check "-c relative root resolves against cwd"
    (let home = make_tmp () in
     let cwd = make_tmp () in
     match
       workspace_write_of
         (load_in home ~cwd
            ~cli:
              [
                "sandbox_mode='workspace-write'";
                "sandbox_workspace_write.writable_roots=['rel']";
              ]
            ())
     with
     | Some w -> w.Ty.writable_roots = [ cwd ^ "/rel" ]
     | None -> false);
  check "session override relative root resolves against cwd"
    (let home = make_tmp () in
     let cwd = make_tmp () in
     match
       workspace_write_of
         (load_in home ~cwd
            ~session:
              [
                ( "sandbox_workspace_write",
                  parse "writable_roots = ['rel']\n" );
              ]
            ())
     with
     | Some w -> w.Ty.writable_roots = [ cwd ^ "/rel" ]
     | None -> false);
  check "project layer relative root resolves against .codex dir"
    (let home = make_tmp () in
     let proj = make_tmp () in
     Unix.mkdir (proj ^ "/.git") 0o755;
     Unix.mkdir (proj ^ "/.codex") 0o755;
     write_file (proj ^ "/.codex/config.toml")
       "[sandbox_workspace_write]\nwritable_roots = ['rel']\n";
     match
       workspace_write_of
         (load_in home ~cwd:proj ~trust:Ty.Trusted ())
     with
     | Some w -> w.Ty.writable_roots = [ proj ^ "/.codex/rel" ]
     | None -> false);
  check "untrusted project sandbox keys do not apply"
    (let home = make_tmp () in
     let proj = make_tmp () in
     Unix.mkdir (proj ^ "/.git") 0o755;
     Unix.mkdir (proj ^ "/.codex") 0o755;
     write_file (proj ^ "/.codex/config.toml")
       "sandbox_mode = 'danger-full-access'\napproval_policy = 'never'\n";
     sandbox_of (load_in home ~cwd:proj ()) <> Some Ty.Danger_full_access
     && approval_of (load_in home ~cwd:proj ()) <> Some Ty.Never);
  (* typed round trip is all-or-nothing: a layer with an invalid
     sandbox_mode keeps its roots unresolved; a higher valid
     override rescues the merged decode and the still-relative
     root resolves against codex_home in the final decode *)
  check "invalid layer roots unresolved, rescued root vs codex_home"
    (let home = make_tmp () in
     let cwd = make_tmp () in
     write_file (home ^ "/config.toml")
       "sandbox_mode = 'bogus'\n[sandbox_workspace_write]\n\
        writable_roots = ['rel']\n";
     (match load_in home ~cwd () with
     | Error _ -> true
     | Ok _ -> false)
     &&
     match
       workspace_write_of
         (load_in home ~cwd ~cli:[ "sandbox_mode='workspace-write'" ] ())
     with
     | Some w -> w.Ty.writable_roots = [ home ^ "/rel" ]
     | None -> false);
  check "explicit packaged defaults roots resolve vs its dir"
    (let home = make_tmp () in
     let packaged_dir = make_tmp () in
     let packaged = packaged_dir ^ "/defaults.toml" in
     write_file packaged
       "[sandbox_workspace_write]\nwritable_roots = ['rel']\n";
     match workspace_write_of (load_in home ~packaged ()) with
     | Some w -> w.Ty.writable_roots = [ packaged_dir ^ "/rel" ]
     | None -> false);

  (* ---- override precedence ---- *)
  check "precedence user < profile < project < -c"
    (let home = make_tmp () in
     let proj = make_tmp () in
     Unix.mkdir (proj ^ "/.git") 0o755;
     Unix.mkdir (proj ^ "/.codex") 0o755;
     write_file (home ^ "/config.toml")
       "sandbox_mode = 'read-only'\napproval_policy = 'on-request'\n";
     write_file (home ^ "/work.config.toml")
       "sandbox_mode = 'workspace-write'\n";
     write_file (proj ^ "/.codex/config.toml")
       "sandbox_mode = 'danger-full-access'\n";
     sandbox_of
       (load_in home ~cwd:proj ~profile:"work" ~trust:Ty.Trusted ())
     = Some Ty.Danger_full_access
     && sandbox_of
          (load_in home ~cwd:proj ~profile:"work" ~trust:Ty.Trusted
             ~cli:[ "sandbox_mode='read-only'" ] ())
        = Some Ty.Read_only
     && sandbox_of (load_in home ~profile:"work" ())
        = Some Ty.Workspace_write);
  check "session override beats -c (same SessionFlags layer, later)"
    (let home = make_tmp () in
     sandbox_of
       (load_in home ~cli:[ "sandbox_mode='read-only'" ]
          ~session:[ ("sandbox_mode", T.String "workspace-write") ]
          ())
     = Some Ty.Workspace_write);
  check "last -c wins"
    (let home = make_tmp () in
     sandbox_of
       (load_in home
          ~cli:
            [ "sandbox_mode='read-only'"; "sandbox_mode='workspace-write'" ]
          ())
     = Some Ty.Workspace_write);
  check "-c granular sub-field override merges into table"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml")
       "[approval_policy.granular]\nsandbox_approval = true\n\
        rules = true\nmcp_elicitations = true\n";
     match
       approval_of
         (load_in home
            ~cli:[ "approval_policy.granular.rules=false" ] ())
     with
     | Some (Ty.Granular g) -> g.Ty.sandbox_approval && not g.Ty.rules
     | _ -> false);
  check "-c invalid sandbox_mode errors (no fail-open)"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml")
       "sandbox_mode = 'workspace-write'\n";
     match load_in home ~cli:[ "sandbox_mode='bogus'" ] () with
     | Error _ -> true
     | Ok _ -> false);
  check "-c workspace_write sub-fields merge over user table"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml")
       "[sandbox_workspace_write]\nnetwork_access = false\n\
        exclude_slash_tmp = true\n";
     match
       workspace_write_of
         (load_in home
            ~cli:[ "sandbox_workspace_write.network_access=true" ] ())
     with
     | Some w -> w.Ty.network_access && w.Ty.exclude_slash_tmp
     | None -> false);

  (* ---- permissions profile resolution ---- *)
  check "resolve_profile keeps selected extends, drops parent desc"
    (match
       Perm.resolve_profile
         [
           ( "base",
             parse
               "description = 'Base'\n[network]\nenabled = false\n" );
           ( "child",
             parse "extends = 'base'\n[network]\nenabled = true\n" );
         ]
         "child" (fun _ -> None)
     with
    | Ok profile ->
        profile.Perm.extends = Some "base"
        && profile.Perm.description = None
        && T.get_path [ "network"; "enabled" ] profile.Perm.raw
           = Some (T.Boolean true)
    | Error _ -> false);
  check "resolve_profile domains normalize on merge"
    (match
       Perm.resolve_profile
         [
           ( "base",
             parse
               "[network.domains]\n'SHARED.EXAMPLE.COM.' = 'deny'\n\
                'base.example.com' = 'allow'\n" );
           ( "child",
             parse
               "extends = 'base'\n[network.domains]\n\
                'shared.example.com' = 'allow'\n" );
         ]
         "child" (fun _ -> None)
     with
    | Ok profile ->
        T.get_path
          [ "network"; "domains"; "shared.example.com" ]
          profile.Perm.raw
        = Some (T.String "allow")
        && T.get_path
             [ "network"; "domains"; "SHARED.EXAMPLE.COM." ]
             profile.Perm.raw
           = None
        && T.get_path
             [ "network"; "domains"; "base.example.com" ]
             profile.Perm.raw
           = Some (T.String "allow")
    | Error _ -> false);
  check "resolve_profile undefined parent wording"
    (match
       Perm.resolve_profile
         [ ("child", parse "extends = 'base'\n") ]
         "child" (fun _ -> None)
     with
    | Error e ->
        Perm.resolution_error_to_string e
        = "permissions profile `child` extends undefined profile `base`"
    | Ok _ -> false);
  check "resolve_profile builtin parent wording"
    (match
       Perm.resolve_profile
         [ ("child", parse "extends = ':danger-full-access'\n") ]
         "child" (fun _ -> None)
     with
    | Error e ->
        Perm.resolution_error_to_string e
        = "permissions profile `child` cannot extend unsupported \
           built-in profile `:danger-full-access`"
    | Ok _ -> false);
  check "default_permissions undefined profile rejected at load"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml") "default_permissions = 'nope'\n";
     match load_in home () with Error _ -> true | Ok _ -> false);
  check "extends danger-full-access rejected at load"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml")
       "default_permissions = 'dev'\n[permissions.dev]\n\
        extends = ':danger-full-access'\n";
     match load_in home () with Error _ -> true | Ok _ -> false);
  check "extends workspace builtin accepted at load"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml")
       "default_permissions = 'dev'\n[permissions.dev]\n\
        extends = ':workspace'\n";
     match load_in home () with Ok _ -> true | Error _ -> false);
  check "default_permissions builtin accepted at load"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml")
       "default_permissions = ':workspace'\n";
     match load_in home () with Ok _ -> true | Error _ -> false);

  (* ---- exec-policy config folders ---- *)
  check "exec_policy_folders enabled layers low-to-high"
    (let home = make_tmp () in
     let proj = make_tmp () in
     Unix.mkdir (proj ^ "/.git") 0o755;
     Unix.mkdir (proj ^ "/.codex") 0o755;
     write_file (proj ^ "/.codex/config.toml") "";
     match load_in home ~cwd:proj ~trust:Ty.Trusted () with
     | Ok loaded ->
         (* system layer (file under home in this fixture) then
            user, then project: low-to-high *)
         L.exec_policy_folders loaded
         = [ home; home; proj ^ "/.codex" ]
     | Error _ -> false);
  check "exec_policy_folders skips untrusted project"
    (let home = make_tmp () in
     let proj = make_tmp () in
     Unix.mkdir (proj ^ "/.git") 0o755;
     Unix.mkdir (proj ^ "/.codex") 0o755;
     write_file (proj ^ "/.codex/config.toml") "";
     match load_in home ~cwd:proj () with
     | Ok loaded -> L.exec_policy_folders loaded = [ home; home ]
     | Error _ -> false);
  check "exec_policy_folders --ignore-rules skips user/project"
    (let home = make_tmp () in
     let proj = make_tmp () in
     Unix.mkdir (proj ^ "/.git") 0o755;
     Unix.mkdir (proj ^ "/.codex") 0o755;
     write_file (proj ^ "/.codex/config.toml") "";
     match
       load_in home ~cwd:proj ~trust:Ty.Trusted ~ignore_rules:true ()
     with
     | Ok loaded ->
         (* only the system folder survives --ignore-rules *)
         L.exec_policy_folders loaded = [ home ]
     | Error _ -> false);
  check "config_folder mapping"
    (LS.config_folder
       (LS.make_layer LS.Session_flags (T.Table []))
     = None
     && LS.config_folder
          (LS.make_layer
             (LS.System { file = "/etc/codex/config.toml" })
             (T.Table []))
        = Some "/etc/codex"
     && LS.config_folder
          (LS.make_layer
             (LS.Legacy_managed_config_toml_from_file
                { file = "/etc/codex/managed_config.toml" })
             (T.Table []))
        = None);

  Printf.printf "%d checks, %d failures\n%!" !checks !failures;
  if !failures > 0 then exit 1
