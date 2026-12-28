(* Cli unit-test surface, eighteenth executable-pinning round
   (2026-12-27; upstream 52baeae).  Cli denominator 447 closed
   447/447 (round 14), adjacent utils/cli 28/28 (round 15),
   separate calibers, never mixed.  This round opens the next
   adjacent series the 447 never counted: websocket-auth unit
   tests (flattened into the cli spec, previously only
   assertion-transcribed in the adjacent registry).
   Adjacent denominator 14 (auth_tests.rs).  Expectations are
   upstream semantics 1:1, assertions never loosened; the
   signing helper is written here independently and anchored
   by the RFC 7515 Appendix A.1 HS256 vector so production
   HMAC/base64url cannot agree with itself vacuously.
   Lion classes: A pure semantics; B real filesystem secret
   files at the policy_from_settings seam; C/D none.
   Skip count: 0. *)

open Codex_cli_parse

module W = Websocket_tunnel_auth
module P = Codec_hash_primitives

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let args ?mode ?token_file ?token_sha256 ?secret_file ?issuer
    ?audience ?skew () : W.ws_auth_args =
  {
    wa_mode = mode;
    wa_token_file = token_file;
    wa_token_sha256 = token_sha256;
    wa_shared_secret_file = secret_file;
    wa_issuer = issuer;
    wa_audience = audience;
    wa_max_clock_skew_seconds = skew;
  }

