(* Provider unit-test surface, round eleven registry.  Semantic
   1:1 pins beyond the 573 cases registered in
   UNIT-TEST-VERDICT.md (denominator 1,254):
   responses-api-proxy remainder — auth_tests.rs (14 of 15),
   github_oidc_tests.rs (8) and dump.rs tests (2); read_api_key
   (8) was registered in round two.  This closes the
   responses-api-proxy crate except the blocked custom-CA case.
   Lion four-class split: pure semantic 6 (debug redaction, CLI
   relations, unsafe OIDC settings, stdin credential bounds and
   read-error wording, dump shaping), mock IO 18 (injected
   transport queue driving the production federated exchange,
   forward, subject-token and dump entries, the tiny_http role
   upstream; real threads for the concurrent-exchange, renewal
   backoff and in-flight-401 cases), blocked 1
   (shared_oidc_transport_honors_custom_ca_in_cli_blocking_
   context: subprocess CA-environment transport surface, not
   decidable at this seam; fail-closed token errors pin here),
   implementation detail 1 arm (header sensitive-bit has no
   occx header representation).  Negative rows are permanent:
   credentials never render in debug/errors/dumps, a federated
   credential never follows a redirect or replays after 401,
   expired/oversized/unsupported exchanges are never cached,
   and a late rejection never invalidates a newer credential.
   Synthetic values only. *)

module RP = Codex_responses_proxy
module T = Codex_transport
module J = Codex_json

let registry_count = 24

let safe probe = try probe () with _ -> false

let contains text sub =
  let n = String.length text and m = String.length sub in
  let rec go i = i + m <= n && (String.sub text i m = sub || go (i + 1)) in
  go 0

let resp ?(headers = []) status body : T.http_response =
  { T.status; headers; body }

let epoch () = int_of_float (Unix.gettimeofday ())

let exchange_body ?(issued = Some "urn:ietf:params:oauth:token-type:access_token")
    token expires_in expires_at =
  let fields =
    [ ("access_token", J.str token); ("token_type", J.str "Bearer") ]
    @ (match issued with
       | Some value -> [ ("issued_token_type", J.str value) ]
       | None -> [])
    @ [ ("expires_in", J.int expires_in); ("expires_at", J.int expires_at) ]
  in
  J.to_string (J.obj fields)

let ok_exchange token =
  resp 200 (exchange_body token 300 (epoch () + 300))

type fixture = {
  state : RP.federated_state;
  auth : RP.auth;
  subjects : int ref;
  subject_override : (unit -> (string, string) result) option ref;
  requests : T.http_request list ref;
  handlers : (T.http_request -> (T.http_response, string) result) list ref;
}

let fixture ?(provider = "ip-test") () =
  let state =
    RP.federated_state_create ~provider ~service_account:"sa-test"
  in
  { state;
    auth = RP.Federated state;
    subjects = ref 0;
    subject_override = ref None;
    requests = ref [];
    handlers = ref [] }

let queue fx handler = fx.handlers := !(fx.handlers) @ [ handler ]

let queue_resp fx response = queue fx (fun _ -> Ok response)

let send fx (req : T.http_request) =
  fx.requests := !(fx.requests) @ [ req ];
  match !(fx.handlers) with
  | handler :: rest ->
      fx.handlers := rest;
      handler req
  | [] -> Error "unexpected request"

let subject fx () =
  match !(fx.subject_override) with
  | Some f -> f ()
  | None ->
      incr fx.subjects;
      Ok (Printf.sprintf "issuer.subject.%d" !(fx.subjects))

let header fx = RP.auth_header ~send:(send fx) ~subject_token:(subject fx) fx.auth

let header_at fx now =
  RP.auth_header_at ~now ~send:(send fx) ~subject_token:(subject fx) fx.auth

let value_of = function Ok h -> Some h.RP.value | Error _ -> None

let error_of = function Ok _ -> None | Error e -> Some e

let header_named headers name =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = name then Some v else None)
    headers

