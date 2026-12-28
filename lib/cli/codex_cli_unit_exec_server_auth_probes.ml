(* Cli unit-test surface, twenty-second executable-pinning
   round (2026-12-27; upstream 52baeae).  Cli denominator
   447 closed 447/447 (round 14); adjacent utils/cli 28/28
   (round 15), websocket-auth 14/14 (round 18), execpolicy
   38/38 (rounds 19-20), exec-server-cli config+args 20/38
   (round 21), separate calibers, never mixed.  This round
   pins the remaining exec-server-cli adjacent unit tests
   executably: exec_server_auth_tests.rs (12),
   exec_server_credential_tests.rs (5),
   exec_server_telemetry_tests.rs (1), closing the series
   at 38/38.  Expectations are upstream semantics 1:1,
   assertions never loosened; negative neighbours and
   parameter differentials are pinned alongside.
   Lion classes: A pure identity/frame/signing semantics;
   B real pipe/filesystem/thread fixtures with injected
   whoami/OAuth/AWS-loader transport (mock IO only);
   C/D none.  Skip count: 0. *)

open Codex_cli_parse

module A = Exec_server_auth_bodies
module W = Websocket_tunnel_auth
module J = Exec_events

let () = Sys.set_signal Sys.sigpipe Sys.Signal_ignore

let checks = ref []
let check name ok = checks := (name, ok) :: !checks

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let b64url s =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
  in
  let n = String.length s in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then (
      let a = Char.code s.[i] in
      let b = if i + 1 < n then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      if i + 1 < n then
        Buffer.add_char buf alphabet.[((b land 15) lsl 2) lor (c lsr 6)];
      if i + 2 < n then Buffer.add_char buf alphabet.[c land 63];
      go (i + 3))
  in
  go 0;
  Buffer.contents buf

let jwt_of_payload payload =
  b64url "{\"alg\":\"HS256\",\"typ\":\"JWT\"}"
  ^ "." ^ b64url payload ^ "." ^ b64url "signature"

let temp_home () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-ut22-%d-%d" (Unix.getpid ())
         (Random.int 1_000_000_000))
  in
  Unix.mkdir dir 0o700;
  dir

let write_file path content =
  let oc = open_out_bin path in
  output_string oc content;
  close_out oc

let read_file path = A.read_file path

let auth_path home = Filename.concat home "auth.json"

let write_chatgpt_auth_claims home token account claims =
  let id_token =
    jwt_of_payload
      ("{\"https://api.openai.com/auth\":" ^ claims ^ "}")
  in
  let account_json =
    match account with
    | Some account -> J.Json_string account
    | None -> J.Json_null
  in
  write_file (auth_path home)
    (A.json_serialize
       (J.Json_object
          [
            ("auth_mode", J.Json_string "chatgpt");
            ( "tokens",
              J.Json_object
                [
                  ("id_token", J.Json_string id_token);
                  ("access_token", J.Json_string token);
                  ("refresh_token", J.Json_string "test-refresh-token");
                  ("account_id", account_json);
                ] );
            ("last_refresh", J.Json_string (A.rfc3339_now ()));
          ]))

let write_chatgpt_auth home token account =
  write_chatgpt_auth_claims home token (Some account)
    "{\"chatgpt_user_id\":\"user\",\"chatgpt_plan_type\":\"pro\"}"

let stored_provider ?timeout_secs home transport =
  let manager = A.auth_manager_create ~home ~transport in
  match A.manager_cached manager with
  | Some expected -> (
      match A.chatgpt_auth_provider ?timeout_secs manager expected with
      | Ok provider -> Some (manager, provider)
      | Error _ -> None)
  | None -> None

let apply provider = A.executor_apply_auth_headers provider []
let authorization headers = A.header_get headers "authorization"

let is_build (r : (_, A.auth_error) result) =
  match r with Error (A.Build _) -> true | _ -> false

let is_transient (r : (_, A.auth_error) result) =
  match r with Error (A.Transient _) -> true | _ -> false

(* ---------- credential pipe (5 upstream) ---------- *)

let credential_frame env token expires =
  A.json_serialize
    (J.Json_object
       [
         ("version", J.Json_number "1");
         ("environment_id", J.Json_string env);
         ("token", J.Json_string token);
         ("expires_at", J.Json_number (Int64.to_string expires));
       ])
  ^ "\n"

let write_fd fd text =
  ignore (Unix.write_substring fd text 0 (String.length text))

let credential_pipe () =
  let read_fd, write_fd_ = Unix.pipe () in
  let pipe =
    A.credential_spawn_with_reader ~environment_id:"env-a" read_fd
  in
  (write_fd_, pipe)

let wait_closed pipe =
  A.latch_wait_timeout pipe.A.pipe_parent_closed 2. <> None

