(* Sandbox unit-test fifteenth round: windows-sandbox-rs
   residual clusters.  Machine recount first: windows-sandbox-rs
   49 tests absent by name in sandbox code (round-14 registry;
   ipc-framed 3, runner-client 5, helper-materialization 11,
   identity 4, logging 1, setup-provisioning 11, firewall 6,
   spawn-prep 8).  This round pins 46 of those 49 by name (38 here, 8 in
   codex_sandbox_unit_test_spawn_prep_semantics),
   semantic 1:1, real-run on this Linux VM.  lion four-class:
   A pure-semantic (framed IPC JSON + length-prefix framing,
   runner logon/refreshable/retry decisions, helper bin dir /
   materialized name / version suffix, desired offline proxy
   settings, blocked loopback ranges, local-policy modify
   validation, provisioning payload defaults/modes/otel,
   profile access, network-block gate); B mockable IO (real
   temp dirs/files for helper copy/materialization and source
   lookup incl. a symlink standing in for the installer bin
   junction, sandbox-users removal, cap-SID files, spawn-prep
   env rewrite with denybin stubs under a temp home, legacy
   capability roots; an in-memory DACL model for the
   write-root ACE refresh arms, explicit vs inherited scope
   preserved); C platform-blocked residual 3 absent by name
   (two firewall-COM acceptance tests and the setup-log
   sharing-violation test; pure subsets not fake-converted,
   skip counted here and in COVERAGE.md), plus sandboxing
   launch windows tilde 1; D implementation-detail: none
   pinned.  Production bodies run:
   Codex_live_platform_executable_semantics (helper bin dir,
   materialized name, version/dev suffix, bundled-exe lookup,
   refreshable-error and retry decisions, local-policy
   validation), Codex_proxy_windows_residual (blocked
   loopback ranges/remote ports), Codex_windows_identity_
   setup_semantics (marker, offline settings, mismatch
   reason, sandbox-users path, profile-root resolution,
   sensitive-root filter), Codex_permission_profile (profile
   constructors and tagged serde), and the round-13
   allow/resolved/cap bodies.  The framed-IPC, runner-retry,
   helper-copy, identity-desired-settings, provisioning
   payload/profile-access/ACL-refresh and spawn-prep bodies
   are transcribed here from ipc_framed.rs / framed_io.rs /
   runner_client.rs / helper_materialization.rs (+copy.rs) /
   identity.rs / setup_provisioning.rs / acl.rs /
   spawn_prep.rs / env.rs (no prior occx body existed under
   those names).  Host boundaries injected only where
   upstream reads the host: home_dir for the denybin base,
   USERPROFILE for profile-root resolution, process PATH/
   PATHEXT inheritance, separator spelling for real-filesystem
   paths.  Production deviations fixed, fail-closed first:
   (1) blocked_loopback_tcp_ranges returned the proxy ports
   themselves instead of their complement (fail-open);
   (2) permission-profile special-path serde emitted the
   config token string instead of the kind-tagged object.
   platform_verified = false.  Hook-trust marker probe
   resident round 5; no hook execution added here.
   ococ: no windows sandbox. *)

let platform_verified = false
let pinned_count = 38
let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ("windows-sandbox-rs tests absent by name", 3,
     "blocked-platform");
    ("hook engine wiring to trust gate (main and sub paths)", 1,
     "registered-residual");
    ("sandbox -P profile wiring", 1, "registered-residual");
    ("approved-hosts decider/remote transport", 1,
     "registered-residual") ]

module A = Codex_sandbox_unit_test_windows_allow_resolved_semantics
module E = Codex_live_platform_executable_semantics
module J = Codex_linux_sandbox
module P = Codex_permission_profile
module PW = Codex_proxy_windows_residual
module W = Codex_windows_identity_setup_semantics

(* ---- small helpers ---- *)

let join a b = if a = "/" then "/" ^ b else a ^ "/" ^ b
let exists path = Sys.file_exists path
let is_dir path = try Sys.is_directory path with _ -> false
let is_file path = exists path && not (is_dir path)
let canonical path = try Unix.realpath path with _ -> path

(* Windows separator spelling -> host spelling for real FS. *)
let host_path path =
  String.map (fun c -> if c = '\\' then '/' else c) path

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let counter = ref 0

let tempdir () =
  incr counter;
  let dir =
    Printf.sprintf "%s/occx-ut15-%d-%d" (Filename.get_temp_dir_name ())
      (Unix.getpid ()) !counter
  in
  Unix.mkdir dir 0o755;
  dir

let rec mkdir_p path =
  if path <> "" && path <> "/" && not (exists path) then begin
    mkdir_p (Filename.dirname path);
    try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
  end

