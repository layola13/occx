open Occx_lib

let failures = ref 0

let check name cond =
  if cond then Printf.printf "ok - %s\n" name
  else begin
    Printf.printf "FAIL - %s\n" name;
    incr failures
  end

let () =
  (* Command surface: 28 enum entries on Linux (24 visible incl.
     no [app], 4 hidden), exec alias e. *)
  check "command count" (List.length Codex_cli.commands = 28);
  check "visible count"
    (List.length (List.filter (fun c -> not c.Codex_cli.hidden)
                    Codex_cli.commands)
     = 24);
  check "hidden count"
    (List.length (List.filter (fun c -> c.Codex_cli.hidden)
                    Codex_cli.commands)
     = 4);
  check "exec alias"
    (match Codex_cli.find_command "e" with
     | Some c -> c.Codex_cli.name = "exec"
     | None -> false);
  check "no apply/cloud top-level"
    (Codex_cli.find_command "apply" = None
     && Codex_cli.find_command "cloud" = None);
  check "help hides hidden commands"
    (let h = Codex_cli.help_text in
     let contains sub =
       let n = String.length h and m = String.length sub in
       let rec go i = i + m <= n && (String.sub h i m = sub || go (i + 1)) in
       go 0
     in
     contains "exec" && not (contains "tcp-tunnel")
     && contains "codex [OPTIONS] [PROMPT]");
  check "parse version" (Codex_cli.parse [ "--version" ] = Codex_cli.Version);
  check "parse unknown"
    (Codex_cli.parse [ "frobnicate" ] = Codex_cli.Unknown_command "frobnicate");
  (* CODEX_HOME resolution, upstream wording. *)
  let probe_missing =
    {
      Codex_home.metadata = (fun _ -> `Missing);
      canonicalize = (fun p -> Ok p);
    }
  in
  check "codex_home missing is fatal"
    (Codex_home.resolve ~probe:probe_missing ~home_dir:(Some "/home/u")
       ~codex_home_env:(Some "/nope")
     = Error "CODEX_HOME points to \"/nope\", but that path does not exist");
  let probe_file =
    { Codex_home.metadata = (fun _ -> `File); canonicalize = (fun p -> Ok p) }
  in
  check "codex_home file is fatal"
    (Codex_home.resolve ~probe:probe_file ~home_dir:(Some "/home/u")
       ~codex_home_env:(Some "/etc/hosts")
     = Error
         "CODEX_HOME points to \"/etc/hosts\", but that path is not a \
          directory");
  let probe_dir =
    {
      Codex_home.metadata = (fun _ -> `Dir);
      canonicalize = (fun _ -> Ok "/canonical/.codex");
    }
  in
  check "codex_home dir canonicalized"
    (Codex_home.resolve ~probe:probe_dir ~home_dir:(Some "/home/u")
       ~codex_home_env:(Some "rel/.codex")
     = Ok "/canonical/.codex");
  check "codex_home default"
    (Codex_home.resolve ~probe:probe_missing ~home_dir:(Some "/home/u")
       ~codex_home_env:None
     = Ok "/home/u/.codex");
  check "codex_home empty env is default"
    (Codex_home.resolve ~probe:probe_missing ~home_dir:(Some "/home/u")
       ~codex_home_env:(Some "")
     = Ok "/home/u/.codex");
  check "no home directory"
    (Codex_home.resolve ~probe:probe_missing ~home_dir:None
       ~codex_home_env:None
     = Error "Could not find home directory");

  (* Negative probes (lion severity 2026-12-25): AcceptForSession
     is exact-key only; amendment persists prefix_rule; no ask
     channel rejects without touching /dev/tty. *)
  let module P = Codex_permission in
  let module Cfg = Codex_integration.Config_types in
  let asks = ref 0 in
  let ask_for_session ~cmd:_ ~prefix:_ =
    incr asks;
    P.For_session
  in
  let gate session ~cmd ~prefix =
    P.gate ~ask:ask_for_session session ~approval:Cfg.Unless_trusted
      ~cmd ~cwd:"/work" ~tty:false ~sandbox_permissions:"use_default"
      ~additional_permissions:"" ~escalated:false ~prefix
  in
  let session = P.create_session () in
  check "probe session approve git status"
    (gate session ~cmd:"git status" ~prefix:[ "git" ] = Ok ()
     && !asks = 1);
  check "probe session exact repeat skips ask"
    (gate session ~cmd:"git status" ~prefix:[ "git" ] = Ok ()
     && !asks = 1);
  check "negative probe git push asks again"
    (gate session ~cmd:"git push" ~prefix:[ "git" ] = Ok ()
     && !asks = 2);
  check "probe session approve rm a"
    (gate session ~cmd:"rm a" ~prefix:[ "rm" ] = Ok () && !asks = 3);
  check "negative probe rm b asks again"
    (gate session ~cmd:"rm b" ~prefix:[ "rm" ] = Ok () && !asks = 4);
  (* Cross-turn: the same session object reused on a later turn
     skips the exact command; a cwd change re-asks. *)
  check "probe cross-turn exact repeat skips ask"
    (gate session ~cmd:"git status" ~prefix:[ "git" ] = Ok ()
     && !asks = 4);
  check "negative probe cwd change asks again"
    (P.gate ~ask:ask_for_session session
       ~approval:Cfg.Unless_trusted ~cmd:"git status" ~cwd:"/other"
       ~tty:false ~sandbox_permissions:"use_default"
       ~additional_permissions:"" ~escalated:false ~prefix:[ "git" ]
     = Ok ()
     && !asks = 5);
  check "negative probe no ask channel rejects"
    (match
       P.gate (P.create_session ()) ~approval:Cfg.Unless_trusted
         ~cmd:"git status" ~cwd:"/work" ~tty:false
         ~sandbox_permissions:"use_default" ~additional_permissions:""
         ~escalated:false ~prefix:[ "git" ]
     with
     | Error _ -> true
     | Ok () -> false);
  let home = Filename.temp_file "occx-amend-home" "" in
  Sys.remove home;
  Unix.mkdir home 0o755;
  let amend_session = P.create_session ~codex_home:home () in
  check "probe amendment approves"
    (P.gate
       ~ask:(fun ~cmd:_ ~prefix:_ -> P.Amendment [])
       amend_session ~approval:Cfg.Unless_trusted ~cmd:"git status"
       ~cwd:"/work" ~tty:false ~sandbox_permissions:"use_default"
       ~additional_permissions:"" ~escalated:false ~prefix:[ "git" ]
     = Ok ());
  check "probe amendment persisted default.rules"
    (let path = Filename.concat (Filename.concat home "rules") "default.rules" in
     Sys.file_exists path
     &&
     let ic = open_in path in
     let text = really_input_string ic (in_channel_length ic) in
     close_in ic;
     String.length text > 0
     && (let needle = "prefix_rule" in
         let rec find i =
           i + String.length needle <= String.length text
           && (String.sub text i (String.length needle) = needle
               || find (i + 1))
         in
         find 0));
  check "probe amendment prefix skips ask for git push"
    (P.gate
       ~ask:(fun ~cmd:_ ~prefix:_ -> P.Reject)
       amend_session ~approval:Cfg.Unless_trusted ~cmd:"git push"
       ~cwd:"/work" ~tty:false ~sandbox_permissions:"use_default"
       ~additional_permissions:"" ~escalated:false ~prefix:[ "git" ]
     = Ok ());
  (* Sandbox approval channel scan: decline blocks the command
     but not the turn; cancel aborts the turn (later gated
     actions refuse until begin_turn); a client-returned
     amendment prefix is what persists. *)
  let decline_session = P.create_session () in
  check "negative probe decline blocks command"
    (match
       P.gate
         ~ask:(fun ~cmd:_ ~prefix:_ -> P.Reject)
         decline_session ~approval:Cfg.Unless_trusted
         ~cmd:"rm x" ~cwd:"/work" ~tty:false
         ~sandbox_permissions:"use_default" ~additional_permissions:""
         ~escalated:false ~prefix:[ "rm" ]
     with
     | Error msg -> msg = P.denied_feedback
     | Ok () -> false);
  check "probe decline does not poison later ask"
    (P.gate
       ~ask:(fun ~cmd:_ ~prefix:_ -> P.Once)
       decline_session ~approval:Cfg.Unless_trusted ~cmd:"rm x"
       ~cwd:"/work" ~tty:false ~sandbox_permissions:"use_default"
       ~additional_permissions:"" ~escalated:false ~prefix:[ "rm" ]
     = Ok ());
  let abort_session = P.create_session () in
  check "negative probe cancel aborts"
    (match
       P.gate
         ~ask:(fun ~cmd:_ ~prefix:_ -> P.Abort)
         abort_session ~approval:Cfg.Unless_trusted ~cmd:"rm x"
         ~cwd:"/work" ~tty:false ~sandbox_permissions:"use_default"
         ~additional_permissions:"" ~escalated:false ~prefix:[ "rm" ]
     with
     | Error msg -> msg = P.abort_feedback
     | Ok () -> false);
  check "negative probe aborted turn refuses later command"
    (match
       P.gate
         ~ask:(fun ~cmd:_ ~prefix:_ -> P.Once)
         abort_session ~approval:Cfg.Never ~cmd:"ls" ~cwd:"/work"
         ~tty:false ~sandbox_permissions:"use_default"
         ~additional_permissions:"" ~escalated:false ~prefix:[ "ls" ]
     with
     | Error _ -> true
     | Ok () -> false);
  P.begin_turn abort_session;
  check "probe next turn after abort runs again"
    (P.gate
       ~ask:(fun ~cmd:_ ~prefix:_ -> P.Once)
       abort_session ~approval:Cfg.Unless_trusted ~cmd:"ls"
       ~cwd:"/work" ~tty:false ~sandbox_permissions:"use_default"
       ~additional_permissions:"" ~escalated:false ~prefix:[ "ls" ]
     = Ok ());
  let client_amend_session = P.create_session () in
  check "probe client amendment approves"
    (P.gate
       ~ask:(fun ~cmd:_ ~prefix:_ -> P.Amendment [ "cargo"; "test" ])
       client_amend_session ~approval:Cfg.Unless_trusted
       ~cmd:"cargo test --lib" ~cwd:"/work" ~tty:false
       ~sandbox_permissions:"use_default" ~additional_permissions:""
       ~escalated:false ~prefix:[ "cargo" ]
     = Ok ());
  check "probe client amendment prefix, not proposed, skips ask"
    (P.gate
       ~ask:(fun ~cmd:_ ~prefix:_ -> P.Reject)
       client_amend_session ~approval:Cfg.Unless_trusted
       ~cmd:"cargo test --doc" ~cwd:"/work" ~tty:false
       ~sandbox_permissions:"use_default" ~additional_permissions:""
       ~escalated:false ~prefix:[ "cargo" ]
     = Ok ()
     && (match
           P.gate
             ~ask:(fun ~cmd:_ ~prefix:_ -> P.Reject)
             client_amend_session ~approval:Cfg.Unless_trusted
             ~cmd:"cargo build" ~cwd:"/work" ~tty:false
             ~sandbox_permissions:"use_default"
             ~additional_permissions:"" ~escalated:false
             ~prefix:[ "cargo" ]
         with
         | Error _ -> true
         | Ok () -> false));
  (* experimental_bearer_token wiring (cxu-relay catch):
     config-only token must reach the live Authorization
     header; env_key wins over it; a set-but-missing env_key
     errors instead of falling through (auth.rs
     bearer_auth_for_provider). *)
  let module Toml = Codex_config.Codex_toml in
  let module CfgT = Codex_config.Codex_config_toml_types in
  let resolve toml =
    match Toml.parse toml with
    | Error _ -> Error "toml parse"
    | Ok root -> (
        match CfgT.decode root with
        | Error _ -> Error "config decode"
        | Ok config ->
            Codex_turn.resolve_provider ~codex_home:"/tmp" config)
  in
  let auth_of toml =
    match resolve toml with
    | Ok target ->
        List.assoc_opt "authorization" target.Codex_turn.headers
    | Error _ -> None
  in
  let provider_toml extra =
    "model_provider = \"relay\"\n[model_providers.relay]\nname = \
     \"relay\"\nbase_url = \"http://127.0.0.1:9/v1\"\n" ^ extra
  in
  check "probe experimental_bearer_token reaches authorization"
    (auth_of
       (provider_toml "experimental_bearer_token = \"cfg-token\"\n")
     = Some "Bearer cfg-token");
  Unix.putenv "OCCX_PROBE_ENV_KEY" "env-token";
  check "probe env_key wins over experimental_bearer_token"
    (auth_of
       (provider_toml
          "env_key = \"OCCX_PROBE_ENV_KEY\"\n\
           experimental_bearer_token = \"cfg-token\"\n")
     = Some "Bearer env-token");
  check "negative probe missing env_key errors, no fallthrough"
    (match
       resolve
         (provider_toml
            "env_key = \"OCCX_PROBE_MISSING_KEY\"\n\
             experimental_bearer_token = \"cfg-token\"\n")
     with
     | Error _ -> true
     | Ok _ -> false);
  if !failures > 0 then exit 1