let credential_tests () =
  let expires =
    Int64.add (Result.get_ok (A.unix_timestamp ())) 60L
  in
  (* waits_for_initial_rotation_replaces_token_and_eof_clears_auth *)
  let writer, pipe = credential_pipe () in
  let provider = pipe.A.pipe_provider in
  check "cred initial timeout"
    (A.credential_wait_initial_with_timeout provider 0.005
     = Error W.Cred_initial_timeout);
  check "cred pending auth rejected"
    (is_build (A.credential_add_auth_headers provider []));
  write_fd writer (credential_frame "env-a" "first-scoped-token" expires);
  check "cred wait initial ok"
    (A.credential_wait_initial provider = Ok ());
  (match A.credential_add_auth_headers provider [] with
  | Ok headers ->
      check "cred first bearer"
        (List.length headers = 1
        && authorization headers = Some "Bearer first-scoped-token"
        && (List.hd headers).A.h_sensitive
        && not
             (contains
                (A.credential_provider_debug provider
                ^ A.headers_debug headers)
                "first-scoped-token"));
      check "cred refresh same token false"
        (not (A.credential_refresh_after_unauthorized provider headers));
      write_fd writer
        (credential_frame "env-a" "rotated-scoped-token" expires);
      (* rotation is published by the reader thread *)
      let rec wait_rotated tries =
        match A.credential_add_auth_headers provider [] with
        | Ok current
          when authorization current
               = Some "Bearer rotated-scoped-token" ->
            Some current
        | _ ->
            if tries = 0 then None
            else (
              Thread.delay 0.005;
              wait_rotated (tries - 1))
      in
      (match wait_rotated 200 with
      | Some current ->
          check "cred rotated bearer"
            (List.length current = 1
            && (List.hd current).A.h_sensitive);
          check "cred refresh after rotation true"
            (A.credential_refresh_after_unauthorized provider headers);
          check "cred refresh current false"
            (not
               (A.credential_refresh_after_unauthorized provider current));
          Unix.close writer;
          check "cred eof parent closed" (wait_closed pipe);
          check "cred eof clears auth"
            (is_build (A.credential_add_auth_headers provider []));
          check "cred eof refresh false"
            (not
               (A.credential_refresh_after_unauthorized provider current));
          check "cred eof no pipe failure"
            (A.credential_check_pipe_failure provider = Ok ())
      | None -> check "cred rotation published" false)
  | Error _ -> check "cred first headers" false);
  (* malformed_rotations_latch_failure_and_clear_existing_credential *)
  let oversized = String.make W.credential_max_frame_bytes 'x' ^ "\n" in
  List.iter
    (fun (label, bad_frame, error) ->
      let writer, pipe = credential_pipe () in
      write_fd writer
        (credential_frame "env-a" "initial-scoped-token" expires);
      ignore (A.credential_wait_initial pipe.A.pipe_provider);
      write_fd writer bad_frame;
      check ("cred malformed terminates " ^ label) (wait_closed pipe);
      (match A.credential_add_auth_headers pipe.A.pipe_provider [] with
      | Error auth_error ->
          check ("cred malformed rejects " ^ label)
            (not
               (contains (A.auth_error_message auth_error) "do-not-log")
            && not
                 (contains (A.auth_error_message auth_error)
                    "initial-scoped-token"))
      | Ok _ -> check ("cred malformed rejects " ^ label) false);
      check ("cred malformed latches " ^ label)
        (A.credential_check_pipe_failure pipe.A.pipe_provider
         = Error error);
      check ("cred malformed refresh false " ^ label)
        (not
           (A.credential_refresh_after_unauthorized pipe.A.pipe_provider
              []));
      (try
         write_fd writer
           (credential_frame "env-a" "later-scoped-token" expires)
       with Unix.Unix_error _ -> ());
      Thread.delay 0.02;
      check ("cred malformed stays latched " ^ label)
        (A.credential_check_pipe_failure pipe.A.pipe_provider
         = Error error);
      (try Unix.close writer with Unix.Unix_error _ -> ()))
    [
      ( "wrong env",
        credential_frame "env-b" "do-not-log-cross-env" expires,
        W.Cred_wrong_environment );
      ( "expired",
        credential_frame "env-a" "do-not-log-expired" 1L,
        W.Cred_expired );
      ( "newline token",
        credential_frame "env-a" "invalid\ntoken" expires,
        W.Cred_invalid_frame );
      ("malformed", "invalid do-not-log-malformed\n", W.Cred_invalid_frame);
      ("empty line", "\n", W.Cred_invalid_frame);
      ("oversized", oversized, W.Cred_frame_too_large);
    ];
  (* eof_before_a_complete_frame_never_authenticates *)
  List.iter
    (fun (label, bytes, expected) ->
      let writer, pipe = credential_pipe () in
      if bytes <> "" then write_fd writer bytes;
      Unix.close writer;
      check ("cred eof partial closed " ^ label) (wait_closed pipe);
      check ("cred eof partial wait " ^ label)
        (A.credential_wait_initial pipe.A.pipe_provider = Error expected);
      check ("cred eof partial auth " ^ label)
        (is_build (A.credential_add_auth_headers pipe.A.pipe_provider [])))
    [
      ("empty", "", W.Cred_closed);
      ( "no newline",
        String.sub
          (credential_frame "env-a" "scoped-token" expires)
          0
          (String.length
             (credential_frame "env-a" "scoped-token" expires)
          - 1),
        W.Cred_invalid_frame );
    ];
  (* expiry_is_checked_again_on_every_request *)
  let now = Result.get_ok (A.unix_timestamp ()) in
  let provider =
    A.credential_provider_of_state
      (A.Cred_active { token = "scoped-token"; expires_at = now })
  in
  check "cred expiry boundary wait"
    (A.credential_wait_initial provider = Error W.Cred_expired);
  check "cred expiry boundary auth"
    (is_build (A.credential_add_auth_headers provider []));
  check "cred expiry refresh false"
    (not (A.credential_refresh_after_unauthorized provider []));
  A.credential_publish provider
    (A.Cred_active
       { token = "scoped-token"; expires_at = Int64.add now 60L });
  check "cred rotation restores auth"
    (match A.credential_add_auth_headers provider [] with
    | Ok headers -> authorization headers = Some "Bearer scoped-token"
    | Error _ -> false);
  (* parser_rejects_unsupported_schema_without_exposing_input *)
  List.iter
    (fun (label, frame) ->
      match A.credential_parse_frame ~now frame "env-a" with
      | Error error ->
          check ("cred parser rejects " ^ label)
            (error = W.Cred_invalid_frame
            && not (contains (W.credential_error_display error) "secret"))
      | Ok _ -> check ("cred parser rejects " ^ label) false)
    [
      ( "version 2",
        Printf.sprintf
          "{\"version\":2,\"environment_id\":\"env-a\",\"token\":\"secret\",\"expires_at\":%Ld}"
          expires );
      ( "unknown field",
        Printf.sprintf
          "{\"version\":1,\"environment_id\":\"env-a\",\"token\":\"secret\",\"expires_at\":%Ld,\"unexpected\":true}"
          expires );
      ( "negative expiry",
        "{\"version\":1,\"environment_id\":\"env-a\",\"token\":\"secret\",\"expires_at\":-1}"
      );
      ( "space token",
        Printf.sprintf
          "{\"version\":1,\"environment_id\":\"env-a\",\"token\":\" \",\"expires_at\":%Ld}"
          expires );
      ( "spaced token",
        Printf.sprintf
          "{\"version\":1,\"environment_id\":\"env-a\",\"token\":\"secret token\",\"expires_at\":%Ld}"
          expires );
      ( "non-ascii token",
        Printf.sprintf
          "{\"version\":1,\"environment_id\":\"env-a\",\"token\":\"secret-\xe2\x98\x83\",\"expires_at\":%Ld}"
          expires );
      ( "duplicate field",
        Printf.sprintf
          "{\"version\":1,\"version\":1,\"environment_id\":\"env-a\",\"token\":\"secret\",\"expires_at\":%Ld}"
          expires );
      ( "missing field",
        Printf.sprintf
          "{\"version\":1,\"environment_id\":\"env-a\",\"expires_at\":%Ld}"
          expires );
      ( "float expiry",
        Printf.sprintf
          "{\"version\":1,\"environment_id\":\"env-a\",\"token\":\"secret\",\"expires_at\":%Ld.5}"
          expires );
      ( "string version",
        Printf.sprintf
          "{\"version\":\"1\",\"environment_id\":\"env-a\",\"token\":\"secret\",\"expires_at\":%Ld}"
          expires );
    ];
  (* neighbours / parameter differentials *)
  check "cred parse expiry equals now expired"
    (A.credential_parse_frame ~now
       (credential_frame "env-a" "scoped-token" now)
       "env-a"
     = Error W.Cred_expired);
  check "cred parse expiry now+1 active"
    (match
       A.credential_parse_frame ~now
         (credential_frame "env-a" "scoped-token" (Int64.add now 1L))
         "env-a"
     with
    | Ok (A.Cred_active _) -> true
    | _ -> false);
  check "cred parse empty environment wrong-env"
    (A.credential_parse_frame ~now
       (credential_frame "" "scoped-token" expires)
       ""
     = Error W.Cred_wrong_environment);
  check "cred parse graphic neighbours"
    (match
       A.credential_parse_frame ~now
         (credential_frame "env-a" "!~" expires)
         "env-a"
     with
    | Ok (A.Cred_active _) -> true
    | _ -> false);
  (* exact-size frame accepted, one byte over rejected *)
  let base = credential_frame "env-a" "" expires in
  let pad = W.credential_max_frame_bytes - String.length base in
  let exact =
    credential_frame "env-a" (String.make pad 't') expires
  in
  check "cred exact max frame length"
    (String.length exact = W.credential_max_frame_bytes);
  let writer, pipe = credential_pipe () in
  write_fd writer exact;
  check "cred exact max frame accepted"
    (A.credential_wait_initial pipe.A.pipe_provider = Ok ());
  write_fd writer (credential_frame "env-a" (String.make (pad + 1) 't') expires);
  check "cred max+1 frame too large"
    (wait_closed pipe
    && A.credential_check_pipe_failure pipe.A.pipe_provider
       = Error W.Cred_frame_too_large);
  (try Unix.close writer with Unix.Unix_error _ -> ())

