(* Unit-test transcription round 20: websocket-auth slice
   (websocket-auth/src/lib.rs + auth_tests.rs, 14 fns) plus
   code-derived arms for the untested bodies in the same slice
   (args cross-flag guards and order, secret-file loading,
   bearer header parsing, JWT claim boundaries, loopback
   listener gate).  Independent caliber: not merged into the
   640 registry or any prior series.

   Lion four-class: pure semantic (args -> settings, digest
   arg, header parsing, HS256 JWT verdicts, claim validation
   order/boundaries, loopback classification); mock IO (real
   temp secret files, injected cwd/home/clock); blocked
   sub-arms only (clap derive parsing itself, http crate
   HeaderMap construction validation, Windows path convention,
   the live listener upgrade -- the verdicts they feed are
   pinned here); implementation detail (Debug layout beyond
   secret redaction, io error Display beyond kind + upstream
   message).
   Scope note: the cli line pinned the upstream 14 fns in its
   own adjacent caliber (round 18); this round carries the
   bodies in the config partition and adds code-derived depth
   arms, a separate caliber, never merged.
   Negative probes resident, fail-open first: mode-specific
   flags without --ws-auth, cross-mode flags, both token
   sources, a malformed/short/empty secret, a non-loopback
   listener with no policy, alg=none / alg confusion, a
   tampered/wrong-key/expired/not-yet-valid JWT, issuer or
   audience mismatch, and a wrong capability token never
   authorize; the no-mode policy authorizing everything is
   pinned as the upstream contract, gated separately by the
   non-loopback listener check, not widened. *)

module W = Codex_config.Codex_config_websocket_auth
module AI = Codex_config.Codex_config_agent_identity
module Layer = Codex_config.Codex_config_layer_stack_state
module Home = Codex_config.Codex_config_home_directory
module Live = Codex_config.Codex_config_auth_claims_proxy_routing

let failures = ref 0
let total = ref 0

let check name ok =
  incr total;
  if not ok then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let args ?mode ?token_file ?token_sha256 ?secret_file ?issuer ?audience
    ?skew () : W.websocket_auth_args =
  { W.ws_auth = mode;
    ws_token_file = token_file;
    ws_token_sha256 = token_sha256;
    ws_shared_secret_file = secret_file;
    ws_issuer = issuer;
    ws_audience = audience;
    ws_max_clock_skew_seconds = skew }

let settings_of a =
  W.try_into_settings ~home:(Some "/home/tester")
    ~cwd:(fun () -> Ok "/work/dir") a

let err_contains substr = function
  | Error message ->
      let n = String.length message and m = String.length substr in
      let rec go i =
        i + m <= n && (String.sub message i m = substr || go (i + 1))
      in
      go 0
  | Ok _ -> false

let repeat s n =
  let buf = Buffer.create (String.length s * n) in
  for _ = 1 to n do Buffer.add_string buf s done;
  Buffer.contents buf

let temp_file contents =
  let path = Filename.temp_file "occx-ws-auth-" ".txt" in
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc;
  path

let b64url = AI.base64_url_no_pad_encode

let signing_key = "0123456789abcdef0123456789abcdef"

let signed_token ?(header = "{\"alg\":\"HS256\",\"typ\":\"JWT\"}")
    ?(key = signing_key) claims =
  let payload = b64url header ^ "." ^ b64url claims in
  payload ^ "." ^ b64url (Layer.hmac_sha256 ~key payload)

let now = 1_700_000_000L

let verify ?issuer ?audience ?(skew = 30L) token =
  W.verify_signed_bearer_token_at ~now token signing_key issuer audience
    skew

let is_unauthorized message = function
  | Error e -> e.W.status_code = 401 && e.W.message = message
  | Ok () -> false

let capability_policy token =
  let settings : W.websocket_auth_settings =
    { W.config =
        Some
          (W.Capability_token
             { source =
                 W.Token_sha256
                   { token_sha256 = W.sha256_digest token } }) }
  in
  match W.policy_from_settings settings with
  | Ok policy -> policy
  | Error _ -> failwith "capability policy should build"

let authorize policy headers =
  W.authorize_upgrade_at ~now headers policy