(* recv_exchange upstream: exact request shape, no authorization. *)
let exchange_request_ok (req : T.http_request) subject_value =
  req.T.meth = "POST" && req.T.url = RP.openai_token_url
  && header_named req.T.headers "authorization" = None
  && header_named req.T.headers "content-type" = Some "application/json"
  &&
  match req.T.body with
  | Some body -> (
      match J.of_string body with
      | Ok j ->
          J.to_string j
          = J.to_string
              (J.obj
                 [ ("grant_type",
                    J.str "urn:ietf:params:oauth:grant-type:token-exchange");
                   ("subject_token_type",
                    J.str "urn:ietf:params:oauth:token-type:jwt");
                   ("subject_token", J.str subject_value);
                   ("identity_provider_id", J.str "ip-test");
                   ("service_account_id", J.str "sa-test") ])
      | Error _ -> false)
  | None -> false

let wait_until ?(tries = 500) pred =
  let rec go n =
    if pred () then true
    else if n <= 0 then false
    else begin
      Thread.delay 0.01;
      go (n - 1)
    end
  in
  go tries

type gate = { gmutex : Mutex.t; mutable gopen : bool }

let gate_create () = { gmutex = Mutex.create (); gopen = false }

let gate_open g =
  Mutex.lock g.gmutex;
  g.gopen <- true;
  Mutex.unlock g.gmutex

let gate_is_open g =
  Mutex.lock g.gmutex;
  let v = g.gopen in
  Mutex.unlock g.gmutex;
  v

let gate_wait g = ignore (wait_until (fun () -> gate_is_open g))

let temp_dir tag =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-proxy-%s-%d" tag (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ());
  dir

let read_file path =
  let ic = open_in_bin path in
  let body = really_input_string ic (in_channel_length ic) in
  close_in ic;
  body

let json_file_equals path expected =
  match J.of_string (read_file path) with
  | Ok j -> J.to_string j = J.to_string expected
  | Error _ -> false

let dump_file dir suffix =
  Sys.readdir dir |> Array.to_list
  |> List.filter (fun name ->
         let n = String.length name and m = String.length suffix in
         n >= m && String.sub name (n - m) m = suffix)
  |> List.map (Filename.concat dir)