(* ---------- telemetry (1 upstream) ---------- *)

let telemetry_tests () =
  (* parent_disconnect_still_stops_executor_after_signal_listener_error *)
  let parent = A.latch_create () in
  let shutdown = A.latch_create () in
  let signal : (unit, string) result A.latch = A.latch_create () in
  A.latch_set signal (Error "signal listener failed");
  let result = A.latch_create () in
  let _thread =
    Thread.create
      (fun () ->
        A.latch_set result
          (A.run_until_shutdown_with_signals
             ~run:(fun () ->
               ignore (A.latch_wait shutdown);
               Ok ())
             ~parent_disconnected:(Some parent)
             ~shutdown_signal:signal
             (A.Shutdown_graceful (fun () -> A.latch_set shutdown ()))))
      ()
  in
  Thread.delay 0.05;
  check "telemetry signal error alone does not stop"
    (A.latch_peek result = None);
  A.latch_set parent ();
  check "telemetry parent disconnect stops after signal error"
    (A.latch_wait_timeout result 1. = Some (Ok ()));
  (* neighbours *)
  let signal : (unit, string) result A.latch = A.latch_create () in
  A.latch_set signal (Ok ());
  let shutdown = A.latch_create () in
  check "telemetry signal ok graceful"
    (A.run_until_shutdown_with_signals
       ~run:(fun () ->
         ignore (A.latch_wait shutdown);
         Ok ())
       ~parent_disconnected:None ~shutdown_signal:signal
       (A.Shutdown_graceful (fun () -> A.latch_set shutdown ()))
     = Ok ());
  let signal : (unit, string) result A.latch = A.latch_create () in
  check "telemetry run error returned"
    (A.run_until_shutdown_with_signals
       ~run:(fun () -> Error "run failed")
       ~parent_disconnected:None ~shutdown_signal:signal
       A.Shutdown_immediate
     = Error "run failed");
  let parent = A.latch_create () in
  A.latch_set parent ();
  let signal : (unit, string) result A.latch = A.latch_create () in
  let started = Unix.gettimeofday () in
  check "telemetry immediate does not await run"
    (A.run_until_shutdown_with_signals
       ~run:(fun () ->
         Thread.delay 5.;
         Ok ())
       ~parent_disconnected:(Some parent) ~shutdown_signal:signal
       A.Shutdown_immediate
     = Ok ()
    && Unix.gettimeofday () -. started < 2.);
  let signal : (unit, string) result A.latch = A.latch_create () in
  A.latch_set signal (Error "listener failed");
  check "telemetry signal error then run finishes"
    (A.run_until_shutdown_with_signals
       ~run:(fun () ->
         Thread.delay 0.05;
         Error "done")
       ~parent_disconnected:None ~shutdown_signal:signal
       A.Shutdown_immediate
     = Error "done")