let write_file path contents =
  mkdir_p (Filename.dirname path);
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let buf = Buffer.create 256 in
  (try
     while true do
       Buffer.add_channel buf ic 256
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

(* ---- JSON writer over Codex_linux_sandbox.json ---- *)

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
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let rec json_to_string = function
  | J.JNull -> "null"
  | J.JBool b -> if b then "true" else "false"
  | J.JNumber n -> n
  | J.JString s -> "\"" ^ json_escape s ^ "\""
  | J.JArray items ->
      "[" ^ String.concat "," (List.map json_to_string items) ^ "]"
  | J.JObject fields ->
      "{"
      ^ String.concat ","
          (List.map
             (fun (k, v) ->
               "\"" ^ json_escape k ^ "\":" ^ json_to_string v)
             fields)
      ^ "}"

let json_field obj key =
  match obj with J.JObject fields -> List.assoc_opt key fields | _ -> None

let json_string_field obj key =
  match json_field obj key with Some (J.JString s) -> Some s | _ -> None

let json_int_field obj key =
  match json_field obj key with
  | Some (J.JNumber n) -> int_of_string_opt n
  | _ -> None

let json_bool_field obj key =
  match json_field obj key with Some (J.JBool b) -> Some b | _ -> None

let json_string_list_field obj key =
  match json_field obj key with
  | Some (J.JArray items) ->
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | J.JString s :: rest -> go (s :: acc) rest
        | _ -> None
      in
      go [] items
  | _ -> None

(* ---- base64 STANDARD (ipc_framed encode_bytes/decode_bytes) ---- *)

let b64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let encode_bytes data =
  let n = String.length data in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let byte i = if i < n then Char.code data.[i] else 0 in
  let rec go i =
    if i < n then begin
      let a = byte i and b = byte (i + 1) and c = byte (i + 2) in
      Buffer.add_char buf b64_alphabet.[a lsr 2];
      Buffer.add_char buf b64_alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then
           b64_alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < n then b64_alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let decode_bytes data =
  let value c =
    match String.index_opt b64_alphabet c with
    | Some v -> Some v
    | None -> None
  in
  let n = String.length data in
  if n mod 4 <> 0 then Error "invalid base64 length"
  else
    let buf = Buffer.create (n / 4 * 3) in
    let rec go i =
      if i >= n then Ok (Buffer.contents buf)
      else
        let quad = String.sub data i 4 in
        let pad =
          if quad.[3] = '=' then if quad.[2] = '=' then 2 else 1 else 0
        in
        match
          ( value quad.[0], value quad.[1],
            (if pad = 2 then Some 0 else value quad.[2]),
            (if pad >= 1 then Some 0 else value quad.[3]) )
        with
        | Some a, Some b, Some c, Some d ->
            Buffer.add_char buf
              (Char.chr ((a lsl 2) lor (b lsr 4)));
            if pad < 2 then
              Buffer.add_char buf
                (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
            if pad < 1 then
              Buffer.add_char buf
                (Char.chr (((c land 3) lsl 6) lor d));
            go (i + 4)
        | _ -> Error "invalid base64"
    in
    go 0

(* ---- elevated/ipc_framed.rs + framed_io.rs transcription ---- *)

let ipc_protocol_version = 6
let max_frame_len = 8 * 1024 * 1024

type output_stream = Stdout | Stderr

type error_stage = Read_spawn_request | Spawn_child | Write_spawn_ready

let error_stage_spelling = function
  | Read_spawn_request -> "read_spawn_request"
  | Spawn_child -> "spawn_child"
  | Write_spawn_ready -> "write_spawn_ready"

let error_stage_debug = function
  | Read_spawn_request -> "ReadSpawnRequest"
  | Spawn_child -> "SpawnChild"
  | Write_spawn_ready -> "WriteSpawnReady"

type spawn_request = {
  command : string list;
  cwd : string;
  env : (string * string) list;
  permission_profile : P.permission_profile;
  workspace_roots : string list;
  codex_home : string;
  real_codex_home : string;
  cap_sids : string list;
  network_proxy_restricting_sid : string option;
  timeout_ms : int option;
  tty : bool;
  stdin_open : bool;
  private_desktop_name : string option;
}

type error_payload = {
  error_message : string;
  error_stage : error_stage;
  windows_error_code : int option;
}

type ipc_message =
  | Spawn_request of spawn_request
  | Spawn_ready of int
  | Output of { data_b64 : string; stream : output_stream }
  | Stdin of string
  | Close_stdin
  | Resize of { rows : int; cols : int }
  | Exit of { exit_code : int; timed_out : bool }
  | Error_message of error_payload
  | Terminate

type framed_message = { version : int; message : ipc_message }

let opt_string_json = function
  | Some s -> J.JString s
  | None -> J.JNull

let opt_int_json = function
  | Some n -> J.JNumber (string_of_int n)
  | None -> J.JNull

let string_list_json xs = J.JArray (List.map (fun s -> J.JString s) xs)

let spawn_request_to_json (r : spawn_request) : J.json =
  J.JObject
    [ ("command", string_list_json r.command);
      ("cwd", J.JString r.cwd);
      ( "env",
        J.JObject (List.map (fun (k, v) -> (k, J.JString v)) r.env) );
      ("permission_profile", P.permission_profile_to_json r.permission_profile);
      ("workspace_roots", string_list_json r.workspace_roots);
      ("codex_home", J.JString r.codex_home);
      ("real_codex_home", J.JString r.real_codex_home);
      ("cap_sids", string_list_json r.cap_sids);
      ( "network_proxy_restricting_sid",
        opt_string_json r.network_proxy_restricting_sid );
      ("timeout_ms", opt_int_json r.timeout_ms);
      ("tty", J.JBool r.tty);
      ("stdin_open", J.JBool r.stdin_open);
      ("private_desktop_name", opt_string_json r.private_desktop_name) ]

let framed_message_to_json (m : framed_message) : J.json =
  let tag, payload =
    match m.message with
    | Spawn_request r -> ("spawn_request", spawn_request_to_json r)
    | Spawn_ready pid ->
        ( "spawn_ready",
          J.JObject [ ("process_id", J.JNumber (string_of_int pid)) ] )
    | Output { data_b64; stream } ->
        ( "output",
          J.JObject
            [ ("data_b64", J.JString data_b64);
              ( "stream",
                J.JString
                  (match stream with
                   | Stdout -> "stdout"
                   | Stderr -> "stderr") ) ] )
    | Stdin data_b64 ->
        ("stdin", J.JObject [ ("data_b64", J.JString data_b64) ])
    | Close_stdin -> ("close_stdin", J.JObject [])
    | Resize { rows; cols } ->
        ( "resize",
          J.JObject
            [ ("rows", J.JNumber (string_of_int rows));
              ("cols", J.JNumber (string_of_int cols)) ] )
    | Exit { exit_code; timed_out } ->
        ( "exit",
          J.JObject
            [ ("exit_code", J.JNumber (string_of_int exit_code));
              ("timed_out", J.JBool timed_out) ] )
    | Error_message e ->
        ( "error",
          J.JObject
            [ ("message", J.JString e.error_message);
              ("stage", J.JString (error_stage_spelling e.error_stage));
              ("windows_error_code", opt_int_json e.windows_error_code) ]
        )
    | Terminate -> ("terminate", J.JObject [])
  in
  J.JObject
    [ ("version", J.JNumber (string_of_int m.version));
      ("type", J.JString tag); ("payload", payload) ]

let spawn_request_of_json json =
  match
    ( json_string_list_field json "command",
      json_string_field json "cwd",
      json_field json "permission_profile",
      json_string_list_field json "workspace_roots",
      json_string_field json "codex_home",
      json_string_field json "real_codex_home",
      json_string_list_field json "cap_sids",
      json_bool_field json "tty" )
  with
  | ( Some command, Some cwd, Some profile_json, Some workspace_roots,
      Some codex_home, Some real_codex_home, Some cap_sids, Some tty ) -> (
      match P.permission_profile_of_json profile_json with
      | None -> None
      | Some permission_profile ->
          let env =
            match json_field json "env" with
            | Some (J.JObject fields) ->
                List.filter_map
                  (fun (k, v) ->
                    match v with J.JString s -> Some (k, s) | _ -> None)
                  fields
            | _ -> []
          in
          Some
            { command; cwd; env; permission_profile; workspace_roots;
              codex_home; real_codex_home; cap_sids;
              network_proxy_restricting_sid =
                json_string_field json "network_proxy_restricting_sid";
              timeout_ms = json_int_field json "timeout_ms"; tty;
              stdin_open =
                (match json_bool_field json "stdin_open" with
                 | Some b -> b
                 | None -> false);
              private_desktop_name =
                json_string_field json "private_desktop_name" })
  | _ -> None

let framed_message_of_json json =
  match (json_int_field json "version", json_string_field json "type",
         json_field json "payload") with
  | Some version, Some tag, Some payload ->
      let message =
        match tag with
        | "spawn_request" ->
            Option.map
              (fun r -> Spawn_request r)
              (spawn_request_of_json payload)
        | "spawn_ready" ->
            Option.map
              (fun pid -> Spawn_ready pid)
              (json_int_field payload "process_id")
        | "output" -> (
            match
              ( json_string_field payload "data_b64",
                json_string_field payload "stream" )
            with
            | Some data_b64, Some "stdout" ->
                Some (Output { data_b64; stream = Stdout })
            | Some data_b64, Some "stderr" ->
                Some (Output { data_b64; stream = Stderr })
            | _ -> None)
        | "stdin" ->
            Option.map
              (fun data_b64 -> Stdin data_b64)
              (json_string_field payload "data_b64")
        | "close_stdin" -> Some Close_stdin
        | "resize" -> (
            match
              (json_int_field payload "rows", json_int_field payload "cols")
            with
            | Some rows, Some cols -> Some (Resize { rows; cols })
            | _ -> None)
        | "exit" -> (
            match
              ( json_int_field payload "exit_code",
                json_bool_field payload "timed_out" )
            with
            | Some exit_code, Some timed_out ->
                Some (Exit { exit_code; timed_out })
            | _ -> None)
        | "error" -> (
            match
              ( json_string_field payload "message",
                json_string_field payload "stage" )
            with
            | Some error_message, Some stage ->
                let error_stage =
                  match stage with
                  | "read_spawn_request" -> Some Read_spawn_request
                  | "spawn_child" -> Some Spawn_child
                  | "write_spawn_ready" -> Some Write_spawn_ready
                  | _ -> None
                in
                Option.map
                  (fun error_stage ->
                    Error_message
                      { error_message; error_stage;
                        windows_error_code =
                          json_int_field payload "windows_error_code" })
                  error_stage
            | _ -> None)
        | "terminate" -> Some Terminate
        | _ -> None
      in
      Option.map (fun message -> { version; message }) message
  | _ -> None

(* framed_io::write_frame: u32 LE length prefix + JSON payload,
   oversize refused before writing. *)
let write_frame (m : framed_message) =
  let payload = json_to_string (framed_message_to_json m) in
  let len = String.length payload in
  if len > max_frame_len then
    Error (Printf.sprintf "frame too large: %d" len)
  else
    let header = Bytes.create 4 in
    Bytes.set_int32_le header 0 (Int32.of_int len);
    Ok (Bytes.to_string header ^ payload)

(* framed_io::read_frame: EOF before a full header is None;
   oversize is an error; a truncated payload is an error. *)
let read_frame bytes =
  if String.length bytes < 4 then Ok None
  else
    let len =
      Int32.to_int (Bytes.get_int32_le (Bytes.of_string bytes) 0)
    in
    if len > max_frame_len then
      Error (Printf.sprintf "frame too large: %d" len)
    else if String.length bytes < 4 + len then
      Error "failed to fill whole buffer"
    else
      let payload = String.sub bytes 4 len in
      match
        (try Some (J.json_parse payload)
         with J.Json_error _ -> None)
      with
      | None -> Error "invalid frame json"
      | Some json -> (
          match framed_message_of_json json with
          | Some m -> Ok (Some m)
          | None -> Error "invalid frame message")

let check_framed_round_trip () =
  let msg =
    { version = ipc_protocol_version;
      message =
        Output { data_b64 = encode_bytes "hello"; stream = Stdout } }
  in
  match write_frame msg with
  | Error _ -> false
  | Ok buf -> (
      match read_frame buf with
      | Ok (Some decoded) -> (
          decoded.version = ipc_protocol_version
          &&
          match decoded.message with
          | Output { data_b64; stream } ->
              stream = Stdout && decode_bytes data_b64 = Ok "hello"
          | _ -> false)
      | _ -> false)

let check_spawn_request_serializes_permission_profile () =
  let workspace_roots = [ "C:\\workspace" ] in
  let msg =
    { version = ipc_protocol_version;
      message =
        Spawn_request
          { command = [ "cmd.exe"; "/c"; "ver" ];
            cwd = "C:\\workspace"; env = [];
            permission_profile = P.read_only_profile; workspace_roots;
            codex_home = "C:\\codex";
            real_codex_home = "C:\\Users\\codex";
            cap_sids = [ "S-1-15-3-1024-1" ];
            network_proxy_restricting_sid =
              Some "S-1-5-21-100-200-300-400";
            timeout_ms = Some 1000; tty = false; stdin_open = false;
            private_desktop_name = Some "CodexSandboxDesktop-1234" } }
  in
  let encoded = framed_message_to_json msg in
  let payload =
    match json_field encoded "payload" with
    | Some p -> p
    | None -> J.JNull
  in
  json_string_field encoded "type" = Some "spawn_request"
  && (match json_field payload "permission_profile" with
      | Some profile -> json_string_field profile "type" = Some "managed"
      | None -> false)
  && json_field payload "policy_json_or_preset" = None
  && json_field payload "sandbox_policy_cwd" = None
  && json_field payload "permission_profile_cwd" = None
  &&
  match framed_message_of_json encoded with
  | Some { message = Spawn_request decoded; _ } ->
      decoded.permission_profile = P.read_only_profile
      && decoded.workspace_roots = workspace_roots
      && decoded.private_desktop_name
         = Some "CodexSandboxDesktop-1234"
      && decoded.network_proxy_restricting_sid
         = Some "S-1-5-21-100-200-300-400"
  | _ -> false

let check_error_payload_serializes_stage_and_windows_error_code () =
  let msg =
    { version = ipc_protocol_version;
      message =
        Error_message
          { error_message = "CreateProcessAsUserW failed";
            error_stage = Spawn_child; windows_error_code = Some 1312 } }
  in
  framed_message_to_json msg
  = J.JObject
      [ ("version", J.JNumber (string_of_int ipc_protocol_version));
        ("type", J.JString "error");
        ( "payload",
          J.JObject
            [ ("message", J.JString "CreateProcessAsUserW failed");
              ("stage", J.JString "spawn_child");
              ("windows_error_code", J.JNumber "1312") ] ) ]

(* ---- elevated/runner_client.rs transcription ---- *)

let error_logon_type_not_granted = 1385
let error_not_found = 2

type sandbox_creds = { username : string; password : string }

(* anyhow chain: context wrappers keep the typed cause
   reachable for downcast, as upstream. *)
type runner_error =
  | Runner_logon_error of int
  | Runner_startup_error of error_payload
  | Runner_context of string * runner_error

let rec runner_error_shape = function
  | Runner_logon_error code -> E.Runner_logon_error code
  | Runner_startup_error payload ->
      E.Runner_startup_error
        (error_stage_debug payload.error_stage,
         payload.windows_error_code)
  | Runner_context (_, inner) -> runner_error_shape inner

let is_refreshable_sandbox_creds_error err command =
  E.is_refreshable_sandbox_creds_error (runner_error_shape err) command

let runner_logon_error_display code =
  let base = Printf.sprintf "CreateProcessWithLogonW failed: %d" code in
  if code = error_logon_type_not_granted then
    base
    ^ ". Windows security policy blocked the sandbox account from \
       signing in. Check the \xe2\x80\x9cAllow log on locally\xe2\x80\x9d \
       and \xe2\x80\x9cDeny log on locally\xe2\x80\x9d permissions. \
       Contact your administrator if this PC is managed."
  else base

(* retry_runner_spawn_once: already-running logon retries once
   with the same creds (no runner, hence no user command,
   started); refreshable creds rotate first; anything else
   propagates.  The startup metric record is unobservable in
   the copied assertions. *)
let retry_runner_spawn_once creds command spawn refresh =
  match spawn creds with
  | Ok _ as ok -> ok
  | Error err -> (
      match E.runner_retry_decision (runner_error_shape err) command with
      | E.Retry_same_creds -> spawn creds
      | E.Retry_refreshed_creds -> (
          match refresh () with
          | Ok fresh -> spawn fresh
          | Error _ as e -> e)
      | E.Propagate_runner_error -> Error err)

let test_creds = { username = "sandbox-user"; password = "test-only" }

let check_logon_policy_denial_explains_why_the_command_cannot_start () =
  let error = Runner_logon_error error_logon_type_not_granted in
  contains_sub
    (runner_logon_error_display error_logon_type_not_granted)
    "1385. Windows security policy blocked the sandbox account from \
     signing in."
  && not (is_refreshable_sandbox_creds_error error [])

let check_logon_service_already_running_retries_once_without_refresh () =
  let attempts = ref 0 in
  let seen_creds = ref [] in
  let result =
    retry_runner_spawn_once test_creds []
      (fun creds ->
        incr attempts;
        seen_creds := (creds.username, creds.password) :: !seen_creds;
        if !attempts = 1 then
          Error
            (Runner_context
               ( "runner launch failed",
                 Runner_logon_error E.error_service_already_running ))
        else Ok 42)
      (fun () -> failwith "1056 must not refresh credentials")
  in
  result = Ok 42 && !attempts = 2
  && List.for_all
       (fun pair -> pair = ("sandbox-user", "test-only"))
       !seen_creds

let check_logon_service_already_running_stops_after_two_failures () =
  let attempts = ref 0 in
  let result =
    retry_runner_spawn_once test_creds []
      (fun _ ->
        incr attempts;
        Error (Runner_logon_error E.error_service_already_running))
      (fun () -> failwith "1056 must not refresh credentials")
  in
  !attempts = 2
  &&
  match result with
  | Error (Runner_logon_error code) ->
      code = E.error_service_already_running
  | _ -> false

let check_child_service_already_running_does_not_replay_command () =
  let attempts = ref 0 in
  let result =
    retry_runner_spawn_once test_creds []
      (fun _ ->
        incr attempts;
        Error
          (Runner_startup_error
             { error_message = "child startup failed";
               error_stage = Spawn_child;
               windows_error_code =
                 Some E.error_service_already_running }))
      (fun () -> failwith "1056 must not refresh credentials")
  in
  !attempts = 1
  &&
  match result with
  | Error (Runner_startup_error payload) ->
      payload.windows_error_code = Some E.error_service_already_running
  | _ -> false

let check_refreshable_sandbox_creds_error_recognizes_credential_and_child_start_failures
    () =
  List.map
    (fun code ->
      is_refreshable_sandbox_creds_error
        (Runner_context ("runner launch failed", Runner_logon_error code))
        [])
    [ E.error_account_disabled; E.error_logon_failure;
      E.error_no_such_logon_session; error_not_found ]
  = [ true; true; true; false ]
  && List.map
       (fun (stage, code) ->
         is_refreshable_sandbox_creds_error
           (Runner_startup_error
              { error_message = "runner startup failed";
                error_stage = stage; windows_error_code = Some code })
           [ "cmd.exe" ])
       [ (Spawn_child, E.error_no_such_logon_session);
         (Spawn_child, error_not_found);
         (Read_spawn_request, E.error_no_such_logon_session) ]
     = [ true; false; false ]
  && List.map
       (fun command ->
         is_refreshable_sandbox_creds_error
           (Runner_startup_error
              { error_message = "runner startup failed";
                error_stage = Spawn_child;
                windows_error_code =
                  Some E.error_no_such_logon_session })
           command)
       [ [ "C:\\Users\\user\\AppData\\Local\\Microsoft\\WindowsApps\\pwsh.exe" ];
         [ "C:\\Program Files\\WindowsApps\\Microsoft.PowerShell_7.6.3.0_x64__8wekyb3d8bbwe\\pwsh.exe" ] ]
     = [ false; false ]

(* ---- logging.rs log_note (daily file arm only) ---- *)

let log_note msg base_dir =
  match base_dir with
  | Some dir when is_dir dir ->
      let tm = Unix.localtime (Unix.time ()) in
      let path =
        join dir
          (Printf.sprintf "sandbox.%04d-%02d-%02d.log"
             (tm.Unix.tm_year + 1900) (tm.Unix.tm_mon + 1)
             tm.Unix.tm_mday)
      in
      let oc =
        open_out_gen [ Open_append; Open_creat; Open_binary ] 0o644 path
      in
      output_string oc (msg ^ "\n");
      close_out oc
  | _ -> ()

(* ---- helper_materialization.rs (+ copy.rs) transcription ---- *)

type setup_runtime = Legacy_runtime | Registered_runtime

let helper_bin_dir codex_home = host_path (E.helper_bin_dir codex_home)

type copy_outcome = Reused | Re_copied

let destination_is_fresh source destination =
  match (try Some (Unix.stat source) with _ -> None) with
  | None -> Error ("read helper source metadata " ^ source)
  | Some source_meta -> (
      match (try Some (Unix.stat destination) with _ -> None) with
      | None -> Ok false
      | Some destination_meta ->
          if source_meta.Unix.st_size <> destination_meta.Unix.st_size
          then Ok false
          else
            Ok
              (destination_meta.Unix.st_mtime
               >= source_meta.Unix.st_mtime))

let copy_from_source_if_needed source destination =
  match destination_is_fresh source destination with
  | Error _ as e -> e
  | Ok true -> Ok Reused
  | Ok false -> (
      let destination_dir = Filename.dirname destination in
      mkdir_p destination_dir;
      let temp_path =
        join destination_dir
          (Printf.sprintf ".occx-helper-%d-%d.tmp" (Unix.getpid ())
             (incr counter; !counter))
      in
      try
        write_file temp_path (read_file source);
        if exists destination then Unix.unlink destination;
        (try
           Unix.rename temp_path destination;
           Ok Re_copied
         with Unix.Unix_error _ -> (
           match destination_is_fresh source destination with
           | Ok true -> Ok Reused
           | _ -> Error ("rename helper temp file " ^ temp_path)))
      with Sys_error msg -> Error msg)

(* resolve_exe_for_runtime: a registered request returns the
   source untouched (never materializes, never PATH-searches);
   legacy copies into the sandbox bin, falling back to the
   source on copy failure. *)
let resolve_exe_for_runtime source codex_home runtime =
  let sandbox_log_dir = join codex_home ".sandbox" in
  match runtime with
  | Registered_runtime ->
      log_note
        (Printf.sprintf
           "helper executable resolution: route=direct source=%s \
            selected=%s"
           source source)
        (Some sandbox_log_dir);
      source
  | Legacy_runtime ->
      let file_name = Filename.basename source in
      if file_name = "" || file_name = "/" then source
      else
        let destination = join (helper_bin_dir codex_home) file_name in
        (match copy_from_source_if_needed source destination with
         | Ok _ ->
             log_note
               (Printf.sprintf
                  "helper executable resolution: route=materialized \
                   source=%s selected=%s"
                  source destination)
               (Some sandbox_log_dir);
             destination
         | Error err ->
             log_note
               (Printf.sprintf
                  "helper copy failed for executable: %s; falling back \
                   to legacy path %s"
                  err source)
               (Some sandbox_log_dir);
             source)

let bundled_executable_path_for_exe exe file_name =
  match
    E.bundled_executable_path_for_exe
      ~is_file:(fun path -> is_file (host_path path))
      ~canonicalize:(fun path ->
        let host = host_path path in
        if exists host then Some (canonical host) else None)
      exe file_name
  with
  | Some resolved -> Some (host_path resolved)
  | None -> None

(* Workspace CARGO_PKG_VERSION in the reference tree is the
   dev sentinel, so the suffix is source-derived. *)
let cargo_pkg_version = E.dev_build_version_sentinel

let helper_version_suffix source =
  match try Some (Unix.stat source) with _ -> None with
  | None ->
      E.helper_version_suffix ~version:cargo_pkg_version ~source
        ~metadata_len:None ~mtime_secs:None
  | Some meta ->
      E.helper_version_suffix ~version:cargo_pkg_version ~source
        ~metadata_len:(Some meta.Unix.st_size)
        ~mtime_secs:(Some (int_of_float meta.Unix.st_mtime))

let dev_build_suffix source =
  match try Some (Unix.stat source) with _ -> None with
  | None ->
      E.dev_build_suffix ~source ~metadata_len:None ~mtime_secs:None
  | Some meta ->
      E.dev_build_suffix ~source
        ~metadata_len:(Some meta.Unix.st_size)
        ~mtime_secs:(Some (int_of_float meta.Unix.st_mtime))

let check_helper_bin_dir_is_under_sandbox_bin () =
  E.helper_bin_dir "C:\\Users\\example\\.codex"
  = "C:\\Users\\example\\.codex\\.sandbox-bin"

let check_registered_request_does_not_materialize_or_replace_a_missing_source
    () =
  let tmp = tempdir () in
  let executable = join tmp "codex.exe" in
  let home = join tmp "home" in
  List.for_all
    (fun content ->
      (match content with
       | Some bytes -> write_file executable bytes
       | None -> ());
      resolve_exe_for_runtime executable home Registered_runtime
      = executable
      && not (exists (helper_bin_dir home)))
    [ None; Some "fixture" ]

let check_legacy_request_materializes_the_same_source () =
  let tmp = tempdir () in
  let executable = join tmp "codex.exe" in
  let home = join tmp "home" in
  write_file executable "fixture";
  let destination = join (helper_bin_dir home) "codex.exe" in
  resolve_exe_for_runtime executable home Legacy_runtime = destination
  && read_file destination = "fixture"

let check_copy_runner_into_shared_bin_dir () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let source_dir = join tmp "sibling-source" in
  mkdir_p source_dir;
  let runner_source = join source_dir "codex-command-runner.exe" in
  write_file runner_source "runner";
  match helper_version_suffix runner_source with
  | Error _ -> false
  | Ok runner_suffix ->
      let runner_destination =
        join (helper_bin_dir codex_home)
          (E.materialized_file_name runner_suffix)
      in
      copy_from_source_if_needed runner_source runner_destination
      = Ok Re_copied
      && read_file runner_destination = "runner"

let helper_lookup_case build =
  let tmp = tempdir () in
  build tmp

let check_helper_source_lookup_checks_resource_dir () =
  helper_lookup_case (fun tmp ->
      let release_dir = join tmp "release" in
      let resources_dir = join release_dir E.resources_dirname in
      mkdir_p resources_dir;
      let exe = join release_dir "codex.exe" in
      let helper = join resources_dir "codex-command-runner.exe" in
      write_file exe "codex";
      write_file helper "runner";
      bundled_executable_path_for_exe exe "codex-command-runner.exe"
      = Some helper)

let check_helper_source_lookup_checks_package_resource_dir_for_bin_exe () =
  helper_lookup_case (fun tmp ->
      let package_dir = join tmp "package" in
      let bin_dir = join package_dir E.bin_dirname in
      let resources_dir = join package_dir E.resources_dirname in
      mkdir_p bin_dir;
      mkdir_p resources_dir;
      let exe = join bin_dir "codex.exe" in
      let helper = join resources_dir "codex-command-runner.exe" in
      write_file exe "codex";
      write_file helper "runner";
      bundled_executable_path_for_exe exe "codex-command-runner.exe"
      = Some helper)

(* Upstream creates the bin junction with mklink /J; a symlink
   is the host fixture for the same canonicalize-retry arm. *)
let check_helper_source_lookup_resolves_bin_junctions () =
  helper_lookup_case (fun tmp ->
      let package_dir = join tmp "package" in
      let bin_dir = join package_dir E.bin_dirname in
      let resources_dir = join package_dir E.resources_dirname in
      let install_dir = join tmp "install" in
      mkdir_p bin_dir;
      mkdir_p resources_dir;
      mkdir_p install_dir;
      write_file (join bin_dir "codex.exe") "codex";
      let helper =
        join resources_dir "codex-windows-sandbox-setup.exe"
      in
      write_file helper "setup";
      let junction = join install_dir E.bin_dirname in
      Unix.symlink bin_dir junction;
      bundled_executable_path_for_exe (join junction "codex.exe")
        "codex-windows-sandbox-setup.exe"
      = Some (canonical helper))

let check_helper_source_lookup_prefers_package_resource_dir_over_bin_resource_dir
    () =
  helper_lookup_case (fun tmp ->
      let package_dir = join tmp "package" in
      let bin_dir = join package_dir E.bin_dirname in
      let package_resources_dir =
        join package_dir E.resources_dirname
      in
      let bin_resources_dir = join bin_dir E.resources_dirname in
      mkdir_p package_resources_dir;
      mkdir_p bin_resources_dir;
      let exe = join bin_dir "codex.exe" in
      let package_helper =
        join package_resources_dir "codex-command-runner.exe"
      in
      let bin_helper =
        join bin_resources_dir "codex-command-runner.exe"
      in
      write_file exe "codex";
      write_file package_helper "package runner";
      write_file bin_helper "bin runner";
      bundled_executable_path_for_exe exe "codex-command-runner.exe"
      = Some package_helper)

let check_helper_source_lookup_prefers_direct_sibling_over_resource_dir () =
  helper_lookup_case (fun tmp ->
      let release_dir = join tmp "release" in
      let resources_dir = join release_dir E.resources_dirname in
      mkdir_p resources_dir;
      let exe = join release_dir "codex.exe" in
      let sibling_helper = join release_dir "codex-command-runner.exe" in
      let resource_helper =
        join resources_dir "codex-command-runner.exe"
      in
      write_file exe "codex";
      write_file sibling_helper "sibling runner";
      write_file resource_helper "resource runner";
      bundled_executable_path_for_exe exe "codex-command-runner.exe"
      = Some sibling_helper)

let check_helper_version_suffix_uses_cli_version_or_dev_build_metadata () =
  let tmp = tempdir () in
  let source = join tmp "source.exe" in
  write_file source "runner-v1";
  match helper_version_suffix source with
  | Error _ -> false
  | Ok suffix ->
      if cargo_pkg_version = E.dev_build_version_sentinel then
        Ok suffix = dev_build_suffix source
      else suffix = cargo_pkg_version

let check_materialized_file_name_adds_suffix_before_extension () =
  E.materialized_file_name "test-suffix"
  = "codex-command-runner-test-suffix.exe"

(* ---- identity.rs transcription ---- *)

let sandbox_users_path codex_home =
  host_path (W.sandbox_users_path codex_home)

let remove_sandbox_users_file codex_home reason =
  let path = sandbox_users_path codex_home in
  log_note
    (Printf.sprintf "%s; deleting %s" reason path)
    (Some codex_home);
  try
    Unix.unlink path;
    Ok ()
  with
  | Unix.Unix_error (Unix.ENOENT, _, _) -> Ok ()
  | Unix.Unix_error (err, _, _) ->
      Error
        (Printf.sprintf "delete %s: %s" path (Unix.error_message err))

let desired_offline_proxy_settings marker mode env network_identity =
  match (marker, mode) with
  | Some marker, W.Preserve when W.marker_version_matches marker ->
      W.marker_offline_proxy_settings marker
  | _ -> W.offline_proxy_settings_from_env env network_identity

let check_remove_sandbox_users_file_deletes_existing_file () =
  let codex_home = tempdir () in
  let users_path = sandbox_users_path codex_home in
  mkdir_p (Filename.dirname users_path);
  write_file users_path "users";
  remove_sandbox_users_file codex_home "stale creds" = Ok ()
  && not (exists users_path)

let check_remove_sandbox_users_file_ignores_missing_file () =
  let codex_home = tempdir () in
  let users_path = sandbox_users_path codex_home in
  remove_sandbox_users_file codex_home "stale creds" = Ok ()
  && not (exists users_path)

let marker_fixture proxy_ports allow_local_binding : W.setup_marker =
  { W.marker_version = W.setup_version;
    marker_offline_username = "offline";
    marker_online_username = "online"; created_at = None;
    marker_proxy_ports = proxy_ports;
    marker_allow_local_binding = allow_local_binding }

let check_preserving_proxy_settings_uses_the_existing_marker () =
  let marker = marker_fixture [ 7890 ] true in
  let env = [ ("HTTP_PROXY", "http://127.0.0.1:8080") ] in
  desired_offline_proxy_settings (Some marker) W.Preserve env
    W.Offline_identity
  = W.marker_offline_proxy_settings marker
  && (desired_offline_proxy_settings (Some marker) W.Reconcile env
        W.Offline_identity)
       .W.proxy_ports
     = [ 8080 ]

let check_guardian_preserve_mode_does_not_churn_marker_with_empty_proxy_ports
    () =
  let marker = marker_fixture [ 3128; 8081 ] true in
  let env = [] in
  let reconciled =
    desired_offline_proxy_settings (Some marker) W.Reconcile env
      W.Offline_identity
  in
  let desired =
    desired_offline_proxy_settings (Some marker) W.Preserve env
      W.Offline_identity
  in
  reconciled.W.proxy_ports = []
  && desired = W.marker_offline_proxy_settings marker
  && W.request_mismatch_reason marker W.Offline_identity desired = None

(* ---- setup_provisioning/firewall.rs pinned arms ---- *)

let check_blocked_loopback_tcp_ranges_preserve_configured_proxy_ports () =
  PW.blocked_loopback_tcp_ranges [] = [ (1, 65535) ]
  && PW.blocked_loopback_tcp_ranges [ 8080 ]
     = [ (1, 8079); (8081, 65535) ]
  && PW.blocked_loopback_tcp_ranges [ 65535; 2; 2; 0; 4 ]
     = [ (1, 1); (3, 3); (5, 65534) ]

let s_ok = 0
let s_false = 1

let check_local_policy_modify_state_accepts_effective_policy () =
  E.validate_local_policy_modify_result ~hresult:s_ok
    ~hresult_debug:"S_OK" ~modify_state_ok:true
    ~modify_state_debug:"NET_FW_MODIFY_STATE_OK"
  = Ok ()

let check_local_policy_modify_state_rejects_ineffective_policy () =
  match
    E.validate_local_policy_modify_result ~hresult:s_ok
      ~hresult_debug:"S_OK" ~modify_state_ok:false
      ~modify_state_debug:"NET_FW_MODIFY_STATE_GP_OVERRIDE"
  with
  | Error (code, _) -> code = "helper_firewall_policy_ineffective"
  | Ok () -> false

let check_local_policy_modify_state_rejects_partial_profile_coverage () =
  match
    E.validate_local_policy_modify_result ~hresult:s_false
      ~hresult_debug:"S_FALSE" ~modify_state_ok:true
      ~modify_state_debug:"NET_FW_MODIFY_STATE_OK"
  with
  | Error (code, _) -> code = "helper_firewall_policy_ineffective"
  | Ok () -> false

(* ---- setup_provisioning.rs Payload transcription ---- *)

type setup_mode =
  | Mode_full
  | Mode_interactive_provision
  | Mode_provision_only
  | Mode_read_acls_only

type otel_settings = { environment : string }

type provisioning_payload = {
  payload_version : int;
  offline_username : string;
  online_username : string;
  payload_codex_home : string;
  command_cwd : string;
  read_roots : string list;
  write_roots : string list;
  deny_read_paths : string list;
  deny_write_paths : string list;
  payload_proxy_ports : int list;
  payload_allow_local_binding : bool;
  otel : otel_settings option;
  real_user : string;
  user_profile : string option;
  allow_profile_listing : bool;
  mode : setup_mode;
  payload_refresh_only : bool;
}

(* serde defaults: deny paths, allow_local_binding, otel,
   user_profile, allow_profile_listing, mode (full), runtime
   (legacy), refresh_only all default when absent. *)
let provisioning_payload_of_json json =
  match
    ( json_int_field json "version",
      json_string_field json "offline_username",
      json_string_field json "online_username",
      json_string_field json "codex_home",
      json_string_field json "command_cwd",
      json_string_list_field json "read_roots",
      json_string_list_field json "write_roots",
      json_field json "proxy_ports",
      json_string_field json "real_user" )
  with
  | ( Some payload_version, Some offline_username, Some online_username,
      Some payload_codex_home, Some command_cwd, Some read_roots,
      Some write_roots, Some (J.JArray port_items), Some real_user ) ->
      let payload_proxy_ports =
        List.filter_map
          (function J.JNumber n -> int_of_string_opt n | _ -> None)
          port_items
      in
      let mode =
        match json_string_field json "mode" with
        | Some "provision-only" -> Mode_provision_only
        | Some "interactive-provision" -> Mode_interactive_provision
        | Some "read-acls-only" -> Mode_read_acls_only
        | _ -> Mode_full
      in
      let otel =
        match json_field json "otel" with
        | Some ((J.JObject _) as otel_json) ->
            Option.map
              (fun environment -> { environment })
              (json_string_field otel_json "environment")
        | _ -> None
      in
      Some
        { payload_version; offline_username; online_username;
          payload_codex_home; command_cwd; read_roots; write_roots;
          deny_read_paths =
            (match json_string_list_field json "deny_read_paths" with
             | Some paths -> paths
             | None -> []);
          deny_write_paths =
            (match json_string_list_field json "deny_write_paths" with
             | Some paths -> paths
             | None -> []);
          payload_proxy_ports;
          payload_allow_local_binding =
            (match json_bool_field json "allow_local_binding" with
             | Some b -> b
             | None -> false);
          otel; real_user;
          user_profile = json_string_field json "user_profile";
          allow_profile_listing =
            (match json_bool_field json "allow_profile_listing" with
             | Some b -> b
             | None -> false);
          mode;
          payload_refresh_only =
            (match json_bool_field json "refresh_only" with
             | Some b -> b
             | None -> false) }
  | _ -> None

let payload_json () =
  J.JObject
    [ ("version", J.JNumber (string_of_int W.setup_version));
      ("offline_username", J.JString "CodexSandboxOffline");
      ("online_username", J.JString "CodexSandboxOnline");
      ("codex_home", J.JString "C:\\codex-home");
      ("command_cwd", J.JString "C:\\workspace");
      ("read_roots", J.JArray []); ("write_roots", J.JArray []);
      ("proxy_ports", J.JArray []); ("real_user", J.JString "User") ]

let payload_with_field key value =
  match payload_json () with
  | J.JObject fields ->
      J.JObject
        ((key, value)
         :: List.filter (fun (k, _) -> k <> key) fields)
  | other -> other

type profile_access = Revoke_listing | Attributes_only | Lookup

(* Payload::profile_access: component-wise starts_with on the
   ASCII-lowercased cwd/profile spellings. *)
let path_components path =
  host_path path |> String.split_on_char '/'
  |> List.filter (fun c -> c <> "")

let profile_access payload profile =
  let cwd = String.lowercase_ascii payload.command_cwd in
  let profile_lower = String.lowercase_ascii profile in
  let cwd_components = path_components cwd in
  let profile_components = path_components profile_lower in
  let rec starts_with_components prefix components =
    match (prefix, components) with
    | [], _ -> true
    | _ :: _, [] -> false
    | p :: prest, c :: crest ->
        p = c && starts_with_components prest crest
  in
  if not (starts_with_components profile_components cwd_components)
  then Revoke_listing
  else if payload.allow_profile_listing && payload.deny_read_paths = []
  then Lookup
  else Attributes_only

let check_payload_defaults_otel_absent () =
  match provisioning_payload_of_json (payload_json ()) with
  | Some payload -> payload.otel = None
  | None -> false

let check_profile_access_tracks_policy_and_working_directory () =
  match provisioning_payload_of_json (payload_json ()) with
  | None -> false
  | Some payload ->
      let home = "C:\\Users\\Alice" in
      let payload =
        { payload with command_cwd = "C:\\Users\\alice\\project" }
      in
      profile_access payload home = Attributes_only
      && profile_access
           { payload with allow_profile_listing = true } home
         = Lookup
      && profile_access
           { payload with
             allow_profile_listing = true;
             deny_read_paths = [ "C:\\Users\\Alice\\private" ] }
           home
         = Attributes_only
      && profile_access
           { payload with
             allow_profile_listing = true;
             command_cwd = "C:\\Users\\Alice2" }
           home
         = Revoke_listing

let check_payload_accepts_provision_only_mode () =
  match
    provisioning_payload_of_json
      (payload_with_field "mode" (J.JString "provision-only"))
  with
  | Some payload -> payload.mode = Mode_provision_only
  | None -> false

let check_payload_accepts_interactive_provision_mode () =
  match
    provisioning_payload_of_json
      (payload_with_field "mode" (J.JString "interactive-provision"))
  with
  | Some payload -> payload.mode = Mode_interactive_provision
  | None -> false

let check_payload_accepts_otel_settings () =
  match
    provisioning_payload_of_json
      (payload_with_field "otel"
         (J.JObject [ ("environment", J.JString "prod") ]))
  with
  | Some payload -> payload.otel = Some { environment = "prod" }
  | None -> false

(* ---- acl.rs write-root refresh: in-memory DACL model ----
   Explicit ACEs per path; effective ACEs add inheriting
   explicit ACEs from ancestors, marked inherited.  SET_ACCESS
   replaces the explicit ACE for a SID; refresh is needed when
   the write mask is not effectively allowed or an explicit
   ACE carries the disallowed FILE_DELETE_CHILD bit (an
   inherited stale grant cannot be repaired by SET_ACCESS and
   does not force refresh). *)

let file_generic_read = 0x0012_0089
let file_generic_write = 0x0012_0116
let file_generic_execute = 0x0012_00a0
let delete_access = 0x0001_0000
let file_delete_child = 0x0040

let write_root_allow_mask =
  file_generic_read lor file_generic_write lor file_generic_execute
  lor delete_access

type ace = { ace_sid : string; ace_mask : int; ace_inherited : bool }

let dacl_store : (string, ace list) Hashtbl.t = Hashtbl.create 16

let explicit_aces path =
  match Hashtbl.find_opt dacl_store (canonical path) with
  | Some aces -> aces
  | None -> []

let effective_aces path =
  let target = canonical path in
  let inherited =
    Hashtbl.fold
      (fun dir aces acc ->
        if
          dir <> target
          && starts_with (dir ^ "/") target
        then
          List.map (fun ace -> { ace with ace_inherited = true }) aces
          @ acc
        else acc)
      dacl_store []
  in
  explicit_aces path @ inherited

let dacl_mask_allows aces sids mask require_all_bits =
  List.exists
    (fun ace ->
      List.mem ace.ace_sid sids
      &&
      if require_all_bits then ace.ace_mask land mask = mask
      else ace.ace_mask land mask <> 0)
    aces

let path_mask_allows path sids mask require_all_bits =
  dacl_mask_allows (effective_aces path) sids mask require_all_bits

let dacl_allow_mask_needs_refresh path sid allow_mask disallow_mask =
  (not
     (dacl_mask_allows (effective_aces path) [ sid ] allow_mask true))
  || dacl_mask_allows
       (List.filter
          (fun ace -> not ace.ace_inherited)
          (explicit_aces path))
       [ sid ] disallow_mask false

let path_write_aces_need_refresh path sids =
  List.exists
    (fun sid ->
      dacl_allow_mask_needs_refresh path sid write_root_allow_mask
        file_delete_child)
    sids

let ensure_allow_mask_aces_impl path sids allow_mask disallow_mask =
  let changed = ref false in
  List.iter
    (fun sid ->
      if dacl_allow_mask_needs_refresh path sid allow_mask disallow_mask
      then begin
        let kept =
          List.filter
            (fun ace -> ace.ace_sid <> sid)
            (explicit_aces path)
        in
        Hashtbl.replace dacl_store (canonical path)
          (kept
           @ [ { ace_sid = sid; ace_mask = allow_mask;
                 ace_inherited = false } ]);
        changed := true
      end)
    sids;
  !changed

let ensure_allow_mask_aces path sids allow_mask =
  ensure_allow_mask_aces_impl path sids allow_mask 0

let ensure_allow_write_aces path sids =
  ensure_allow_mask_aces_impl path sids write_root_allow_mask
    file_delete_child

let check_write_root_refresh_replaces_stale_delete_child_grant () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let workspace = join tmp "workspace" in
  mkdir_p codex_home;
  mkdir_p workspace;
  let sid =
    A.workspace_write_cap_sid_for_root codex_home workspace workspace
  in
  let stale_write_mask = write_root_allow_mask lor file_delete_child in
  let seeded = ensure_allow_mask_aces workspace [ sid ] stale_write_mask in
  let needs_refresh_before =
    path_write_aces_need_refresh workspace [ sid ]
  in
  let replaced = ensure_allow_write_aces workspace [ sid ] in
  let needs_refresh_after =
    path_write_aces_need_refresh workspace [ sid ]
  in
  (seeded, needs_refresh_before, replaced, needs_refresh_after)
  = (true, true, true, false)

let check_write_root_refresh_checks_each_sid () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let workspace = join tmp "workspace" in
  let other_root = join tmp "other-root" in
  mkdir_p codex_home;
  mkdir_p workspace;
  mkdir_p other_root;
  let workspace_sid =
    A.workspace_write_cap_sid_for_root codex_home workspace workspace
  in
  let other_sid =
    A.workspace_write_cap_sid_for_root codex_home workspace other_root
  in
  let seeded = ensure_allow_write_aces workspace [ workspace_sid ] in
  let needs_refresh_before =
    path_write_aces_need_refresh workspace [ workspace_sid; other_sid ]
  in
  let refreshed =
    ensure_allow_write_aces workspace [ workspace_sid; other_sid ]
  in
  let needs_refresh_after =
    path_write_aces_need_refresh workspace [ workspace_sid; other_sid ]
  in
  (seeded, needs_refresh_before, refreshed, needs_refresh_after)
  = (true, true, true, false)

let check_write_root_refresh_ignores_inherited_delete_child_grant () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let parent = join tmp "parent" in
  let workspace = join parent "workspace" in
  mkdir_p codex_home;
  mkdir_p workspace;
  let sid =
    A.workspace_write_cap_sid_for_root codex_home workspace workspace
  in
  let seeded_explicit =
    ensure_allow_mask_aces workspace [ sid ] write_root_allow_mask
  in
  let seeded_parent =
    ensure_allow_mask_aces parent [ sid ]
      (write_root_allow_mask lor file_delete_child)
  in
  let has_inherited_delete_child =
    path_mask_allows workspace [ sid ] file_delete_child false
  in
  let needs_refresh = path_write_aces_need_refresh workspace [ sid ] in
  let first_refresh = ensure_allow_write_aces workspace [ sid ] in
  let second_refresh = ensure_allow_write_aces workspace [ sid ] in
  ( seeded_explicit, seeded_parent, has_inherited_delete_child,
    needs_refresh, first_refresh, second_refresh )
  = (true, true, true, false, false, false)

(* ---- cap.rs overlap + workspace_write_cap_sids_for_path ---- *)

let canonicalize_path path = canonical path

let workspace_write_root_contains_path root path =
  let root_components = path_components (canonicalize_path root) in
  let path_components' = path_components (canonicalize_path path) in
  let rec starts prefix components =
    match (prefix, components) with
    | [], _ -> true
    | _ :: _, [] -> false
    | p :: prest, c :: crest -> p = c && starts prest crest
  in
  starts root_components path_components'

let workspace_write_root_overlaps_path root path =
  workspace_write_root_contains_path root path
  || workspace_write_root_contains_path path root

let workspace_write_cap_sids_for_path codex_home command_cwd write_roots
    path =
  let sid_strs =
    List.filter_map
      (fun root ->
        if workspace_write_root_overlaps_path root path then
          Some
            (A.workspace_write_cap_sid_for_root codex_home command_cwd
               root)
        else None)
      write_roots
  in
  if sid_strs <> [] then sid_strs
  else if write_roots = [] then
    [ A.workspace_write_cap_sid_for_root codex_home command_cwd
        command_cwd ]
  else
    List.map
      (A.workspace_write_cap_sid_for_root codex_home command_cwd)
      write_roots

let deny_path_case build =
  let tmp = tempdir () in
  build tmp

let check_deny_path_under_active_root_uses_only_matching_root_sid () =
  deny_path_case (fun tmp ->
      let codex_home = join tmp "codex-home" in
      let workspace = join tmp "workspace" in
      let active_root = join tmp "active-root" in
      let stale_root = join tmp "stale-root" in
      let deny_path = join active_root "protected" in
      mkdir_p codex_home;
      mkdir_p workspace;
      mkdir_p active_root;
      mkdir_p stale_root;
      mkdir_p deny_path;
      let stale_sid =
        A.workspace_write_cap_sid_for_root codex_home workspace
          stale_root
      in
      let active_sid =
        A.workspace_write_cap_sid_for_root codex_home workspace
          active_root
      in
      let workspace_sid =
        A.workspace_write_cap_sid_for_root codex_home workspace
          workspace
      in
      let caps = A.load_or_create_cap_sids codex_home in
      let deny_sids =
        workspace_write_cap_sids_for_path codex_home workspace
          [ workspace; active_root ] deny_path
      in
      deny_sids = [ active_sid ]
      && not (List.mem workspace_sid deny_sids)
      && not (List.mem stale_sid deny_sids)
      && not (List.mem caps.A.workspace deny_sids))

let check_deny_path_outside_active_roots_falls_back_to_all_active_root_sids
    () =
  deny_path_case (fun tmp ->
      let codex_home = join tmp "codex-home" in
      let workspace = join tmp "workspace" in
      let active_root = join tmp "active-root" in
      let stale_root = join tmp "stale-root" in
      let deny_path = join tmp "outside-deny" in
      mkdir_p codex_home;
      mkdir_p workspace;
      mkdir_p active_root;
      mkdir_p stale_root;
      mkdir_p deny_path;
      let stale_sid =
        A.workspace_write_cap_sid_for_root codex_home workspace
          stale_root
      in
      let active_sid =
        A.workspace_write_cap_sid_for_root codex_home workspace
          active_root
      in
      let workspace_sid =
        A.workspace_write_cap_sid_for_root codex_home workspace
          workspace
      in
      let caps = A.load_or_create_cap_sids codex_home in
      let deny_sids =
        workspace_write_cap_sids_for_path codex_home workspace
          [ workspace; active_root ] deny_path
      in
      List.length deny_sids = 2
      && List.mem workspace_sid deny_sids
      && List.mem active_sid deny_sids
      && not (List.mem stale_sid deny_sids)
      && not (List.mem caps.A.workspace deny_sids))

let check_deny_path_includes_nested_active_root_sid () =
  deny_path_case (fun tmp ->
      let codex_home = join tmp "codex-home" in
      let workspace = join tmp "workspace" in
      let protected_dir = join workspace ".codex" in
      let nested_root = join protected_dir "nested-root" in
      mkdir_p codex_home;
      mkdir_p workspace;
      mkdir_p nested_root;
      let workspace_sid =
        A.workspace_write_cap_sid_for_root codex_home workspace
          workspace
      in
      let nested_sid =
        A.workspace_write_cap_sid_for_root codex_home workspace
          nested_root
      in
      let deny_sids =
        workspace_write_cap_sids_for_path codex_home workspace
          [ workspace; nested_root ] protected_dir
      in
      deny_sids = [ workspace_sid; nested_sid ])

let checks =
  [ ("framed_round_trip", check_framed_round_trip ());
    ( "spawn_request_serializes_permission_profile",
      check_spawn_request_serializes_permission_profile () );
    ( "error_payload_serializes_stage_and_windows_error_code",
      check_error_payload_serializes_stage_and_windows_error_code () );
    ( "logon_policy_denial_explains_why_the_command_cannot_start",
      check_logon_policy_denial_explains_why_the_command_cannot_start () );
    ( "logon_service_already_running_retries_once_without_refresh",
      check_logon_service_already_running_retries_once_without_refresh
        () );
    ( "logon_service_already_running_stops_after_two_failures",
      check_logon_service_already_running_stops_after_two_failures () );
    ( "child_service_already_running_does_not_replay_command",
      check_child_service_already_running_does_not_replay_command () );
    ( "refreshable_sandbox_creds_error_recognizes_credential_and_child_start_failures",
      check_refreshable_sandbox_creds_error_recognizes_credential_and_child_start_failures
        () );
    ( "helper_bin_dir_is_under_sandbox_bin",
      check_helper_bin_dir_is_under_sandbox_bin () );
    ( "registered_request_does_not_materialize_or_replace_a_missing_source",
      check_registered_request_does_not_materialize_or_replace_a_missing_source
        () );
    ( "legacy_request_materializes_the_same_source",
      check_legacy_request_materializes_the_same_source () );
    ("copy_runner_into_shared_bin_dir",
     check_copy_runner_into_shared_bin_dir ());
    ( "helper_source_lookup_checks_resource_dir",
      check_helper_source_lookup_checks_resource_dir () );
    ( "helper_source_lookup_checks_package_resource_dir_for_bin_exe",
      check_helper_source_lookup_checks_package_resource_dir_for_bin_exe
        () );
    ( "helper_source_lookup_resolves_bin_junctions",
      check_helper_source_lookup_resolves_bin_junctions () );
    ( "helper_source_lookup_prefers_package_resource_dir_over_bin_resource_dir",
      check_helper_source_lookup_prefers_package_resource_dir_over_bin_resource_dir
        () );
    ( "helper_source_lookup_prefers_direct_sibling_over_resource_dir",
      check_helper_source_lookup_prefers_direct_sibling_over_resource_dir
        () );
    ( "helper_version_suffix_uses_cli_version_or_dev_build_metadata",
      check_helper_version_suffix_uses_cli_version_or_dev_build_metadata
        () );
    ( "materialized_file_name_adds_suffix_before_extension",
      check_materialized_file_name_adds_suffix_before_extension () );
    ( "remove_sandbox_users_file_deletes_existing_file",
      check_remove_sandbox_users_file_deletes_existing_file () );
    ( "remove_sandbox_users_file_ignores_missing_file",
      check_remove_sandbox_users_file_ignores_missing_file () );
    ( "preserving_proxy_settings_uses_the_existing_marker",
      check_preserving_proxy_settings_uses_the_existing_marker () );
    ( "guardian_preserve_mode_does_not_churn_marker_with_empty_proxy_ports",
      check_guardian_preserve_mode_does_not_churn_marker_with_empty_proxy_ports
        () );
    ( "blocked_loopback_tcp_ranges_preserve_configured_proxy_ports",
      check_blocked_loopback_tcp_ranges_preserve_configured_proxy_ports
        () );
    ( "local_policy_modify_state_accepts_effective_policy",
      check_local_policy_modify_state_accepts_effective_policy () );
    ( "local_policy_modify_state_rejects_ineffective_policy",
      check_local_policy_modify_state_rejects_ineffective_policy () );
    ( "local_policy_modify_state_rejects_partial_profile_coverage",
      check_local_policy_modify_state_rejects_partial_profile_coverage () );
    ("payload_defaults_otel_absent",
     check_payload_defaults_otel_absent ());
    ( "profile_access_tracks_policy_and_working_directory",
      check_profile_access_tracks_policy_and_working_directory () );
    ( "payload_accepts_provision_only_mode",
      check_payload_accepts_provision_only_mode () );
    ( "payload_accepts_interactive_provision_mode",
      check_payload_accepts_interactive_provision_mode () );
    ("payload_accepts_otel_settings",
     check_payload_accepts_otel_settings ());
    ( "write_root_refresh_replaces_stale_delete_child_grant",
      check_write_root_refresh_replaces_stale_delete_child_grant () );
    ( "write_root_refresh_checks_each_sid",
      check_write_root_refresh_checks_each_sid () );
    ( "write_root_refresh_ignores_inherited_delete_child_grant",
      check_write_root_refresh_ignores_inherited_delete_child_grant () );
    ( "deny_path_under_active_root_uses_only_matching_root_sid",
      check_deny_path_under_active_root_uses_only_matching_root_sid () );
    ( "deny_path_outside_active_roots_falls_back_to_all_active_root_sids",
      check_deny_path_outside_active_roots_falls_back_to_all_active_root_sids
        () );
    ( "deny_path_includes_nested_active_root_sid",
      check_deny_path_includes_nested_active_root_sid () ) ]
