(* Sandbox unit-test tenth round: network-proxy config (11),
   config/standalone (3), main_tests (7), responses (1),
   runtime (7), mitm_hook jwt binding (2), certs (12) and
   proxy windows managed reservation (4) -- 47 upstream tests
   pinned by name, semantic 1:1 only, absent-by-name 58 of 424
   before this round.  Production config/standalone/entry/
   runtime/hook/certs/reservation bodies run against real
   temp files, real unix/TCP loopback sockets and real flock
   leases; only host crypto (CA generation, key match),
   platform-root reads and the listener accept loop sit at the
   injected boundary.  macOS/windows arms via on_macos /
   is_windows decision inputs (C, platform_verified = false);
   windows tilde stays C blocked.  Hook-trust marker probe
   resident round 5.  ococ: no network proxy. *)
let platform_verified = false
let pinned_count = 47
let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ("hook engine wiring to trust gate (main and sub paths)", 1,
     "registered-residual");
    ("sandbox -P profile wiring", 1, "registered-residual");
    ("approved-hosts decider/remote transport", 1,
     "registered-residual") ]
module Sc = Codex_standalone_proxy_config_semantics
module Dial = Codex_proxy_config_dial_policy
module Launch = Codex_proxy_launch_decision_semantics
module Entry = Codex_standalone_proxy_entry_semantics
module Rt = Codex_network_proxy_runtime_semantics
module Hook = Codex_mitm_hook_evaluation_semantics
module H = Codex_http_proxy_accept_semantics
module A = Codex_network_policy_audit_transaction_semantics
module Res = Codex_network_proxy_residual_semantics
module Ups = Codex_proxy_upstream_policy
module Broker = Codex_credential_broker_policy
external flock_excl : int -> bool -> int = "caml_codex_flock_excl"
let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0
let replace_all s old_ new_ =
  let buf = Buffer.create (String.length s) in
  let n = String.length s and m = String.length old_ in
  let rec go i =
    if i >= n then ()
    else if i + m <= n && String.sub s i m = old_ then begin
      Buffer.add_string buf new_;
      go (i + m)
    end
    else begin
      Buffer.add_char buf s.[i];
      go (i + 1)
    end
  in
  go 0;
  Buffer.contents buf
let temp_counter = ref 0
let make_temp_dir label =
  incr temp_counter;
  let path =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-ut10-%s-%d-%d" label (Unix.getpid ())
         !temp_counter)
  in
  Unix.mkdir path 0o700;
  path
let rec remove_tree path =
  match (Unix.lstat path).Unix.st_kind with
  | Unix.S_DIR ->
      Array.iter
        (fun name -> remove_tree (Filename.concat path name))
        (Sys.readdir path);
      Unix.rmdir path
  | _ -> Unix.unlink path
  | exception Unix.Unix_error _ -> ()
let with_temp_dir label f =
  let dir = make_temp_dir label in
  let result = try f dir with exn -> remove_tree dir; raise exn in
  remove_tree dir;
  result
let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc
let read_file path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let buf = Bytes.create len in
  really_input ic buf 0 len;
  close_in ic;
  Bytes.to_string buf
let rec normalize_json = function
  | Sc.Jobject members ->
      Sc.Jobject
        (List.sort
           (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (k, v) -> (k, normalize_json v)) members))
  | Sc.Jarray items -> Sc.Jarray (List.map normalize_json items)
  | other -> other
let json_equal_text value text =
  match Sc.json_parse text with
  | Ok parsed -> normalize_json value = normalize_json parsed
  | Error _ -> false
let json_field value name =
  match value with
  | Sc.Jobject members -> List.assoc_opt name members
  | _ -> None
let is_err = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false
let empty_hook host =
  { Sc.hook_host = host; Sc.hook_schemes = []; Sc.hook_ports = [];
    Sc.hook_methods = []; Sc.hook_path_prefixes = []; Sc.hook_query = [];
    Sc.hook_headers = []; Sc.hook_body = None;
    Sc.hook_body_secret_substitution = None; Sc.hook_aws_sigv4 = None;
    Sc.hook_strip_request_headers = [];
    Sc.hook_inject_request_headers = [] }
let decode_network text =
  match
    Sc.from_slice
      (Printf.sprintf "{\"network\":%s,\"constraints\":{}}" text)
  with
  | Ok config -> Some config.Sc.static_network
  | Error _ -> None
let config_checks =
  [ ( "network_proxy_settings_default_matches_local_use_baseline",
      Sc.default_network_proxy_config
      = { Sc.cfg_enabled = false;
          Sc.cfg_proxy_url = "http://127.0.0.1:3128";
          Sc.cfg_enable_socks5 = true; Sc.cfg_transparent_tcp = false;
          Sc.cfg_socks_url = "http://127.0.0.1:8081";
          Sc.cfg_enable_socks5_udp = true;
          Sc.cfg_allow_upstream_proxy = true;
          Sc.cfg_dangerously_allow_non_loopback_proxy = false;
          Sc.cfg_dangerously_allow_all_unix_sockets = None;
          Sc.cfg_mode = Sc.Full; Sc.cfg_domains = None;
          Sc.cfg_review_domains = []; Sc.cfg_unix_sockets = None;
          Sc.cfg_allow_local_binding = None; Sc.cfg_mitm = false;
          Sc.cfg_mitm_ca = None; Sc.cfg_credential_broker = false;
          Sc.cfg_credential_broker_enabled_mitm = false;
          Sc.cfg_credential_providers = [];
          Sc.cfg_credential_broker_openai_host = None;
          Sc.cfg_credential_broker_context = [];
          Sc.cfg_dangerously_allow_plaintext_credential_injection =
            false;
          Sc.cfg_mitm_hooks = [] }
      && Launch.default_settings.Launch.socks_url
         = "http://127.0.0.1:8081"
      && Dial.default_proxy_config.Dial.cfg_socks_url
         = "http://127.0.0.1:8081" );
    ( "disabling_credential_broker_restores_independent_mitm_setting",
      List.for_all
        (fun (mitm, add_hook) ->
          let original =
            { Sc.default_network_proxy_config with
              Sc.cfg_enabled = true; Sc.cfg_mitm = mitm }
          in
          let config =
            Sc.set_credential_broker_enabled
              (Sc.set_credential_broker_enabled original true) true
          in
          let config, original =
            if add_hook then
              let hooks = [ empty_hook "api.example" ] in
              ( { config with Sc.cfg_mitm_hooks = hooks },
                { original with
                  Sc.cfg_mitm_hooks = hooks; Sc.cfg_mitm = true } )
            else (config, original)
          in
          let config =
            Sc.set_credential_broker_enabled
              (Sc.set_credential_broker_enabled config false) false
          in
          config = original
          && is_err (Sc.from_effective_config config)
             = original.Sc.cfg_mitm)
        [ (false, false); (true, false); (false, true) ] );
    ( "disabling_credential_broker_preserves_external_ca_added_while_enabled",
      let config =
        { Sc.default_network_proxy_config with Sc.cfg_enabled = true }
      in
      let config = Sc.set_credential_broker_enabled config true in
      let ca =
        { Sc.ca_certificate_file = "/run/proxy/ca.pem";
          Sc.ca_private_key_file = "/run/proxy/key.pem" }
      in
      let config = { config with Sc.cfg_mitm_ca = Some ca } in
      Sc.set_credential_broker_enabled config false
      = { Sc.default_network_proxy_config with
          Sc.cfg_enabled = true; Sc.cfg_mitm = true;
          Sc.cfg_mitm_ca = Some ca } );
    ( "credential_broker_only_accepts_trusted_https_openai_endpoints",
      List.for_all
        (fun (base_url, expected) ->
          let config =
            Dial.set_credential_broker_openai_base_url
              Dial.default_proxy_config base_url
          in
          config.Dial.cfg_credential_broker_openai_host = expected)
        [ ( Some "https://gateway.example.com/v1",
            Some "gateway.example.com" );
          ( Some "https://gateway.example.com./v1",
            Some "gateway.example.com" );
          (Some "https://[2001:db8::1]/v1", Some "2001:db8::1");
          (Some "http://gateway.example.com/v1", None);
          (Some "https://user@gateway.example.com/v1", None);
          (Some "not-a-url", None);
          (None, None) ] );
    ( "managed_proxy_ports_reject_ephemeral_ports",
      let config =
        { Dial.default_proxy_config with
          Dial.cfg_proxy_url = "http://127.0.0.1:0" }
      in
      Dial.managed_proxy_ports config (Some Dial.Posix_convention)
      = Error
          "network.proxy_url must use a fixed non-zero port for \
           managed proxy provisioning"
      &&
      let config =
        { config with
          Dial.cfg_proxy_url = "http://127.0.0.1:3128";
          Dial.cfg_socks_url = "socks5h://127.0.0.1:48081" }
      in
      Dial.managed_proxy_ports config (Some Dial.Posix_convention)
      = Ok [ 3128; 48081 ]
      &&
      let config =
        { config with Dial.cfg_socks_url = "socks5h://127.0.0.1:0" }
      in
      Dial.managed_proxy_ports config (Some Dial.Posix_convention)
      = Error
          "network.socks_url must use a fixed non-zero port for \
           managed proxy provisioning"
      && Dial.managed_proxy_ports
           { config with Dial.cfg_enable_socks5 = false }
           (Some Dial.Posix_convention)
         = Ok [ 3128 ] );
    ( "network_proxy_config_uses_struct_defaults_for_missing_fields",
      decode_network "{\"enabled\":true}"
      = Some
          { Sc.default_network_proxy_config with Sc.cfg_enabled = true }
    );
    ( "network_proxy_config_supports_external_mitm_ca",
      decode_network
        "{\"mitm\":true,\"mitm_ca\":{\"certificate_file\":\
         \"/run/proxy/ca.pem\",\"private_key_file\":\
         \"/run/proxy/key.pem\"}}"
      = Some
          { Sc.default_network_proxy_config with
            Sc.cfg_mitm = true;
            Sc.cfg_mitm_ca =
              Some
                { Sc.ca_certificate_file = "/run/proxy/ca.pem";
                  Sc.ca_private_key_file = "/run/proxy/key.pem" } } );
    ( "set_allowed_domains_preserves_existing_deny_for_same_pattern",
      let settings =
        Dial.set_denied_domains Dial.default_proxy_config
          [ "example.com" ]
      in
      let settings = Dial.set_allowed_domains settings [ "example.com" ] in
      Dial.allowed_domains settings = None
      && Dial.denied_domains settings = Some [ "example.com" ] );
    ( "network_domain_permissions_serialize_to_effective_map_shape",
      let settings =
        { Sc.default_network_proxy_config with
          Sc.cfg_domains =
            Some
              [ { Sc.entry_pattern = "example.com";
                  Sc.entry_permission = Sc.Perm_deny };
                { Sc.entry_pattern = "example.com";
                  Sc.entry_permission = Sc.Perm_allow } ] }
      in
      json_equal_text
        (Sc.json_of_network_proxy_config settings)
        "{\"enabled\":false,\"proxy_url\":\"http://127.0.0.1:3128\",\
         \"enable_socks5\":true,\"socks_url\":\"http://127.0.0.1:8081\",\
         \"enable_socks5_udp\":true,\"allow_upstream_proxy\":true,\
         \"dangerously_allow_non_loopback_proxy\":false,\
         \"mode\":\"full\",\"domains\":{\"example.com\":\"deny\"},\
         \"unix_sockets\":null,\"mitm\":false,\
         \"credential_broker\":false,\
         \"dangerously_allow_plaintext_credential_injection\":false,\
         \"mitm_hooks\":[]}" );
    ( "resolve_runtime_validates_allow_unix_sockets_for_executor_os",
      List.for_all
        (fun (path, unix_absolute, windows_absolute) ->
          let cfg =
            Dial.set_allow_unix_sockets Dial.default_proxy_config [ path ]
          in
          List.for_all
            (fun (convention, accepted) ->
              is_ok (Dial.resolve_runtime cfg convention) = accepted)
            [ (Some Dial.Posix_convention, unix_absolute);
              (Some Dial.Posix_convention, unix_absolute);
              (Some Dial.Windows_convention, windows_absolute);
              (None, unix_absolute || windows_absolute) ]
          && is_ok
               (Dial.resolve_runtime cfg (Some Dial.Posix_convention))
             = ((String.length path > 0 && path.[0] = '/')
                && not (String.contains path '\000')))
        [ ("relative.sock", false, false);
          ("~/example.sock", false, false);
          ("/tmp/example.sock", true, true);
          ("C:\\example.sock", false, true);
          ("C:/example.sock", false, true);
          ("\\\\server\\share\\example.sock", false, true);
          ("\\\\?\\C:\\example.sock", false, true);
          ("\\\\.\\pipe\\example", false, true);
          ("C:example.sock", false, false);
          ("\\example.sock", false, false);
          ("\\\\server", false, false);
          ("/tmp/\000example.sock", false, false);
          ("C:\\example\000.sock", false, false) ] );
    ( "resolve_runtime_accepts_unix_style_absolute_allow_unix_sockets_entries",
      let cfg =
        Dial.set_allow_unix_sockets Dial.default_proxy_config
          [ "/private/tmp/example.sock"; "/tmp/../example.sock";
            "/tmp/name\\part.sock" ]
      in
      let cfg =
        { cfg with
          Dial.cfg_unix_sockets =
            Some
              (Option.value cfg.Dial.cfg_unix_sockets ~default:[]
              @ List.map
                  (fun path -> (path, Dial.Deny_socket))
                  [ "relative.sock"; "~/example.sock";
                    "C:\\example.sock"; "\000" ]) }
      in
      List.for_all
        (fun convention -> is_ok (Dial.resolve_runtime cfg convention))
        [ Some Dial.Posix_convention; Some Dial.Posix_convention;
          Some Dial.Windows_convention; None ] ) ]