(* ---------- chatgpt executor auth (9 upstream) ---------- *)

let no_transport = A.unavailable_transport

let chatgpt_tests () =
  (* chatgpt_executor_follows_disk_rotation_without_restart *)
  let home = temp_home () in
  write_chatgpt_auth home "initial-token" "account";
  (match stored_provider home no_transport with
  | None -> check "auth rotation provider" false
  | Some (_, provider) ->
      List.iter
        (fun token ->
          write_chatgpt_auth home token "account";
          check ("auth rotation follows " ^ token)
            (match apply provider with
            | Ok headers ->
                A.headers_equal headers
                  [
                    A.header "authorization" ("Bearer " ^ token);
                    A.header "chatgpt-account-id" "account";
                  ]
            | Error _ -> false))
        [ "initial-token"; "rotated-token"; "rotated-again" ]);
  (* chatgpt_executor_rejects_account_switch_and_recovers *)
  let home = temp_home () in
  write_chatgpt_auth home "initial-token" "account";
  (match stored_provider home no_transport with
  | None -> check "auth account switch provider" false
  | Some (_, provider) -> (
      match A.executor_to_auth_headers provider with
      | Error _ -> check "auth account switch initial headers" false
      | Ok rejected ->
          write_chatgpt_auth home "other-token" "other-account";
          check "auth account switch refresh false"
            (not
               (A.executor_refresh_after_unauthorized provider rejected));
          check "auth account switch apply rejected"
            (is_build (apply provider));
          check "auth account switch sync rejected"
            (Result.is_error (A.executor_to_auth_headers provider));
          write_chatgpt_auth home "restored-token" "account";
          check "auth account restored refresh true"
            (A.executor_refresh_after_unauthorized provider rejected);
          check "auth account restored bearer"
            (match apply provider with
            | Ok headers ->
                authorization headers = Some "Bearer restored-token"
            | Error _ -> false)));
  (* chatgpt_executor_does_not_reuse_credentials_after_logout *)
  let home = temp_home () in
  write_chatgpt_auth home "initial-token" "account";
  (match stored_provider home no_transport with
  | None -> check "auth logout provider" false
  | Some (_, provider) ->
      Unix.unlink (auth_path home);
      check "auth logout apply rejected" (is_build (apply provider));
      check "auth logout sync rejected"
        (Result.is_error (A.executor_to_auth_headers provider)));
  (* executor_rejects_incomplete_or_empty_bearer *)
  List.iter
    (fun missing_refresh ->
      let home = temp_home () in
      write_chatgpt_auth home "initial" "account";
      match stored_provider home no_transport with
      | None -> check "auth incomplete provider" false
      | Some (_, provider) ->
          let content = Option.get (read_file (auth_path home)) in
          let fields =
            Option.get
              (Option.bind (A.json_parse content) A.json_fields)
          in
          let fields =
            if missing_refresh then
              List.filter (fun (k, _) -> k <> "last_refresh") fields
            else
              List.map
                (fun (k, v) ->
                  if k = "tokens" then
                    match v with
                    | J.Json_object tf ->
                        ( k,
                          J.Json_object
                            (List.map
                               (fun (tk, tv) ->
                                 if tk = "access_token" then
                                   (tk, J.Json_string "")
                                 else (tk, tv))
                               tf) )
                    | _ -> (k, v)
                  else (k, v))
                fields
          in
          write_file (auth_path home)
            (A.json_serialize (J.Json_object fields));
          check
            (if missing_refresh then "auth missing last_refresh build"
             else "auth empty bearer build")
            (is_build (apply provider)))
    [ true; false ];
  (* chatgpt_executor_rejects_rotation_with_incomplete_identity *)
  List.iter
    (fun (label, account, user_json) ->
      let home = temp_home () in
      let claims =
        Printf.sprintf "{\"chatgpt_user_id\":%s}" user_json
      in
      write_chatgpt_auth_claims home "initial" account claims;
      match stored_provider home no_transport with
      | None -> check ("auth incomplete identity provider " ^ label) false
      | Some (_, provider) ->
          check ("auth incomplete identity initial ok " ^ label)
            (Result.is_ok (apply provider));
          (match A.executor_to_auth_headers provider with
          | Ok headers ->
              check ("auth incomplete identity refresh false " ^ label)
                (not
                   (A.executor_refresh_after_unauthorized provider headers))
          | Error _ ->
              check ("auth incomplete identity headers " ^ label) false);
          write_chatgpt_auth_claims home "replacement" account claims;
          check ("auth incomplete identity rotation rejected " ^ label)
            (is_build (apply provider));
          check ("auth incomplete identity sync rejected " ^ label)
            (Result.is_error (A.executor_to_auth_headers provider)))
    [
      ("no user", Some "account", "null");
      ("no account", None, "\"user\"");
      ("empty user", Some "account", "\"\"");
      ("blank account", Some " ", "\"user\"");
    ];
  (* chatgpt_executor_rejects_changed_user_and_workspace_policy *)
  List.iter
    (fun (label, claims) ->
      let home = temp_home () in
      write_chatgpt_auth home "initial" "account";
      match stored_provider home no_transport with
      | None -> check ("auth policy provider " ^ label) false
      | Some (_, provider) ->
          write_chatgpt_auth_claims home "replacement" (Some "account")
            claims;
          check ("auth policy change rejected " ^ label)
            (is_build (apply provider));
          check ("auth policy sync rejected " ^ label)
            (Result.is_error (A.executor_to_auth_headers provider)))
    [
      ( "other user",
        "{\"chatgpt_user_id\":\"other-user\",\"chatgpt_plan_type\":\"pro\"}"
      );
      ( "enterprise plan",
        "{\"chatgpt_user_id\":\"user\",\"chatgpt_plan_type\":\"enterprise\"}"
      );
      ( "fedramp",
        "{\"chatgpt_user_id\":\"user\",\"chatgpt_plan_type\":\"pro\",\"chatgpt_account_is_fedramp\":true}"
      );
    ];
  (* chatgpt_executor_rejects_same_owner_agent_identity *)
  let home = temp_home () in
  write_chatgpt_auth_claims home "initial" (Some "test-account-id")
    "{\"chatgpt_user_id\":\"test-user-id\",\"chatgpt_plan_type\":\"pro\"}";
  (match stored_provider home no_transport with
  | None -> check "auth agent identity provider" false
  | Some (_, provider) ->
      write_file (auth_path home)
        (A.json_serialize
           (J.Json_object
              [
                ("auth_mode", J.Json_string "agent_identity");
                ( "agent_identity",
                  J.Json_object
                    [
                      ("account_id", J.Json_string "test-account-id");
                      ("chatgpt_user_id", J.Json_string "test-user-id");
                      ("plan_type", J.Json_string "pro");
                    ] );
              ]));
      check "auth same-owner agent identity rejected"
        (is_build (apply provider));
      check "auth same-owner agent sync rejected"
        (Result.is_error (A.executor_to_auth_headers provider)))