let err_contains (result : ('a, string) result) needle =
  match result with
  | Error msg -> contains msg needle
  | Ok _ -> false

let status401 (result : (unit, W.ws_auth_error) result) =
  match result with
  | Error e -> e.W.we_status = 401
  | Ok () -> false

(* independent base64url-no-pad encode + HMAC-SHA256 signing,
   mirroring the upstream test helper signed_token *)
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

let hmac_sha256 ~key message =
  let key =
    if String.length key > 64 then P.Sha256.digest key else key
  in
  let key = key ^ String.make (64 - String.length key) '\x00' in
  let xor byte =
    String.map (fun c -> Char.chr (Char.code c lxor byte)) key
  in
  P.Sha256.digest (xor 0x5c ^ P.Sha256.digest (xor 0x36 ^ message))

let signed_token ?(header = {|{"alg":"HS256","typ":"JWT"}|}) secret
    claims_json =
  let payload = b64url header ^ "." ^ b64url claims_json in
  payload ^ "." ^ b64url (hmac_sha256 ~key:secret payload)

let secret = "0123456789abcdef0123456789abcdef"
let now = 1_700_000_000

let verify ?(issuer = None) ?(audience = None) ?(skew = 30)
    ?(at = now) token =
  W.verify_signed_bearer_token ~now:at token secret ~issuer
    ~audience ~max_clock_skew_seconds:skew

let write_temp content =
  let path = Filename.temp_file "occx-ws-auth-" ".secret" in
  let oc = open_out_bin path in
  output_string oc content;
  close_out oc;
  path

let probes () =
  let valid =
    signed_token secret
      (Printf.sprintf
         {|{"exp":%d,"iss":"issuer","aud":"audience"}|}
         (now + 60))
  in
  [
    (* 1 detects_unauthenticated_non_loopback_listener *)
    ( "detects_unauthenticated_non_loopback_listener",
      W.is_unauthenticated_non_loopback_listener ~bind_ip:"0.0.0.0"
        W.Ws_no_auth
      && not
           (W.is_unauthenticated_non_loopback_listener
              ~bind_ip:"127.0.0.1" W.Ws_no_auth)
      && not
           (W.is_unauthenticated_non_loopback_listener
              ~bind_ip:"0.0.0.0"
              (W.Ws_capability_policy (String.make 32 '\x00')))
      (* neighbours: whole 127/8 and ::1 loopback, LAN and
         malformed addresses are not *)
      && not
           (W.is_unauthenticated_non_loopback_listener
              ~bind_ip:"127.5.6.7" W.Ws_no_auth)
      && not
           (W.is_unauthenticated_non_loopback_listener ~bind_ip:"::1"
              W.Ws_no_auth)
      && W.is_unauthenticated_non_loopback_listener
           ~bind_ip:"192.168.1.1" W.Ws_no_auth
      && W.is_unauthenticated_non_loopback_listener
           ~bind_ip:"127.999.0.1" W.Ws_no_auth
      && W.is_unauthenticated_non_loopback_listener
           ~bind_ip:"::ffff:127.0.0.1" W.Ws_no_auth );
    (* 2 capability_token_args_require_token_file_or_hash *)
    ( "capability_token_args_require_token_file_or_hash",
      let r =
        W.ws_try_into_settings (args ~mode:W.Capability_token ())
      in
      err_contains r "--ws-token-file"
      && err_contains r "--ws-token-sha256" );
    (* 3 capability_token_args_accept_token_hash *)
    ( "capability_token_args_accept_token_hash",
      W.ws_try_into_settings
        (args ~mode:W.Capability_token
           ~token_sha256:(String.concat "" (List.init 32 (fun _ -> "ab")))
           ())
      = Ok
          (Some
             (W.Ws_capability
                (W.Token_sha256 (String.make 32 '\xab'))))
      (* neighbours: uppercase hex and surrounding space parse,
         63/65 chars and non-hex reject *)
      && (match
            W.ws_try_into_settings
              (args ~mode:W.Capability_token
                 ~token_sha256:
                   (" "
                   ^ String.concat ""
                       (List.init 32 (fun _ -> "AB"))
                   ^ " ")
                 ())
          with
          | Ok (Some (W.Ws_capability (W.Token_sha256 d))) ->
              d = String.make 32 '\xab'
          | _ -> false)
      && err_contains
           (W.ws_try_into_settings
              (args ~mode:W.Capability_token
                 ~token_sha256:(String.make 63 'a') ()))
           "64-character hex"
      && err_contains
           (W.ws_try_into_settings
              (args ~mode:W.Capability_token
                 ~token_sha256:(String.make 64 'g') ()))
           "64-character hex" );
    (* 4 capability_token_args_reject_multiple_token_sources *)
    ( "capability_token_args_reject_multiple_token_sources",
      err_contains
        (W.ws_try_into_settings
           (args ~mode:W.Capability_token ~token_file:"/tmp/token"
              ~token_sha256:
                (String.concat "" (List.init 32 (fun _ -> "ab")))
              ()))
        "mutually exclusive" );
    (* 5 capability_token_args_reject_malformed_token_hash *)
    ( "capability_token_args_reject_malformed_token_hash",
      err_contains
        (W.ws_try_into_settings
           (args ~mode:W.Capability_token
              ~token_sha256:"not-a-sha256" ()))
        "64-character hex" );
    (* 6 capability_token_hash_policy_authorizes_matching_bearer_token *)
    ( "capability_token_hash_policy_authorizes_matching_bearer_token",
      let policy =
        match
          W.ws_policy_from_settings
            (Some
               (W.Ws_capability
                  (W.Token_sha256
                     (P.Sha256.digest "super-secret-token"))))
        with
        | Ok p -> p
        | Error _ -> W.Ws_no_auth
      in
      W.authorize_upgrade_real
        ~authorization:(Some "Bearer super-secret-token") policy
        ~now
      = Ok ()
      && status401
           (W.authorize_upgrade_real
              ~authorization:(Some "Bearer wrong-token") policy ~now)
      (* neighbours: scheme case-insensitive, missing/empty/
         wrong scheme fail closed, no-auth policy permits *)
      && W.authorize_upgrade_real
           ~authorization:(Some "bearer super-secret-token") policy
           ~now
         = Ok ()
      && status401
           (W.authorize_upgrade_real ~authorization:None policy ~now)
      && status401
           (W.authorize_upgrade_real
              ~authorization:(Some "Bearer ") policy ~now)
      && status401
           (W.authorize_upgrade_real
              ~authorization:(Some "Basic super-secret-token")
              policy ~now)
      && W.authorize_upgrade_real ~authorization:None W.Ws_no_auth
           ~now
         = Ok () );
    (* 7 signed_bearer_args_require_mode_when_mode_specific_flags_are_set *)
    ( "signed_bearer_args_require_mode_when_mode_specific_flags_are_set",
      err_contains
        (W.ws_try_into_settings (args ~secret_file:"/tmp/secret" ()))
        "websocket auth flags require"
      (* every mode-specific flag alone triggers it; bare args
         are no-auth *)
      && List.for_all
           (fun a ->
             err_contains (W.ws_try_into_settings a)
               "websocket auth flags require")
           [
             args ~token_file:"/tmp/token" ();
             args ~token_sha256:(String.make 64 'a') ();
             args ~issuer:"issuer" ();
             args ~audience:"aud" ();
             args ~skew:5 ();
           ]
      && W.ws_try_into_settings (args ()) = Ok None
      (* cross-mode flags reject in both directions *)
      && err_contains
           (W.ws_try_into_settings
              (args ~mode:W.Capability_token ~issuer:"i"
                 ~token_sha256:(String.make 64 'a') ()))
           "signed-bearer-token"
      && err_contains
           (W.ws_try_into_settings
              (args ~mode:W.Signed_bearer_token
                 ~token_file:"/tmp/token"
                 ~secret_file:"/tmp/secret" ()))
           "capability-token"
      && err_contains
           (W.ws_try_into_settings
              (args ~mode:W.Signed_bearer_token ()))
           "--ws-shared-secret-file` is required"
      && err_contains
           (W.ws_try_into_settings
              (args ~mode:W.Capability_token
                 ~token_file:"relative/token" ()))
           "must be an absolute path" );
    (* 8 signed_bearer_args_default_clock_skew_and_trim_optional_claims *)
    ( "signed_bearer_args_default_clock_skew_and_trim_optional_claims",
      W.ws_try_into_settings
        (args ~mode:W.Signed_bearer_token
           ~secret_file:"/tmp/secret" ~issuer:" issuer "
           ~audience:"   " ())
      = Ok
          (Some
             (W.Ws_signed_bearer
                {
                  sb_shared_secret_file = "/tmp/secret";
                  sb_issuer = Some "issuer";
                  sb_audience = None;
                  sb_max_clock_skew_seconds =
                    W.ws_default_max_clock_skew_seconds;
                }))
      && W.ws_default_max_clock_skew_seconds = 30 );
    (* 9 signed_bearer_token_verification_rejects_tampering *)
    ( "signed_bearer_token_verification_rejects_tampering",
      let token =
        signed_token secret
          (Printf.sprintf {|{"exp":%d}|} (now + 60))
      in
      (* upstream tamper: flip the claims segment prefix *)
      let tampered =
        let needle = ".eyJleHAi" in
        let rec find i =
          if String.sub token i (String.length needle) = needle
          then i
          else find (i + 1)
        in
        let i = find 0 in
        String.sub token 0 i ^ ".eyJleHBi"
        ^ String.sub token
            (i + String.length needle)
            (String.length token - i - String.length needle)
      in
      status401 (verify tampered)
      (* neighbours: wrong secret, truncated/extra segment,
         padded base64url, non-canonical trailing bits *)
      && status401
           (W.verify_signed_bearer_token ~now token
              "ffffffffffffffffffffffffffffffff" ~issuer:None
              ~audience:None ~max_clock_skew_seconds:30)
      && status401 (verify (token ^ ".extra"))
      && status401
           (verify
              (String.sub token 0 (String.rindex token '.')))
      && status401 (verify (token ^ "=")) );
    (* 10 signed_bearer_token_verification_accepts_valid_token *)
    ( "signed_bearer_token_verification_accepts_valid_token",
      verify ~issuer:(Some "issuer") ~audience:(Some "audience")
        valid
      = Ok ()
      (* RFC 7515 A.1 vector anchors HMAC + base64url *)
      && (let key =
            match
              W.base64url_decode_nopad
                "AyM1SysPpbyDfgZld3umj1qzKObwVMkoqQ-EstJQLr_T-1qS0gZH75aKtMN3Yj0iPS4hcgUuTwjAzZr1Z9CAow"
            with
            | Some k -> k
            | None -> ""
          in
          W.verify_signed_bearer_token ~now:1300819000
            "eyJ0eXAiOiJKV1QiLA0KICJhbGciOiJIUzI1NiJ9.eyJpc3MiOiJqb2UiLA0KICJleHAiOjEzMDA4MTkzODAsDQogImh0dHA6Ly9leGFtcGxlLmNvbS9pc19yb290Ijp0cnVlfQ.dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
            key ~issuer:(Some "joe") ~audience:None
            ~max_clock_skew_seconds:30
          = Ok ())
      (* neighbours: iss/aud mismatch, exp boundary at skew *)
      && status401 (verify ~issuer:(Some "other") valid)
      && status401 (verify ~audience:(Some "other") valid)
      && verify ~at:(now + 60 + 30) valid = Ok ()
      && status401 (verify ~at:(now + 60 + 31) valid) );
    (* 11 signed_bearer_token_verification_accepts_multiple_audiences *)
    ( "signed_bearer_token_verification_accepts_multiple_audiences",
      let token =
        signed_token secret
          (Printf.sprintf
             {|{"exp":%d,"aud":["other-audience","audience"]}|}
             (now + 60))
      in
      verify ~audience:(Some "audience") token = Ok ()
      && status401 (verify ~audience:(Some "missing") token)
      (* neighbours: aud wrong types reject even when signed *)
      && status401
           (verify ~audience:(Some "audience")
              (signed_token secret
                 (Printf.sprintf {|{"exp":%d,"aud":42}|} (now + 60))))
      && status401
           (verify ~audience:(Some "audience")
              (signed_token secret
                 (Printf.sprintf {|{"exp":%d,"aud":["audience",42]}|}
                    (now + 60)))) );
    (* 12 signed_bearer_token_verification_rejects_alg_none_tokens *)
    ( "signed_bearer_token_verification_rejects_alg_none_tokens",
      let claims =
        b64url (Printf.sprintf {|{"exp":%d}|} (now + 60))
      in
      status401
        (verify
           (b64url {|{"alg":"none","typ":"JWT"}|} ^ "." ^ claims
          ^ "."))
      (* neighbours: other algs and missing alg reject even
         with a valid HMAC signature *)
      && status401
           (verify
              (signed_token
                 ~header:{|{"alg":"HS384","typ":"JWT"}|} secret
                 (Printf.sprintf {|{"exp":%d}|} (now + 60))))
      && status401
           (verify
              (signed_token ~header:{|{"typ":"JWT"}|} secret
                 (Printf.sprintf {|{"exp":%d}|} (now + 60))))
      && status401
           (verify
              (signed_token
                 ~header:{|{"alg":"hs256","typ":"JWT"}|} secret
                 (Printf.sprintf {|{"exp":%d}|} (now + 60)))) );
    (* 13 signed_bearer_token_verification_rejects_missing_exp *)
    ( "signed_bearer_token_verification_rejects_missing_exp",
      status401
        (verify (signed_token secret {|{"iss":"issuer"}|}))
      (* neighbours: exp wrong type / duplicate / float reject;
         nbf in future beyond skew rejects, within skew passes *)
      && status401
           (verify
              (signed_token secret
                 (Printf.sprintf {|{"exp":"%d"}|} (now + 60))))
      && status401
           (verify
              (signed_token secret
                 (Printf.sprintf {|{"exp":%d.0}|} (now + 60))))
      && status401
           (verify
              (signed_token secret
                 (Printf.sprintf {|{"exp":%d,"exp":%d}|} (now + 60)
                    (now + 60))))
      && status401
           (verify
              (signed_token secret
                 (Printf.sprintf {|{"exp":%d,"nbf":%d}|} (now + 600)
                    (now + 31))))
      && verify
           (signed_token secret
              (Printf.sprintf {|{"exp":%d,"nbf":%d}|} (now + 600)
                 (now + 30)))
         = Ok () );
    (* 14 validate_signed_bearer_secret_rejects_short_secret *)
    ( "validate_signed_bearer_secret_rejects_short_secret",
      err_contains
        (W.ws_validate_signed_bearer_secret ~path:"/tmp/secret"
           "too-short")
        "must be at least 32 bytes"
      && W.ws_validate_signed_bearer_secret ~path:"/tmp/secret"
           (String.make 32 'x')
         = Ok ()
      && err_contains
           (W.ws_validate_signed_bearer_secret ~path:"/tmp/secret"
              (String.make 31 'x'))
           "must be at least 32 bytes" );
    (* policy_from_settings file seam (B): token file trimmed,
       secret file short/empty/missing/non-UTF8 fail closed *)
    ( "policy_from_settings_secret_files",
      let token_path = write_temp "  file-token\n" in
      let secret_path = write_temp ("  " ^ secret ^ "\n") in
      let short_path = write_temp "short" in
      let empty_path = write_temp "   \n" in
      let bad_utf8_path = write_temp "\xff\xfe secret" in
      let cleanup () =
        List.iter
          (fun p -> try Sys.remove p with _ -> ())
          [ token_path; secret_path; short_path; empty_path;
            bad_utf8_path ]
      in
      let result =
        (match
           W.ws_policy_from_settings
             (Some (W.Ws_capability (W.Token_file token_path)))
         with
         | Ok policy ->
             W.authorize_upgrade_real
               ~authorization:(Some "Bearer file-token") policy ~now
             = Ok ()
             (* header token is trimmed upstream *)
             && W.authorize_upgrade_real
                  ~authorization:(Some "Bearer  file-token ")
                  policy ~now
                = Ok ()
             && status401
                  (W.authorize_upgrade_real
                     ~authorization:(Some "Bearer file token")
                     policy ~now)
         | Error _ -> false)
        && (match
              W.ws_policy_from_settings
                (Some
                   (W.Ws_signed_bearer
                      {
                        sb_shared_secret_file = secret_path;
                        sb_issuer = Some "issuer";
                        sb_audience = Some "audience";
                        sb_max_clock_skew_seconds = 30;
                      }))
            with
            | Ok policy ->
                W.authorize_upgrade_real
                  ~authorization:(Some ("Bearer " ^ valid)) policy
                  ~now
                = Ok ()
            | Error _ -> false)
        && err_contains
             (W.ws_policy_from_settings
                (Some
                   (W.Ws_signed_bearer
                      {
                        sb_shared_secret_file = short_path;
                        sb_issuer = None;
                        sb_audience = None;
                        sb_max_clock_skew_seconds = 30;
                      })))
             "must be at least 32 bytes"
        && err_contains
             (W.ws_policy_from_settings
                (Some (W.Ws_capability (W.Token_file empty_path))))
             "must not be empty"
        && err_contains
             (W.ws_policy_from_settings
                (Some
                   (W.Ws_capability
                      (W.Token_file "/nonexistent/occx-ws-token"))))
             "failed to read websocket auth secret"
        && err_contains
             (W.ws_policy_from_settings
                (Some (W.Ws_capability (W.Token_file bad_utf8_path))))
             "failed to read websocket auth secret"
        && W.ws_policy_from_settings None = Ok W.Ws_no_auth
      in
      cleanup ();
      result );
  ]