let probes : (string * bool) list =
  [
    ( "debug_redacts_api_keys_in_both_formats",
      safe (fun () ->
          let auth = RP.Api_key "Bearer test-secret-for-proxy-auth" in
          List.for_all
            (fun output ->
              (not (contains output "test-secret-for-proxy-auth"))
              && contains output "ApiKey" && contains output "[REDACTED]")
            [ RP.auth_debug auth; RP.auth_debug ~pretty:true auth ]
          &&
          let federated = (fixture ()).auth in
          List.for_all
            (fun output ->
              contains output "Federated" && contains output "[REDACTED]")
            [ RP.auth_debug federated; RP.auth_debug ~pretty:true federated ]) );
    ( "oversized_serialized_exchange_request_is_rejected_before_sending",
      safe (fun () ->
          let fx =
            fixture
              ~provider:(String.make (RP.max_exchange_request_bytes / 6 + 1) '\000')
              ()
          in
          error_of (header fx)
          = Some
              (Printf.sprintf
                 "OpenAI workload identity exchange request exceeds %d bytes"
                 RP.max_exchange_request_bytes)
          && fx.state.RP.cached = None && !(fx.requests) = []) );
    ( "oversized_exchange_never_becomes_a_cached_credential",
      safe (fun () ->
          let fx = fixture () in
          let big =
            String.concat "" (List.init RP.max_response_bytes (fun _ -> "secret"))
          in
          queue_resp fx (resp 200 (exchange_body big 300 (epoch () + 300)));
          error_of (header fx)
          = Some "OpenAI workload identity returned an oversized token response"
          && fx.state.RP.cached = None
          && List.length !(fx.requests) = 1
          && exchange_request_ok (List.hd !(fx.requests)) "issuer.subject.1") );
    ( "exchanges_once_for_concurrent_requests_and_renews_with_a_new_subject",
      safe (fun () ->
          let fx = fixture () in
          let attempted = ref 0 in
          let in_flight = ref false in
          let single = ref false in
          queue fx (fun _ ->
              in_flight := true;
              ignore (wait_until (fun () -> !attempted >= 7));
              single := List.length !(fx.requests) = 1;
              Ok (ok_exchange "openai.first.jwt"));
          queue_resp fx (ok_exchange "openai.second.jwt");
          let results = Array.make 8 None in
          let first =
            Thread.create
              (fun () -> results.(0) <- value_of (header fx))
              ()
          in
          ignore (wait_until (fun () -> !in_flight));
          let callers =
            List.init 7 (fun i ->
                Thread.create
                  (fun () ->
                    incr attempted;
                    results.(i + 1) <- value_of (header fx))
                  ())
          in
          Thread.join first;
          List.iter Thread.join callers;
          !single
          && Array.for_all
               (fun v -> v = Some "Bearer openai.first.jwt")
               results
          && begin
               (match fx.state.RP.cached with
                | Some cached ->
                    fx.state.RP.cached <-
                      Some { cached with RP.renew_at = Unix.gettimeofday () }
                | None -> ());
               value_of (header fx) = Some "Bearer openai.second.jwt"
          && List.length !(fx.requests) = 2
               && exchange_request_ok (List.nth !(fx.requests) 1)
                    "issuer.subject.2"
             end) );
    ( "exchange_is_never_cached_if_expired_or_lifetime_exceeds_the_contract",
      safe (fun () ->
          List.for_all
            (fun (expires_in, expires_at, expected) ->
              let fx = fixture () in
              queue_resp fx
                (resp 200
                   (exchange_body "expired.secret.token" expires_in expires_at));
              error_of (header fx) = Some expected
              && fx.state.RP.cached = None)
            [ (3600, epoch () - 1,
               "OpenAI returned an expired workload identity token");
              (0, epoch () + 3600,
               "OpenAI returned an expired workload identity token");
              (3601, epoch () + 7200, "OpenAI returned an invalid token lifetime") ])
    );
    ( "unsupported_or_missing_issued_token_type_is_never_cached_or_echoed",
      safe (fun () ->
          List.for_all
            (fun (issued, expected) ->
              let fx = fixture () in
              queue_resp fx
                (resp 200
                   (exchange_body ~issued "openai.secret.jwt" 300
                      (epoch () + 300)));
              (match error_of (header fx) with
               | Some e ->
                   e = expected
                   && (not (contains e "openai.secret.jwt"))
                   && (not (contains e "echoed.secret.in.type"))
               | None -> false)
              && fx.state.RP.cached = None)
            [ (Some "urn:ietf:params:oauth:token-type:id_token",
               "OpenAI returned an unsupported workload identity token type");
              (Some "echoed.secret.in.type",
               "OpenAI returned an unsupported workload identity token type");
              (None,
               "OpenAI workload identity returned an invalid token response") ])
    );
    ( "absolute_expiry_forces_renewal_and_discards_cached_credential_on_failure",
      safe (fun () ->
          let fx = fixture () in
          queue_resp fx
            (resp 200 (exchange_body "openai.first.jwt" 300 (epoch () + 7200)));
          queue_resp fx (ok_exchange "openai.second.jwt");
          queue_resp fx (resp 503 "");
          let first = value_of (header fx) = Some "Bearer openai.first.jwt" in
          let bounded =
            match fx.state.RP.cached with
            | Some cached ->
                Unix.gettimeofday () < cached.RP.renew_at
                && cached.RP.expires_at <= Unix.gettimeofday () +. 300.0
            | None -> false
          in
          let expire () =
            match fx.state.RP.cached with
            | Some cached ->
                fx.state.RP.cached <- Some { cached with RP.expires_at = 0.0 }
            | None -> ()
          in
          expire ();
          let second = value_of (header fx) = Some "Bearer openai.second.jwt" in
          expire ();
          first && bounded && second
          && error_of (header fx)
             = Some "OpenAI workload identity token request rejected (HTTP 503)"
          && fx.state.RP.cached = None) );
    ( "rejected_renewal_discards_old_credential_and_does_not_log_or_follow_redirect",
      safe (fun () ->
          let fx = fixture () in
          queue_resp fx (ok_exchange "original.token");
          queue_resp fx
            (resp
               ~headers:[ ("Location", "https://example.test/credential-leak") ]
               302 "issuer.subject.2 original.token");
          let first = value_of (header fx) = Some "Bearer original.token" in
          (match fx.state.RP.cached with
           | Some cached ->
               fx.state.RP.cached <-
                 Some { cached with RP.renew_at = Unix.gettimeofday () }
           | None -> ());
          first
          &&
          (match error_of (header fx) with
           | Some e ->
               contains e "302"
               && (not (contains e "issuer.subject.2"))
               && (not (contains e "original.token"))
               && not (contains e "example.test")
           | None -> false)
          && fx.state.RP.cached = None && List.length !(fx.requests) = 2) );
    ( "invalid_subjects_are_rejected_before_exchange",
      safe (fun () ->
          List.for_all
            (fun token_value ->
              let fx = fixture () in
              fx.subject_override := Some (fun () -> Ok token_value);
              error_of (header fx)
              = Some "workload identity source returned an invalid subject token"
              && !(fx.requests) = [])
            [ ""; String.make (RP.max_token_bytes + 1) 'a' ]) );
    ( "forwards_401_without_replay_then_reacquires_but_keeps_token_on_403",
      safe (fun () ->
          let fx = fixture () in
          let upstream = ref [] in
          let upstream_responses =
            ref
              [ resp ~headers:[ ("www-authenticate", "Bearer") ] 401 "rejected";
                resp 403 "forbidden"; resp 200 "success" ]
          in
          queue_resp fx (ok_exchange "openai.first.jwt");
          queue_resp fx (ok_exchange "openai.second.jwt");
          let send_dispatch (req : T.http_request) =
            if req.T.url = RP.openai_token_url then send fx req
            else begin
              upstream := !upstream @ [ req ];
              match !upstream_responses with
              | r :: rest ->
                  upstream_responses := rest;
                  Ok r
              | [] -> Error "unexpected upstream request"
            end
          in
          let forward body =
            RP.forward_request ~send:send_dispatch
              ~auth:fx.auth ~subject_token:(subject fx)
              ~upstream_url:RP.openai_responses_url
              ~host_header:"api.openai.com" ~dumper:None ~meth:"POST"
              ~path:"/v1/responses" ~headers:[] ~body
          in
          let r1 = forward "first" in
          let r2 = forward "second" in
          let r3 = forward "third" in
          let shape r status body =
            match r with
            | Ok (result : RP.forward_result) ->
                result.RP.status = status && result.RP.body = body
            | Error _ -> false
          in
          shape r1 401 "rejected" && shape r2 403 "forbidden"
          && shape r3 200 "success"
          && (match r1 with
              | Ok result ->
                  header_named result.RP.headers "www-authenticate"
                  = Some "Bearer"
              | Error _ -> false)
          && List.map
               (fun (req : T.http_request) ->
                 ( header_named req.T.headers "authorization",
                   Option.value req.T.body ~default:"" ))
               !upstream
             = [ (Some "Bearer openai.first.jwt", "first");
                 (Some "Bearer openai.second.jwt", "second");
                 (Some "Bearer openai.second.jwt", "third") ]
          && !(fx.subjects) = 2) );
    ( "late_rejection_does_not_invalidate_a_newer_credential",
      safe (fun () ->
          let fx = fixture () in
          queue_resp fx (ok_exchange "openai.first.jwt");
          queue_resp fx (ok_exchange "openai.second.jwt");
          match header fx with
          | Error _ -> false
          | Ok original ->
              RP.invalidate_auth_header original;
              (match header fx with
               | Error _ -> false
               | Ok renewed ->
                   renewed.RP.value = "Bearer openai.second.jwt"
                   && begin
                        RP.invalidate_auth_header original;
                        value_of (header fx) = Some renewed.RP.value
                        && List.length !(fx.requests) = 2
                      end)) );
    ( "forwards_401_before_an_inflight_renewal_finishes",
      safe (fun () ->
          let fx = fixture () in
          queue_resp fx (ok_exchange "openai.first.jwt");
          let original = header fx in
          let upstream_gate = gate_create () in
          let upstream_entered = ref false in
          let exchange_gate = gate_create () in
          let exchange_entered = ref false in
          queue fx (fun _ ->
              exchange_entered := true;
              gate_wait exchange_gate;
              Ok (ok_exchange "openai.second.jwt"));
          let send_dispatch (req : T.http_request) =
            if req.T.url = RP.openai_token_url then send fx req
            else begin
              upstream_entered := true;
              gate_wait upstream_gate;
              Ok (resp 401 "rejected")
            end
          in
          let forwarded = ref None in
          let forward_thread =
            Thread.create
              (fun () ->
                forwarded :=
                  Some
                    (RP.forward_request ~send:send_dispatch ~auth:fx.auth
                       ~subject_token:(subject fx)
                       ~upstream_url:RP.openai_responses_url
                       ~host_header:"api.openai.com" ~dumper:None ~meth:"POST"
                       ~path:"/v1/responses" ~headers:[] ~body:"first"))
              ()
          in
          ignore (wait_until (fun () -> !upstream_entered));
          (match original with
           | Ok h -> RP.invalidate_auth_header h
           | Error _ -> ());
          let renewed = ref None in
          let renewal_thread =
            Thread.create (fun () -> renewed := Some (header fx)) ()
          in
          ignore (wait_until (fun () -> !exchange_entered));
          gate_open upstream_gate;
          (* The 401 must arrive before the exchange is released. *)
          let arrived = wait_until (fun () -> !forwarded <> None) in
          gate_open exchange_gate;
          Thread.join forward_thread;
          Thread.join renewal_thread;
          arrived
          && (match !forwarded with
              | Some (Ok (result : RP.forward_result)) ->
                  result.RP.status = 401 && result.RP.body = "rejected"
              | _ -> false)
          && (match !renewed with
              | Some r -> value_of r = Some "Bearer openai.second.jwt"
              | None -> false)
          && value_of (header fx) = Some "Bearer openai.second.jwt") );
    ( "renewal_backoff_starts_after_a_slow_exchange_fails",
      safe (fun () ->
          let fx = fixture () in
          let started = Unix.gettimeofday () in
          let clock = ref started in
          queue_resp fx (ok_exchange "openai.first.jwt");
          queue fx (fun _ ->
              clock := started +. 10.0;
              Ok (resp 503 "temporarily unavailable"));
          (match header_at fx (fun () -> !clock) with
           | Ok h -> RP.invalidate_auth_header h
           | Error _ -> ());
          let failure = header_at fx (fun () -> !clock) in
          error_of failure
          = Some "OpenAI workload identity token request rejected (HTTP 503)"
          && (match fx.state.RP.renewal_failure with
              | Some (retry_at, delay) ->
                  retry_at = started +. 11.0 && delay = 1.0
              | None -> false)
          && error_of (header_at fx (fun () -> started +. 11.0 -. 0.001))
             = Some
                 "workload identity renewal temporarily unavailable; retry later")
    );
    ( "concurrent_renewal_failure_backs_off_caps_and_resets_after_success",
      safe (fun () ->
          let fx = fixture () in
          queue_resp fx (ok_exchange "openai.first.jwt");
          for _ = 1 to 7 do
            queue_resp fx
              (resp 503 "private-issuer-token openai.first.jwt")
          done;
          queue_resp fx (ok_exchange "openai.recovered.jwt");
          queue_resp fx (resp 503 "private-issuer-token");
          let original = header fx in
          let now = ref (Unix.gettimeofday ()) in
          (match fx.state.RP.cached with
           | Some cached ->
               fx.state.RP.cached <- Some { cached with RP.renew_at = !now }
           | None -> ());
          let go = ref false in
          let errors = Array.make 8 "" in
          let callers =
            List.init 8 (fun i ->
                Thread.create
                  (fun () ->
                    ignore (wait_until (fun () -> !go));
                    errors.(i) <-
                      Option.value
                        (error_of (header_at fx (fun () -> !now)))
                        ~default:"")
                  ())
          in
          go := true;
          List.iter Thread.join callers;
          let count sub =
            Array.fold_left
              (fun acc e -> if contains e sub then acc + 1 else acc)
              0 errors
          in
          let concurrent_ok =
            count "503" = 1 && count "retry later" = 7
            && Array.for_all
                 (fun e ->
                   (not (contains e "private-issuer-token"))
                   && not (contains e "openai.first.jwt"))
                 errors
          in
          (match original with
           | Ok h -> RP.invalidate_auth_header h
           | Error _ -> ());
          let during_backoff =
            match error_of (header_at fx (fun () -> !now)) with
            | Some e -> contains e "retry later"
            | None -> false
          in
          let elapse expected_delay =
            match fx.state.RP.renewal_failure with
            | Some (retry_at, delay) ->
                now := retry_at;
                delay = expected_delay
            | None -> false
          in
          let ladder =
            List.for_all
              (fun seconds ->
                elapse (float_of_int seconds)
                && (match error_of (header_at fx (fun () -> !now)) with
                    | Some e -> contains e "503"
                    | None -> false)
                && match error_of (header_at fx (fun () -> !now)) with
                   | Some e -> contains e "retry later"
                   | None -> false)
              [ 1; 2; 4; 8; 16; 30 ]
          in
          let capped = elapse 30.0 in
          let renewed = header_at fx (fun () -> !now) in
          let recovered =
            value_of renewed = Some "Bearer openai.recovered.jwt"
            && fx.state.RP.renewal_failure = None
          in
          (match renewed with
           | Ok h -> RP.invalidate_auth_header h
           | Error _ -> ());
          concurrent_ok && during_backoff && ladder && capped && recovered
          && (match error_of (header_at fx (fun () -> !now)) with
              | Some e -> contains e "503"
              | None -> false)
          && (match error_of (header_at fx (fun () -> !now)) with
              | Some e -> contains e "retry later"
              | None -> false)
          && elapse 1.0) );
    ( "cli_requires_complete_oidc_configuration_and_keeps_api_key_default",
      safe (fun () ->
          let flags =
            [ "--github-oidc"; "--oidc-audience"; "https://api.openai.com/v1";
              "--identity-provider-id"; "ip-test"; "--service-account-id";
              "sa-test"; "--github-oidc-request-url";
              "https://example.github.test/oidc?opaque=1" ]
          in
          let default_ok =
            match RP.parse_args [] with
            | Ok args -> not args.RP.github_oidc
            | Error _ -> false
          in
          let complete_ok =
            match RP.parse_args flags with
            | Ok args -> args.RP.github_oidc
            | Error _ -> false
          in
          let missing_ok =
            List.for_all
              (fun name ->
                let rec drop = function
                  | [] -> []
                  | flag :: _value :: rest when flag = name -> rest
                  | flag :: rest -> flag :: drop rest
                in
                Result.is_error (RP.parse_args (drop flags)))
              [ "--oidc-audience"; "--identity-provider-id";
                "--service-account-id"; "--github-oidc-request-url" ]
          in
          default_ok && complete_ok && missing_ok
          && Result.is_error (RP.parse_args [ "--github-oidc" ])
          && Result.is_error
               (RP.parse_args [ "--oidc-audience"; "openai" ])) );
    ( "oidc_disallows_provider_overrides_before_reading_any_credentials",
      safe (fun () ->
          let flags =
            [ "--github-oidc"; "--oidc-audience"; "https://api.openai.com/v1";
              "--identity-provider-id"; "ip-test"; "--service-account-id";
              "sa-test"; "--github-oidc-request-url";
              "https://example.github.test/oidc?opaque=1"; "--upstream-url";
              "https://example.test/v1/responses" ]
          in
          match
            RP.run_main ~send:(fun _ -> Error "must not send") flags
          with
          | Error e -> contains e "default OpenAI"
          | Ok () -> false) );
    ( "rejects_unsafe_or_empty_oidc_settings_without_echoing_input",
      safe (fun () ->
          List.for_all
            (fun url ->
              match
                RP.github_oidc_request_url_with_audience url
                  "https://api.openai.com/v1"
              with
              | Error e -> not (contains e "sensitive")
              | Ok _ -> false)
            [ "http://example.test?secret=sensitive";
              "https://name:sensitive@example.test/";
              "https://example.test/#sensitive"; "sensitive" ]
          &&
          match RP.required_arg (Some " ") "--oidc-audience" with
          | Error e -> contains e "--oidc-audience"
          | Ok _ -> false) );
    ( "stdin_accepts_bounded_bearer_tokens_in_short_reads_and_rejects_injection",
      safe (fun () ->
          let reader_of ?(chunk = max_int) input =
            let pos = ref 0 in
            fun max_len ->
              let remaining = String.length input - !pos in
              let n = min (min max_len chunk) remaining in
              let piece = String.sub input !pos n in
              pos := !pos + n;
              Ok piece
          in
          let token_value = String.make 2000 'a' ^ ".payload.sig" in
          let short_ok =
            RP.read_github_request_auth_with
              (reader_of ~chunk:3 (token_value ^ "\r\n"))
            = Ok ("Bearer " ^ token_value)
          in
          let injection_ok =
            List.for_all
              (fun bad ->
                Result.is_error
                  (RP.read_github_request_auth_with (reader_of bad)))
              [ ""; "a\rb"; "a b"; "a\000b"; "x:y";
                "\240\159\146\165"; "a\r\r"; "a\r\r\n" ]
          in
          let bounds_ok =
            List.for_all
              (fun suffix ->
                let max_token = String.make RP.max_token_bytes 'a' in
                RP.read_github_request_auth_with
                  (reader_of (max_token ^ suffix))
                = Ok ("Bearer " ^ max_token)
                && Result.is_error
                     (RP.read_github_request_auth_with
                        (reader_of ("a" ^ max_token ^ suffix))))
              [ ""; "\n"; "\r\n" ]
          in
          short_ok && injection_ok && bounds_ok) );
    ( "stdin_read_error_cannot_echo_a_github_credential",
      safe (fun () ->
          let sent = ref false in
          let reader _ =
            if !sent then Error "private.github.request"
            else begin
              sent := true;
              Ok "abc"
            end
          in
          RP.read_github_request_auth_with reader
          = Error "could not read GitHub OIDC request credential from stdin") );
    ( "obtains_fresh_subject_tokens_using_github_request_credential",
      safe (fun () ->
          let requests = ref [] in
          let bodies =
            ref
              [ J.to_string (J.obj [ ("value", J.str "github.first.jwt") ]);
                J.to_string (J.obj [ ("value", J.str "github.second.jwt") ]) ]
          in
          let send (req : T.http_request) =
            requests := !requests @ [ req ];
            match !bodies with
            | body :: rest ->
                bodies := rest;
                Ok (resp ~headers:[ ("Content-Type", "application/json") ] 200 body)
            | [] -> Error "unexpected request"
          in
          let oidc : RP.github_oidc =
            { RP.request_url = "https://example.github.test/github";
              request_auth = "Bearer private.github.request" }
          in
          RP.github_subject_token ~send oidc = Ok "github.first.jwt"
          && RP.github_subject_token ~send oidc = Ok "github.second.jwt"
          && List.for_all
               (fun (req : T.http_request) ->
                 req.T.meth = "GET"
                 && req.T.url = "https://example.github.test/github"
                 && header_named req.T.headers "authorization"
                    = Some "Bearer private.github.request")
               !requests
          && List.length !requests = 2) );
    ( "rejected_subject_does_not_log_response_or_follow_redirect",
      safe (fun () ->
          let requests = ref 0 in
          let send (_ : T.http_request) =
            incr requests;
            Ok
              (resp
                 ~headers:
                   [ ("Location", "https://example.github.test/credential-leak") ]
                 302 "private.github.request")
          in
          let oidc : RP.github_oidc =
            { RP.request_url =
                "https://example.github.test/github?opaque=private.github.url";
              request_auth = "Bearer private.github.request" }
          in
          (match RP.github_subject_token ~send oidc with
           | Error e ->
               contains e "302"
               && (not (contains e "private.github.request"))
               && (not (contains e "private.github.url"))
               && not (contains e "example.github.test")
           | Ok _ -> false)
          && !requests = 1) );
    ( "malformed_json_cannot_echo_a_secret_in_diagnostics",
      safe (fun () ->
          let oidc : RP.github_oidc =
            { RP.request_url = "https://example.github.test/github";
              request_auth = "Bearer private.github.request" }
          in
          match
            RP.github_subject_token
              ~send:(fun _ ->
                Ok (resp 200 "{\"value\": private.github.request}"))
              oidc
          with
          | Error e ->
              contains e "invalid token response"
              && not (contains e "private.github.request")
          | Ok _ -> false) );
    ( "dump_request_writes_redacted_headers_and_json_body",
      safe (fun () ->
          let dir = temp_dir "dump-request" in
          match RP.dumper_create dir with
          | Error _ -> false
          | Ok dumper -> (
              match
                RP.dump_request dumper ~meth:"POST" ~url:"/v1/responses"
                  ~headers:
                    [ ("Authorization", "Bearer secret-token");
                      ("Cookie", "user-session=secret");
                      ("Content-Type", "application/json");
                      ("x-codex-window-id", "thread-1:0");
                      ("x-codex-parent-thread-id", "parent-thread-1");
                      ("x-openai-subagent", "collab_spawn") ]
                  ~body:"{\"model\":\"gpt-5.4\"}"
              with
              | Error _ -> false
              | Ok response_path ->
                  let header_json name value =
                    J.obj [ ("name", J.str name); ("value", J.str value) ]
                  in
                  let expected =
                    J.obj
                      [ ("method", J.str "POST"); ("url", J.str "/v1/responses");
                        ("headers",
                         J.arr
                           [ header_json "Authorization" "[REDACTED]";
                             header_json "Cookie" "[REDACTED]";
                             header_json "Content-Type" "application/json";
                             header_json "x-codex-window-id" "thread-1:0";
                             header_json "x-codex-parent-thread-id"
                               "parent-thread-1";
                             header_json "x-openai-subagent" "collab_spawn" ]);
                        ("body", J.obj [ ("model", J.str "gpt-5.4") ]) ]
                  in
                  (match dump_file dir "-request.json" with
                   | [ path ] -> json_file_equals path expected
                   | _ -> false)
                  && Filename.check_suffix response_path "-response.json")) );
    ( "response_body_dump_streams_body_and_writes_response_file",
      safe (fun () ->
          let dir = temp_dir "dump-response" in
          match RP.dumper_create dir with
          | Error _ -> false
          | Ok dumper ->
              let forwarded =
                RP.forward_request
                  ~send:(fun _ ->
                    Ok
                      (resp
                         ~headers:
                           [ ("content-type", "text/event-stream");
                             ("authorization", "Bearer secret-token");
                             ("set-cookie", "user-session=secret") ]
                         200 "data: hello\n\n"))
                  ~auth:(RP.Api_key "Bearer test-key")
                  ~subject_token:(fun () -> Error "no subject")
                  ~upstream_url:RP.openai_responses_url
                  ~host_header:"api.openai.com" ~dumper:(Some dumper)
                  ~meth:"POST" ~path:"/v1/responses" ~headers:[] ~body:"{}"
              in
              let header_json name value =
                J.obj [ ("name", J.str name); ("value", J.str value) ]
              in
              let expected =
                J.obj
                  [ ("status", J.int 200);
                    ("headers",
                     J.arr
                       [ header_json "content-type" "text/event-stream";
                         header_json "authorization" "[REDACTED]";
                         header_json "set-cookie" "[REDACTED]" ]);
                    ("body", J.str "data: hello\n\n") ]
              in
              (match forwarded with
               | Ok (result : RP.forward_result) ->
                   result.RP.body = "data: hello\n\n"
               | Error _ -> false)
              &&
              match dump_file dir "-response.json" with
              | [ path ] -> json_file_equals path expected
              | _ -> false) );
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all (fun (_, ok) -> ok) probes