(* concurrent rotation + cancelled caller: mock transport *)

type mock_transport = {
  whoami_counts : (string, int) Hashtbl.t;
  whoami_responses :
    (string, (A.pat_metadata, string) result list ref) Hashtbl.t;
  oauth_count : int ref;
  oauth_response : (string * string option, string) result ref;
}

let pat_metadata () =
  {
    A.pat_email = None;
    pat_user_id = "user";
    pat_account_id = "account";
    pat_plan_type = "pro";
    pat_fedramp = false;
  }

let mock_transport () =
  let whoami_counts = Hashtbl.create 8 in
  let whoami_responses = Hashtbl.create 8 in
  let oauth_count = ref 0 in
  let oauth_response =
    ref (Ok ("refreshed", Some "refreshed-refresh-token"))
  in
  let transport =
    {
      A.whoami =
        (fun token ->
          let count =
            Option.value ~default:0 (Hashtbl.find_opt whoami_counts token)
          in
          Hashtbl.replace whoami_counts token (count + 1);
          match Hashtbl.find_opt whoami_responses token with
          | Some queue -> (
              match !queue with
              | response :: rest ->
                  queue := rest;
                  response
              | [] -> Ok (pat_metadata ()))
          | None -> Ok (pat_metadata ()));
      oauth_refresh =
        (fun _refresh ->
          incr oauth_count;
          !oauth_response);
    }
  in
  ( { whoami_counts; whoami_responses; oauth_count; oauth_response },
    transport )

let whoami_count mock token =
  Option.value ~default:0 (Hashtbl.find_opt mock.whoami_counts token)

let concurrent_apply provider count =
  let go = ref false in
  let results = Array.make count None in
  let threads =
    List.init count (fun i ->
        Thread.create
          (fun () ->
            while not !go do
              Thread.delay 0.001
            done;
            results.(i) <- Some (apply provider))
          ())
  in
  go := true;
  List.iter Thread.join threads;
  Array.to_list results

