(* Split from codex_config_execution_backend.ml (5790 lines) to satisfy the
   <=2000-line source-file rule; code moved verbatim, semantics
   unchanged.  Upstream sources for the whole exec body are noted
   in the codex_config_execution_backend.ml facade header; this part covers:
   CFNetwork (macos.rs) and WinHTTP (windows.rs) platform-call
   lifecycles, plus cloud backend execution composed over
   Codex_config_cloud_bundle_delivery / Codex_config_cloud_backend decisions.
   Parts form an include chain in original order, so every name
   stays in scope unqualified exactly as in the single file, and
   the facade re-exports the last part. *)

include Codex_config_zstd_frame_codec

(* ---------- CFNetwork本体 (macos.rs platform call) ---------- *)

(* CFNetwork proxy resolution lifecycle: copy system proxy
   settings dictionary, create proxy support from URL+settings,
   schedule on a run loop, callback delivers the proxy array or
   an error; 5s timeout invalidates the source.  The decision
   layer over the delivered array is Codex_config_http_transport_decisions; this is
   the callback/runloop state machine feeding it, over injected
   CF facts. *)
type cf_proxy_source =
  | Cf_settings_dictionary
  | Cf_pac_url of string
  | Cf_pac_script of string

type cf_stream_state =
  | Cf_idle
  | Cf_scheduled of cf_proxy_source
  | Cf_callback_received
  | Cf_timed_out
  | Cf_invalidated
  | Cf_failed of string

type cf_error = { cf_domain : string; cf_code : int }

let cf_error_display error =
  error.cf_domain ^ " error " ^ string_of_int error.cf_code

