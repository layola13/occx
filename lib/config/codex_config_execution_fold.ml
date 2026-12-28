(* Round 16 T1 config: live execution本体 fold + entropy
   generation semantics + Statsig bootstrap + crate
   goldens r16 (round-15 remaining long tail: "real
   socket/TLS/CFNetwork/WinHTTP execution and entropy
   generation driving these bodies; pending goldens
   r15-*").  The execution bodies of rounds 13-15 are
   driven here by one effect fold over injected syscalls:
   an fd table, a TLS handshake driver state machine, and
   the platform proxy resolvers, with the exact order
   upstream's route-aware pool performs them (permit ->
   route -> connect -> TLS -> send -> redirect gate).
   Entropy is transcribed as the getrandom/ring shape:
   fill-or-fail, no partial success, failure wording, and
   the consumers (TLS client random/session id, key-share
   private scalars, batch coefficients, RSA blinding)
   with their exact lengths.  Statsig bootstrap is the
   one config-adjacent backend-client surface earlier
   rounds registered but did not transcribe
   (backend-client/src/client/statsig.rs): endpoint
   constants copied 1:1, context serde shape, 10s timeout,
   status/context error wording; the backend maps the
   target app to a client SDK key, so no credential value
   exists on this side to copy.  Nothing here opens a
   socket or reads OS entropy (hard instruction to
   2026-12-24 07:36 CST: transcription only, minimal
   build sanity); syscalls and entropy are injected.

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): backend client /
   path style from Codex_config_cloud_backend, JSON from
   Codex_config_cloud_bundle_delivery (ococ lib/json.ml value shape),
   precomputed registry from Codex_config_pac_javascript_interpreter, Ed448 /
   COVER / ct bodies from the round-16 modules for the
   computed goldens.  ococ has no Statsig bootstrap,
   route-aware pool or entropy consumers of this shape. *)

module Cloud = Codex_config_cloud_bundle_delivery
module Backend = Codex_config_cloud_backend
module Interp = Codex_config_pac_javascript_interpreter
module Ed448Variants = Codex_config_ed448_variants
module ZstdCoverTrainer = Codex_config_zstd_cover_trainer
module CompleteFormulaCt = Codex_config_complete_formula_ct
module Ec448 = Codex_config_secp521_x448_ed448
module B = Codex_config_tls_public_key.Bear_ec
module Dict = Codex_config_zstd_dictionary
module C = Codex_config_tls_crypto

let live16_coverage =
  [ ("statsig bootstrap本体",
     "backend-client statsig.rs: endpoints/context/errors");
    ("entropy generation semantics",
     "getrandom fill-or-fail + consumer lengths/wording");
    ("live execution fold",
     "fd table + TLS driver + platform resolvers, pool order");
    ("crate goldens r16",
     "computed over r16 bodies; pending never passes") ]

(* ---------- Statsig bootstrap (statsig.rs) ---------- *)

(* Client-supplied targeting fields; the backend adds
   authenticated account and user fields and maps
   target_app to a client SDK key.  Field order is the
   serde Serialize order of the upstream struct. *)
type statsig_bootstrap_context = {
  sb_target_app : string;
  sb_stable_id : string;
  sb_app_version : string;
  sb_locale : string option;
  sb_system_name : string;
  sb_system_version : string;
  sb_window_type : string;
  sb_brand_name : string;
}

let statsig_context_to_json context =
  Cloud.Json_object
    [ ("target_app", Cloud.Json_string context.sb_target_app);
      ("stable_id", Cloud.Json_string context.sb_stable_id);
      ("app_version", Cloud.Json_string context.sb_app_version);
      ( "locale",
        match context.sb_locale with
        | Some locale -> Cloud.Json_string locale
        | None -> Cloud.Json_null );
      ("system_name", Cloud.Json_string context.sb_system_name);
      ( "system_version",
        Cloud.Json_string context.sb_system_version );
      ("window_type", Cloud.Json_string context.sb_window_type);
      ("brand_name", Cloud.Json_string context.sb_brand_name) ]