let concurrent_tests () =
  (* pat mode *)
  let mock, transport = mock_transport () in
  let home = temp_home () in
  write_file (auth_path home) "{\"personal_access_token\":\"at-initial\"}";
  (match stored_provider home transport with
  | None -> check "concurrent pat provider" false
  | Some (_, provider) ->
      write_file (auth_path home)
        "{\"personal_access_token\":\"at-rotated\"}";
      let results = concurrent_apply provider 32 in
      check "concurrent pat all rotated"
        (List.for_all
           (function
             | Some (Ok headers) ->
                 authorization headers = Some "Bearer at-rotated"
             | _ -> false)
           results);
      check "concurrent pat whoami once per token"
        (whoami_count mock "at-initial" = 1
        && whoami_count mock "at-rotated" = 1));
  (* pat-outage mode *)
  let mock, transport = mock_transport () in
  Hashtbl.replace mock.whoami_responses "at-retry-new"
    (ref [ (Error "personal access token metadata request failed with status 503" : (A.pat_metadata, string) result) ]);
  let home = temp_home () in
  write_file (auth_path home)
    "{\"personal_access_token\":\"at-retry-original\"}";
  (match stored_provider home transport with
  | None -> check "concurrent pat outage provider" false
  | Some (_, provider) ->
      write_file (auth_path home)
        "{\"personal_access_token\":\"at-retry-new\"}";
      check "concurrent pat outage transient"
        (is_transient (apply provider));
      check "concurrent pat outage sync rejected"
        (Result.is_error (A.executor_to_auth_headers provider));
      (match apply provider with
      | Ok headers ->
          check "concurrent pat outage recovers"
            (authorization headers = Some "Bearer at-retry-new"
            && (match A.executor_to_auth_headers provider with
               | Ok sync -> A.headers_equal sync headers
               | Error _ -> false))
      | Error _ -> check "concurrent pat outage recovers" false));
  (* agent / kind-switch modes: identity kind pinned, no hydration *)
  List.iter
    (fun mode ->
      let mock, transport = mock_transport () in
      let home = temp_home () in
      write_chatgpt_auth home "initial" "account";
      match stored_provider home transport with
      | None -> check ("concurrent " ^ mode ^ " provider") false
      | Some (_, provider) ->
          if mode = "agent" then
            write_file (auth_path home)
              (A.json_serialize
                 (J.Json_object
                    [
                      ("auth_mode", J.Json_string "agent_identity");
                      ( "agent_identity",
                        J.Json_object
                          [
                            ("account_id", J.Json_string "account");
                            ("chatgpt_user_id", J.Json_string "user");
                            ("plan_type", J.Json_string "pro");
                          ] );
                    ]))
          else
            write_file (auth_path home)
              "{\"personal_access_token\":\"at-initial\"}";
          check ("concurrent " ^ mode ^ " build rejected")
            (is_build (apply provider));
          check ("concurrent " ^ mode ^ " no whoami/oauth")
            (whoami_count mock "at-initial" = 0
            && !(mock.oauth_count) = 0))
    [ "agent"; "kind-switch" ];
  (* chatgpt mode: identity checked before refresh, one refresh *)
  let mock, transport = mock_transport () in
  let home = temp_home () in
  write_chatgpt_auth home "initial" "account";
  (match stored_provider home transport with
  | None -> check "concurrent chatgpt provider" false
  | Some (_, provider) ->
      let expired =
        jwt_of_payload
          (Printf.sprintf "{\"exp\":%d}"
             (int_of_float (Unix.gettimeofday ()) - 60))
      in
      List.iter
        (fun (account, user) ->
          write_chatgpt_auth_claims home expired (Some account)
            (Printf.sprintf
               "{\"chatgpt_user_id\":\"%s\",\"chatgpt_plan_type\":\"pro\"}"
               user);
          let original = read_file (auth_path home) in
          if account <> "account" || user <> "user" then (
            check
              (Printf.sprintf "concurrent identity %s/%s rejected" account
                 user)
              (Result.is_error (apply provider));
            check
              (Printf.sprintf "concurrent identity %s/%s file unchanged"
                 account user)
              (read_file (auth_path home) = original
              && !(mock.oauth_count) = 0)))
        [ ("other-account", "user"); ("account", "other-user"); ("account", "user") ];
      let results = concurrent_apply provider 32 in
      check "concurrent chatgpt all refreshed"
        (List.for_all
           (function
             | Some (Ok headers) ->
                 authorization headers = Some "Bearer refreshed"
             | _ -> false)
           results);
      check "concurrent chatgpt exactly one oauth"
        (!(mock.oauth_count) = 1))