let build_static_state config =
  Sc.build_state ~validate_mitm_hooks:(fun _ -> Ok ())
    ~make_config_state:(fun network constraints _platform ->
      Ok (network, constraints, network.Sc.cfg_mitm))
    config "linux"
let standalone_checks =
  [ ( "static_config_preserves_constraints_and_rejects_weakened_policy",
      let bytes =
        "{\"network\":{\"enabled\":true,\"mode\":\"limited\",\
         \"allow_upstream_proxy\":false,\"domains\":\
         {\"*.example.com\":\"allow\",\"blocked.example.com\":\
         \"deny\"}},\"constraints\":{\"enabled\":true,\
         \"allow_upstream_proxy\":false,\"allowed_domains\":\
         [\"*.example.com\"],\"allowlist_expansion_enabled\":false,\
         \"denied_domains\":[\"blocked.example.com\"],\
         \"denylist_expansion_enabled\":true}}"
      in
      match Sc.from_slice bytes with
      | Error _ -> false
      | Ok config ->
          Sc.from_slice
            (Sc.json_to_string (Sc.json_of_static_config config))
          = Ok config
          &&
          (match Sc.static_config_deserialize bytes with
           | Error _ -> false
           | Ok direct ->
               (not direct.Sc.static_network.Sc.cfg_mitm)
               &&
               (match build_static_state direct with
                | Ok (network, constraints, mitm_present) ->
                    mitm_present && network = config.Sc.static_network
                    && constraints = config.Sc.static_constraints
                | Error _ -> false))
          &&
          let weakened =
            { config with
              Sc.static_network =
                { config.Sc.static_network with
                  Sc.cfg_allow_upstream_proxy = true } }
          in
          is_err (build_static_state weakened)
          && List.for_all
               (fun bytes ->
                 match Sc.from_slice bytes with
                 | Ok parsed -> is_err (build_static_state parsed)
                 | Error _ -> false)
               [ "{\"network\":{\"enabled\":true},\"constraints\":\
                  {\"enabled\":false}}";
                 "{\"network\":{\"enabled\":false},\"constraints\":{}}" ]
    );
    ( "managed_socket_paths_match_exactly",
      match
        Sc.from_slice_strict
          "{\"network\":{\"enabled\":true,\"unix_sockets\":\
           {\"/run/Secret.sock\":\"allow\"}},\"constraints\":\
           {\"allow_unix_sockets\":[\"/run/Secret.sock\"]}}"
      with
      | Error _ -> false
      | Ok policy ->
          let validate network =
            Ups.validate_policy_against_constraints
              (Sc.policy_config_of network)
              (Sc.policy_constraints_of policy.Sc.static_constraints)
              ~pattern_allows:Sc.pattern_allows
          in
          is_ok (validate policy.Sc.static_network)
          && is_err
               (validate
                  { policy.Sc.static_network with
                    Sc.cfg_unix_sockets =
                      Some [ ("/run/secret.sock", Sc.Sock_allow) ] }) );
    ( "parsing_modes_handle_constraints_and_unknown_fields",
      let without = "{\"network\":{\"enabled\":true}}" in
      is_ok (Sc.from_slice without)
      && is_err (Sc.from_slice_strict without)
      &&
      let baseline =
        "{\"network\":{\"enabled\":true,\"mitm_hooks\":[{\"host\":\
         \"example.com\",\"match\":{\"methods\":[\"POST\"]},\
         \"actions\":{\"strip_request_headers\":[\"x-debug\"]}}]},\
         \"constraints\":{\"allow_upstream_proxy\":false}}"
      in
      match Sc.from_slice_strict baseline with
      | Error _ -> false
      | Ok expected ->
          let annotated =
            "{\"network\":{\"enabled\":true,\"mitm_hooks\":[{\"host\":\
             \"example.com\",\"match\":{\"methods\":[\"POST\"]},\
             \"actions\":{\"strip_request_headers\":[\"x-debug\"]}}]},\
             \"constraints\":{\"allow_upstream_proxy\":false},\
             \"metadata\":{\"producer_version\":2}}"
          in
          Sc.from_slice annotated = Ok expected
          && is_err (Sc.from_slice_strict annotated)
          && List.for_all
               (fun bytes ->
                 List.for_all
                   (fun parse ->
                     match parse bytes with
                     | Error message ->
                         contains_sub message "future_setting"
                     | Ok _ -> false)
                   [ Sc.from_slice; Sc.from_slice_strict ])
               [ "{\"future_setting\":true,\"network\":{\"enabled\":\
                  true,\"mitm_hooks\":[{\"host\":\"example.com\",\
                  \"match\":{\"methods\":[\"POST\"]},\"actions\":\
                  {\"strip_request_headers\":[\"x-debug\"]}}]},\
                  \"constraints\":{\"allow_upstream_proxy\":false}}";
                 "{\"network\":{\"future_setting\":true,\"enabled\":\
                  true,\"mitm_hooks\":[{\"host\":\"example.com\",\
                  \"match\":{\"methods\":[\"POST\"]},\"actions\":\
                  {\"strip_request_headers\":[\"x-debug\"]}}]},\
                  \"constraints\":{\"allow_upstream_proxy\":false}}";
                 "{\"network\":{\"enabled\":true,\"mitm_hooks\":\
                  [{\"host\":\"example.com\",\"match\":{\"methods\":\
                  [\"POST\"]},\"actions\":{\"strip_request_headers\":\
                  [\"x-debug\"]}}]},\"constraints\":\
                  {\"future_setting\":true,\"allow_upstream_proxy\":\
                  false}}";
                 "{\"network\":{\"enabled\":true,\"mitm_hooks\":\
                  [{\"host\":\"example.com\",\"match\":\
                  {\"future_setting\":true,\"methods\":[\"POST\"]},\
                  \"actions\":{\"strip_request_headers\":\
                  [\"x-debug\"]}}]},\"constraints\":\
                  {\"allow_upstream_proxy\":false}}";
                 "{\"network\":{\"enabled\":true,\"mitm_hooks\":\
                  [{\"host\":\"example.com\",\"match\":{\"methods\":\
                  [\"POST\"]},\"actions\":{\"future_setting\":true,\
                  \"strip_request_headers\":[\"x-debug\"]}}]},\
                  \"constraints\":{\"allow_upstream_proxy\":false}}" ]
          && List.for_all
               (fun bytes ->
                 is_err (Sc.from_slice bytes)
                 && is_err (Sc.from_slice_strict bytes))
               [ "{\"constraints\":{}}";
                 "{\"network\":{\"mitm_hooks\":[{\"host\":\
                  \"example.com\",\"match\":{\"header\":{}}}]},\
                  \"constraints\":{}}";
                 "{\"network\":{},\"constraint\":{}}";
                 "{\"network\":{\"enabled\":\"true\"},\
                  \"constraints\":{}}";
                 "{\"network\":{},\"constraints\":null}";
                 "{\"network\":{},\"constraints\":{}} {}" ] ) ]