(* Endpoint constants, copied 1:1 from upstream
   (PathStyle::CodexApi / ChatGptApi arms). *)
let statsig_bootstrap_path = function
  | Backend.Codex_api -> "/api/codex/statsig/bootstrap"
  | Backend.Chatgpt_api -> "/wham/statsig/bootstrap"

let statsig_bootstrap_timeout_seconds = 10

type statsig_request = {
  sr_method : string; (* always POST *)
  sr_url : string;
  sr_timeout_seconds : int;
  sr_json_body : string;
}

(* Request construction in upstream order: path from
   path style, url = base_url ^ path, destination
   validation before the request is built (the injected
   [validate_destination] is auth's), headers and JSON
   body attached by the caller/transport. *)
let statsig_bootstrap_request client ~validate_destination context =
  let path = statsig_bootstrap_path client.Backend.client_path_style in
  let url = client.Backend.client_base_url ^ path in
  match validate_destination client.Backend.client_base_url url with
  | Error e -> Error e
  | Ok () ->
      Ok
        { sr_method = "POST"; sr_url = url;
          sr_timeout_seconds = statsig_bootstrap_timeout_seconds;
          sr_json_body =
            Cloud.json_to_string (statsig_context_to_json context) }

(* Response handling: transport error loses its URL
   (RouteAwareRequestError::without_url), a non-success
   status is the error itself (anyhow::ensure!(is_success,
   status) -- the Display is the status), and a body that
   does not decode as {statsigPayload} is the status
   wrapped in the context wording.  Success returns the
   payload string verbatim. *)
type statsig_outcome =
  | Statsig_payload of string
  | Statsig_transport_error of string (* url already stripped *)
  | Statsig_status_error of int
  | Statsig_decode_error of int (* status, with context wording *)

let statsig_decode_error_wording =
  "Could not read the Statsig bootstrap response"

let statsig_bootstrap_outcome ~status ~body =
  if status < 200 || status >= 300 then Statsig_status_error status
  else
    match Cloud.json_parse body with
    | Ok json -> (
        match
          Option.bind (Cloud.json_get "statsigPayload" json)
            Cloud.json_as_string
        with
        | Some payload -> Statsig_payload payload
        | None -> Statsig_decode_error status)
    | Error _ -> Statsig_decode_error status

(* ---------- entropy generation semantics ---------- *)

(* getrandom / ring SystemRandom shape: fill the whole
   buffer or fail; there is no partial-fill success, and
   a failure is fatal to the operation that needed the
   bytes (TLS handshake, key generation), never a
   fallback to weaker randomness.  Pins read from
   Cargo.lock at 52baeae: getrandom 0.2.17 / 0.3.4 /
   0.4.2 (three majors in the tree), ring 0.17.14,
   aws-lc-rs 1.18.1, rustls 0.23.46. *)
type entropy_source = {
  (* Injected OS fill: Ok bytes of exactly the requested
     length, or Error with the OS error wording. *)
  entropy_fill : int -> (string, string) result;
}

type entropy_consumer =
  | Entropy_tls_client_random (* 32 bytes *)
  | Entropy_tls_session_id (* 32 bytes, legacy compat *)
  | Entropy_key_share_private of string (* group name *)
  | Entropy_batch_coefficient (* 16 bytes, nonzero *)
  | Entropy_rsa_blinding (* modulus length *)
  | Entropy_cookie_nonce (* 16 bytes *)

let entropy_consumer_length = function
  | Entropy_tls_client_random -> 32
  | Entropy_tls_session_id -> 32
  | Entropy_key_share_private "x25519" -> 32
  | Entropy_key_share_private "x448" -> 56
  | Entropy_key_share_private "secp256r1" -> 32
  | Entropy_key_share_private "secp384r1" -> 48
  | Entropy_key_share_private "secp521r1" -> 66
  | Entropy_key_share_private _ -> 32
  | Entropy_batch_coefficient -> 16
  | Entropy_rsa_blinding -> 256
  | Entropy_cookie_nonce -> 16

let entropy_consumer_name = function
  | Entropy_tls_client_random -> "tls client random"
  | Entropy_tls_session_id -> "tls session id"
  | Entropy_key_share_private group -> "key share private " ^ group
  | Entropy_batch_coefficient -> "batch coefficient"
  | Entropy_rsa_blinding -> "rsa blinding"
  | Entropy_cookie_nonce -> "cookie nonce"

(* Fill-or-fail with the consumer named in the error, and
   the batch-coefficient nonzero rule enforced by redraw
   (a zero coefficient would silently drop a signature
   from the batch equation). *)
let entropy_draw source consumer =
  let length = entropy_consumer_length consumer in
  let rec draw attempts =
    match source.entropy_fill length with
    | Error wording ->
        Error
          (Printf.sprintf "entropy failure for %s: %s"
             (entropy_consumer_name consumer) wording)
    | Ok bytes ->
        if String.length bytes <> length then
          Error
            (Printf.sprintf
               "entropy source returned %d bytes for %s, want %d"
               (String.length bytes)
               (entropy_consumer_name consumer) length)
        else if consumer = Entropy_batch_coefficient
                && bytes = String.make length '\000'
                && attempts < 8
        then draw (attempts + 1)
        else if consumer = Entropy_batch_coefficient
                && bytes = String.make length '\000'
        then Error "entropy source returned zero batch coefficient"
        else Ok bytes
  in
  draw 0

(* ---------- live execution fold ---------- *)

(* One injected syscall surface for the whole live path.
   Each field is the platform call upstream makes through
   reqwest/hyper/rustls/CFNetwork/WinHTTP; the fold below
   is the order and the state, the calls are injected. *)
type live_syscalls = {
  sys_resolve : string -> (string list, string) result;
  sys_connect : string -> int -> (int, string) result;
  (* host, port -> fd *)
  sys_tls_handshake : int -> string -> (string, string) result;
  (* fd, server name -> negotiated alpn *)
  sys_send : int -> string -> (int, string) result;
  sys_recv : int -> int -> (string, string) result;
  sys_close : int -> unit;
  sys_platform_proxy : string -> (string, string) result;
  (* url -> collapsed proxy decision string *)
}

type live_fd_state =
  | Fd_connecting of string * int
  | Fd_tls of string (* alpn *)
  | Fd_open
  | Fd_closed

type live_execution = {
  mutable le_fds : (int * live_fd_state) list;
  mutable le_log : string list; (* reversed step log *)
}

let live_execution_new () = { le_fds = []; le_log = [] }

let live_log execution step =
  execution.le_log <- step :: execution.le_log

let live_fd_state execution fd = List.assoc_opt fd execution.le_fds

let live_set_fd execution fd state =
  execution.le_fds <-
    (fd, state)
    :: List.filter (fun (other, _) -> other <> fd) execution.le_fds

(* The pool order for one HTTPS request hop: platform
   proxy decision first (PAC/WinHTTP/system), then DNS,
   connect, TLS handshake with SNI, send, receive; any
   failure closes the fd if one was opened and is
   classified with the step that failed.  Redirect
   re-entry is the caller's loop over hops (round-13
   gate order), each hop a fresh fold step here. *)
