(* Protocol round 54: sandbox full-logic scan, protocol
   line. Adversarial negative probes over the sandbox
   policy type surface (protocol.rs SandboxPolicy /
   WritableRoot / AskForApproval, permissions.rs
   FileSystemSandboxPolicy raw seam, models.rs
   PermissionProfile / AdditionalPermissionProfile,
   app-server v2 SandboxPolicy), continuing rounds 48-53.
   Each probe is an input that necessarily violates an
   upstream serde / AbsolutePathBuf / Path-component
   constraint and asserts interception, never a fail-open
   default: a relative writable root must not become a
   grant, a duplicated known field must not let the first
   spelling win, a malformed entries/depth must not drop
   deny entries or unbound the glob scan, and a
   "./" or "//" spelling must not slip past a protected
   subpath. Controls pin the upstream leniencies that do
   exist (unknown fields ignored, unknown special-path
   tokens representable, on-failure / none aliases, ".."
   staying a Path component) so strictness does not
   overshoot into rejecting valid wire.
   ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Cfg = Codex_config_types
module Models = Codex_models
module Approvals = Codex_approvals
module Policy = Codex_permissions_policy_queries
module Enforcement = Codex_permissions_enforcement
module Turn = Codex_protocol_turn_permission_event_surface
module V2 = Codex_app_server_v2_exec_policy_mcp_codecs

let obj fields = J.Object fields
let is_error = function Error _ -> true | Ok _ -> false
let is_error_safe f = try is_error (f ()) with _ -> false

let workspace_write roots =
  obj
    [ ("type", J.String "workspace-write");
      ("writable_roots", J.Array (List.map (fun r -> J.String r) roots)) ]

let cfg_root =
  { Cfg.root = "/work";
    read_only_subpaths = [ "/work/.git" ];
    protected_entries = [ "/work/keep" ];
    protected_metadata_names = [ ".git"; ".codex" ] }

let policy_root =
  { Enforcement.wr_root = "/work";
    wr_read_only_subpaths = [ "/work/.git" ];
    wr_protected_entries = [ "/work/keep" ];
    wr_protected_metadata_names = [ ".git"; ".codex" ] }

let checks =
  [
    (* SandboxPolicy writable_roots are AbsolutePathBuf *)
    ( "sandbox policy rejects relative writable root",
      is_error (Cfg.sandbox_policy_of_json (workspace_write [ "work" ]))
      && is_error
           (Cfg.sandbox_policy_of_json (workspace_write [ "../etc" ]))
      && is_error (Cfg.sandbox_policy_of_json (workspace_write [ "" ])) );
    ( "sandbox policy rejects home-relative writable root",
      is_error (Cfg.sandbox_policy_of_json (workspace_write [ "~/code" ]))
      && is_error (Cfg.sandbox_policy_of_json (workspace_write [ "~" ])) );
    ( "sandbox policy normalizes absolute writable root",
      match
        Cfg.sandbox_policy_of_json
          (workspace_write [ "/work/./sub/../other//" ])
      with
      | Ok (Cfg.Workspace_write { writable_roots; _ }) ->
          writable_roots = [ "/work/other" ]
      | _ -> false );
    ( "sandbox policy rejects duplicate type field",
      is_error
        (Cfg.sandbox_policy_of_json
           (obj
              [ ("type", J.String "read-only");
                ("type", J.String "danger-full-access") ])) );
    ( "sandbox policy rejects duplicate writable roots field",
      is_error
        (Cfg.sandbox_policy_of_json
           (obj
              [ ("type", J.String "workspace-write");
                ("writable_roots", J.Array [ J.String "/work" ]);
                ("writable_roots", J.Array [ J.String "/" ]) ])) );
    ( "sandbox policy ignores unknown fields control",
      not
        (is_error
           (Cfg.sandbox_policy_of_json
              (obj
                 [ ("type", J.String "read-only");
                   ("future_field", J.Number "1");
                   ("future_field", J.Number "2") ]))) );
    (* AskForApproval granular duplicate flags *)
    ( "granular rejects duplicate sandbox approval flag",
      is_error
        (Cfg.ask_for_approval_of_json
           (obj
              [ ( "granular",
                  obj
                    [ ("sandbox_approval", J.Bool false);
                      ("sandbox_approval", J.Bool true);
                      ("rules", J.Bool true);
                      ("mcp_elicitations", J.Bool true) ] ) ])) );
    ( "ask for approval aliases control",
      Cfg.ask_for_approval_of_json (J.String "on-failure")
      = Ok Cfg.On_request
      && Cfg.ask_for_approval_of_json (J.String "untrusted")
         = Ok Cfg.Unless_trusted );
    (* WritableRoot protected clauses, component spellings *)
    ( "config writable root rejects dot-segment protected path",
      not (Cfg.writable_root_is_path_writable cfg_root "/work/./.git/config")
      && not
           (Cfg.writable_root_is_path_writable cfg_root "/work//.git/config")
      && not (Cfg.writable_root_is_path_writable cfg_root "/work/.codex/x") );
    ( "policy writable root rejects dot-segment protected path",
      not
        (Policy.writable_root_is_path_writable policy_root
           "/work/./.git/config")
      && not
           (Policy.writable_root_is_path_writable policy_root
              "/work//.git/config") );
    ( "writable root rejects dot-segment protected entry",
      not (Cfg.writable_root_is_path_writable cfg_root "/work/./keep")
      && not (Policy.writable_root_is_path_writable policy_root "/work//keep") );
    ( "writable root trailing slash root control",
      Cfg.writable_root_is_path_writable
        { cfg_root with Cfg.root = "/work/" } "/work/file"
      && not
           (Cfg.writable_root_is_path_writable
              { cfg_root with Cfg.root = "/work/" } "/work/.git/config") );
    ( "writable root parent component stays literal control",
      (* Rust Path keeps ".." as a component: upstream
         is_path_writable does not absolutize, callers do *)
      Cfg.writable_root_is_path_writable cfg_root "/work/sub/../.git/config"
      && Cfg.writable_root_is_path_writable cfg_root "/work/src/main.ml"
      && not (Cfg.writable_root_is_path_writable cfg_root "/work2/file") );
    (* PermissionProfile / additional profile strictness *)
    ( "permission profile rejects duplicate type field",
      is_error
        (Models.permission_profile_of_json
           (obj
              [ ("type", J.String "disabled");
                ("type", J.String "external");
                ("network", J.String "enabled") ])) );
    ( "permission profile rejects duplicate network field",
      is_error
        (Models.permission_profile_of_json
           (obj
              [ ("type", J.String "external");
                ("network", J.String "restricted");
                ("network", J.String "enabled") ])) );
    ( "additional profile rejects non-object shape",
      is_error (Models.additional_profile_of_json (J.String "all"))
      && is_error (Models.additional_profile_of_json (J.Array []))
      && is_error (Models.fsp_of_json (J.String "/work")) );
    ( "additional profile rejects duplicate enabled flag",
      is_error
        (Models.additional_profile_of_json
           (obj
              [ ( "network",
                  obj
                    [ ("enabled", J.Bool false);
                      ("enabled", J.Bool true) ] ) ])) );
    ( "legacy roots reject relative read write roots",
      is_error
        (Models.fsp_of_json
           (obj [ ("write", J.Array [ J.String "relative" ]) ]))
      && is_error
           (Models.fsp_of_json
              (obj [ ("read", J.Array [ J.String "~/code" ]) ])) );
    ( "legacy roots normalize absolute roots control",
      match
        Models.fsp_of_json
          (obj [ ("write", J.Array [ J.String "/work/./sub/.." ]) ])
      with
      | Ok p ->
          List.map
            (fun e -> e.Models.entry_path)
            p.Models.fsp_entries
          = [ Models.Fs_path "/work" ]
      | Error _ -> false );
    (* filesystem entry path conversion *)
    ( "fs entry rejects relative path grant",
      is_error
        (Models.fs_entry_of_json
           (obj
              [ ( "path",
                  obj
                    [ ("type", J.String "path");
                      ("path", J.String "relative/dir") ] );
                ("access", J.String "write") ])) );
    ( "fs entry admits absolute and uri path control",
      not
        (is_error
           (Models.fs_entry_of_json
              (obj
                 [ ( "path",
                     obj
                       [ ("type", J.String "path");
                         ("path", J.String "/work") ] );
                   ("access", J.String "write") ])))
      && not
           (is_error
              (Models.fs_entry_of_json
                 (obj
                    [ ( "path",
                        obj
                          [ ("type", J.String "path");
                            ("path", J.String "file:///work") ] );
                      ("access", J.String "read") ]))) );
    ( "fs entry rejects duplicate access field",
      is_error
        (Models.fs_entry_of_json
           (obj
              [ ( "path",
                  obj
                    [ ("type", J.String "path");
                      ("path", J.String "/work") ] );
                ("access", J.String "read");
                ("access", J.String "write") ])) );
    ( "inherited metadata rejects relative source",
      is_error
        (Models.special_path_of_json
           (obj
              [ ("kind", J.String "inherited_metadata");
                ("source", J.String "work/.git") ])) );
    ( "special path unknown token representable control",
      match
        Models.special_path_of_json
          (obj [ ("kind", J.String ":future_token") ])
      with
      | Ok (Models.Special_unknown { path; _ }) -> path = ":future_token"
      | _ -> false );
    (* raw filesystem policy seam *)
    ( "raw fs policy rejects non-array entries",
      is_error
        (Turn.raw_file_system_sandbox_policy_of_json
           (obj
              [ ("kind", J.String "restricted");
                ("entries", J.String "/work/secret") ])) );
    ( "raw fs policy rejects wrong-typed glob depth",
      is_error
        (Turn.raw_file_system_sandbox_policy_of_json
           (obj
              [ ("kind", J.String "restricted");
                ("entries", J.Array []);
                ("glob_scan_max_depth", J.String "3") ]))
      && is_error
           (Turn.raw_file_system_sandbox_policy_of_json
              (obj
                 [ ("kind", J.String "restricted");
                   ("glob_scan_max_depth", J.Number "-1") ])) );
    ( "raw fs entry rejects wrong-typed missing behavior",
      is_error
        (Turn.raw_file_system_sandbox_entry_of_json
           (obj
              [ ( "path",
                  obj
                    [ ("type", J.String "path");
                      ("path", J.String "/work") ] );
                ("access", J.String "deny");
                ("missing_path_behavior", J.Number "1") ])) );
    ( "raw fs policy rejects duplicate kind field",
      is_error
        (Turn.raw_file_system_sandbox_policy_of_json
           (obj
              [ ("kind", J.String "restricted");
                ("kind", J.String "unrestricted") ])) );
    (* approval wire duplicates *)
    ( "network amendment rejects duplicate action field",
      is_error
        (Approvals.network_policy_amendment_of_json
           (obj
              [ ("host", J.String "example.com");
                ("action", J.String "deny");
                ("action", J.String "allow") ])) );
    ( "exec approval rejects duplicate command field",
      is_error_safe (fun () ->
          Approvals.exec_approval_request_of_json
            (obj
               [ ("call_id", J.String "c-1");
                 ("started_at_ms", J.Number "1");
                 ("command", J.Array [ J.String "ls" ]);
                 ("command", J.Array [ J.String "rm" ]);
                 ("cwd", J.String "/work");
                 ("parsed_cmd", J.Array []) ])) );
    (* app-server v2 sandbox policy duplicates *)
    ( "v2 sandbox policy rejects duplicate type field",
      is_error
        (V2.sandbox_policy_of_json
           (obj
              [ ("type", J.String "readOnly");
                ("type", J.String "dangerFullAccess") ])) );
    ( "v2 sandbox policy rejects duplicate writable roots",
      is_error
        (V2.sandbox_policy_of_json
           (obj
              [ ("type", J.String "workspaceWrite");
                ("writableRoots", J.Array [ J.String "/work" ]);
                ("writableRoots", J.Array [ J.String "/" ]) ])) );
  ]

let check_count = List.length checks