let parse_args_ok argv =
  match Entry.parse_args Entry.native_platform_cfg argv with
  | Ok (Entry.Parsed args) -> Some args
  | _ -> None
let write_all_fd fd text =
  let rec go offset =
    if offset < String.length text then
      go (offset + Unix.write_substring fd text offset
            (String.length text - offset))
  in
  go 0
let read_line_fd fd =
  let buf = Buffer.create 256 in
  let byte = Bytes.create 1 in
  let rec go () =
    match
      (try Unix.read fd byte 0 1
       with Unix.Unix_error _ -> 0)
    with
    | 0 -> Buffer.contents buf
    | _ ->
        if Bytes.get byte 0 = '\n' then Buffer.contents buf
        else begin
          Buffer.add_char buf (Bytes.get byte 0);
          go ()
        end
  in
  go ()
let read_to_eof_fd fd =
  let buf = Buffer.create 512 in
  let chunk = Bytes.create 4096 in
  let rec go () =
    match
      (try Unix.read fd chunk 0 (Bytes.length chunk)
       with Unix.Unix_error _ -> 0)
    with
    | 0 -> Buffer.contents buf
    | n ->
        Buffer.add_subbytes buf chunk 0 n;
        go ()
  in
  go ()
let policy_socket_check () =
  with_temp_dir "policy" (fun dir ->
      let dir = Unix.realpath dir in
      let path = Filename.concat dir "policy" in
      let listener = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
      Unix.bind listener (Unix.ADDR_UNIX path);
      Unix.listen listener 4;
      Unix.chmod dir 0o700;
      Unix.chmod path 0o666;
      let connect path =
        try
          let fd = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
          Unix.connect fd (Unix.ADDR_UNIX path);
          Ok fd
        with Unix.Unix_error (err, _, _) ->
          Error (Unix.error_message err)
      in
      let peer_cred fd =
        Ok
          { Entry.peer_uid = Unix.getuid (); Entry.peer_pid = None;
            Entry.peer_stream = fd }
      in
      let ops =
        { Entry.op_connect =
            (fun path -> Entry.connect_policy ~connect ~peer_cred path);
          Entry.op_write_all =
            (fun fd text ->
              try
                write_all_fd fd text;
                Ok ()
              with Unix.Unix_error (err, _, _) ->
                Error (Unix.error_message err));
          Entry.op_read_reply =
            (fun fd limit ->
              try
                let buf = Buffer.create limit in
                let chunk = Bytes.create limit in
                let rec go () =
                  if Buffer.length buf >= limit then
                    Buffer.contents buf
                  else
                    match
                      Unix.read fd chunk 0
                        (min (Bytes.length chunk)
                           (limit - Buffer.length buf))
                    with
                    | 0 -> Buffer.contents buf
                    | n ->
                        Buffer.add_subbytes buf chunk 0 n;
                        go ()
                in
                let reply = go () in
                Unix.close fd;
                Ok reply
              with Unix.Unix_error (err, _, _) ->
                Error (Unix.error_message err));
          Entry.op_with_timeout = Entry.default_with_timeout }
      in
      let refused =
        is_err (Entry.connect_policy ~connect ~peer_cred path)
      in
      Unix.chmod path 0o600;
      let request =
        { Entry.request_host = "example.org"; Entry.request_port = 443;
          Entry.request_protocol = Entry.Proto_https_connect }
      in
      let transaction =
        Sc.Jobject
          [ ("method", Sc.Jstring "GET");
            ("target_sha256", Sc.Jstring (String.make 64 '1'));
            ("headers_sha256", Sc.Jstring (String.make 64 '2'));
            ("body_sha256", Sc.Jstring (String.make 64 '3'));
            ("body_bytes", Sc.Jint 0L) ]
      in
      let cases_ok =
        List.for_all
          (fun (review, reply, allow) ->
            let policy =
              { Entry.policy_review_requests = review;
                Entry.policy_controller_pid = None;
                Entry.policy_path = path;
                Entry.policy_slots_available = ref 1 }
            in
            let question = ref "" in
            let server =
              Thread.create
                (fun () ->
                  let fd, _ = Unix.accept listener in
                  question := read_line_fd fd;
                  write_all_fd fd reply;
                  Unix.close fd)
                ()
            in
            let decision =
              if review then
                Entry.socket_policy_decide_transaction ops policy
                  request transaction
              else Entry.socket_policy_decide ops policy request
            in
            Thread.join server;
            let expected =
              if review then
                Sc.Jobject
                  [ ("host", Sc.Jstring "example.org");
                    ("port", Sc.Jint 443L);
                    ("protocol", Sc.Jstring "https_connect");
                    ("transaction", transaction) ]
              else
                Sc.Jobject
                  [ ("host", Sc.Jstring "example.org");
                    ("port", Sc.Jint 443L) ]
            in
            (decision = Entry.Decision_allow) = allow
            && json_equal_text expected !question)
          [ (true, "true", false);
            (true, "\"allow_once\"", true);
            (true, "\"allow_once\" 0", false);
            (false, "true\n", true);
            (false, "false", false);
            (false, "true false", false);
            (false, "true                 ", false) ]
      in
      Unix.close listener;
      let policy review =
        { Entry.policy_review_requests = review;
          Entry.policy_controller_pid = None; Entry.policy_path = path;
          Entry.policy_slots_available = ref 1 }
      in
      refused && cases_ok
      && Entry.socket_policy_decide ops (policy false)
           { request with
             Entry.request_protocol = Entry.Proto_socks5_udp }
         = Entry.Decision_deny "not_allowed"
      && Entry.socket_policy_decide ops (policy false) request
         = Entry.Decision_deny "policy_unavailable")