let cancelled_tests () =
  List.iter
    (fun mode ->
      let entered = A.latch_create () in
      let release = A.latch_create () in
      let transport =
        {
          A.whoami = (fun _ -> Error "unused");
          oauth_refresh =
            (fun _ ->
              A.latch_set entered ();
              ignore (A.latch_wait release);
              Ok ("rotated-access", Some "rotated-refresh"));
        }
      in
      let home = temp_home () in
      let token =
        if mode <> "recovery" then
          jwt_of_payload
            (Printf.sprintf "{\"exp\":%d}"
               (int_of_float (Unix.gettimeofday ()) - 60))
        else "initial-access"
      in
      write_chatgpt_auth home token "account";
      let timeout_secs = if mode = "timeout" then Some 0.3 else None in
      match stored_provider ?timeout_secs home transport with
      | None -> check ("cancelled " ^ mode ^ " provider") false
      | Some (_, provider) -> (
          match A.executor_to_auth_headers provider with
          | Error _ -> check ("cancelled " ^ mode ^ " initial headers") false
          | Ok rejected ->
              (* caller starts resolution, then is cancelled:
                 the handle is dropped, never awaited *)
              let _dropped_handle =
                if mode <> "recovery" then
                  A.executor_resolve_async provider None
                else A.executor_resolve_async provider (Some rejected)
              in
              check ("cancelled " ^ mode ^ " refresh entered")
                (A.latch_wait_timeout entered 2. <> None);
              if mode = "timeout" then (
                (* resolution deadline fires while the exchange
                   is still unanswered *)
                check "cancelled timeout transient"
                  (is_transient (apply provider));
                check "cancelled timeout unsettled transient"
                  (is_transient (apply provider));
                write_chatgpt_auth home "fresh-external-access" "account";
                check "cancelled timeout repair usable"
                  (match apply provider with
                  | Ok headers ->
                      authorization headers
                      = Some "Bearer fresh-external-access"
                  | Error _ -> false);
                A.latch_set release ();
                Thread.delay 0.05;
                let stored = Option.get (read_file (auth_path home)) in
                check "cancelled timeout late response discarded"
                  (contains stored "fresh-external-access"
                  && contains stored "test-refresh-token"
                  && not (contains stored "rotated-access")))
              else (
                (match mode with
                | "logout" -> Unix.unlink (auth_path home)
                | "replacement" ->
                    write_chatgpt_auth home "fresh-external-access"
                      "account";
                    let content =
                      Option.get (read_file (auth_path home))
                    in
                    let needle = "test-refresh-token" in
                    let rec find i =
                      if
                        i + String.length needle <= String.length content
                        && String.sub content i (String.length needle)
                           = needle
                      then i
                      else find (i + 1)
                    in
                    let at = find 0 in
                    write_file (auth_path home)
                      (String.sub content 0 at
                      ^ "externally-rotated-refresh"
                      ^ String.sub content
                          (at + String.length needle)
                          (String.length content - at
                         - String.length needle))
                | _ -> ());
                A.latch_set release ();
                if mode = "logout" then (
                  check "cancelled logout build"
                    (is_build (apply provider));
                  check "cancelled logout file not recreated"
                    (not (Sys.file_exists (auth_path home))))
                else
                  let repaired = mode = "replacement" in
                  check ("cancelled " ^ mode ^ " headers")
                    (match apply provider with
                    | Ok headers ->
                        authorization headers
                        = Some
                            (if repaired then
                               "Bearer fresh-external-access"
                             else "Bearer rotated-access")
                    | Error _ -> false);
                  let stored = Option.get (read_file (auth_path home)) in
                  check ("cancelled " ^ mode ^ " stored access")
                    (contains stored
                       (if repaired then "fresh-external-access"
                        else "rotated-access"));
                  check ("cancelled " ^ mode ^ " stored refresh")
                    (contains stored
                       (if repaired then "externally-rotated-refresh"
                        else "rotated-refresh")))))
    [ "proactive"; "recovery"; "logout"; "replacement"; "timeout" ];
  check "executor resolution timeout default 30"
    (A.executor_resolution_timeout_secs = 30.)

(* ---------- SigV4 (3 upstream) ---------- *)