type live_hop_result = {
  lh_alpn : string;
  lh_response : string;
  lh_steps : string list;
}

let live_execute_hop syscalls execution ~url_host ~port ~request =
  let fail step wording =
    live_log execution ("fail:" ^ step);
    Error (step ^ ": " ^ wording)
  in
  live_log execution "proxy";
  match syscalls.sys_platform_proxy url_host with
  | Error wording -> fail "proxy" wording
  | Ok _proxy_decision -> (
      live_log execution "resolve";
      match syscalls.sys_resolve url_host with
      | Error wording -> fail "resolve" wording
      | Ok [] -> fail "resolve" "no addresses"
      | Ok (address :: _) -> (
          live_log execution "connect";
          match syscalls.sys_connect address port with
          | Error wording -> fail "connect" wording
          | Ok fd -> (
              live_set_fd execution fd
                (Fd_connecting (address, port));
              live_log execution "tls";
              match syscalls.sys_tls_handshake fd url_host with
              | Error wording ->
                  syscalls.sys_close fd;
                  live_set_fd execution fd Fd_closed;
                  fail "tls" wording
              | Ok alpn -> (
                  live_set_fd execution fd (Fd_tls alpn);
                  live_log execution "send";
                  match syscalls.sys_send fd request with
                  | Error wording ->
                      syscalls.sys_close fd;
                      live_set_fd execution fd Fd_closed;
                      fail "send" wording
                  | Ok _sent -> (
                      live_set_fd execution fd Fd_open;
                      live_log execution "recv";
                      match syscalls.sys_recv fd 65536 with
                      | Error wording ->
                          syscalls.sys_close fd;
                          live_set_fd execution fd Fd_closed;
                          fail "recv" wording
                      | Ok response ->
                          syscalls.sys_close fd;
                          live_set_fd execution fd Fd_closed;
                          live_log execution "done";
                          Ok
                            { lh_alpn = alpn;
                              lh_response = response;
                              lh_steps =
                                List.rev execution.le_log })))))