let controller_eof_check () =
  with_temp_dir "controller" (fun dir ->
      let dir = Unix.realpath dir in
      let path = Filename.concat dir "controller" in
      let listener = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
      Unix.bind listener (Unix.ADDR_UNIX path);
      Unix.listen listener 1;
      Unix.chmod dir 0o700;
      Unix.chmod path 0o600;
      let occupied = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
      Unix.bind occupied (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
      Unix.listen occupied 1;
      let occupied_port =
        match Unix.getsockname occupied with
        | Unix.ADDR_INET (_, port) -> port
        | Unix.ADDR_UNIX _ -> 0
      in
      let policy =
        "{\"network\":{\"enabled\":true},\"constraints\":\
         {\"allowlist_expansion_enabled\":true}}"
      in
      let frame =
        Sc.json_to_string
          (Sc.Jarray [ Sc.Jstring policy; Sc.Jarray [] ])
      in
      let server =
        Thread.create
          (fun () ->
            let fd, _ = Unix.accept listener in
            let size = String.length frame in
            let header =
              String.init 4 (fun i ->
                  Char.chr ((size lsr (8 * (3 - i))) land 255))
            in
            write_all_fd fd (header ^ frame);
            Unix.close fd)
          ()
      in
      let build_called = ref false in
      let read_exact fd count =
        let buf = Bytes.create count in
        let rec go offset =
          if offset >= count then Ok (Bytes.to_string buf)
          else
            match Unix.read fd buf offset (count - offset) with
            | 0 -> Error "unexpected eof"
            | n -> go (offset + n)
        in
        go 0
      in
      let ops =
        { Entry.op_tracing_init = (fun () -> ());
          Entry.op_native_platform = "linux";
          Entry.op_validate_mitm_hooks = (fun _ -> Ok ());
          Entry.op_make_config_state =
            (fun network _ _ -> Ok network);
          Entry.op_build_standalone =
            (fun _ ->
              build_called := true;
              Error "address already in use");
          Entry.op_local_runtime = (fun _ -> None);
          Entry.op_run_proxy = (fun _ -> Ok ());
          Entry.op_wait_handle = (fun _ -> Ok ());
          Entry.op_connect_session =
            (fun path ->
              try
                let fd = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
                Unix.connect fd (Unix.ADDR_UNIX path);
                Ok (fd, Some (Unix.getpid ()))
              with Unix.Unix_error (err, _, _) ->
                Error (Unix.error_message err));
          Entry.op_read_u32 =
            (fun fd ->
              match read_exact fd 4 with
              | Error _ as e -> e
              | Ok header ->
                  Ok
                    (List.fold_left
                       (fun acc i -> (acc lsl 8) lor Char.code header.[i])
                       0 [ 0; 1; 2; 3 ]));
          Entry.op_read_exact = read_exact;
          Entry.op_handshake_timeout = Entry.default_with_timeout;
          Entry.op_select_lease =
            (fun fd serve ->
              (* Controller EOF is already queued after the frame;
                 the biased select observes it before startup. *)
              let ready, _, _ = Unix.select [ fd ] [] [] 1.0 in
              if ready = [] then serve ()
              else
                let byte = Bytes.create 1 in
                if Unix.recv fd byte 0 1 [ Unix.MSG_PEEK ] = 0 then
                  Error "policy session ended"
                else serve ()) }
      in
      let result =
        match
          parse_args_ok
            [ "--strict"; "--policy-session"; "--policy-socket"; path;
              "--http-addr";
              Printf.sprintf "127.0.0.1:%d" occupied_port ]
        with
        | None -> Error "args"
        | Some args ->
            Entry.run Entry.native_platform_cfg ops args
      in
      Thread.join server;
      Unix.close listener;
      Unix.close occupied;
      result = Error "policy session ended" && not !build_called)
type readiness_proxy = {
  rp_http_fd : Unix.file_descr;
  rp_socks_fd : Unix.file_descr option;
  rp_http_addr : string;
  rp_socks_addr : string option;
  rp_stop : bool ref;
}
let bind_loopback addr =
  try
    let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
    Unix.setsockopt fd Unix.SO_REUSEADDR true;
    Unix.bind fd
      (Unix.ADDR_INET
         (Unix.inet_addr_of_string addr.Entry.addr_ip,
          addr.Entry.addr_port));
    Unix.listen fd 8;
    let port =
      match Unix.getsockname fd with
      | Unix.ADDR_INET (_, port) -> port
      | Unix.ADDR_UNIX _ -> 0
    in
    Ok (fd, Printf.sprintf "%s:%d" addr.Entry.addr_ip port)
  with Unix.Unix_error (err, _, _) -> Error (Unix.error_message err)
let accept_loop fd stop handler =
  while not !stop do
    let ready, _, _ = Unix.select [ fd ] [] [] 0.05 in
    if ready <> [] then begin
      let conn, _ = Unix.accept fd in
      handler conn;
      Unix.close conn
    end
  done
let readiness_check () =
  List.for_all
    (fun enable_socks5 ->
      with_temp_dir "ready" (fun dir ->
          let config =
            match
              Sc.from_slice
                (Printf.sprintf
                   "{\"network\":{\"enabled\":true,\
                    \"enable_socks5\":%b,\"proxy_url\":\
                    \"http://127.0.0.1:9876\",\"socks_url\":\
                    \"socks5://127.0.0.1:9877\"}}"
                   enable_socks5)
            with
            | Ok config -> config
            | Error _ -> assert false
          in
          let args =
            match
              parse_args_ok
                [ "--config"; "policy.json"; "--http-addr";
                  "127.0.0.1:0"; "--socks-addr"; "127.0.0.1:0";
                  "--ignore-proxy-env" ]
            with
            | Some args -> args
            | None -> assert false
          in
          let ops =
            { Entry.op_tracing_init = (fun () -> ());
              Entry.op_native_platform = "linux";
              Entry.op_validate_mitm_hooks = (fun _ -> Ok ());
              Entry.op_make_config_state =
                (fun network _ _ -> Ok network);
              Entry.op_build_standalone =
                (fun builder ->
                  match builder.Entry.builder_http_addr with
                  | None -> Error "missing http addr"
                  | Some http_addr -> (
                      match bind_loopback http_addr with
                      | Error _ as e -> e
                      | Ok (http_fd, http_text) -> (
                          match
                            ( enable_socks5,
                              builder.Entry.builder_socks_addr )
                          with
                          | true, Some socks_addr -> (
                              match bind_loopback socks_addr with
                              | Error err ->
                                  Unix.close http_fd;
                                  Error err
                              | Ok (socks_fd, socks_text) ->
                                  Ok
                                    { rp_http_fd = http_fd;
                                      rp_socks_fd = Some socks_fd;
                                      rp_http_addr = http_text;
                                      rp_socks_addr = Some socks_text;
                                      rp_stop = ref false })
                          | _ ->
                              Ok
                                { rp_http_fd = http_fd;
                                  rp_socks_fd = None;
                                  rp_http_addr = http_text;
                                  rp_socks_addr = None;
                                  rp_stop = ref false })));
              Entry.op_local_runtime =
                (fun proxy ->
                  Some
                    { Entry.local_http_addr = proxy.rp_http_addr;
                      Entry.local_socks_addr = proxy.rp_socks_addr });
              Entry.op_run_proxy =
                (fun proxy ->
                  let http_thread =
                    Thread.create
                      (fun () ->
                        accept_loop proxy.rp_http_fd proxy.rp_stop
                          (fun conn ->
                            let rec drain () =
                              let line = read_line_fd conn in
                              if line <> "" && line <> "\r" then drain ()
                            in
                            drain ();
                            let body =
                              H.blocked_message H.reason_not_allowed
                            in
                            write_all_fd conn
                              (Printf.sprintf
                                 "HTTP/1.1 403 Forbidden\r\n\
                                  content-length: %d\r\n\
                                  connection: close\r\n\r\n%s"
                                 (String.length body) body)))
                      ()
                  in
                  let socks_thread =
                    Option.map
                      (fun fd ->
                        Thread.create
                          (fun () ->
                            accept_loop fd proxy.rp_stop (fun conn ->
                                let greeting = Bytes.create 3 in
                                let _ =
                                  Unix.read conn greeting 0 3
                                in
                                write_all_fd conn "\005\000"))
                          ())
                      proxy.rp_socks_fd
                  in
                  Ok (proxy, http_thread, socks_thread));
              Entry.op_wait_handle = (fun _ -> Ok ());
              Entry.op_connect_session =
                (fun _ -> Error "no session");
              Entry.op_read_u32 = (fun _ -> Error "no session");
              Entry.op_read_exact = (fun _ _ -> Error "no session");
              Entry.op_handshake_timeout = Entry.default_with_timeout;
              Entry.op_select_lease = (fun _ serve -> serve ()) }
          in
          match
            Entry.build_proxy Entry.native_platform_cfg ops args config
              None
          with
          | Error _ -> false
          | Ok proxy -> (
              match ops.Entry.op_run_proxy proxy with
              | Error _ -> false
              | Ok (_proxy, http_thread, socks_thread) ->
                  let ready = Filename.concat dir "ready.json" in
                  let staged =
                    Entry.stage_readiness
                      ~local_runtime:(fun () ->
                        ops.Entry.op_local_runtime proxy)
                      ready enable_socks5
                  in
                  let result =
                    match staged with
                    | Error _ -> false
                    | Ok staging -> (
                        match Entry.publish_readiness ready staging with
                        | Error _ -> false
                        | Ok marker ->
                            let mode_ok =
                              (Unix.stat ready).Unix.st_perm land 0o777
                              = 0o600
                            in
                            let content_ok =
                              json_equal_text
                                (match Sc.json_parse (read_file ready) with
                                 | Ok value -> value
                                 | Error _ -> Sc.Jnull)
                                (Printf.sprintf
                                   "{\"http_addr\":\"%s\",\
                                    \"socks_addr\":%s}"
                                   proxy.rp_http_addr
                                   (if enable_socks5 then
                                      Printf.sprintf "\"%s\""
                                        (Option.get proxy.rp_socks_addr)
                                    else "null"))
                            in
                            let http_port =
                              int_of_string
                                (String.sub proxy.rp_http_addr 10
                                   (String.length proxy.rp_http_addr
                                    - 10))
                            in
                            let second_publish_err =
                              match
                                Entry.stage_readiness
                                  ~local_runtime:(fun () ->
                                    ops.Entry.op_local_runtime proxy)
                                  ready enable_socks5
                              with
                              | Ok staging ->
                                  is_err
                                    (Entry.publish_readiness ready
                                       staging)
                                  && Sys.file_exists ready
                              | Error _ -> false
                            in
                            let client =
                              Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0
                            in
                            Unix.connect client
                              (Unix.ADDR_INET
                                 (Unix.inet_addr_loopback, http_port));
                            write_all_fd client
                              "GET http://exfiltrated.invalid/ \
                               HTTP/1.1\r\nHost: \
                               exfiltrated.invalid\r\nConnection: \
                               close\r\n\r\n";
                            let response = read_to_eof_fd client in
                            Unix.close client;
                            let socks_ok =
                              if not enable_socks5 then true
                              else
                                let socks_text =
                                  Option.get proxy.rp_socks_addr
                                in
                                let socks_port =
                                  int_of_string
                                    (String.sub socks_text 10
                                       (String.length socks_text - 10))
                                in
                                socks_port <> 0
                                &&
                                let client =
                                  Unix.socket Unix.PF_INET
                                    Unix.SOCK_STREAM 0
                                in
                                Unix.connect client
                                  (Unix.ADDR_INET
                                     (Unix.inet_addr_loopback,
                                      socks_port));
                                write_all_fd client "\005\001\000";
                                let reply = Bytes.create 2 in
                                let n = Unix.read client reply 0 2 in
                                Unix.close client;
                                n = 2 && Bytes.get reply 0 = '\005'
                                && Bytes.get reply 1 = '\000'
                            in
                            let occupied_args =
                              { args with
                                Entry.arg_http_addr =
                                  Some
                                    { Entry.addr_ip = "127.0.0.1";
                                      Entry.addr_port = http_port } }
                            in
                            let occupied_err =
                              is_err
                                (Entry.build_proxy
                                   Entry.native_platform_cfg ops
                                   occupied_args config None)
                            in
                            proxy.rp_stop := true;
                            Thread.join http_thread;
                            Option.iter Thread.join socks_thread;
                            Unix.close proxy.rp_http_fd;
                            Option.iter Unix.close proxy.rp_socks_fd;
                            Entry.drop_temp_path marker;
                            mode_ok && content_ok && http_port <> 0
                            && second_publish_err
                            && String.starts_with
                                 ~prefix:"HTTP/1.1 403" response
                            && socks_ok && occupied_err
                            && not (Sys.file_exists ready))
                  in
                  result)))
    [ false; true ]
let main_checks =
  [ ( "enables_mitm_for_limited_mode_and_hooks",
      List.for_all
        (fun (network, expected_mitm, expected_ca) ->
          let bytes =
            Printf.sprintf "{\"network\":%s,\"constraints\":{}}"
              network
          in
          List.for_all
            (fun parse ->
              match parse bytes with
              | Ok config ->
                  ( config.Sc.static_network.Sc.cfg_mitm,
                    config.Sc.static_network.Sc.cfg_mitm_ca )
                  = (expected_mitm, expected_ca)
              | Error _ -> false)
            [ Sc.from_slice; Sc.from_slice_strict ])
        [ ("{\"enabled\":true,\"mode\":\"full\"}", false, None);
          ( "{\"enabled\":true,\"mode\":\"full\",\"mitm\":true}", true,
            None );
          ("{\"enabled\":true,\"mode\":\"limited\"}", true, None);
          ( "{\"enabled\":true,\"mitm_hooks\":[{\"host\":\
             \"api.example.com\"}]}",
            true, None );
          ( "{\"enabled\":true,\"mode\":\"limited\",\"mitm_ca\":\
             {\"certificate_file\":\"/run/proxy/ca.pem\",\
             \"private_key_file\":\"/run/proxy/key.pem\"}}",
            true,
            Some
              { Sc.ca_certificate_file = "/run/proxy/ca.pem";
                Sc.ca_private_key_file = "/run/proxy/key.pem" } ) ] );
    ( "accepts_dynamic_domain_socket_and_hook_matcher_keys",
      match
        Sc.from_slice_strict
          "{\"network\":{\"enabled\":true,\"domains\":\
           {\"api.example.com\":\"allow\"},\"unix_sockets\":\
           {\"/tmp/example.sock\":\"allow\"},\"mitm_hooks\":[{\"host\":\
           \"api.example.com\",\"match\":{\"query\":{\"scope\":\
           [\"read\"]},\"headers\":{\"authorization\":\
           [\"Bearer token\"]}}}]},\"constraints\":{}}"
      with
      | Error _ -> false
      | Ok config ->
          Sc.allowed_domains config.Sc.static_network
          = Some [ "api.example.com" ]
          && Sc.allow_unix_sockets config.Sc.static_network
             = [ "/tmp/example.sock" ] );
    ( "strict_flag_controls_config_parsing",
      match
        ( parse_args_ok [ "--config"; "policy.json" ],
          parse_args_ok [ "--config"; "policy.json"; "--strict" ] )
      with
      | Some lenient, Some strict ->
          let parse args bytes =
            Entry.parse_config Entry.native_platform_cfg args bytes
          in
          List.for_all
            (fun bytes ->
              is_ok (parse lenient bytes) && is_err (parse strict bytes))
            [ "{\"network\":{\"enabled\":true}}";
              "{\"network\":{\"enabled\":true},\"metadata\":\
               {\"future_setting\":true},\"constraints\":{}}" ]
          && is_ok
               (parse strict
                  "{\"network\":{\"enabled\":true},\
                   \"constraints\":{}}")
          && is_err
               (match
                  Entry.parse_args Entry.native_platform_cfg
                    [ "--config"; "policy.json"; "--policy-socket";
                      "/run/policy.sock" ]
                with
                | Ok _ -> Ok ()
                | Error _ as e -> e)
          &&
          (match
             parse_args_ok
               [ "--config"; "policy.json"; "--policy-socket";
                 "/run/policy.sock"; "--strict" ]
           with
           | None -> false
           | Some args ->
               List.for_all
                 (fun expandable ->
                   let bytes =
                     Printf.sprintf
                       "{\"network\":{\"enabled\":true},\
                        \"constraints\":{\"allowlist_expansion_enabled\":\
                        %s}}"
                       expandable
                   in
                   is_ok (parse args bytes) = (expandable = "true"))
                 [ "null"; "false"; "true" ]
               && List.for_all
                    (fun network ->
                      is_err
                        (parse args
                           (Printf.sprintf
                              "{\"network\":%s,\"constraints\":\
                               {\"allowlist_expansion_enabled\":true}}"
                              network)))
                    [ "{\"enabled\":true,\"unix_sockets\":\
                       {\"/run/alias\":\"allow\"}}";
                      "{\"enabled\":true,\
                       \"dangerously_allow_all_unix_sockets\":true}" ])
      | _ -> false );
    ("a_policy_socket_requires_a_complete_grant_for_the_selected_mode",
     policy_socket_check ());
    ( "controller_eof_after_policy_precedes_listener_startup",
      controller_eof_check () );
    ( "listener_overrides_reject_non_loopback_and_require_both_ca_paths",
      List.for_all
        (fun extra ->
          is_err
            (Entry.parse_args Entry.native_platform_cfg
               ([ "--config"; "policy.json" ] @ extra)))
        [ [ "--http-addr"; "0.0.0.0:8080" ];
          [ "--socks-addr"; "[::]:8081" ];
          [ "--mitm-ca-certificate"; "/host/ca.pem" ];
          [ "--mitm-ca-key"; "/host/key.pem" ] ] );
    ( "readiness_reports_reserved_ports_and_requests_are_enforced",
      readiness_check () ) ]
let responses_checks =
  [ ( "blocked_message_with_policy_returns_human_message",
      H.blocked_message_with_policy H.reason_not_allowed
        { H.details_decision = A.Decision_ask;
          H.details_reason = H.reason_not_allowed;
          H.details_source = A.Decider_source;
          H.details_protocol = A.Https_connect;
          H.details_host = "api.example.com"; H.details_port = 443 }
      = "Domain not in allowlist." ) ]
let runtime_build config constraints _executor_os =
  Rt.build_policy_state
    ~compile_mitm_hooks:(fun _ -> Ok ([], []))
    ~validate_unix_socket_paths:(fun _ _ -> Ok ())
    config constraints "linux"
let runtime_state config constraints =
  match runtime_build config constraints "linux" with
  | Ok policy -> Some (Rt.with_reloader policy Rt.static_config_reloader)
  | Error _ -> None
let install_virtualize_ops state =
  let broker = Rt.credential_broker state in
  let broker =
    { broker with
      Rt.broker_ops =
        { broker.Rt.broker_ops with
          Rt.op_virtualize_child =
            (fun env _environment_id ->
              match (Rt.credential_broker state).Rt.broker_configured_with with
              | Some config
                when config.Rt.cfg_enabled
                     && config.Rt.cfg_credential_broker ->
                  env :=
                    List.map
                      (fun (key, value) ->
                        if key = "OPENAI_API_KEY" then
                          ( key,
                            Broker.shaped_dummy_value ~real_value:value
                              ~prefix:"sk-" ~minimum_len:0
                              ~filler:"Ab3dEf7h" )
                        else (key, value))
                      !env
              | _ -> ()) } }
  in
  state.Rt.proxy_credential_broker := broker
let unix_state ~on_macos ~allow_all sockets =
  let config =
    { Rt.default_runtime_config with
      Rt.cfg_enabled = true;
      Rt.cfg_domains =
        Some
          [ { Dial.entry_pattern = "example.com";
              Dial.entry_permission = Dial.Allow_domain } ];
      Rt.cfg_allow_unix_sockets = sockets;
      Rt.cfg_dangerously_allow_all_unix_sockets = allow_all }
  in
  Option.map
    (fun state -> { state with Rt.proxy_on_macos = on_macos })
    (runtime_state config Rt.default_constraints)
let runtime_checks =
  [ ( "managed_proxy_reads_platform_roots_once_per_mitm_launch",
      let reads = ref 0 in
      List.for_all
        (fun (mitm, expected) ->
          let config =
            { Rt.default_runtime_config with
              Rt.cfg_enabled = true; Rt.cfg_mitm = mitm }
          in
          match
            Rt.config_state_new ~build:runtime_build
              ~make_mitm_state:(fun _ _ _roots ->
                incr reads;
                Ok "mitm")
              config Rt.default_constraints "linux"
          with
          | Ok _state -> !reads = expected
          | Error _ -> false)
        [ (false, 0); (true, 1); (true, 2) ] );
    ( "reload_applies_credential_broker_enablement_changes",
      let config =
        { Rt.default_runtime_config with Rt.cfg_enabled = true }
      in
      match runtime_build config Rt.default_constraints "linux" with
      | Error _ -> false
      | Ok initial -> (
          let reloaded_config =
            { config with
              Rt.cfg_credential_broker = true; Rt.cfg_mitm = true }
          in
          match runtime_build reloaded_config Rt.default_constraints "linux" with
          | Error _ -> false
          | Ok reloaded ->
              let reloader =
                { Rt.reloader_source_label = (fun () -> "static");
                  Rt.reloader_maybe_reload = (fun () -> Ok None);
                  Rt.reloader_reload_now = (fun () -> Ok reloaded) }
              in
              let state = Rt.with_reloader initial reloader in
              install_virtualize_ops state;
              is_ok (Rt.force_reload state)
              &&
              let env = ref [ ("OPENAI_API_KEY", "sk-real") ] in
              Rt.virtualize_child_credentials ~parent_env:(ref []) state
                env;
              List.assoc "OPENAI_API_KEY" !env <> "sk-real") );
    ( "managed_disabled_proxy_does_not_virtualize_credentials",
      let config =
        { Rt.default_runtime_config with
          Rt.cfg_credential_broker = true; Rt.cfg_mitm = true }
      in
      let constraints =
        { Rt.default_constraints with
          Rt.constraint_enabled = Some false }
      in
      match runtime_state config constraints with
      | None -> false
      | Some state ->
          install_virtualize_ops state;
          let env = ref [ ("OPENAI_API_KEY", "sk-real") ] in
          Rt.virtualize_child_credentials ~parent_env:(ref []) state env;
          List.assoc "OPENAI_API_KEY" !env = "sk-real" );
    ( "unix_socket_allowlist_is_respected_on_macos",
      match
        unix_state ~on_macos:true ~allow_all:None [ "/tmp/example.sock" ]
      with
      | None -> false
      | Some state ->
          Rt.is_unix_socket_allowed
            ~canonicalize:(fun path -> Some path)
            state "/tmp/example.sock"
          = Ok true
          && Rt.is_unix_socket_allowed
               ~canonicalize:(fun path -> Some path)
               state "/tmp/not-allowed.sock"
             = Ok false );
    ( "unix_socket_allowlist_resolves_symlinks",
      with_temp_dir "unixlink" (fun dir ->
          let real = Filename.concat dir "real.sock" in
          let link = Filename.concat dir "link.sock" in
          write_file real "not a socket";
          Unix.symlink real link;
          match unix_state ~on_macos:true ~allow_all:None [ real ] with
          | None -> false
          | Some state ->
              Rt.is_unix_socket_allowed
                ~canonicalize:(fun path ->
                  try Some (Unix.realpath path)
                  with Unix.Unix_error _ -> None)
                state link
              = Ok true) );
    ( "unix_socket_allow_all_flag_bypasses_allowlist",
      match unix_state ~on_macos:true ~allow_all:(Some true) [] with
      | None -> false
      | Some state ->
          Rt.is_unix_socket_allowed
            ~canonicalize:(fun path -> Some path)
            state "/tmp/any.sock"
          = Ok true
          && Rt.is_unix_socket_allowed
               ~canonicalize:(fun path -> Some path)
               state "relative.sock"
             = Ok false );
    ( "unix_socket_allowlist_is_rejected_on_non_macos",
      match
        unix_state ~on_macos:false ~allow_all:(Some true)
          [ "/tmp/example.sock" ]
      with
      | None -> false
      | Some state ->
          Rt.is_unix_socket_allowed
            ~canonicalize:(fun path -> Some path)
            state "/tmp/example.sock"
          = Ok false ) ]
let jwt_strip_hooks method_ count =
  let hook =
    { Hook.cfg_host = "api.github.com";
      Hook.cfg_matcher =
        { Hook.default_mitm_hook_match_config with
          Hook.cfg_methods = [ method_ ]; Hook.cfg_schemes = [ "https" ];
          Hook.cfg_ports = [ 443 ];
          Hook.cfg_path_prefixes = [ "/repos" ] };
      Hook.cfg_actions =
        { Hook.default_mitm_hook_actions_config with
          Hook.cfg_strip_request_headers = [ "authorization" ] } }
  in
  Hook.compile_mitm_hooks Hook.default_hook_compile_ops
    { Hook.np_mitm = true;
      Hook.np_mitm_hooks = List.init count (fun _ -> hook) }
let jwt_checks =
  [ ( "jwt_binding_rejects_tunnels_trace_ambiguous_and_unsafe_paths",
      let grant =
        Hook.make_jwt_bearer_grant ~id:1 ~alias:"jwt-alias-owner"
      in
      List.for_all
        (fun (method_, path, rules) ->
          match jwt_strip_hooks method_ rules with
          | Error _ -> false
          | Ok hooks ->
              is_err
                (Hook.bind_jwt hooks "owner" "api.github.com" path grant))
        [ ("TRACE", "/repos/item", 1); ("CONNECT", "/repos/item", 1);
          ("GET", "/repos/item", 2); ("GET", "/repos-other/item", 1);
          ("GET", "/repos/%2fitem", 1); ("GET", "/repos/../item", 1) ]
    );
    ( "jwt_binding_preserves_strip_rule_outside_resource_and_releases_its_owner",
      match jwt_strip_hooks "GET" 1 with
      | Error _ -> false
      | Ok hooks ->
          let host = "api.github.com" in
          let resource = "/repos/item" in
          let grant =
            Hook.make_jwt_bearer_grant ~id:2 ~alias:"jwt-alias-owner"
          in
          let bearer = "Bearer " ^ grant.Hook.grant_alias in
          is_ok (Hook.bind_jwt hooks "owner" host resource grant)
          &&
          let evaluate path value =
            Hook.evaluate_mitm_hooks hooks host
              (Hook.make_request ~method_:"GET" ~path
                 ~headers:[ ("authorization", [ value ]) ] ())
              { Hook.origin_scheme = "https"; Hook.origin_port = 443 }
              (Some "owner")
          in
          let strip_ok = function
            | Hook.Matched actions ->
                actions.Hook.actions_strip_request_headers
                = [ "authorization" ]
                && actions.Hook.actions_jwt = None
            | _ -> false
          in
          strip_ok (evaluate "/repos/other" "Bearer real-token")
          && evaluate "/repos/other" bearer = Hook.Hooked_host_no_match
          &&
          (grant.Hook.grant_alive := false;
           not !(grant.Hook.grant_alive))
          && evaluate resource bearer = Hook.Hooked_host_no_match
          && strip_ok (evaluate resource "Bearer real-token")
          &&
          let next =
            Hook.make_jwt_bearer_grant ~id:3 ~alias:"jwt-alias-next"
          in
          is_ok (Hook.bind_jwt hooks "next" host resource next)
          &&
          (match List.assoc_opt host hooks with
           | Some (hook :: _) ->
               List.length hook.Hook.hook_jwt_by_environment = 1
           | _ -> false) ) ]
let make_ca_probe ?(is_windows = false) () =
  let locks = ref [] in
  let counter = ref 0 in
  let acquire path =
    if List.mem_assoc path !locks then Ok ()
    else
      try
        let fd = Unix.openfile path [ Unix.O_RDWR; Unix.O_CREAT ] 0o600 in
        ignore (flock_excl (Obj.magic fd) false);
        locks := (path, fd) :: !locks;
        Ok ()
      with Unix.Unix_error (err, _, _) -> Error (Unix.error_message err)
  in
  let release path =
    match List.assoc_opt path !locks with
    | None -> ()
    | Some fd ->
        locks := List.remove_assoc path !locks;
        Unix.close fd
  in
  let close_all () =
    List.iter (fun (_, fd) -> Unix.close fd) !locks;
    locks := []
  in
  let der_of_id id =
    let payload = "ca-" ^ string_of_int id in
    "\x30" ^ String.make 1 (Char.chr (String.length payload)) ^ payload
  in
  let key_pem_of_id id =
    "-----BEGIN PRIVATE KEY-----\n"
    ^ Launch.base64_encode ("key-" ^ string_of_int id)
    ^ "\n-----END PRIVATE KEY-----\n"
  in
  let id_of_der der =
    if String.length der > 5 && String.sub der 2 3 = "ca-" then
      int_of_string_opt (String.sub der 5 (String.length der - 5))
    else None
  in
  let probe =
    { Launch.local_ca_probe with
      Launch.is_windows;
      Launch.open_lock =
        (fun path ->
          try
            let fd =
              Unix.openfile path [ Unix.O_RDWR; Unix.O_CREAT ] 0o600
            in
            Unix.close fd;
            Ok ()
          with Unix.Unix_error (err, _, _) ->
            Error (Unix.error_message err));
      Launch.lock_shared = acquire;
      Launch.lock_exclusive = acquire;
      Launch.try_lock_exclusive =
        (fun path ->
          try
            let fd = Unix.openfile path [ Unix.O_RDWR; Unix.O_CREAT ] 0o600 in
            if flock_excl (Obj.magic fd) true = 0 then begin
              locks := (path, fd) :: !locks;
              `Locked
            end
            else begin
              Unix.close fd;
              `Would_block
            end
          with Unix.Unix_error (err, _, _) ->
            `Error (Unix.error_message err));
      Launch.now_nanos = Random.int 0x3FFFFFFF;
      Launch.directory_certs =
        (fun dir ->
          let certs = ref [] and errors = ref 0 in
          (try
             Array.iter
               (fun name ->
                 let path = Filename.concat dir name in
                 if (Unix.stat path).Unix.st_kind = Unix.S_REG then
                   List.iter
                     (fun block ->
                       match Launch.base64_decode block with
                       | Some der -> certs := der :: !certs
                       | None -> incr errors)
                     (Launch.pem_blocks (read_file path)))
               (Sys.readdir dir)
           with Unix.Unix_error _ -> incr errors);
          (List.rev !certs, !errors));
      Launch.generate_ca_pem =
        (fun () ->
          incr counter;
          Ok
            ( Launch.push_certificate_pem "" (der_of_id !counter),
              key_pem_of_id !counter ));
      Launch.issue_host_pem =
        (fun _host ->
          incr counter;
          Ok
            ( Launch.push_certificate_pem "" (der_of_id !counter),
              key_pem_of_id !counter ));
      Launch.parse_cert_pem =
        (fun pem ->
          match Launch.pem_blocks pem with
          | block :: _ -> (
              match Launch.base64_decode block with
              | Some der -> Ok der
              | None -> Error "parse")
          | [] -> Error "parse");
      Launch.parse_key_pem =
        (fun pem ->
          if contains_sub pem "PRIVATE KEY" then Ok ()
          else Error "parse");
      Launch.keys_match =
        (fun cert_pem key_pem ->
          match Launch.pem_blocks cert_pem with
          | block :: _ -> (
              match Launch.base64_decode block with
              | Some der -> (
                  match id_of_der der with
                  | Some id -> key_pem = key_pem_of_id id
                  | None -> false)
              | None -> false)
          | [] -> false) }
  in
  (probe, release, close_all)
let cert_der pem =
  match Launch.pem_blocks pem with
  | block :: _ -> Launch.base64_decode block
  | [] -> None
let bundle_ders path =
  List.filter_map Launch.base64_decode
    (Launch.pem_blocks (read_file path))
let generate_ca probe =
  match Launch.generate_ca probe with
  | Ok pair -> pair
  | Error _ -> assert false
let certs_checks =
  [ ( "managed_ca_private_key_is_not_persisted",
      with_temp_dir "ca" (fun dir ->
          let probe, _release, close_all = make_ca_probe () in
          let result =
            match Launch.create_managed_mitm_ca probe dir with
            | Error _ -> false
            | Ok ca ->
                is_ok
                  (Launch.tls_acceptor_data_for_host probe ca
                     "example.com")
                &&
                let persisted =
                  Sys.readdir dir |> Array.to_list
                  |> List.map (Filename.concat dir)
                  |> List.sort String.compare
                in
                let cert_path = Launch.certificate_path ca in
                let expected =
                  List.sort String.compare
                    [ cert_path;
                      Option.get
                        (Launch.managed_ca_certificate_lock_path
                           cert_path);
                      Filename.concat dir
                        Launch.managed_mitm_ca_artifact_lock ]
                in
                persisted = expected
                && read_file
                     (Option.get
                        (Launch.managed_ca_certificate_lock_path
                           cert_path))
                   = ""
          in
          close_all ();
          result) );
    ( "external_ca_certificate_rejects_private_key_material",
      with_temp_dir "extca" (fun dir ->
          let probe, _, close_all = make_ca_probe () in
          let certificate, private_key = generate_ca probe in
          let certificate_path = Filename.concat dir "certificate.pem" in
          let private_key_path = Filename.concat dir "private-key.pem" in
          write_file certificate_path (certificate ^ private_key);
          write_file private_key_path private_key;
          Unix.chmod private_key_path 0o600;
          let result =
            match
              Launch.load_from_files probe
                { Launch.certificate_file = certificate_path;
                  Launch.private_key_file = private_key_path }
            with
            | Error message ->
                contains_sub message
                  "certificate_file must not contain a private key"
            | Ok _ -> false
          in
          close_all ();
          result) );
    ( "external_ca_rejects_mismatched_private_key",
      with_temp_dir "extca" (fun dir ->
          let probe, _, close_all = make_ca_probe () in
          let certificate, _ = generate_ca probe in
          let _, private_key = generate_ca probe in
          let certificate_path = Filename.concat dir "certificate.pem" in
          let private_key_path = Filename.concat dir "private-key.pem" in
          write_file certificate_path certificate;
          write_file private_key_path private_key;
          Unix.chmod private_key_path 0o600;
          let result =
            match
              Launch.load_from_files probe
                { Launch.certificate_file = certificate_path;
                  Launch.private_key_file = private_key_path }
            with
            | Error message ->
                contains_sub message
                  "certificate and private key do not match"
            | Ok _ -> false
          in
          close_all ();
          result) );
    ( "external_ca_private_key_fails_closed_without_unix_permissions",
      let probe, _, close_all = make_ca_probe ~is_windows:true () in
      let result =
        match
          Launch.read_external_ca_file probe "external-ca-key.pem"
            "network.mitm_ca.private_key_file" true
        with
        | Error message ->
            contains_sub message
              "private-file permissions cannot be verified"
        | Ok _ -> false
      in
      close_all ();
      result );
    ( "external_ca_trust_bundle_uses_the_proxy_artifact_directory",
      with_temp_dir "certdir" (fun certificate_dir ->
          with_temp_dir "artifactdir" (fun artifact_dir ->
              let probe, _, close_all = make_ca_probe () in
              let certificate, private_key = generate_ca probe in
              let certificate_path =
                Filename.concat certificate_dir "certificate.pem"
              in
              write_file certificate_path (certificate ^ private_key);
              let result =
                match
                  Launch.managed_ca_trust_bundle_for_cert_path_in_dir
                    probe certificate_path artifact_dir []
                with
                | Error _ -> false
                | Ok bundle ->
                    Filename.dirname bundle.Launch.bundle_path
                    = artifact_dir
                    && not
                         (contains_sub
                            (read_file bundle.Launch.bundle_path)
                            "PRIVATE KEY")
                    && Array.length (Sys.readdir certificate_dir) = 1
              in
              close_all ();
              result)) );
    ( "external_ca_trust_bundle_skips_inherited_generated_bundle",
      with_temp_dir "certdir" (fun certificate_dir ->
          with_temp_dir "artifactdir" (fun artifact_dir ->
              let probe, _, close_all = make_ca_probe () in
              let certificate, _ = generate_ca probe in
              let stale, _ = generate_ca probe in
              let certificate_path =
                Filename.concat certificate_dir "certificate.pem"
              in
              write_file certificate_path certificate;
              let result =
                match
                  Launch.persist_managed_ca_trust_bundle probe
                    artifact_dir (stale ^ certificate)
                with
                | Error _ -> false
                | Ok inherited -> (
                    match
                      Launch.managed_ca_trust_bundle_for_cert_path_in_dir
                        probe certificate_path artifact_dir
                        [ ("REQUESTS_CA_BUNDLE", inherited) ]
                    with
                    | Error _ -> false
                    | Ok bundle ->
                        let ders = bundle_ders bundle.Launch.bundle_path in
                        List.mem (Option.get (cert_der certificate)) ders
                        && not
                             (List.mem (Option.get (cert_der stale)) ders))
              in
              close_all ();
              result)) );
    ( "managed_ca_artifact_pruning_preserves_only_active_certificates",
      with_temp_dir "prune" (fun dir ->
          let probe, release, close_all = make_ca_probe () in
          let artifacts = ref [] in
          let active_lease = ref None in
          let setup_ok = ref true in
          for index = 0 to 2 do
            let certificate =
              Printf.sprintf "certificate %d\n" index
            in
            match
              Launch.persist_managed_ca_certificate probe dir certificate
            with
            | Error _ -> setup_ok := false
            | Ok certificate_path -> (
                match
                  Launch.lock_managed_ca_certificate probe
                    certificate_path
                with
                | Error _ -> setup_ok := false
                | Ok lease ->
                    if index = 0 then active_lease := Some lease
                    else release lease;
                    (match
                       Launch.persist_managed_ca_trust_bundle probe dir
                         ("roots\n" ^ certificate)
                     with
                     | Error _ -> setup_ok := false
                     | Ok bundle_path ->
                         artifacts :=
                           !artifacts @ [ (certificate_path, bundle_path) ]))
          done;
          let unrelated = Filename.concat dir "ca-user.pem" in
          write_file unrelated "user managed";
          let _ = Launch.prune_managed_ca_artifacts probe dir in
          let artifacts = !artifacts in
          let first_ok =
            !setup_ok && List.length artifacts = 3
            && List.length
                 (Launch.generated_managed_ca_artifact_paths probe dir
                    Launch.managed_mitm_ca_cert_prefix)
               = 1
            && Sys.file_exists (fst (List.nth artifacts 0))
            && Sys.file_exists (snd (List.nth artifacts 0))
            && not (Sys.file_exists (fst (List.nth artifacts 1)))
            && not (Sys.file_exists (snd (List.nth artifacts 1)))
            && not (Sys.file_exists (fst (List.nth artifacts 2)))
            && not (Sys.file_exists (snd (List.nth artifacts 2)))
            && Sys.file_exists unrelated
          in
          Option.iter release !active_lease;
          let _ = Launch.prune_managed_ca_artifacts probe dir in
          let result =
            first_ok
            && Launch.generated_managed_ca_artifact_paths probe dir
                 Launch.managed_mitm_ca_cert_prefix
               = []
            && not (Sys.file_exists (fst (List.nth artifacts 0)))
            && not (Sys.file_exists (snd (List.nth artifacts 0)))
          in
          close_all ();
          result) );
    ( "current_generated_trust_bundle_path_rejects_stale_bundle",
      with_temp_dir "stale" (fun dir ->
          let probe, _, close_all = make_ca_probe () in
          let managed = Filename.concat dir "ca.pem" in
          let bundle = Filename.concat dir "ca-bundle-123.pem" in
          write_file managed "managed ca\n";
          write_file bundle "stale managed bundle\n";
          let result =
            not
              (Launch.is_current_generated_trust_bundle_path probe bundle
                 managed dir)
          in
          close_all ();
          result) );
    ( "generated_trust_bundle_path_requires_matching_content_hash",
      with_temp_dir "hash" (fun dir ->
          let probe, _, close_all = make_ca_probe () in
          let result =
            match
              Launch.persist_managed_ca_trust_bundle probe dir
                "trusted roots"
            with
            | Error _ -> false
            | Ok bundle ->
                Launch.is_generated_trust_bundle_path probe bundle dir
                &&
                (write_file bundle "tampered roots";
                 not
                   (Launch.is_generated_trust_bundle_path probe bundle
                      dir))
          in
          close_all ();
          result) );
    ( "managed_ca_trust_bundle_appends_startup_file_and_directory_certificates",
      with_temp_dir "startup" (fun dir ->
          let probe, _, close_all = make_ca_probe () in
          let managed_path = Filename.concat dir "ca.pem" in
          let startup_path = Filename.concat dir "startup-ca.pem" in
          let startup_dir = Filename.concat dir "startup-certs" in
          let managed, _ = generate_ca probe in
          let startup, startup_key = generate_ca probe in
          let directory_cert, _ = generate_ca probe in
          let trusted_der =
            Option.get (cert_der startup) ^ "\x30\x00"
          in
          let trusted =
            replace_all
              (Launch.push_certificate_pem "" trusted_der)
              "CERTIFICATE" "TRUSTED CERTIFICATE"
          in
          write_file managed_path managed;
          write_file startup_path (trusted ^ startup_key);
          Unix.mkdir startup_dir 0o700;
          write_file
            (Filename.concat startup_dir "directory-ca.pem")
            directory_cert;
          let missing = Filename.concat dir "missing.pem" in
          let env =
            [ ("SSL_CERT_FILE", startup_path);
              (Launch.ssl_cert_dir_env_key, startup_dir);
              ("DENO_CERT", missing);
              ("CLOUDSDK_CORE_CUSTOM_CA_CERTS_FILE", missing);
              ("NIX_SSL_CERT_FILE", missing) ]
          in
          let result =
            match
              Launch.managed_ca_trust_bundle_for_cert_path probe
                managed_path env
            with
            | Error _ -> false
            | Ok bundle ->
                bundle.Launch.startup_env_values
                = [ ("SSL_CERT_FILE", startup_path) ]
                &&
                let baseline = read_file bundle.Launch.bundle_path in
                let ders = bundle_ders bundle.Launch.bundle_path in
                List.for_all
                  (fun cert ->
                    List.mem (Option.get (cert_der cert)) ders)
                  [ startup; directory_cert; managed ]
                && not (contains_sub baseline startup_key)
                && not (contains_sub baseline "TRUSTED CERTIFICATE")
          in
          close_all ();
          result) );
    ( "managed_ca_trust_bundle_skips_inherited_current_bundle",
      with_temp_dir "inherited" (fun dir ->
          let probe, _, close_all = make_ca_probe () in
          let managed_path = Filename.concat dir "ca.pem" in
          let inherited = Filename.concat dir "ca-bundle-parent.pem" in
          let managed, _ = generate_ca probe in
          write_file managed_path managed;
          write_file inherited ("parent roots\n" ^ managed);
          let result =
            match
              Launch.managed_ca_trust_bundle_for_cert_path probe
                managed_path [ ("REQUESTS_CA_BUNDLE", inherited) ]
            with
            | Error _ -> false
            | Ok bundle ->
                let ders = bundle_ders bundle.Launch.bundle_path in
                List.length
                  (List.filter
                     (fun der -> der = Option.get (cert_der managed))
                     ders)
                = 1
          in
          close_all ();
          result) );
    ( "write_atomic_create_new_or_reuse_rejects_matching_symlink_target",
      with_temp_dir "symlink" (fun dir ->
          let probe, _, close_all = make_ca_probe () in
          let target = Filename.concat dir "real-bundle.pem" in
          let link = Filename.concat dir "ca-bundle.pem" in
          write_file target "bundle";
          Unix.symlink target link;
          let result =
            Launch.write_atomic_create_new_or_reuse probe link "bundle"
              0o644
            = Error (Printf.sprintf "refusing to reuse symlink %s" link)
          in
          close_all ();
          result) ) ]
let real_bind addr =
  try
    let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
    Unix.bind fd
      (Unix.ADDR_INET
         (Unix.inet_addr_of_string addr.Res.ip, addr.Res.port));
    Unix.listen fd 8;
    let port =
      match Unix.getsockname fd with
      | Unix.ADDR_INET (_, port) -> port
      | Unix.ADDR_UNIX _ -> 0
    in
    Ok
      { Res.listener_addr = { Res.ip = addr.Res.ip; Res.port };
        Res.listener_fd = Some fd }
  with Unix.Unix_error (err, _, _) ->
    Error
      { Res.bind_kind =
          (match err with
           | Unix.EADDRINUSE -> Res.Bind_addr_in_use
           | Unix.EACCES -> Res.Bind_permission_denied
           | _ -> Res.Bind_other);
        Res.bind_message = Unix.error_message err }
let occupied_listener () =
  let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind fd (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen fd 1;
  let port =
    match Unix.getsockname fd with
    | Unix.ADDR_INET (_, port) -> port
    | Unix.ADDR_UNIX _ -> 0
  in
  (fd, port)
let windows_checks =
  [ ( "windows_managed_loopback_addr_clamps_non_loopback_inputs",
      Res.windows_managed_loopback_addr ~warn:(fun _ -> ())
        { Res.ip = "0.0.0.0"; Res.port = 3128 }
      = { Res.ip = "127.0.0.1"; Res.port = 3128 }
      && Res.windows_managed_loopback_addr ~warn:(fun _ -> ())
           { Res.ip = "::"; Res.port = 8081 }
         = { Res.ip = "127.0.0.1"; Res.port = 8081 } );
    ( "reserve_windows_managed_listeners_falls_back_when_http_port_is_busy",
      let occupied, busy_port = occupied_listener () in
      let result =
        match
          Res.reserve_windows_managed_listeners ~bind:real_bind
            ~warn:(fun _ -> ())
            ~fallback:Res.reserve_loopback_ephemeral_listener
            { Res.ip = "127.0.0.1"; Res.port = busy_port }
            { Res.ip = "127.0.0.1"; Res.port = 48081 }
            false
        with
        | Error _ -> false
        | Ok reserved ->
            let fallback = reserved.Res.set_http_listener.Res.listener_addr in
            let ok =
              reserved.Res.set_socks_listener = None
              && fallback.Res.ip = "127.0.0.1"
              && fallback.Res.port <> busy_port
              && fallback.Res.port >= 3128 && fallback.Res.port <= 3159
            in
            Res.close_listener reserved.Res.set_http_listener;
            ok
      in
      Unix.close occupied;
      result );
    ( "reserve_windows_managed_listeners_preserves_http_when_socks_port_is_busy",
      let http_fd, http_port = occupied_listener () in
      Unix.close http_fd;
      let occupied_socks, socks_port = occupied_listener () in
      let result =
        match
          Res.reserve_windows_managed_listeners ~bind:real_bind
            ~warn:(fun _ -> ())
            ~fallback:Res.reserve_loopback_ephemeral_listener
            { Res.ip = "127.0.0.1"; Res.port = http_port }
            { Res.ip = "127.0.0.1"; Res.port = socks_port }
            true
        with
        | Error _ -> false
        | Ok reserved -> (
            match reserved.Res.set_socks_listener with
            | None -> false
            | Some socks ->
                let ok =
                  reserved.Res.set_http_listener.Res.listener_addr
                  = { Res.ip = "127.0.0.1"; Res.port = http_port }
                  && socks.Res.listener_addr.Res.port >= 8081
                  && socks.Res.listener_addr.Res.port <= 8112
                in
                Res.close_listener reserved.Res.set_http_listener;
                Res.close_listener socks;
                ok)
      in
      Unix.close occupied_socks;
      result );
    ( "reserve_windows_managed_listener_uses_ephemeral_port_when_preferred_ports_are_busy",
      let occupied, occupied_port = occupied_listener () in
      let result =
        match
          Res.reserve_windows_managed_listener ~bind:real_bind
            ~warn:(fun _ -> ())
            ~fallback:Res.reserve_loopback_ephemeral_listener
            { Res.ip = "127.0.0.1"; Res.port = occupied_port }
            (occupied_port, occupied_port) "HTTP"
        with
        | Error _ -> false
        | Ok listener ->
            let addr = listener.Res.listener_addr in
            let ok =
              addr.Res.ip = "127.0.0.1" && addr.Res.port <> occupied_port
            in
            Res.close_listener listener;
            ok
      in
      Unix.close occupied;
      result ) ]
let checks =
  config_checks @ standalone_checks @ main_checks @ responses_checks
  @ runtime_checks @ jwt_checks @ certs_checks @ windows_checks