(* kCFErrorDomainCFNetwork codes the resolver can surface. *)
let cf_error_classify error =
  match (error.cf_domain, error.cf_code) with
  | "kCFErrorDomainCFNetwork", -1001 -> `Connect_timeout
  | "kCFErrorDomainCFNetwork", -1003 -> `Cannot_find_host
  | "kCFErrorDomainCFNetwork", -1004 -> `Cannot_connect_to_host
  | "kCFErrorDomainCFNetwork", -1005 -> `Network_connection_lost
  | "kCFErrorDomainCFNetwork", -1009 -> `Not_connected_to_internet
  | "kCFErrorDomainCFNetwork", -1012 -> `User_cancelled_authentication
  | "kCFErrorDomainCFNetwork", -1200 -> `Secure_connection_failed
  | "kCFErrorDomainCFNetwork", -1202 -> `Server_certificate_untrusted
  | "kCFErrorDomainCFNetwork", -1203 -> `Server_certificate_has_bad_date
  | "kCFErrorDomainCFNetwork", -1204 -> `Server_certificate_not_yet_valid
  | "kCFErrorDomainCFNetwork", -1205 -> `Client_certificate_rejected
  | "kCFErrorDomainCFNetwork", -1206 -> `Client_certificate_required
  | _ -> `Other

type cf_event =
  | Cf_schedule of cf_proxy_source
  | Cf_callback of (string list, cf_error) result
  | Cf_timeout_tick of int (* elapsed ms *)
  | Cf_invalidate

let cf_proxy_timeout_ms = 5000

(* First callback wins; a callback after timeout/invalidate is
   dropped; timeout at >=5s invalidates and reports
   ConnectTimeout (body layer wording). *)
let cf_stream_step state event =
  match (state, event) with
  | Cf_idle, Cf_schedule source -> (Cf_scheduled source, `Wait)
  | Cf_scheduled _, Cf_callback (Ok proxies) ->
      (Cf_callback_received, `Deliver proxies)
  | Cf_scheduled _, Cf_callback (Error error) ->
      (Cf_failed (cf_error_display error), `Fail error)
  | Cf_scheduled _, Cf_timeout_tick elapsed
    when elapsed >= cf_proxy_timeout_ms ->
      (Cf_timed_out, `Timeout)
  | Cf_scheduled _, Cf_timeout_tick _ -> (state, `Wait)
  | Cf_scheduled _, Cf_invalidate -> (Cf_invalidated, `Dropped)
  | (Cf_timed_out | Cf_invalidated | Cf_callback_received | Cf_failed _),
    Cf_callback _ ->
      (state, `Dropped)
  | _ -> (state, `Dropped)

(* Settings-dictionary keys (CFNetworkSupport): the manual proxy
   switches and PAC keys body layer reads, with CF type coercion
   facts (NSNumber bool / NSString / NSNumber port). *)
let cf_settings_keys =
  [ ("HTTPEnable", "bool"); ("HTTPProxy", "string"); ("HTTPPort", "number");
    ("HTTPSEnable", "bool"); ("HTTPSProxy", "string");
    ("HTTPSPort", "number"); ("SOCKSEnable", "bool");
    ("SOCKSProxy", "string"); ("SOCKSPort", "number");
    ("ProxyAutoConfigEnable", "bool");
    ("ProxyAutoConfigURLString", "string");
    ("ProxyAutoDiscoveryEnable", "bool");
    ("ExceptionsList", "array"); ("ExcludeSimpleHostnames", "bool") ]

let cf_value_as_bool = function
  | `Bool b -> Some b
  | `Number n -> Some (n <> 0)
  | _ -> None

let cf_value_as_string = function `String s -> Some s | _ -> None

let cf_value_as_port = function
  | `Number n when n > 0 && n <= 65535 -> Some n
  | _ -> None

(* ---------- WinHTTP本体 (windows.rs platform call) ---------- *)

(* WinHTTP handle lifecycle: session (WinHttpOpen) -> connect
   (WinHttpConnect, only for requests) / autoproxy
   (WinHttpGetProxyForUrl with WINHTTP_AUTOPROXY_OPTIONS);
   every handle closed exactly once, children before parents;
   async callback status sequence for the request path. *)
type winhttp_handle_kind = Wh_session | Wh_connect | Wh_request

type winhttp_handle = {
  wh_kind : winhttp_handle_kind;
  wh_id : int;
  mutable wh_closed : bool;
}

type winhttp_session = {
  ws_agent : string;
  ws_access_type : int; (* WINHTTP_ACCESS_TYPE_* *)
  mutable ws_handles : winhttp_handle list;
  mutable ws_next_id : int;
}

let winhttp_access_no_proxy = 1
let winhttp_access_default_proxy = 0
let winhttp_access_named_proxy = 3
let winhttp_access_automatic_proxy = 4

let winhttp_open ~agent ~access_type =
  { ws_agent = agent; ws_access_type = access_type; ws_handles = [];
    ws_next_id = 1 }

let winhttp_new_handle session kind =
  let handle =
    { wh_kind = kind; wh_id = session.ws_next_id; wh_closed = false }
  in
  session.ws_next_id <- session.ws_next_id + 1;
  session.ws_handles <- session.ws_handles @ [ handle ];
  handle

(* Close order: request, connect, session; double-close is a
   programming error reported, not a crash. *)
let winhttp_close session handle =
  if handle.wh_closed then Error "WinHTTP handle already closed"
  else
    let children_open =
      List.exists
        (fun h ->
          not h.wh_closed
          && ((handle.wh_kind = Wh_session && h.wh_kind <> Wh_session)
              || (handle.wh_kind = Wh_connect && h.wh_kind = Wh_request)))
        session.ws_handles
    in
    if children_open then Error "WinHTTP child handle still open"
    else begin
      handle.wh_closed <- true;
      Ok ()
    end

(* WINHTTP_AUTOPROXY_OPTIONS flag words. *)
let winhttp_autoproxy_auto_detect = 0x00000001
let winhttp_autoproxy_config_url = 0x00000002
let winhttp_auto_detect_type_dhcp = 0x00000001
let winhttp_auto_detect_type_dns_a = 0x00000002

type winhttp_autoproxy_options = {
  wa_flags : int;
  wa_auto_detect_flags : int;
  wa_config_url : string option;
  wa_autologon_if_challenged : bool;
}

(* PAC URL form: CONFIG_URL flag, autologon TRUE (upstream
   windows.rs).  WPAD form: AUTO_DETECT + DHCP|DNS_A,
   autologon FALSE. *)
let winhttp_autoproxy_for_pac_url url =
  { wa_flags = winhttp_autoproxy_config_url; wa_auto_detect_flags = 0;
    wa_config_url = Some url; wa_autologon_if_challenged = true }

let winhttp_autoproxy_for_wpad =
  { wa_flags = winhttp_autoproxy_auto_detect;
    wa_auto_detect_flags =
      winhttp_auto_detect_type_dhcp lor winhttp_auto_detect_type_dns_a;
    wa_config_url = None; wa_autologon_if_challenged = false }

(* WINHTTP_PROXY_INFO access types returned by
   WinHttpGetProxyForUrl / WinHttpGetIEProxyConfigForCurrentUser. *)
let winhttp_proxy_info_decision access_type proxy bypass =
  match access_type with
  | 1 -> `Direct (* WINHTTP_ACCESS_TYPE_NO_PROXY *)
  | 3 -> `Named_proxy (proxy, bypass) (* bypass ignored upstream *)
  | _ -> `Unavailable

(* WinHTTP error codes (winhttp.h) the resolver classifies;
   ERROR_FILE_NOT_FOUND from IE config falls through to WPAD
   (body layer), the rest are ResolverError by default. *)
let winhttp_error_name = function
  | 2 -> "ERROR_FILE_NOT_FOUND"
  | 12002 -> "ERROR_WINHTTP_TIMEOUT"
  | 12004 -> "ERROR_WINHTTP_INTERNAL_ERROR"
  | 12005 -> "ERROR_WINHTTP_INVALID_URL"
  | 12006 -> "ERROR_WINHTTP_UNRECOGNIZED_SCHEME"
  | 12007 -> "ERROR_WINHTTP_NAME_NOT_RESOLVED"
  | 12008 -> "ERROR_WINHTTP_INVALID_OPTION"
  | 12009 -> "ERROR_WINHTTP_OPTION_NOT_SETTABLE"
  | 12010 -> "ERROR_WINHTTP_SHUTDOWN"
  | 12011 -> "ERROR_WINHTTP_LOGIN_FAILURE"
  | 12012 -> "ERROR_WINHTTP_OPERATION_CANCELLED"
  | 12013 -> "ERROR_WINHTTP_INCORRECT_HANDLE_TYPE"
  | 12014 -> "ERROR_WINHTTP_INCORRECT_HANDLE_STATE"
  | 12015 -> "ERROR_WINHTTP_CANNOT_CONNECT"
  | 12016 -> "ERROR_WINHTTP_CONNECTION_ERROR"
  | 12017 -> "ERROR_WINHTTP_RESEND_REQUEST"
  | 12018 -> "ERROR_WINHTTP_CLIENT_AUTH_CERT_NEEDED"
  | 12019 -> "ERROR_WINHTTP_CANNOT_CALL_BEFORE_OPEN"
  | 12020 -> "ERROR_WINHTTP_CANNOT_CALL_BEFORE_SEND"
  | 12021 -> "ERROR_WINHTTP_CANNOT_CALL_AFTER_SEND"
  | 12022 -> "ERROR_WINHTTP_CANNOT_CALL_AFTER_OPEN"
  | 12023 -> "ERROR_WINHTTP_HEADER_NOT_FOUND"
  | 12024 -> "ERROR_WINHTTP_INVALID_SERVER_RESPONSE"
  | 12025 -> "ERROR_WINHTTP_INVALID_HEADER"
  | 12026 -> "ERROR_WINHTTP_INVALID_QUERY_REQUEST"
  | 12027 -> "ERROR_WINHTTP_HEADER_ALREADY_EXISTS"
  | 12028 -> "ERROR_WINHTTP_REDIRECT_FAILED"
  | 12029 -> "ERROR_WINHTTP_AUTO_PROXY_SERVICE_ERROR"
  | 12030 -> "ERROR_WINHTTP_BAD_AUTO_PROXY_SCRIPT"
  | 12031 -> "ERROR_WINHTTP_UNABLE_TO_DOWNLOAD_SCRIPT"
  | 12032 -> "ERROR_WINHTTP_SECURE_INVALID_CA"
  | 12033 -> "ERROR_WINHTTP_SECURE_CERT_CN_INVALID"
  | 12034 -> "ERROR_WINHTTP_SECURE_CERT_DATE_INVALID"
  | 12035 -> "ERROR_WINHTTP_SECURE_CERT_REV_FAILED"
  | 12036 -> "ERROR_WINHTTP_SECURE_CHANNEL_ERROR"
  | 12037 -> "ERROR_WINHTTP_SECURE_INVALID_CERT"
  | 12038 -> "ERROR_WINHTTP_SECURE_CERT_REVOKED"
  | 12039 -> "ERROR_WINHTTP_SECURE_CERT_WRONG_USAGE"
  | 12040 -> "ERROR_WINHTTP_AUTODETECTION_FAILED"
  | 12152 -> "ERROR_WINHTTP_INVALID_SERVER_RESPONSE"
  | 12175 -> "ERROR_WINHTTP_SECURE_FAILURE"
  | n -> "ERROR_WINHTTP_UNKNOWN(" ^ string_of_int n ^ ")"

let winhttp_error_classify code =
  match code with
  | 2 -> `Fall_through_wpad
  | 12002 -> `Connect_timeout
  | 12029 | 12030 | 12031 | 12040 -> `Proxy_resolution_unavailable
  | 12032 | 12033 | 12034 | 12035 | 12036 | 12037 | 12038 | 12039 | 12175 ->
      `Tls_error
  | _ -> `Resolver_error

(* Async status callback sequence (WINHTTP_CALLBACK_STATUS codes):
   resolving -> resolved -> connecting -> connected -> sending
   -> sent -> receiving -> headers -> reading -> complete. *)
let winhttp_callback_sequence =
  [ (0x00000001, "RESOLVING_NAME"); (0x00000002, "NAME_RESOLVED");
    (0x00000004, "CONNECTING_TO_SERVER"); (0x00000008, "CONNECTED_TO_SERVER");
    (0x00000010, "SENDING_REQUEST"); (0x00000020, "REQUEST_SENT");
    (0x00000040, "RECEIVING_RESPONSE");
    (0x00000080, "RESPONSE_RECEIVED"); (0x00000100, "CLOSING_CONNECTION");
    (0x00000200, "CONNECTION_CLOSED"); (0x00000400, "HANDLE_CREATED");
    (0x00000800, "HANDLE_CLOSING"); (0x00001000, "DETECTING_PROXY");
    (0x00002000, "REDIRECT"); (0x00004000, "INTERMEDIATE_RESPONSE");
    (0x00008000, "SECURE_FAILURE"); (0x00010000, "HEADERS_AVAILABLE");
    (0x00020000, "DATA_AVAILABLE"); (0x00040000, "READ_COMPLETE");
    (0x00080000, "WRITE_COMPLETE"); (0x00100000, "REQUEST_ERROR");
    (0x00200000, "SENDREQUEST_COMPLETE") ]

(* UTF-16 wide string conversion (windows.rs wide_null /
   from_utf16_lossy): NUL-terminated, unpaired surrogates
   become U+FFFD. *)
let utf16_encode text =
  (* decode UTF-8 code points, emit UTF-16 units *)
  let units = ref [] in
  let i = ref 0 in
  let n = String.length text in
  while !i < n do
    let b = Char.code text.[!i] in
    let cp, len =
      if b < 0x80 then (b, 1)
      else if b < 0xe0 && !i + 1 < n then
        (((b land 0x1f) lsl 6) lor (Char.code text.[!i + 1] land 0x3f), 2)
      else if b < 0xf0 && !i + 2 < n then
        ( ((b land 0x0f) lsl 12)
          lor ((Char.code text.[!i + 1] land 0x3f) lsl 6)
          lor (Char.code text.[!i + 2] land 0x3f),
          3 )
      else if !i + 3 < n then
        ( ((b land 0x07) lsl 18)
          lor ((Char.code text.[!i + 1] land 0x3f) lsl 12)
          lor ((Char.code text.[!i + 2] land 0x3f) lsl 6)
          lor (Char.code text.[!i + 3] land 0x3f),
          4 )
      else (0xfffd, 1)
    in
    i := !i + len;
    if cp < 0x10000 then units := cp :: !units
    else begin
      let v = cp - 0x10000 in
      units := (0xdc00 + (v land 0x3ff)) :: (0xd800 + (v lsr 10)) :: !units
    end
  done;
  List.rev !units

let utf16_decode_lossy units =
  let buf = Buffer.create 64 in
  let add_cp cp =
    if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
    else if cp < 0x800 then begin
      Buffer.add_char buf (Char.chr (0xc0 lor (cp lsr 6)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
    end
    else if cp < 0x10000 then begin
      Buffer.add_char buf (Char.chr (0xe0 lor (cp lsr 12)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
    end
    else begin
      Buffer.add_char buf (Char.chr (0xf0 lor (cp lsr 18)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3f)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
    end
  in
  let rec go = function
    | [] -> ()
    | 0 :: _ -> () (* NUL terminates *)
    | hi :: lo :: rest when hi >= 0xd800 && hi <= 0xdbff
                            && lo >= 0xdc00 && lo <= 0xdfff ->
        add_cp (0x10000 + ((hi - 0xd800) lsl 10) + (lo - 0xdc00));
        go rest
    | unit :: rest ->
        if unit >= 0xd800 && unit <= 0xdfff then add_cp 0xfffd
        else add_cp unit;
        go rest
  in
  go units;
  Buffer.contents buf

(* ---------- cloud backend execution本体 ---------- *)

(* The config-bundle fetch sequence composed over the bodies
   above + Codex_config_cloud_bundle_delivery service/cache decisions:
   acquire policy permit -> resolve route -> pooled client ->
   bootstrap GET (5s, system-proxy fallback once when the
   factory allows and the request is replayable) -> decode
   bundle -> validate -> stage cache -> publish only if the
   generation is still current; concurrent refreshes coalesce
   onto one generation, waiters share the outcome, a cancelled
   leader promotes the next waiter. *)
type cloud_refresh_state = {
  mutable cr_generation : int;
  mutable cr_in_flight : int option; (* generation being fetched *)
  mutable cr_waiters : int list;
  mutable cr_last_outcome : (int * (string, string) result) option;
}

let cloud_refresh_new () =
  { cr_generation = 0; cr_in_flight = None; cr_waiters = [];
    cr_last_outcome = None }

type cloud_refresh_decision =
  | Refresh_lead of int (* generation to fetch *)
  | Refresh_wait of int (* generation to await *)
  | Refresh_cached of (string, string) result

let cloud_refresh_request state ~force =
  match state.cr_in_flight with
  | Some generation ->
      state.cr_waiters <- state.cr_waiters @ [ generation ];
      Refresh_wait generation
  | None -> (
      match (force, state.cr_last_outcome) with
      | false, Some (_, outcome) -> Refresh_cached outcome
      | _ ->
          state.cr_generation <- state.cr_generation + 1;
          state.cr_in_flight <- Some state.cr_generation;
          Refresh_lead state.cr_generation)

let cloud_refresh_complete state generation outcome =
  if state.cr_in_flight = Some generation then begin
    state.cr_in_flight <- None;
    state.cr_last_outcome <- Some (generation, outcome);
    let waiters = state.cr_waiters in
    state.cr_waiters <- [];
    `Wake waiters
  end
  else `Stale_generation

(* Cancelled leader: in-flight clears without recording an
   outcome; the next request leads a new generation. *)
let cloud_refresh_cancel state generation =
  if state.cr_in_flight = Some generation then begin
    state.cr_in_flight <- None;
    state.cr_waiters <- [];
    `Promote_next
  end
  else `Stale_generation

type cloud_fetch_step =
  | Fetch_acquire_permit
  | Fetch_resolve_route
  | Fetch_bootstrap_get of int (* timeout ms *)
  | Fetch_system_proxy_fallback
  | Fetch_decode_bundle
  | Fetch_validate_bundle
  | Fetch_stage_cache
  | Fetch_publish_if_current
  | Fetch_done
  | Fetch_failed of string

(* exec_bootstrap_get order (backend-client): 5s bound; on a
   retryable transport failure with system-proxy fallback
   allowed and a replayable request, rebuild headers and retry
   once through the system proxy; auth/HTTP errors never fall
   back. *)
let cloud_bootstrap_plan ~fallback_allowed ~replayable ~first_outcome =
  let steps = [ Fetch_acquire_permit; Fetch_resolve_route;
                Fetch_bootstrap_get 5000 ] in
  match first_outcome with
  | `Ok -> steps @ [ Fetch_decode_bundle; Fetch_validate_bundle;
                     Fetch_stage_cache; Fetch_publish_if_current; Fetch_done ]
  | `Http_error status ->
      steps @ [ Fetch_failed ("HTTP " ^ string_of_int status) ]
  | `Auth_error -> steps @ [ Fetch_failed "unauthorized" ]
  | `Transport_error message ->
      if fallback_allowed && replayable then
        steps
        @ [ Fetch_system_proxy_fallback; Fetch_bootstrap_get 5000;
            Fetch_decode_bundle; Fetch_validate_bundle; Fetch_stage_cache;
            Fetch_publish_if_current; Fetch_done ]
      else steps @ [ Fetch_failed message ]

(* Cache publish atomicity (cloud-config cache.rs): write temp
   in the same directory, fsync file, rename over, fsync
   directory; a staged bundle from a superseded generation is
   dropped, never published. *)
let cloud_cache_publish_plan ~staged_generation ~current_generation =
  if staged_generation <> current_generation then
    [ "drop staged bundle (superseded generation)" ]
  else
    [ "write temp file in cache directory"; "fsync temp file";
      "rename temp over cache file"; "fsync cache directory" ]

(* Bundle-loader choice order (bundle_loader.rs): fresh cache
   wins without network; stale cache + fetch failure serves
   stale with a warning; no cache + fetch failure is an error
   unless the caller allows empty layers. *)
let cloud_bundle_loader_decision ~cache_state ~fetch_outcome ~allow_empty =
  match (cache_state, fetch_outcome) with
  | `Fresh, _ -> `Use_cache
  | `Stale, `Ok -> `Use_fetched
  | `Stale, `Error _ -> `Use_stale_with_warning
  | `Missing, `Ok -> `Use_fetched
  | `Missing, `Error message ->
      if allow_empty then `Use_empty_layers else `Fail message
  | `Corrupt, `Ok -> `Use_fetched
  | `Corrupt, `Error message -> `Fail message