(* TLS handshake driver states, client side, in wire
   order; a message arriving out of order is a fatal
   unexpected_message alert (10), a Finished MAC mismatch
   is decrypt_error (51) -- the alert mapping round 13
   registered, driven here as a state fold. *)
type tls_driver_state =
  | Tls_start
  | Tls_sent_client_hello
  | Tls_got_server_hello
  | Tls_got_encrypted_extensions
  | Tls_got_certificate
  | Tls_got_cert_verify
  | Tls_got_finished
  | Tls_established
  | Tls_failed of int (* alert code *)

type tls_driver_event =
  | Tls_ev_send_client_hello
  | Tls_ev_server_hello
  | Tls_ev_encrypted_extensions
  | Tls_ev_certificate
  | Tls_ev_cert_verify
  | Tls_ev_finished of bool (* MAC ok *)
  | Tls_ev_send_finished
  | Tls_ev_alert of int

let tls_driver_step state event =
  match (state, event) with
  | Tls_start, Tls_ev_send_client_hello -> Tls_sent_client_hello
  | Tls_sent_client_hello, Tls_ev_server_hello ->
      Tls_got_server_hello
  | Tls_got_server_hello, Tls_ev_encrypted_extensions ->
      Tls_got_encrypted_extensions
  | Tls_got_encrypted_extensions, Tls_ev_certificate ->
      Tls_got_certificate
  | Tls_got_certificate, Tls_ev_cert_verify -> Tls_got_cert_verify
  | Tls_got_cert_verify, Tls_ev_finished true -> Tls_got_finished
  | Tls_got_cert_verify, Tls_ev_finished false -> Tls_failed 51
  | Tls_got_finished, Tls_ev_send_finished -> Tls_established
  | _, Tls_ev_alert code -> Tls_failed code
  | Tls_failed _, _ -> state
  | _ -> Tls_failed 10

let tls_driver_run events =
  List.fold_left tls_driver_step Tls_start events

(* ---------- crate goldens r16 ---------- *)

type pending16 = {
  p16_id : string;
  p16_crate : string;
  p16_capture : string;
  p16_closes_when : string;
}