let sigv4_tests () =
  let config =
    {
      A.aws_profile = None;
      A.aws_region = Some "us-east-1";
      A.aws_service = "execute-api";
    }
  in
  let keys =
    {
      A.key_id = "test-access-key";
      A.key_secret = "test-secret-key";
      A.key_session_token = Some "test-session-token";
    }
  in
  match A.aws_context_with_access_keys config keys with
  | Error _ -> check "sigv4 context" false
  | Ok context ->
      let url =
        "https://executor.example.com/connect?environment_id=environment-1"
      in
      let json_body =
        J.Json_object
          [ ("transport", J.Json_string "direct_jsonrpc_v1") ]
      in
      List.iter
        (fun (label, request) ->
          match A.prepare_body_for_send request with
          | Error _ -> check ("sigv4 prepare " ^ label) false
          | Ok (expected_headers, expected_body) -> (
              match A.sigv4_apply_auth context request with
              | Error _ -> check ("sigv4 sign " ^ label) false
              | Ok signed ->
                  check ("sigv4 preserves " ^ label)
                    (signed.A.req_method = request.A.req_method
                    && signed.A.req_url = url
                    && signed.A.req_timeout_secs = Some 3.
                    && signed.A.req_body
                       = Option.map (fun b -> A.Body_raw b) expected_body
                    && signed.A.req_compression = A.Compression_none);
                  check ("sigv4 headers superset " ^ label)
                    (List.for_all
                       (fun h ->
                         A.header_get signed.A.req_headers h.A.h_name
                         = Some h.A.h_value)
                       expected_headers);
                  check ("sigv4 session+date " ^ label)
                    (A.header_get signed.A.req_headers
                       "x-amz-security-token"
                     = Some "test-session-token"
                    && A.header_get signed.A.req_headers "x-amz-date"
                       <> None);
                  check ("sigv4 authorization shape " ^ label)
                    (match
                       A.header_get signed.A.req_headers "authorization"
                     with
                    | Some auth ->
                        String.starts_with ~prefix:"AWS4-HMAC-SHA256 " auth
                        && contains auth
                             "/us-east-1/execute-api/aws4_request"
                    | None -> false);
                  check ("sigv4 re-prepare same body " ^ label)
                    (match A.prepare_body_for_send signed with
                    | Ok (_, body) -> body = expected_body
                    | Error _ -> false)))
        [
          ( "get",
            {
              A.req_method = "GET";
              A.req_url = url;
              A.req_headers =
                [
                  A.header "session_id" "session-1";
                  A.header "x-custom-header" "preserved";
                ];
              A.req_body = None;
              A.req_compression = A.Compression_none;
              A.req_timeout_secs = Some 3.;
            } );
          ( "post json",
            {
              A.req_method = "POST";
              A.req_url = url;
              A.req_headers =
                [
                  A.header "session_id" "session-1";
                  A.header "x-custom-header" "preserved";
                ];
              A.req_body = Some (A.Body_json json_body);
              A.req_compression = A.Compression_none;
              A.req_timeout_secs = Some 3.;
            } );
          ( "post zstd",
            {
              A.req_method = "POST";
              A.req_url = url;
              A.req_headers =
                [
                  A.header "session_id" "session-1";
                  A.header "x-custom-header" "preserved";
                ];
              A.req_body = Some (A.Body_json json_body);
              A.req_compression = A.Compression_zstd;
              A.req_timeout_secs = Some 3.;
            } );
        ];
      (* invalid_signing_request_is_a_permanent_auth_error *)
      check "sigv4 invalid url build"
        (is_build
           (A.sigv4_apply_auth context
              {
                A.req_method = "GET";
                A.req_url = "not a URL";
                A.req_headers = [];
                A.req_body = None;
                A.req_compression = A.Compression_none;
                A.req_timeout_secs = None;
              }));
      check "sigv4 add_auth_headers noop"
        (A.sigv4_add_auth_headers context [ A.header "x" "y" ]
         = Ok [ A.header "x" "y" ]);
      (* zstd frame neighbour: magic + raw-block roundtrip *)
      let frame = A.zstd_encode_raw "{\"transport\":\"direct_jsonrpc_v1\"}" in
      check "sigv4 zstd frame magic"
        (String.sub frame 0 4 = "\x28\xb5\x2f\xfd"
        && contains frame "{\"transport\":\"direct_jsonrpc_v1\"}");
      (* signature parameter differentials at a fixed time *)
      let sign ?(region = "us-east-1") ?(service = "execute-api")
          ?(method_ = "GET") ?(body = "") url =
        let ctx =
          Result.get_ok
            (A.aws_context_with_access_keys
               {
                 A.aws_profile = None;
                 A.aws_region = Some region;
                 A.aws_service = service;
               }
               keys)
        in
        match
          A.aws_sign_at ctx ~method_ ~url ~headers:[] ~body
            ~epoch:1_440_000_000.
        with
        | Ok (_, headers) -> A.header_get headers "authorization"
        | Error _ -> None
      in
      let base = sign url in
      check "sigv4 signature deterministic" (base <> None && base = sign url);
      check "sigv4 signature body differential"
        (sign ~body:"x" url <> base);
      check "sigv4 signature region differential"
        (sign ~region:"eu-west-1" url <> base);
      check "sigv4 signature service differential"
        (sign ~service:"other" url <> base);
      check "sigv4 signature method differential"
        (sign ~method_:"POST" url <> base);
      check "sigv4 signature query order canonical"
        (sign "https://executor.example.com/connect?b=2&a=1"
         = sign "https://executor.example.com/connect?a=1&b=2");
      check "sigv4 signature query value differential"
        (sign "https://executor.example.com/connect?a=2"
         <> sign "https://executor.example.com/connect?a=1");
  (* invalid_signing_configuration_is_rejected *)
  check "sigv4 empty service rejected"
    (A.aws_sigv4_auth_provider
       {
         A.aws_profile = None;
         A.aws_region = Some "us-east-1";
         A.aws_service = " ";
       }
       ~load_profile:(fun _ -> Error A.Aws_missing_profile)
       ~load_default:(fun config ->
         A.aws_context_with_access_keys config
           {
             A.key_id = "k";
             A.key_secret = "s";
             A.key_session_token = None;
           })
     = Error A.Aws_empty_service);
  (* profile preference + trim/filter differentials *)
  let called = ref "" in
  let loader label config =
    called := label ^ ":" ^ Option.value ~default:"-" config.A.aws_profile
      ^ ":" ^ Option.value ~default:"-" config.A.aws_region;
    A.aws_context_with_access_keys config
      { A.key_id = "k"; A.key_secret = "s"; A.key_session_token = None }
  in
  ignore
    (A.aws_sigv4_auth_provider
       {
         A.aws_profile = Some "  prof ";
         A.aws_region = Some " us-east-1 ";
         A.aws_service = "execute-api";
       }
       ~load_profile:(loader "profile") ~load_default:(loader "default"));
  check "sigv4 explicit profile preferred trimmed"
    (!called = "profile:prof:us-east-1");
  ignore
    (A.aws_sigv4_auth_provider
       {
         A.aws_profile = Some "   ";
         A.aws_region = Some "us-east-1";
         A.aws_service = "execute-api";
       }
       ~load_profile:(loader "profile") ~load_default:(loader "default"));
  check "sigv4 blank profile falls to default chain"
    (!called = "default:-:us-east-1")

let probes () =
  Random.init 22;
  checks := [];
  credential_tests ();
  telemetry_tests ();
  chatgpt_tests ();
  concurrent_tests ();
  cancelled_tests ();
  sigv4_tests ();
  List.rev !checks