let () =
  (* ---- upstream: detects_unauthenticated_non_loopback_listener ---- *)
  let default_policy = W.default_policy in
  check "non_loopback_no_policy_detected"
    (W.is_unauthenticated_non_loopback_listener "0.0.0.0:8765"
       default_policy
     && not
          (W.is_unauthenticated_non_loopback_listener "127.0.0.1:8765"
             default_policy)
     && not
          (W.is_unauthenticated_non_loopback_listener "0.0.0.0:8765"
             (capability_policy "token-value")));
  check "loopback_classification_edges"
    (not
       (W.is_unauthenticated_non_loopback_listener "127.5.6.7:1"
          default_policy)
     && not
          (W.is_unauthenticated_non_loopback_listener "[::1]:8765"
             default_policy)
     && W.is_unauthenticated_non_loopback_listener "[::]:8765"
          default_policy
     && W.is_unauthenticated_non_loopback_listener "192.168.1.9:8765"
          default_policy
     (* Rust Ipv6Addr::is_loopback is ::1 only; the v4-mapped
        spelling does not become loopback. *)
     && W.is_unauthenticated_non_loopback_listener
          "[::ffff:127.0.0.1]:8765" default_policy);

  (* ---- upstream: capability-token args ---- *)
  check "capability_args_require_source"
    (let r = settings_of (args ~mode:W.Capability_token_mode ()) in
     err_contains "--ws-token-file" r
     && err_contains "--ws-token-sha256" r);
  check "capability_args_accept_hash"
    (settings_of
       (args ~mode:W.Capability_token_mode
          ~token_sha256:(repeat "ab" 32) ())
     = Ok
         { W.config =
             Some
               (W.Capability_token
                  { source =
                      W.Token_sha256
                        { token_sha256 = String.make 32 '\xab' } }) });
  check "capability_args_reject_multiple_sources"
    (err_contains "mutually exclusive"
       (settings_of
          (args ~mode:W.Capability_token_mode ~token_file:"/tmp/token"
             ~token_sha256:(repeat "ab" 32) ())));
  check "capability_args_reject_malformed_hash"
    (err_contains "64-character hex"
       (settings_of
          (args ~mode:W.Capability_token_mode
             ~token_sha256:"not-a-sha256" ())));
  check "digest_arg_trim_case_and_length"
    (match
       settings_of
         (args ~mode:W.Capability_token_mode
            ~token_sha256:("  " ^ repeat "AB" 32 ^ "\n") ())
     with
     | Ok { W.config = Some (W.Capability_token { source = W.Token_sha256 { token_sha256 } }) } ->
         token_sha256 = String.make 32 '\xab'
         && err_contains "64-character hex"
              (settings_of
                 (args ~mode:W.Capability_token_mode
                    ~token_sha256:(repeat "ab" 31 ^ "a") ()))
         && err_contains "64-character hex"
              (settings_of
                 (args ~mode:W.Capability_token_mode
                    ~token_sha256:(repeat "ab" 32 ^ "a") ()))
         && err_contains "64-character hex"
              (settings_of
                 (args ~mode:W.Capability_token_mode
                    ~token_sha256:(repeat "ab" 31 ^ "ag") ()))
     | _ -> false);
  check "capability_args_reject_signed_flags_first"
    (* Cross-mode guard runs before the missing-source guard,
       and presence counts even for an empty issuer string. *)
    (err_contains "require `--ws-auth signed-bearer-token`"
       (settings_of
          (args ~mode:W.Capability_token_mode ~issuer:"" ()))
     && err_contains "require `--ws-auth signed-bearer-token`"
          (settings_of
             (args ~mode:W.Capability_token_mode ~skew:0L
                ~token_file:"/tmp/t" ~token_sha256:(repeat "ab" 32)
                ())));
  check "capability_token_file_path_resolution"
    (* AbsolutePathBuf::try_from absolutizes: a relative path
       joins the cwd and dot segments normalize away, despite
       the flag help saying absolute. *)
    (settings_of
       (args ~mode:W.Capability_token_mode
          ~token_file:"secrets/../token.txt" ())
     = Ok
         { W.config =
             Some
               (W.Capability_token
                  { source =
                      W.Token_file { token_file = "/work/dir/token.txt" } }) }
     && settings_of
          (args ~mode:W.Capability_token_mode ~token_file:"~/token" ())
        = Ok
            { W.config =
                Some
                  (W.Capability_token
                     { source =
                         W.Token_file
                           { token_file = "/home/tester/token" } }) }
     && settings_of
          (args ~mode:W.Capability_token_mode
             ~token_file:"~other/token" ())
        = Ok
            { W.config =
                Some
                  (W.Capability_token
                     { source =
                         W.Token_file
                           { token_file = "/work/dir/~other/token" } }) });

  (* ---- upstream: signed-bearer args ---- *)
  check "signed_args_require_mode"
    (err_contains "websocket auth flags require"
       (settings_of (args ~secret_file:"/tmp/secret" ()))
     && err_contains "websocket auth flags require"
          (settings_of (args ~skew:0L ()))
     && err_contains "websocket auth flags require"
          (settings_of (args ~issuer:"" ()))
     && settings_of (args ()) = Ok { W.config = None });
  check "signed_args_default_skew_and_trim_claims"
    (settings_of
       (args ~mode:W.Signed_bearer_token_mode
          ~secret_file:"/tmp/secret" ~issuer:" issuer "
          ~audience:"   " ())
     = Ok
         { W.config =
             Some
               (W.Signed_bearer_token
                  { shared_secret_file = "/tmp/secret";
                    issuer = Some "issuer"; audience = None;
                    max_clock_skew_seconds = 30L }) }
     && W.default_max_clock_skew_seconds = 30L);
  check "signed_args_explicit_skew_kept"
    (match
       settings_of
         (args ~mode:W.Signed_bearer_token_mode
            ~secret_file:"/tmp/secret" ~skew:0L ())
     with
     | Ok
         { W.config =
             Some (W.Signed_bearer_token { max_clock_skew_seconds; _ }) } ->
         max_clock_skew_seconds = 0L
     | _ -> false);
  check "signed_args_reject_token_flags_first"
    (err_contains "require `--ws-auth capability-token`"
       (settings_of
          (args ~mode:W.Signed_bearer_token_mode
             ~token_sha256:(repeat "ab" 32) ()))
     && err_contains
          "`--ws-shared-secret-file` is required"
          (settings_of (args ~mode:W.Signed_bearer_token_mode ())));
  check "cli_mode_spellings"
    (W.cli_mode_of_string "capability-token"
     = Some W.Capability_token_mode
     && W.cli_mode_of_string "signed-bearer-token"
        = Some W.Signed_bearer_token_mode
     && W.cli_mode_of_string "CapabilityToken" = None
     && W.cli_mode_of_string "none" = None
     && W.cli_mode_to_string W.Capability_token_mode
        = "capability-token");

  (* ---- policy loading / secret files ---- *)
  check "capability_hash_policy_authorizes"
    (let policy = capability_policy "capability-token-value" in
     authorize policy [ ("Authorization", "Bearer capability-token-value") ]
     = Ok ()
     && is_unauthorized "invalid websocket bearer token"
          (authorize policy
             [ ("Authorization", "Bearer wrong-token-value") ]));
  check "capability_token_file_trimmed"
    (let path = temp_file "  file-token-value\n" in
     let settings : W.websocket_auth_settings =
       { W.config =
           Some
             (W.Capability_token
                { source = W.Token_file { token_file = path } }) }
     in
     match W.policy_from_settings settings with
     | Ok policy ->
         authorize policy
           [ ("authorization", "Bearer file-token-value") ] = Ok ()
         (* The header token is trimmed upstream, so padding
            around it still authorizes; interior whitespace is
            part of the token and does not. *)
         && authorize policy
              [ ("authorization", "Bearer   file-token-value  ") ]
            = Ok ()
         && is_unauthorized "invalid websocket bearer token"
              (authorize policy
                 [ ("authorization", "Bearer file token value") ])
     | Error _ -> false);
  check "secret_file_empty_rejected"
    (let path = temp_file " \n\t " in
     let settings : W.websocket_auth_settings =
       { W.config =
           Some
             (W.Capability_token
                { source = W.Token_file { token_file = path } }) }
     in
     match W.policy_from_settings settings with
     | Error e ->
         e.Home.kind = Home.Kind_invalid_input
         && err_contains "must not be empty" (Error e.Home.message)
     | Ok _ -> false);
  check "secret_file_missing_error"
    (let settings : W.websocket_auth_settings =
       { W.config =
           Some
             (W.Capability_token
                { source =
                    W.Token_file
                      { token_file = "/nonexistent-occx-ws/token" } }) }
     in
     match W.policy_from_settings settings with
     | Error e ->
         e.Home.kind = Home.Kind_not_found
         && err_contains "failed to read websocket auth secret"
              (Error e.Home.message)
     | Ok _ -> false);
  check "secret_file_invalid_utf8_rejected"
    (let path = temp_file "token-\xff\xfe" in
     let settings : W.websocket_auth_settings =
       { W.config =
           Some
             (W.Capability_token
                { source = W.Token_file { token_file = path } }) }
     in
     match W.policy_from_settings settings with
     | Error e -> e.Home.kind = Home.Kind_invalid_data
     | Ok _ -> false);
  check "signed_secret_min_length"
    (match
       W.validate_signed_bearer_secret "/tmp/secret" "too-short"
     with
     | Error e ->
         e.Home.kind = Home.Kind_invalid_input
         && err_contains "must be at least 32 bytes"
              (Error e.Home.message)
         && W.min_signed_bearer_secret_bytes = 32
         && W.validate_signed_bearer_secret "/tmp/secret" signing_key
            = Ok ()
     | Ok () -> false);
  check "signed_policy_trims_before_length_check"
    (* 31 bytes of key plus surrounding whitespace is still
       short: trimming happens before the length check. *)
    (let path =
       temp_file ("  " ^ String.sub signing_key 0 31 ^ "\n")
     in
     let settings : W.websocket_auth_settings =
       { W.config =
           Some
             (W.Signed_bearer_token
                { shared_secret_file = path; issuer = None;
                  audience = None; max_clock_skew_seconds = 30L }) }
     in
     match W.policy_from_settings settings with
     | Error e -> e.Home.kind = Home.Kind_invalid_input
     | Ok _ -> false);
  check "signed_policy_skew_overflow_after_secret"
    (let path = temp_file signing_key in
     let settings : W.websocket_auth_settings =
       { W.config =
           Some
             (W.Signed_bearer_token
                { shared_secret_file = path; issuer = None;
                  audience = None;
                  max_clock_skew_seconds = -1L (* u64 max *) }) }
     in
     match W.policy_from_settings settings with
     | Error e ->
         e.Home.kind = Home.Kind_invalid_input
         && err_contains "must fit in a signed 64-bit integer"
              (Error e.Home.message)
     | Ok _ -> false);
  check "policy_debug_redacts_secrets"
    (let policy = capability_policy "capability-token-value" in
     let shown = W.policy_debug_string policy in
     not (err_contains "capability-token-value" (Error shown))
     && err_contains "CapabilityToken" (Error shown)
     && W.policy_debug_string default_policy
        = "WebsocketAuthPolicy { mode: None }");

  (* ---- bearer header parsing ---- *)
  check "no_mode_authorizes_anything"
    (* Upstream contract: the default policy permits; the
       listener gate above decides where that is allowed. *)
    (authorize default_policy [] = Ok ()
     && authorize default_policy [ ("Authorization", "garbage") ]
        = Ok ());
  check "missing_bearer_header"
    (is_unauthorized "missing websocket bearer token"
       (authorize (capability_policy "tok") [])
     && is_unauthorized "missing websocket bearer token"
          (authorize (capability_policy "tok")
             [ ("X-Authorization", "Bearer tok") ]));
  check "malformed_bearer_header"
    (let policy = capability_policy "tok" in
     List.for_all
       (fun value ->
         is_unauthorized "invalid authorization header"
           (authorize policy [ ("Authorization", value) ]))
       [ "Bearer"; "Basic tok"; " Bearer tok"; "Bearer   ";
         "Bearer\ttok"; "Bearertok" ]);
  check "bearer_scheme_case_and_spacing"
    (let policy = capability_policy "tok" in
     authorize policy [ ("AUTHORIZATION", "bearer tok") ] = Ok ()
     && authorize policy [ ("Authorization", "BEARER  tok  ") ] = Ok ()
     && is_unauthorized "invalid websocket bearer token"
          (authorize policy [ ("Authorization", "Bearer tok extra") ]));
  check "non_ascii_header_value_rejected"
    (is_unauthorized "invalid authorization header"
       (authorize (capability_policy "tok")
          [ ("Authorization", "Bearer t\xc3\xb6k") ]));
  check "first_authorization_header_wins"
    (let policy = capability_policy "tok" in
     authorize policy
       [ ("Authorization", "Bearer tok");
         ("Authorization", "Bearer wrong") ]
     = Ok ()
     && is_unauthorized "invalid websocket bearer token"
          (authorize policy
             [ ("Authorization", "Bearer wrong");
               ("Authorization", "Bearer tok") ]));

  (* ---- upstream: signed bearer JWT ---- *)
  check "jwt_accepts_valid"
    (verify ~issuer:"issuer" ~audience:"audience"
       (signed_token
          "{\"exp\":1700000060,\"iss\":\"issuer\",\"aud\":\"audience\"}")
     = Ok ());
  check "jwt_accepts_multiple_audiences"
    (verify ~audience:"audience"
       (signed_token
          "{\"exp\":1700000060,\"aud\":[\"other\",\"audience\"]}")
     = Ok ());
  check "jwt_rejects_tampering"
    (let token = signed_token "{\"exp\":1700000060}" in
     let tampered =
       let buf = Bytes.of_string token in
       (* Flip a payload character, keeping valid base64url. *)
       let dot = String.index token '.' in
       Bytes.set buf (dot + 2)
         (if token.[dot + 2] = 'A' then 'B' else 'A');
       Bytes.to_string buf
     in
     is_unauthorized "invalid websocket jwt" (verify tampered)
     && is_unauthorized "invalid websocket jwt"
          (verify
             (signed_token ~key:"fedcba9876543210fedcba9876543210"
                "{\"exp\":1700000060}")));
  check "jwt_rejects_alg_none_and_confusion"
    (let claims = b64url "{\"exp\":1700000060}" in
     is_unauthorized "invalid websocket jwt"
       (verify (b64url "{\"alg\":\"none\",\"typ\":\"JWT\"}" ^ "."
                ^ claims ^ "."))
     && is_unauthorized "invalid websocket jwt"
          (verify
             (signed_token ~header:"{\"alg\":\"HS384\"}"
                "{\"exp\":1700000060}"))
     && is_unauthorized "invalid websocket jwt"
          (verify
             (signed_token ~header:"{\"alg\":\"hs256\"}"
                "{\"exp\":1700000060}"))
     && is_unauthorized "invalid websocket jwt"
          (verify (signed_token ~header:"{\"typ\":\"JWT\"}"
                     "{\"exp\":1700000060}")));
  check "jwt_rejects_missing_exp"
    (is_unauthorized "invalid websocket jwt"
       (verify (signed_token "{\"iss\":\"issuer\"}"))
     && is_unauthorized "invalid websocket jwt"
          (verify (signed_token "{\"exp\":\"1700000060\"}"))
     && is_unauthorized "invalid websocket jwt"
          (verify (signed_token "{\"exp\":1700000060.0}"))
     && is_unauthorized "invalid websocket jwt"
          (verify
             (signed_token
                "{\"exp\":1700000060,\"exp\":1700000060}")));
  check "jwt_segment_shape"
    (let token = signed_token "{\"exp\":1700000060}" in
     is_unauthorized "invalid websocket jwt" (verify (token ^ ".extra"))
     && is_unauthorized "invalid websocket jwt" (verify "onlyone")
     && is_unauthorized "invalid websocket jwt"
          (verify (token ^ "="))
     && is_unauthorized "invalid websocket jwt"
          (verify
             (b64url "{\"alg\":\"HS256\"}" ^ "."
              ^ b64url "{\"exp\":1700000060}" ^ ".")));
  check "jwt_unknown_claims_ignored"
    (verify
       (signed_token
          "{\"exp\":1700000060,\"sub\":\"x\",\"admin\":true,\
           \"admin\":false}")
     = Ok ()
     && verify ~issuer:"issuer"
          (signed_token "{\"exp\":1700000060,\"iss\":null}")
        |> is_unauthorized "websocket jwt issuer mismatch");
  check "jwt_ill_typed_optional_claims"
    (is_unauthorized "invalid websocket jwt"
       (verify (signed_token "{\"exp\":1700000060,\"nbf\":\"soon\"}"))
     && is_unauthorized "invalid websocket jwt"
          (verify (signed_token "{\"exp\":1700000060,\"iss\":7}"))
     && is_unauthorized "invalid websocket jwt"
          (verify (signed_token "{\"exp\":1700000060,\"aud\":7}"))
     && is_unauthorized "invalid websocket jwt"
          (verify
             (signed_token "{\"exp\":1700000060,\"aud\":[\"a\",7]}"))
     && verify (signed_token "{\"exp\":1700000060,\"aud\":null}")
        = Ok ());
  check "jwt_exp_boundary_and_saturation"
    (verify ~skew:30L (signed_token "{\"exp\":1699999970}") = Ok ()
     && is_unauthorized "expired websocket jwt"
          (verify ~skew:30L (signed_token "{\"exp\":1699999969}"))
     && verify ~skew:30L
          (signed_token "{\"exp\":9223372036854775807}") = Ok ()
     && is_unauthorized "expired websocket jwt"
          (verify ~skew:0L (signed_token "{\"exp\":-5}")));
  check "jwt_nbf_boundary_and_saturation"
    (verify ~skew:30L
       (signed_token "{\"exp\":1700000060,\"nbf\":1700000030}")
     = Ok ()
     && is_unauthorized "websocket jwt is not valid yet"
          (verify ~skew:30L
             (signed_token "{\"exp\":1700000060,\"nbf\":1700000031}"))
     && verify ~skew:30L
          (signed_token
             "{\"exp\":1700000060,\"nbf\":-9223372036854775808}")
        = Ok ());
  check "jwt_claim_validation_order"
    (* exp before nbf before issuer before audience. *)
    (is_unauthorized "expired websocket jwt"
       (verify ~issuer:"issuer" ~audience:"audience"
          (signed_token
             "{\"exp\":1,\"nbf\":9999999999,\"iss\":\"x\",\
              \"aud\":\"y\"}"))
     && is_unauthorized "websocket jwt is not valid yet"
          (verify ~issuer:"issuer"
             (signed_token
                "{\"exp\":1700000060,\"nbf\":9999999999,\
                 \"iss\":\"x\"}"))
     && is_unauthorized "websocket jwt issuer mismatch"
          (verify ~issuer:"issuer" ~audience:"audience"
             (signed_token
                "{\"exp\":1700000060,\"iss\":\"x\",\"aud\":\"y\"}")));
  check "jwt_audience_mismatch_arms"
    (is_unauthorized "websocket jwt audience mismatch"
       (verify ~audience:"audience"
          (signed_token "{\"exp\":1700000060}"))
     && is_unauthorized "websocket jwt audience mismatch"
          (verify ~audience:"audience"
             (signed_token "{\"exp\":1700000060,\"aud\":[]}"))
     && is_unauthorized "websocket jwt audience mismatch"
          (verify ~audience:"Audience"
             (signed_token
                "{\"exp\":1700000060,\"aud\":\"audience\"}")));
  check "signed_policy_end_to_end"
    (let path = temp_file (" " ^ signing_key ^ "\n") in
     let settings : W.websocket_auth_settings =
       { W.config =
           Some
             (W.Signed_bearer_token
                { shared_secret_file = path; issuer = Some "issuer";
                  audience = None; max_clock_skew_seconds = 30L }) }
     in
     match W.policy_from_settings settings with
     | Ok policy ->
         authorize policy
           [ ( "Authorization",
               "Bearer "
               ^ signed_token
                   "{\"exp\":1700000060,\"iss\":\"issuer\"}" ) ]
         = Ok ()
         && is_unauthorized "invalid websocket jwt"
              (authorize policy
                 [ ("Authorization", "Bearer not-a-jwt") ])
     | Error _ -> false);
  check "direct_settings_issuer_not_normalized"
    (* Normalization lives in try_into_settings only; a config
       built directly keeps its issuer verbatim. *)
    (let path = temp_file signing_key in
     let settings : W.websocket_auth_settings =
       { W.config =
           Some
             (W.Signed_bearer_token
                { shared_secret_file = path; issuer = Some " issuer ";
                  audience = None; max_clock_skew_seconds = 30L }) }
     in
     match W.policy_from_settings settings with
     | Ok policy ->
         is_unauthorized "websocket jwt issuer mismatch"
           (authorize policy
              [ ( "Authorization",
                  "Bearer "
                  ^ signed_token
                      "{\"exp\":1700000060,\"iss\":\"issuer\"}" ) ])
     | Error _ -> false);

  check "jwt_rfc7515_appendix_a1_anchor"
    (* Independent HS256 vector (RFC 7515 Appendix A.1) so the
       signing helper and production HMAC cannot agree with
       each other vacuously. *)
    (match
       Live.base64_url_no_pad_decode
         "AyM1SysPpbyDfgZld3umj1qzKObwVMkoqQ-EstJQLr_T-1qS0gZH75aKtMN3Yj0iPS4hcgUuTwjAzZr1Z9CAow"
     with
     | Ok key ->
         W.verify_signed_bearer_token_at ~now:1_300_819_000L
           "eyJ0eXAiOiJKV1QiLA0KICJhbGciOiJIUzI1NiJ9.eyJpc3MiOiJqb2UiLA0KICJleHAiOjEzMDA4MTkzODAsDQogImh0dHA6Ly9leGFtcGxlLmNvbS9pc19yb290Ijp0cnVlfQ.dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
           key (Some "joe") None 0L
         = Ok ()
     | Error _ -> false);

  Printf.printf "websocket-auth unit surface: %d/%d checks, %d failures\n%!"
    (!total - !failures) !total !failures;
  if !failures > 0 then exit 1