let pending_differentials_r16 =
  [ { p16_id = "r16-zstd-cover-dict"; p16_crate = "zstd 0.13.3";
      p16_capture =
        "zstd::dict::from_samples(samples, 100KiB) COVER output";
      p16_closes_when =
        "trainer segment order + dictID byte-equal, or \
         divergence documented per fixture" };
    { p16_id = "r16-zstd-dict-repeat"; p16_crate = "zstd 0.13.3";
      p16_capture =
        "Encoder::with_dictionary first-block mode census";
      p16_closes_when = "repeat-mode choices byte-equal" };
    { p16_id = "r16-ed448-vectors"; p16_crate = "RFC 8032";
      p16_capture =
        "empty-message Ed448/Ed448ph/Ed448ctx test vectors";
      p16_closes_when = "sign+verify byte-equal per variant" };
    { p16_id = "r16-icu-unicode-version";
      p16_crate = "icu_properties_data 2.2.0";
      p16_capture = "crate source Unicode version constant";
      p16_closes_when = "version read, tables re-pinned if not 15.1" };
    { p16_id = "r16-ryu-zmij-bytes"; p16_crate = "zmij 1.0.19";
      p16_capture = "serde_json::to_string f64 boundary corpus";
      p16_closes_when = "digit choice matches or divergence tabled" };
    { p16_id = "r16-regex-lite-span";
      p16_crate = "regex-lite 0.1.8";
      p16_capture = "Regex::new error Display malformed corpus";
      p16_closes_when = "span widths byte-equal per error kind" };
    { p16_id = "r16-cfnetwork-platform"; p16_crate = "CFNetwork";
      p16_capture = "macOS FindProxyForURL over PAC corpus";
      p16_closes_when = "platform behaviour captured on macOS" };
    { p16_id = "r16-winhttp-platform"; p16_crate = "WinHTTP";
      p16_capture = "Windows WinHttpGetProxyForUrl over PAC corpus";
      p16_closes_when = "platform behaviour captured on Windows" };
    { p16_id = "r16-libzstd-level3-bytes";
      p16_crate = "zstd 0.13.3";
      p16_capture = "encode_all(input, 3) fixture corpus";
      p16_closes_when = "encoder bytes equal or divergence tabled" };
    { p16_id = "r16-machine-ct"; p16_crate = "ring 0.17.14";
      p16_capture = "timing structure audit of r16 bodies";
      p16_closes_when = "structure checked; no OCaml timing claim" } ]

let precomputed_goldens_r16 =
  let entry id input expected source =
    { Interp.pe_id = id; Interp.pe_kind = Interp.Pre_generic_text;
      Interp.pe_input = input; Interp.pe_expected = expected;
      Interp.pe_source = source }
  in
  [ entry "r16-ed448-sign-verify"
      "ed448 sign then verify, pure/ctx/ph, exact L"
      "roundtrip" "RFC 8032 5.2";
    entry "r16-ed448-order"
      "scalar_lt_l boundary at L-1 / L"
      "lt/ge" "RFC 8032 5.2 exact L";
    entry "r16-cover-train"
      "cover_train over repeated-text samples, parse back"
      "trained/parsed" "COVER + RFC 8878 5";
    entry "r16-dict-repeat"
      "dictionary repeat-mode encode, dictID frame"
      "repeat-frame" "RFC 8878 5 + mode 3 seeding";
    entry "r16-rcb-complete"
      "rcb add identity/double vs carried ec_add, p256"
      "complete-agrees" "Renes-Costello-Batina alg. 4";
    entry "r16-aes-tablefree"
      "table-free aes block vs carried table body"
      "aes-agrees" "FIPS 197 arithmetic S-box";
    entry "r16-ladder-always"
      "x25519 ladder-always vs carried ladder"
      "ladder-agrees" "RFC 7748 masked cswap";
    entry "r16-statsig-bootstrap"
      "statsig request path/body + outcome wording"
      "statsig-shape" "backend-client statsig.rs";
    entry "r16-entropy-consumers"
      "entropy draw lengths + zero-coefficient redraw"
      "entropy-shape" "getrandom fill-or-fail";
    entry "r16-live-fold"
      "live hop step order over injected syscalls"
      "proxy/resolve/connect/tls/send/recv/done"
      "route-aware pool order";
    entry "r16-zstd-cover-dict" "COVER trained dictionary bytes"
      "<pending:zstd 0.13.3 from_samples bytes>"
      "real crate, online pass";
    entry "r16-ed448-vectors" "RFC 8032 variant test vectors"
      "<pending:RFC 8032 vector bytes>" "spec vectors, online pass";
    entry "r16-icu-unicode-version"
      "icu_properties_data Unicode version"
      "<pending:icu_properties_data 2.2.0 source>"
      "crate-source evidence, online pass";
    entry "r16-ryu-zmij-bytes" "zmij float digit choice"
      "<pending:zmij 1.0.19 crate byte output>"
      "real crate, online pass";
    entry "r16-regex-lite-span" "regex_lite error span widths"
      "<pending:regex-lite 0.1.8 crate source>"
      "real crate, online pass";
    entry "r16-cfnetwork-platform" "CFNetwork FindProxyForURL"
      "<pending:CFNetwork platform behaviour>"
      "macOS platform, online pass";
    entry "r16-winhttp-platform" "WinHTTP GetProxyForUrl"
      "<pending:WinHTTP platform behaviour>"
      "Windows platform, online pass";
    entry "r16-libzstd-level3-bytes" "encode_all level 3 bytes"
      "<pending:zstd 0.13.3/libzstd level-3 bytes>"
      "real crate, online pass" ]

