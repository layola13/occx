(* Provider unit-test surface, workload-identity cluster
   registry.  Semantic 1:1 pins beyond the 610 cases
   registered in UNIT-TEST-VERDICT.md (denominator 1,254):
   the whole workload-identity crate surface (23 cases:
   workload_identity_tests.rs 12, spiffe_tests.rs 5,
   exchange/grant_tests.rs 4, and the two inline cases in
   exchange.rs / exchange/grant.rs).  Lion four-class split:
   pure semantic 5 (TLS classification, permission wording,
   configuration validation, named-field token objects, grant
   window), mock IO 18 (injected send driving the production
   exchange/grant entries, a local unix-socket SPIFFE Workload
   API speaking HTTP/2 gRPC framing, assertion files in a temp
   dir, network-policy controllers), blocked 0,
   implementation detail 2 arms (the token/grant Debug and
   grant Serialize renderings pin through the production
   debug/serialization entries; the stalled-connection bound
   runs on a shortened injected timeout, the paused-clock
   role upstream).  Negative rows are permanent: unknown
   products and incomplete identities reject, oversized
   assertions never send, managed policy denies before the
   assertion file is read and revocation discards an active
   response, ambiguous or mismatched SPIFFE identities refuse,
   agent error detail never echoes, invalid first grants
   never contact the broker, redirects are never retried or
   followed, and no credential appears in any error or debug
   rendering.  Synthetic values only. *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport
module W = Codex_workload_identity
module H = Codex_provider_http_root_tls_execution_semantics
module AW = Codex_provider_websocket_auth_workload_execution_semantics

let registry_count = 23

let safe probe = try probe () with _ -> false

let contains text sub =
  let n = String.length text and m = String.length sub in
  let rec go i = i + m <= n && (String.sub text i m = sub || go (i + 1)) in
  m = 0 || go 0

let temp_dir () =
  let dir =
    Filename.temp_file "occx-ut13" "" |> fun f ->
    Sys.remove f;
    f
  in
  Unix.mkdir dir 0o700;
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let assertion_file assertion =
  let dir = temp_dir () in
  let path = Filename.concat dir "identity-token" in
  write_file path assertion;
  path

let respond status body = { T.status; headers = []; body }

let success_body access_token expires_in =
  J.obj
    [ ("access_token", J.str access_token);
      ("issued_token_type", J.str W.access_token_type);
      ("token_type", J.str "Bearer");
      ("expires_in", J.int expires_in);
      ( "scope",
        J.str
          "openid profile email \
           chatgpt.workspace.feature.allow-codex-local-access.access" );
      ("chatgpt_account_id", J.str "workspace-one");
      ("chatgpt_account_user_id", J.str "membership-one");
      ("user_id", J.str "user-one");
      ("chatgpt_plan_type", J.str "enterprise") ]

let api_success_body access_token =
  J.obj
    [ ("access_token", J.str access_token);
      ("issued_token_type", J.str W.access_token_type);
      ("token_type", J.str "Bearer");
      ("expires_in", J.int 600);
      ("wif_product", J.str "api");
      ("api_organization_id", J.str "org-one");
      ("api_project_id", J.str "proj-one");
      ("user_id", J.str "service-account-one") ]

let set_field json key value =
  match json with
  | J.Obj fields ->
      J.Obj
        ((key, value) :: List.filter (fun (k, _) -> k <> key) fields)
  | other -> other

let remove_field json key =
  match json with
  | J.Obj fields -> J.Obj (List.filter (fun (k, _) -> k <> key) fields)
  | other -> other

(* Recording send: requests in arrival order, handler decides
   each response (the wiremock role upstream). *)
let recording_send handler =
  let requests = ref [] in
  let send request =
    requests := !requests @ [ request ];
    handler (List.length !requests) request
  in
  (requests, send)

let form_of (request : T.http_request) =
  U.decode_query (Option.value ~default:"" request.T.body)

let header_of (request : T.http_request) name =
  List.assoc_opt name request.T.headers

let config_of source context =
  match
    AW.workload_config_create ~federation_rule_id:"idpm_rule_one"
      ~assertion_source:source ~workload_identity_context:context
  with
  | Ok config -> config
  | Error _ -> failwith "config"

let exchange_of ?(policy = H.network_policy_unmanaged) ?now config send =
  match
    AW.workload_exchange_create ~config
      ~token_url:"http://127.0.0.1:9/oauth/token" ~policy ~send ?now ()
  with
  | Ok exchange -> exchange
  | Error _ -> failwith "exchange"

let file_exchange ?policy ?now ?context assertion send =
  let path = assertion_file assertion in
  let config = config_of (AW.Assertion_file path) context in
  (path, exchange_of ?policy ?now config send)

let managed_policy () =
  let controller = H.network_policy_controller_new () in
  let policy = H.controller_policy controller in
  ignore
    (H.controller_publish controller (H.network_policy_revision policy)
       H.Destination_unrestricted);
  (controller, policy)

(* ---------- pure semantic ---------- *)

let pure_probes =
  [ ( "exchange_tls_failure_gives_certificate_guidance_and_remains_transient",
      safe (fun () ->
          let tls =
            AW.classify_exchange_request_error
              { AW.request_failure_class =
                  Some Codex_http_client.Tls_error }
          in
          let timeout =
            AW.classify_exchange_request_error
              { AW.request_failure_class =
                  Some Codex_http_client.Connect_timeout }
          in
          tls = W.Exchange_tls_failure
          && W.workload_error_to_string tls
             = "Could not establish a secure connection for workload \
                identity sign-in. Check the trusted CA certificates on \
                this host or container."
          && W.workload_error_is_transient tls
          && timeout = W.Exchange_unavailable
          && W.workload_error_is_transient timeout
          (* the classification reaches resolve: a TLS-class send
             failure is not flattened to unavailable *)
          &&
          let _, send =
            recording_send (fun _ _ ->
                Error
                  { AW.request_failure_class =
                      Some Codex_http_client.Tls_error })
          in
          let _, exchange = file_exchange "assertion-one" send in
          AW.exchange_resolve exchange = Error W.Exchange_tls_failure) );
    ( "assertion_file_permission_error_explains_read_access",
      safe (fun () ->
          let error =
            W.Assertion_file { path = "identity.jwt"; kind = "permission_denied" }
          in
          W.workload_error_to_string error
          = "Permission denied reading the workload identity token file. \
             Check that the Codex process can read the file configured by \
             OPENAI_IDENTITY_TOKEN_FILE. Path: identity.jwt"
          && not (W.workload_error_is_transient error)) );
    ( "configuration_requires_an_absolute_file_and_secure_token_url",
      safe (fun () ->
          AW.workload_config_create ~federation_rule_id:"idpm_rule_one"
            ~assertion_source:(AW.Assertion_file "relative.jwt")
            ~workload_identity_context:None
          = Error W.Assertion_file_must_be_absolute
          &&
          let path = assertion_file "assertion-one" in
          let config = config_of (AW.Assertion_file path) None in
          let _, send =
            recording_send (fun _ _ -> Ok (respond 200 "{}"))
          in
          AW.workload_exchange_create ~config
            ~token_url:"http://auth.example.com/oauth/token"
            ~policy:H.network_policy_unmanaged ~send ()
          = Error W.Invalid_token_url) );
    ( "token_objects_require_named_fields",
      safe (fun () ->
          match
            AW.decode_object ~known_fields:[ "typ"; "alg" ]
              " {\"typ\":\"oauth-wag+jwt\",\"alg\":\"ES256\"}"
          with
          | Ok pair ->
              J.get_string "typ" pair = Some "oauth-wag+jwt"
              && J.get_string "alg" pair = Some "ES256"
              && AW.decode_object ~known_fields:[ "typ"; "alg" ]
                   "[\"oauth-wag+jwt\",\"ES256\"]"
                 = Error W.Invalid_exchange_response
              && AW.decode_object ~known_fields:[ "typ"; "alg" ]
                   "{\"typ\":\"x\",\"typ\":\"y\",\"alg\":\"a\"}"
                 = Error W.Invalid_exchange_response
          | Error _ -> false) );
    ( "grant_window_bounds_future_issuance_without_extending_expiry",
      safe (fun () ->
          let valid iat exp ttl =
            W.valid_window ~iat ~exp ~expires_in:ttl ~now:100L
          in
          valid 105L 165L 60L
          && not (valid 106L 166L 60L)
          && not (valid 105L 104L 1L)
          && not (valid 99L 100L 1L)
          && not (valid 100L 161L 60L)
          && not (valid 100L 160L 0L)) );
  ]

(* ---------- exchange main path ---------- *)

let chatgpt_metadata =
  W.Chatgpt_meta
    { W.chatgpt_account_id = "workspace-one";
      chatgpt_account_user_id = "membership-one";
      chatgpt_plan_type = Some "enterprise";
      scope =
        "openid profile email \
         chatgpt.workspace.feature.allow-codex-local-access.access";
      user_id = "user-one" }

let exchange_probes =
  [ ( "exchange_sends_same_contract_for_both_products_and_caches_valid_response",
      safe (fun () ->
          List.for_all
            (fun product ->
              let body, metadata =
                if product = Some "api" then
                  ( api_success_body "sensitive-access-token",
                    W.Api_meta
                      { W.api_organization_id = "org-one";
                        api_project_id = "proj-one";
                        api_user_id = "service-account-one" } )
                else
                  let body =
                    success_body "sensitive-access-token" 600
                  in
                  let body =
                    match product with
                    | Some product ->
                        set_field body "wif_product" (J.str product)
                    | None -> body
                  in
                  (body, chatgpt_metadata)
              in
              let requests, send =
                recording_send (fun _ _ ->
                    Ok (respond 200 (J.to_string body)))
              in
              let now = ref 1000.0 in
              let _, exchange =
                file_exchange ~now:(fun () -> !now) "assertion-one\n" send
              in
              let expected =
                { W.access_token = "sensitive-access-token";
                  expires_in = 600L;
                  metadata;
                  version = 1 }
              in
              AW.exchange_resolve exchange = Ok expected
              && AW.exchange_resolve exchange = Ok expected
              && not
                   (contains (AW.workload_token_debug expected)
                      "sensitive-access-token")
              && List.length !requests = 1
              &&
              match !requests with
              | [ request ] ->
                  request.T.meth = "POST"
                  && header_of request "content-type"
                     = Some "application/x-www-form-urlencoded"
                  && form_of request
                     = [ ("grant_type", W.jwt_bearer_grant_type);
                         ("assertion", "assertion-one");
                         ("federation_rule_id", "idpm_rule_one") ]
              | _ -> false)
            [ None; Some "chatgpt"; Some "api" ]) );
    ( "exchange_rejects_unknown_products_and_incomplete_api_identity",
      safe (fun () ->
          let invalid =
            List.map
              (fun product ->
                set_field (success_body "access-one" 600) "wif_product"
                  product)
              [ J.str "unknown"; J.Null ]
            @ List.concat_map
                (fun field ->
                  [ remove_field (api_success_body "access-one") field;
                    set_field (api_success_body "access-one") field
                      (J.str " ") ])
                [ "wif_product"; "api_organization_id"; "api_project_id";
                  "user_id" ]
          in
          List.for_all
            (fun body ->
              let requests, send =
                recording_send (fun _ _ ->
                    Ok (respond 200 (J.to_string body)))
              in
              let _, exchange = file_exchange "assertion-one" send in
              AW.exchange_resolve exchange
              = Error W.Invalid_exchange_response
              && List.length !requests = 1)
            invalid) );
    ( "exchange_forwards_optional_workload_context_without_parsing",
      safe (fun () ->
          let requests, send =
            recording_send (fun _ _ ->
                Ok
                  (respond 200
                     (J.to_string
                        (success_body "sensitive-access-token" 600))))
          in
          let context = "server-validates-this-raw-value" in
          let _, exchange =
            file_exchange ~context "assertion-one" send
          in
          (match AW.exchange_resolve exchange with
           | Ok _ -> true
           | Error _ -> false)
          && List.length !requests = 1
          &&
          match !requests with
          | [ request ] ->
              header_of request "content-type"
              = Some "application/x-www-form-urlencoded"
              && form_of request
                 = [ ("grant_type", W.jwt_bearer_grant_type);
                     ("assertion", "assertion-one");
                     ("federation_rule_id", "idpm_rule_one");
                     ("workload_identity_context", context) ]
          | _ -> false) );
    ( "exchange_rejects_oversized_assertions_and_incomplete_responses",
      safe (fun () ->
          let incomplete =
            J.obj
              [ ("access_token", J.str "access-one");
                ("issued_token_type", J.str W.access_token_type);
                ("token_type", J.str "Bearer");
                ("expires_in", J.int 600);
                ("scope", J.str "openid");
                ("chatgpt_account_id", J.str "workspace-one");
                ("user_id", J.str "user-one") ]
          in
          let requests, send =
            recording_send (fun _ _ ->
                Ok (respond 200 (J.to_string incomplete)))
          in
          let path, exchange =
            file_exchange (String.make (16 * 1024 + 1) 'x') send
          in
          AW.exchange_resolve exchange = Error W.Assertion_too_large
          && !requests = []
          &&
          (write_file path "valid-assertion";
           AW.exchange_resolve exchange
           = Error W.Invalid_exchange_response)) );
  ]

(* ---------- single-flight, fallback, managed policy ---------- *)

let spawn_all count work =
  let results = Array.make count None in
  let threads =
    List.init count (fun i ->
        Thread.create (fun () -> results.(i) <- Some (work ())) ())
  in
  List.iter Thread.join threads;
  Array.to_list results

let concurrency_probes =
  [ ( "concurrent_resolve_and_rejected_token_refresh_are_single_flight",
      safe (fun () ->
          let calls = ref 0 in
          let requests, send =
            recording_send (fun _ _ ->
                incr calls;
                Thread.delay 0.05;
                Ok
                  (respond 200
                     (J.to_string
                        (success_body
                           (Printf.sprintf "access-%d" !calls)
                           600))))
          in
          let path, exchange = file_exchange "assertion-one\n" send in
          let resolves =
            spawn_all 8 (fun () -> AW.exchange_resolve exchange)
          in
          let initial =
            List.filter_map
              (function Some (Ok token) -> Some token | _ -> None)
              resolves
          in
          List.length initial = 8
          && List.for_all
               (fun token -> token.W.access_token = "access-1")
               initial
          &&
          let version = (List.hd initial).W.version in
          write_file path "assertion-two\n";
          let refreshes =
            spawn_all 8 (fun () ->
                AW.exchange_refresh exchange
                  ~observed_token_version:version)
          in
          List.for_all
            (function
              | Some (Ok token) -> token.W.access_token = "access-2"
              | _ -> false)
            refreshes
          && !calls = 2
          && List.map
               (fun request ->
                 List.assoc_opt "assertion" (form_of request))
               !requests
             = [ Some "assertion-one"; Some "assertion-two" ]) );
    ( "rejected_token_waiting_on_proactive_fallback_still_forces_refresh",
      safe (fun () ->
          let calls = ref 0 in
          let _, send =
            recording_send (fun _ _ ->
                incr calls;
                match !calls with
                | 1 ->
                    Ok
                      (respond 200
                         (J.to_string (success_body "access-one" 600)))
                | 2 ->
                    Thread.delay 0.2;
                    Ok (respond 503 "")
                | _ ->
                    Ok
                      (respond 200
                         (J.to_string (success_body "access-three" 600))))
          in
          let now = ref 1000.0 in
          let _, exchange =
            file_exchange ~now:(fun () -> !now) "assertion-one" send
          in
          match AW.exchange_resolve exchange with
          | Error _ -> false
          | Ok initial ->
              (match exchange.AW.exchange_state.W.cached with
               | Some cached -> cached.W.refresh_at <- !now
               | None -> ());
              let proactive = ref None in
              let thread =
                Thread.create
                  (fun () ->
                    proactive := Some (AW.exchange_resolve exchange))
                  ()
              in
              let rec wait_started tries =
                if !calls >= 2 then true
                else if tries = 0 then false
                else begin
                  Thread.delay 0.005;
                  wait_started (tries - 1)
                end
              in
              wait_started 200
              &&
              let forced = ref None in
              let forced_thread =
                Thread.create
                  (fun () ->
                    forced :=
                      Some
                        (AW.exchange_refresh exchange
                           ~observed_token_version:initial.W.version))
                  ()
              in
              Thread.delay 0.02;
              let waited = !forced = None in
              Thread.join thread;
              Thread.join forced_thread;
              waited
              &&
              (match !proactive with
               | Some (Ok fallback) ->
                   fallback.W.access_token = initial.W.access_token
               | _ -> false)
              &&
              (match !forced with
               | Some (Ok refreshed) ->
                   refreshed.W.access_token = "access-three"
                   && refreshed.W.version <> initial.W.version
               | _ -> false)
              && !calls = 3) );
    ( "transient_proactive_refresh_failure_uses_still_valid_token",
      safe (fun () ->
          let calls = ref 0 in
          let _, send =
            recording_send (fun _ _ ->
                incr calls;
                if !calls = 1 then
                  Ok
                    (respond 200
                       (J.to_string (success_body "access-one" 4)))
                else Ok (respond 503 "sensitive server detail"))
          in
          let now = ref 1000.0 in
          let _, exchange =
            file_exchange ~now:(fun () -> !now) "assertion-one" send
          in
          match AW.exchange_resolve exchange with
          | Error _ -> false
          | Ok initial ->
              (match exchange.AW.exchange_state.W.cached with
               | Some cached -> cached.W.refresh_at <- !now
               | None -> ());
              (match AW.exchange_resolve exchange with
               | Ok fallback ->
                   fallback.W.access_token = initial.W.access_token
                   && fallback.W.version = initial.W.version
                   && AW.exchange_resolve exchange = Ok fallback
                   && !calls = 2
               | Error _ -> false)) );
    ( "managed_exchange_denies_before_reading_assertion_or_sending",
      safe (fun () ->
          let dir = temp_dir () in
          let path = Filename.concat dir "identity-token" in
          write_file path "assertion";
          Sys.remove path;
          let controller = H.network_policy_controller_new () in
          let policy = H.controller_policy controller in
          let requests, send =
            recording_send (fun _ _ -> Ok (respond 200 "{}"))
          in
          let config = config_of (AW.Assertion_file path) None in
          let exchange = exchange_of ~policy config send in
          AW.exchange_resolve exchange
          = Error
              (W.Policy_denied
                 (H.network_policy_denied_display H.Denied_unavailable))
          && !requests = []
          &&
          (ignore
             (H.controller_publish controller
                (H.network_policy_revision policy)
                (H.Destination_restricted []));
           AW.exchange_resolve exchange
           = Error
               (W.Policy_denied
                  (H.network_policy_denied_display H.Denied_destination))
           && !requests = [])) );
    ( "managed_exchange_revokes_an_active_token_response",
      safe (fun () ->
          let controller, policy = managed_policy () in
          let requests, send =
            recording_send (fun _ _ ->
                ignore
                  (H.controller_publish controller
                     (H.network_policy_revision policy)
                     (H.Destination_restricted []));
                Ok
                  (respond 200
                     (J.to_string (success_body "token" 600))))
          in
          let _, exchange =
            file_exchange ~policy "assertion" send
          in
          AW.exchange_resolve exchange
          = Error
              (W.Policy_denied
                 (H.network_policy_denied_display H.Denied_revoked))
          && List.length !requests = 1) );
  ]

(* ---------- SPIFFE Workload API over a local unix socket ---------- *)

let spiffe_id = "spiffe://example.org/workload"
let spiffe_audience = "codex-test"

let jwt_of header claims =
  U.base64url_encode (J.to_string header)
  ^ "." ^ U.base64url_encode (J.to_string claims)
  ^ ".c2lnbmF0dXJl"

let svid_token ?(kid = true) subject audience label =
  let header =
    J.obj
      ([ ("alg", J.str "ES256"); ("typ", J.str "JWT") ]
       @ if kid then [ ("kid", J.str "key-one") ] else [])
  in
  let claims =
    J.obj
      [ ("sub", J.str subject);
        ("aud", J.arr [ J.str audience ]);
        ("exp", J.int64 4102444800L);
        ("jti", J.str label) ]
  in
  jwt_of header claims

type spiffe_reply =
  | Svids of string list
  | Grpc_error of int * string

(* Minimal HTTP/2 gRPC server for FetchJWTSVID: records the
   request metadata and protobuf fields, replies from a ref so
   a probe can rotate identities or inject agent errors. *)
type spiffe_server = {
  server_socket : Unix.file_descr;
  server_reply : spiffe_reply ref;
  server_requests : (string list * string list) list ref;
  server_stop : bool ref;
}

let read_exactly fd len =
  let buf = Bytes.create len in
  let rec go off =
    if off = len then Bytes.to_string buf
    else
      let read = Unix.read fd buf off (len - off) in
      if read = 0 then raise End_of_file else go (off + read)
  in
  go 0

let write_all fd text =
  let bytes = Bytes.of_string text in
  let rec go off =
    if off < Bytes.length bytes then
      go (off + Unix.write fd bytes off (Bytes.length bytes - off))
  in
  go 0

let proto_fields text =
  let rec go pos acc =
    if pos >= String.length text then List.rev acc
    else
      match W.proto_read_varint text pos with
      | None -> List.rev acc
      | Some (key, pos) -> (
          let tag = key lsr 3 and wire = key land 7 in
          match wire with
          | 2 -> (
              match W.proto_read_varint text pos with
              | Some (len, pos) when pos + len <= String.length text ->
                  go (pos + len)
                    ((tag, String.sub text pos len) :: acc)
              | _ -> List.rev acc)
          | 0 -> (
              match W.proto_read_varint text pos with
              | Some (_, pos) -> go pos acc
              | None -> List.rev acc)
          | _ -> List.rev acc)
  in
  go 0 []

let serve_spiffe_connection server fd =
  try
    let _preface = read_exactly fd 24 in
    let headers = ref [] in
    let body = Buffer.create 256 in
    let dynamic = ref [] in
    let rec read_frames () =
      let header = read_exactly fd 9 in
      let len =
        (Char.code header.[0] lsl 16)
        lor (Char.code header.[1] lsl 8) lor Char.code header.[2]
      in
      let typ = Char.code header.[3] in
      let flags = Char.code header.[4] in
      let payload = if len = 0 then "" else read_exactly fd len in
      (match typ with
       | 1 -> (
           match W.hpack_decode payload dynamic with
           | Some fields -> headers := fields @ !headers
           | None -> ())
       | 0 -> Buffer.add_string body payload
       | _ -> ());
      if flags land 0x1 = 0 then read_frames ()
    in
    read_frames ();
    let metadata =
      List.filter_map
        (fun (name, value) ->
          if name = "workload.spiffe.io" then Some value else None)
        !headers
    in
    let path =
      List.filter_map
        (fun (name, value) ->
          if name = ":path" then Some value else None)
        !headers
    in
    let grpc_body = Buffer.contents body in
    let message =
      if String.length grpc_body >= 5 then
        String.sub grpc_body 5 (String.length grpc_body - 5)
      else ""
    in
    let fields = proto_fields message in
    let audiences =
      List.filter_map
        (fun (tag, value) -> if tag = 1 then Some value else None)
        fields
    in
    let requested_ids =
      List.filter_map
        (fun (tag, value) -> if tag = 2 then Some value else None)
        fields
    in
    server.server_requests :=
      !(server.server_requests)
      @ [ (metadata @ path, audiences @ requested_ids) ];
    (match !(server.server_reply) with
     | Svids svids ->
         let response =
           String.concat ""
             (List.map
                (fun svid ->
                  W.proto_string_field 1 (W.proto_string_field 2 svid))
                svids)
         in
         let prefix = Bytes.make 5 '\x00' in
         let len = String.length response in
         for i = 0 to 3 do
           Bytes.set prefix (1 + i)
             (Char.chr ((len lsr (24 - (8 * i))) land 0xff))
         done;
         write_all fd
           (W.h2_frame ~typ:1 ~flags:0x4 ~stream_id:1
              (W.hpack_literal ":status" "200"
               ^ W.hpack_literal "content-type" "application/grpc"));
         write_all fd
           (W.h2_frame ~typ:0 ~flags:0 ~stream_id:1
              (Bytes.to_string prefix ^ response));
         write_all fd
           (W.h2_frame ~typ:1 ~flags:0x5 ~stream_id:1
              (W.hpack_literal "grpc-status" "0"))
     | Grpc_error (code, message) ->
         write_all fd
           (W.h2_frame ~typ:1 ~flags:0x5 ~stream_id:1
              (W.hpack_literal ":status" "200"
               ^ W.hpack_literal "content-type" "application/grpc"
               ^ W.hpack_literal "grpc-status" (string_of_int code)
               ^ W.hpack_literal "grpc-message" message)));
    Unix.close fd
  with _ -> (try Unix.close fd with _ -> ())

let start_spiffe_server path reply =
  let socket = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  Unix.bind socket (Unix.ADDR_UNIX path);
  Unix.listen socket 16;
  let server =
    { server_socket = socket;
      server_reply = ref reply;
      server_requests = ref [];
      server_stop = ref false }
  in
  let rec accept_loop () =
    match Unix.accept socket with
    | fd, _ ->
        serve_spiffe_connection server fd;
        if not !(server.server_stop) then accept_loop ()
    | exception _ -> ()
  in
  ignore (Thread.create accept_loop ());
  server

let stop_spiffe_server server path =
  server.server_stop := true;
  (try Unix.close server.server_socket with _ -> ());
  (try Sys.remove path with _ -> ())

let spiffe_source path identity =
  let endpoint =
    "unix://"
    ^ String.concat "%20" (String.split_on_char ' ' path)
  in
  match
    W.spiffe_api_create ~endpoint ~audience:spiffe_audience
      ~spiffe_id:identity
  with
  | Ok api -> api
  | Error _ -> failwith "spiffe api"

let spiffe_probes =
  [ ( "exchanges_and_refreshes_after_agent_restart_without_an_assertion_file",
      safe (fun () ->
          let dir = temp_dir () in
          let socket = Filename.concat dir "agent socket" in
          let first = svid_token spiffe_id spiffe_audience "first" in
          let second = svid_token spiffe_id spiffe_audience "second" in
          let api = start_spiffe_server socket (Svids [ first ]) in
          let requests, send =
            recording_send (fun _ _ ->
                Ok
                  (respond 200
                     (J.to_string (success_body "access-token" 600))))
          in
          let config =
            config_of
              (AW.Assertion_spiffe
                 (spiffe_source socket (Some spiffe_id)))
              None
          in
          let exchange = exchange_of config send in
          match AW.exchange_resolve exchange with
          | Error _ -> false
          | Ok initial ->
              AW.exchange_resolve exchange = Ok initial
              && !(api.server_requests)
                 = [ ( [ "true"; "/SpiffeWorkloadAPI/FetchJWTSVID" ],
                       [ spiffe_audience; spiffe_id ] ) ]
              &&
              (stop_spiffe_server api socket;
               Thread.delay 0.05;
               let api = start_spiffe_server socket (Svids [ second ]) in
               let refreshes =
                 spawn_all 12 (fun () ->
                     AW.exchange_refresh exchange
                       ~observed_token_version:initial.W.version)
               in
               let ok =
                 List.for_all
                   (function
                     | Some (Ok token) ->
                         token.W.version > initial.W.version
                     | _ -> false)
                   refreshes
                 && List.length !(api.server_requests) = 1
                 && List.map
                      (fun request ->
                        List.assoc_opt "assertion" (form_of request))
                      !requests
                    = [ Some first; Some second ]
               in
               stop_spiffe_server api socket;
               ok)) );
    ( "exchanges_jwt_svids_without_optional_key_ids",
      safe (fun () ->
          let dir = temp_dir () in
          let socket = Filename.concat dir "agent.sock" in
          let api = start_spiffe_server socket (Svids []) in
          let requests, send =
            recording_send (fun _ _ ->
                Ok
                  (respond 200
                     (J.to_string (success_body "access-token" 600))))
          in
          let expected = ref [] in
          let ok =
            List.for_all
              (fun audience ->
                let token =
                  jwt_of
                    (J.obj
                       [ ("alg", J.str "ES256"); ("typ", J.str "JWT") ])
                    (J.obj
                       [ ("sub", J.str spiffe_id);
                         ("aud", audience);
                         ("exp", J.int64 4102444800L) ])
                in
                api.server_reply := Svids [ token ];
                List.for_all
                  (fun identity ->
                    let config =
                      config_of
                        (AW.Assertion_spiffe
                           (spiffe_source socket identity))
                        None
                    in
                    let exchange = exchange_of config send in
                    expected := !expected @ [ token ];
                    match AW.exchange_resolve exchange with
                    | Ok _ -> true
                    | Error _ -> false)
                  [ None; Some spiffe_id ])
              [ J.str spiffe_audience; J.arr [ J.str spiffe_audience ] ]
          in
          let assertions =
            List.map
              (fun request ->
                List.assoc_opt "assertion" (form_of request))
              !requests
          in
          stop_spiffe_server api socket;
          ok && assertions = List.map (fun t -> Some t) !expected) );
    ( "refuses_ambiguous_or_mismatched_identities_and_redacts_agent_errors",
      safe (fun () ->
          let dir = temp_dir () in
          let socket = Filename.concat dir "agent.sock" in
          let sole = svid_token spiffe_id spiffe_audience "one" in
          let api = start_spiffe_server socket (Svids [ sole ]) in
          let selected = spiffe_source socket (Some spiffe_id) in
          let default = spiffe_source socket None in
          let ok =
            W.fetch_spiffe_assertion default = Ok sole
            && List.for_all
                 (fun svids ->
                   api.server_reply := Svids svids;
                   W.fetch_spiffe_assertion selected
                   = Error W.Invalid_assertion)
                 [ [];
                   [ svid_token spiffe_id "other-audience" "one" ];
                   [ svid_token "spiffe://example.org/other"
                       spiffe_audience "one" ] ]
            &&
            (api.server_reply :=
               Svids
                 [ svid_token spiffe_id spiffe_audience "one";
                   svid_token spiffe_id spiffe_audience "two" ];
             W.fetch_spiffe_assertion default
             = Error W.Ambiguous_spiffe_identity)
            && List.for_all
                 (fun (code, name) ->
                   api.server_reply :=
                     Grpc_error (code, "sensitive-agent-response");
                   match W.fetch_spiffe_assertion selected with
                   | Error (W.Spiffe_rejected actual) ->
                       actual = name
                       && W.workload_error_is_transient
                            (W.Spiffe_rejected actual)
                          = (name = "Unavailable")
                       && not
                            (contains
                               (W.workload_error_to_string
                                  (W.Spiffe_rejected actual))
                               "sensitive-agent-response")
                   | _ -> false)
                 [ (7, "PermissionDenied"); (3, "InvalidArgument");
                   (14, "Unavailable") ]
          in
          stop_spiffe_server api socket;
          ok) );
    ( "bounds_a_stalled_workload_api_connection",
      safe (fun () ->
          let dir = temp_dir () in
          let socket = Filename.concat dir "agent.sock" in
          let listener = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
          Unix.bind listener (Unix.ADDR_UNIX socket);
          Unix.listen listener 4;
          let source = spiffe_source socket None in
          let result = ref None in
          let thread =
            Thread.create
              (fun () ->
                result :=
                  Some
                    (W.fetch_spiffe_assertion ~timeout_seconds:0.2
                       source))
              ()
          in
          let accepted, _ = Unix.accept listener in
          Thread.join thread;
          Unix.close accepted;
          Unix.close listener;
          W.spiffe_request_timeout_seconds = 10
          && !result = Some (Error W.Spiffe_unavailable)) );
  ]

(* ---------- one-shot WIF grant ---------- *)

let partner_issuer = "https://partner.example/oauth"
let platform_issuer = "https://platform.example"
let broker_issuer = "https://broker.example/tenant/"
let runtime_assertion = "runtime.assertion+secret"
let auth_endpoint = "http://127.0.0.1:9/oauth/token"
let broker_endpoint = "http://127.0.0.1:10/oauth/token"

let grant_token claims =
  U.base64url_encode
    "{\"typ\":\"application/oauth-wag+jwt\",\"alg\":\"ES256\"}"
  ^ "." ^ U.base64url_encode (J.to_string claims) ^ ".c2ln"

let grant_responses (platform_ttl, broker_ttl) =
  let now = int_of_float (Unix.gettimeofday ()) in
  let platform =
    grant_token
      (J.obj
         [ ("iss", J.str platform_issuer);
           ("sub", J.str "job");
           ("aud", J.str broker_issuer);
           ("jti", J.str "one");
           ("iat", J.int now);
           ("exp", J.int (now + platform_ttl)) ])
  in
  let enterprise =
    grant_token
      (J.obj
         [ ("iss", J.str broker_issuer);
           ("sub", J.str "spiffe://enterprise.example/job");
           ("aud", J.str partner_issuer);
           ("jti", J.str "two");
           ("iat", J.int now);
           ("exp", J.int (now + broker_ttl));
           ("platform_iss", J.str platform_issuer) ])
  in
  let first =
    J.obj
      [ ("access_token", J.str platform);
        ("token_type", J.str "n_a");
        ("issued_token_type", J.str W.wag_token_type);
        ("expires_in", J.int platform_ttl);
        ("expires_at", J.int (now + platform_ttl));
        ("wif_product", J.str "chatgpt");
        ("chatgpt_account_id", J.str "ws") ]
  in
  let second =
    J.obj
      [ ("access_token", J.str enterprise);
        ("token_type", J.str "N_A");
        ("issued_token_type", J.str W.wag_token_type);
        ("expires_in", J.int broker_ttl) ]
  in
  (first, second)

let set_claim response key value =
  match J.get_string "access_token" response with
  | None -> response
  | Some jwt -> (
      match String.split_on_char '.' jwt with
      | [ _; payload; _ ] -> (
          match U.base64url_decode payload with
          | Ok bytes -> (
              match J.of_string bytes with
              | Ok claims ->
                  set_field response "access_token"
                    (J.str (grant_token (set_field claims key value)))
              | Error _ -> response)
          | Error _ -> response)
      | _ -> response)

let grant_route =
  { W.federation_rule_id = "idpm_rule_one";
    workspace_id = "ws";
    wif_token_endpoint = auth_endpoint;
    platform_issuer;
    broker_issuer;
    broker_token_endpoint = broker_endpoint;
    partner_issuer }

(* Both policies managed and unrestricted, as the grant route
   requires; send routes by endpoint and records each hop. *)
let grant_exchange ?context handler =
  let _, wif_policy = managed_policy () in
  let _, broker_policy = managed_policy () in
  let requests, send = recording_send handler in
  let path = assertion_file runtime_assertion in
  let config = config_of (AW.Assertion_file path) context in
  let exchange = exchange_of ~policy:wif_policy config send in
  (requests, exchange, broker_policy)

let sorted_form request =
  List.sort compare (form_of request)

let grant_probes =
  [ ( "workload_grant_uses_two_distinct_exchanges_and_only_returns_second",
      safe (fun () ->
          let first, second = grant_responses (30, 30) in
          let context = "{\"instance_id\":\"build-one\"}" in
          let requests, exchange, broker_policy =
            grant_exchange ~context (fun _ request ->
                if request.T.url = auth_endpoint then
                  Ok (respond 200 (J.to_string first))
                else Ok (respond 200 (J.to_string second)))
          in
          match AW.workload_grant exchange ~broker_policy grant_route with
          | Error _ -> false
          | Ok output ->
              let subject =
                Option.value ~default:""
                  (J.get_string "access_token" first)
              in
              let enterprise =
                Option.value ~default:""
                  (J.get_string "access_token" second)
              in
              List.length !requests = 2
              && List.for_all
                   (fun request ->
                     header_of request "content-type"
                     = Some "application/x-www-form-urlencoded"
                     && header_of request "authorization" = None
                     && not (contains request.T.url "?"))
                   !requests
              &&
              (match !requests with
               | [ auth; broker ] ->
                   sorted_form auth
                   = List.sort compare
                       [ ("grant_type", W.jwt_bearer_grant_type);
                         ("assertion", runtime_assertion);
                         ("federation_rule_id", "idpm_rule_one");
                         ("requested_token_type", W.wag_token_type);
                         ("broker_issuer", broker_issuer);
                         ("workload_identity_context", context) ]
                   && sorted_form broker
                      = List.sort compare
                          [ ("grant_type", W.token_exchange_grant_type);
                            ("subject_token", subject);
                            ("subject_token_type", W.wag_token_type);
                            ("requested_token_type", W.wag_token_type);
                            ("audience", partner_issuer) ]
               | _ -> false)
              && AW.grant_debug output = "WorkloadGrant([redacted])"
              && J.to_string (J.obj [ ("assertion", J.str output) ])
                 = J.to_string
                     (J.obj [ ("assertion", J.str enterprise) ])
              && output = enterprise) );
    ( "workload_grant_rejects_invalid_first_response_before_contacting_broker",
      safe (fun () ->
          let broker_calls = ref 0 in
          let mutations =
            [ ("issued_token_type", J.str "access_token");
              ("token_type", J.str "Bearer");
              ("expires_in", J.int 0);
              ("expires_at", J.int 1);
              ("expires_at", J.Null);
              ("access_token", J.str "not-a-jwt");
              ("partner_issuer", J.str "https://other.example");
              ("chatgpt_account_id", J.Null);
              ("chatgpt_account_id", J.str "other-workspace");
              ( "broker_token_endpoint",
                J.str "http://127.0.0.1:10/other" );
              ("broker_token_endpoint", J.str "https://u@x.test");
              ("broker_issuer", J.str "https://other.example");
              ("response_scope", J.str "builds.read");
              ("response_resource", J.str "https://builds.example");
              ("iss", J.str "https://wrong.example");
              ("aud", J.str "https://wrong.example");
              ("nbf", J.Num "18446744073709551615");
              ("scope", J.str "builds.read");
              ("resource", J.str "https://builds.example");
              ( "broker_token_endpoint",
                J.str "http://127.0.0.1:11/oauth/token" );
              ("refresh_token", J.str "secret");
              ("wif_product", J.Null);
              ("wif_product", J.str "api") ]
          in
          List.for_all
            (fun (key, value) ->
              let first, _ = grant_responses (30, 30) in
              let first =
                match key with
                | "response_scope" -> set_field first "scope" value
                | "response_resource" ->
                    set_field first "resource" value
                | "iss" | "aud" | "scope" | "resource" | "nbf" ->
                    set_claim first key value
                | _ when value = J.Null -> remove_field first key
                | _ -> set_field first key value
              in
              let requests, exchange, broker_policy =
                grant_exchange (fun _ request ->
                    if request.T.url = auth_endpoint then
                      Ok (respond 200 (J.to_string first))
                    else begin
                      incr broker_calls;
                      Ok (respond 200 "{}")
                    end)
              in
              AW.workload_grant exchange ~broker_policy grant_route
              = Error W.Invalid_exchange_response
              && List.length !requests = 1)
            mutations
          && !broker_calls = 0) );
    ( "workload_grant_never_retries_redirects_or_falls_back",
      safe (fun () ->
          List.for_all
            (fun (status, first_hop) ->
              let first, second = grant_responses (30, 30) in
              let second =
                if status = 200 then
                  set_field second "token_type" (J.str "Bearer")
                else second
              in
              let failure =
                { T.status;
                  headers =
                    [ ("location", "http://127.0.0.1:11/oauth/token") ];
                  body = J.to_string second }
              in
              let requests, exchange, broker_policy =
                grant_exchange (fun _ request ->
                    if request.T.url = auth_endpoint then
                      if first_hop then Ok failure
                      else Ok (respond 200 (J.to_string first))
                    else Ok failure)
              in
              match
                AW.workload_grant exchange ~broker_policy grant_route
              with
              | Ok _ -> false
              | Error error ->
                  let expected =
                    if status = 200 then W.Invalid_exchange_response
                    else W.Exchange_rejected status
                  in
                  let auth_calls =
                    List.length
                      (List.filter
                         (fun r -> r.T.url = auth_endpoint)
                         !requests)
                  in
                  let broker_calls =
                    List.length
                      (List.filter
                         (fun r -> r.T.url = broker_endpoint)
                         !requests)
                  in
                  let message = W.workload_error_to_string error in
                  error = expected && auth_calls = 1
                  && broker_calls = (if first_hop then 0 else 1)
                  && List.for_all
                       (fun secret -> not (contains message secret))
                       [ runtime_assertion;
                         "runtime.assertion%2Bsecret";
                         Option.value ~default:"x"
                           (J.get_string "access_token" first);
                         Option.value ~default:"y"
                           (J.get_string "access_token" second) ])
            [ (307, true); (503, true); (307, false); (400, false);
              (503, false); (200, false) ]) );
    ( "workload_grant_rejects_wrong_or_overlong_broker_claims",
      safe (fun () ->
          List.for_all
            (fun (lifetimes, change) ->
              let first, second = grant_responses lifetimes in
              let second =
                match change with
                | Some (key, value) -> set_claim second key value
                | None -> second
              in
              let _, exchange, broker_policy =
                grant_exchange (fun _ request ->
                    if request.T.url = auth_endpoint then
                      Ok (respond 200 (J.to_string first))
                    else Ok (respond 200 (J.to_string second)))
              in
              AW.workload_grant exchange ~broker_policy grant_route
              = Error W.Invalid_exchange_response)
            [ ((30, 30), Some ("aud", J.str "https://wrong.example"));
              ((30, 30), Some ("iss", J.str "https://other.example"));
              ( (30, 30),
                Some ("platform_iss", J.str "https://other.example") );
              ((30, 30), Some ("jti", J.str "one"));
              ((30, 30), Some ("exp", J.int 1));
              ((30, 30), Some ("exp", J.Num "18446744073709551615"));
              ((30, 30), Some ("nbf", J.Num "18446744073709551615"));
              ((30, 31), None) ]) );
    ( "broker_revocation_cancels_pending_spiffe_before_wif",
      safe (fun () ->
          let dir = temp_dir () in
          let socket = Filename.concat dir "agent.sock" in
          let listener = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
          Unix.bind listener (Unix.ADDR_UNIX socket);
          Unix.listen listener 4;
          let _, wif_policy = managed_policy () in
          let broker_controller, broker_policy = managed_policy () in
          let requests, send =
            recording_send (fun _ _ -> Ok (respond 200 "{}"))
          in
          let config =
            config_of
              (AW.Assertion_spiffe (spiffe_source socket None))
              None
          in
          let exchange = exchange_of ~policy:wif_policy config send in
          let route =
            { W.federation_rule_id = "idpm_rule_one";
              workspace_id = "ws";
              wif_token_endpoint = "HTTP://127.0.0.1:9/oauth/token";
              platform_issuer;
              broker_issuer = "https://broker.example";
              broker_token_endpoint = "https://broker.example:443/token";
              partner_issuer }
          in
          let result = ref None in
          let thread =
            Thread.create
              (fun () ->
                result :=
                  Some
                    (AW.workload_grant exchange ~broker_policy route))
              ()
          in
          let accepted, _ = Unix.accept listener in
          H.controller_unavailable broker_controller
            (H.network_policy_revision broker_policy);
          Thread.join thread;
          Unix.close accepted;
          Unix.close listener;
          !result
          = Some
              (Error
                 (W.Policy_denied
                    (H.network_policy_denied_display H.Denied_revoked)))
          && !requests = []) );
  ]

(* Extra permanent negative probes, not counted in the
   registry: a JwtSvid message without the svid field still
   counts toward ambiguity, and a concurrent failed attempt is
   shared instead of re-exchanged. *)
let extra_probes =
  [ ( "extra_empty_svid_message_counts_toward_ambiguity",
      safe (fun () ->
          let dir = temp_dir () in
          let socket = Filename.concat dir "agent.sock" in
          let sole = svid_token spiffe_id spiffe_audience "one" in
          let api = start_spiffe_server socket (Svids [ sole; "" ]) in
          let result =
            W.fetch_spiffe_assertion (spiffe_source socket None)
          in
          stop_spiffe_server api socket;
          result = Error W.Ambiguous_spiffe_identity) );
    ( "extra_concurrent_failed_attempt_is_shared",
      safe (fun () ->
          let calls = ref 0 in
          let _, send =
            recording_send (fun _ _ ->
                incr calls;
                Thread.delay 0.05;
                Ok (respond 503 ""))
          in
          let _, exchange = file_exchange "assertion-one" send in
          let results =
            spawn_all 8 (fun () -> AW.exchange_resolve exchange)
          in
          List.for_all
            (function
              | Some (Error (W.Exchange_rejected 503)) -> true
              | _ -> false)
            results
          && !calls = 1) );
  ]

let probes =
  pure_probes @ exchange_probes @ concurrency_probes @ spiffe_probes
  @ grant_probes

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