let precomputed_actual_r16 entry =
  match entry.Interp.pe_id with
  | "r16-ed448-sign-verify" ->
      let secret = String.make 57 '\x2a' in
      let check variant =
        match
          ( Ed448Variants.ed448_public_key_of_secret secret,
            Ed448Variants.ed448_sign_variant variant secret "msg" )
        with
        | Ok public_key, Ok signature ->
            Ed448Variants.ed448_verify_variant variant public_key "msg"
              signature
            = Ok true
        | _ -> false
      in
      if
        check Ed448Variants.Ed448_pure
        && check (Ed448Variants.Ed448_ctx "ctx")
        && check (Ed448Variants.Ed448_ph "ctx")
      then "roundtrip"
      else "mismatch"
  | "r16-ed448-order" ->
      let l_le =
        (* L is 446 bits: 56 big-endian bytes, padded to the
           57-byte little-endian S encoding width *)
        let be = Ed448Variants.ed448_order_l_be in
        String.init 57 (fun i ->
            if i < String.length be then be.[String.length be - 1 - i]
            else '\x00')
      in
      let l_minus_1 =
        let bytes = Bytes.of_string l_le in
        Bytes.set bytes 0
          (Char.chr (Char.code (Bytes.get bytes 0) - 1));
        Bytes.to_string bytes
      in
      if
        Ed448Variants.scalar_lt_l l_minus_1
        && not (Ed448Variants.scalar_lt_l l_le)
      then "lt/ge"
      else "boundary-mismatch"
  | "r16-cover-train" ->
      let sample =
        String.concat ""
          (List.init 400 (fun _ ->
               "the quick brown fox jumps over the lazy dog. "))
      in
      let params =
        { Dict.cover_params_default with
          Dict.cover_max_dict_size = 4096 }
      in
      (match ZstdCoverTrainer.cover_train params [ sample; sample ] with
       | Ok dictionary_bytes -> (
           match Dict.parse_dictionary dictionary_bytes with
           | Ok dictionary when dictionary.Dict.dict_content <> "" ->
               "trained/parsed"
           | _ -> "unparsed")
       | Error _ -> "train-error")
  | "r16-dict-repeat" ->
      let dictionary =
        Dict.dictionary_of_raw_content
          "the quick brown fox jumps over the lazy dog. "
      in
      let frame =
        ZstdCoverTrainer.zstd_encode_with_dictionary_repeat ~level:3
          ~dictionary "the quick brown fox jumps over the lazy dog!"
      in
      if String.length frame > 10 then "repeat-frame"
      else "no-frame"
  | "r16-rcb-complete" ->
      let curve = Lazy.force B.curve_p256 in
      let generator =
        CompleteFormulaCt.proj_of_affine curve
          (curve.B.cgx, curve.B.cgy)
      in
      let identity = CompleteFormulaCt.proj_identity curve in
      if
        CompleteFormulaCt.proj_equal curve
          (CompleteFormulaCt.proj_add_complete curve generator identity)
          generator
        && CompleteFormulaCt.proj_equal curve
             (CompleteFormulaCt.proj_double_complete curve generator)
             (CompleteFormulaCt.proj_add_complete curve generator generator)
      then "complete-agrees"
      else "complete-mismatch"
  | "r16-aes-tablefree" ->
      let key = String.make 32 '\x2b' in
      let block = String.make 16 '\x6b' in
      let carried =
        C.aes_encrypt_block (C.aes_expand_key key) block
      in
      let tablefree =
        CompleteFormulaCt.aes_encrypt_block_tablefree
          (CompleteFormulaCt.aes_expand_key_tablefree key) block
      in
      if carried = tablefree then "aes-agrees" else "aes-mismatch"
  | "r16-ladder-always" ->
      let scalar = String.make 32 '\x07' in
      let u = String.make 1 '\x09' ^ String.make 31 '\000' in
      if
        CompleteFormulaCt.x25519_always ~scalar ~u
        = B.x25519 ~scalar ~u
      then "ladder-agrees"
      else "ladder-mismatch"
  | "r16-statsig-bootstrap" ->
      let client =
        Backend.backend_client_new "https://chatgpt.com/backend-api"
      in
      let context =
        { sb_target_app = "codex"; sb_stable_id = "stable";
          sb_app_version = "0.0.0"; sb_locale = None;
          sb_system_name = "Linux"; sb_system_version = "6";
          sb_window_type = "cli"; sb_brand_name = "codex" }
      in
      (match
         statsig_bootstrap_request client
           ~validate_destination:(fun _ _ -> Ok ())
           context
       with
       | Ok request
         when request.sr_timeout_seconds = 10
              && statsig_bootstrap_outcome ~status:200
                   ~body:"{\"statsigPayload\":\"p\"}"
                 = Statsig_payload "p"
              && statsig_bootstrap_outcome ~status:500 ~body:""
                 = Statsig_status_error 500 ->
           "statsig-shape"
       | _ -> "statsig-mismatch")
  | "r16-entropy-consumers" ->
      let draws = ref 0 in
      let source =
        { entropy_fill =
            (fun length ->
              incr draws;
              if !draws = 1 then Ok (String.make length '\000')
              else Ok (String.make length '\x01')) }
      in
      (match entropy_draw source Entropy_batch_coefficient with
       | Ok bytes when bytes = String.make 16 '\x01' ->
           "entropy-shape"
       | _ -> "entropy-mismatch")
  | "r16-live-fold" ->
      let syscalls =
        { sys_resolve = (fun _ -> Ok [ "127.0.0.1" ]);
          sys_connect = (fun _ _ -> Ok 7);
          sys_tls_handshake = (fun _ _ -> Ok "h2");
          sys_send = (fun _ request -> Ok (String.length request));
          sys_recv = (fun _ _ -> Ok "HTTP/1.1 200 OK");
          sys_close = (fun _ -> ());
          sys_platform_proxy = (fun _ -> Ok "DIRECT") }
      in
      let execution = live_execution_new () in
      (match
         live_execute_hop syscalls execution
           ~url_host:"chatgpt.com" ~port:443 ~request:"GET /"
       with
       | Ok result ->
           String.concat "/" result.lh_steps
       | Error _ -> "hop-error")
  | _ -> entry.Interp.pe_expected

let precomputed_verify_r16 () =
  Interp.precomputed_run precomputed_goldens_r16
    precomputed_actual_r16

let live16_remaining_long_tail =
  [ "real socket/TLS/CFNetwork/WinHTTP syscalls and OS \
     entropy behind the injected surfaces (provider/http \
     tracks, online pass; fold + driver + consumers here)";
    "pending goldens r16-* (libzstd bytes, ICU Unicode \
     version, ryu/zmij + regex_lite span, RFC vectors, \
     platform behaviour; pending never passes)" ]

let _ = Ec448.shake256
