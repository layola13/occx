(* Unit-test transcription round 22: MCP server edit persistence
   slice (core/src/config/mcp_edit_tests.rs, 19 fns / 21 arms incl.
   test_case arms) plus code-derived arms for the untested bodies in
   the same slice (document_helpers serialize_mcp_server_table field
   ordering/dropping, merge_inline_table key removal, load gate).
   Independent caliber: not merged into any prior series.

   Boundary note: this partition carries ReplaceMcpServers over raw
   TOML tables (the typed McpServerConfig record lives in
   Codex_config_mcp / Codex_config_toml_types decode), so a typed
   server is spelled as the raw table upstream serialize would
   consume, and load_global_mcp_servers is pinned as
   load_global_mcp_servers_raw + decode_mcp_server per entry.
   Exact bytes are asserted where upstream asserts exact bytes.

   Lion four-class: pure semantic (serialize ordering, default
   dropping, inline merge, exact persisted bytes); mock IO (real
   temp codex homes); blocked sub-arm (1): the
   output_token_limit = usize::MAX arm -- a raw TOML integer is
   i64, so a >i64 NonZeroUsize cannot be expressed at this
   boundary; it needs the typed serialize body in this partition
   to pin the "output_token_limit exceeds the TOML integer range"
   error.  Counted as blocked below, never faked; the i64::MAX
   boundary that is expressible is pinned instead.
   Implementation detail: HashMap iteration order upstream (env /
   headers / tools are sorted by serialize, pinned sorted here).
   Negative probes resident, fail-open first: an inline bearer
   token never loads and never persists, removing keys from an
   inline entry really removes them (args/env), a stale server is
   removed on replace, unknown/default fields never persist, an
   invalid existing document is never overwritten, ill-typed /
   zero-limit servers error on decode instead of defaulting. *)

module T = Codex_config.Codex_toml
module Ty = Codex_config.Codex_config_toml_types
module E = Codex_config.Codex_toml_edit

let failures = ref 0
let total = ref 0
let blocked = ref 0

let check name ok =
  incr total;
  if not ok then (
    incr failures;
    Printf.printf "FAIL %s\n%!" name)

let check_exact name got expected =
  incr total;
  if got <> expected then (
    incr failures;
    Printf.printf "FAIL %s\n--- got ---\n%s--- expected ---\n%s---\n%!" name
      got expected)

let counter = ref 0

let fresh_home () =
  incr counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-mcp-edit-%d-%d" (Unix.getpid ()) !counter)
  in
  Unix.mkdir dir 0o755;
  dir

let config_path home = Filename.concat home "config.toml"

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let buf = Buffer.create 256 in
  (try
     while true do
       Buffer.add_channel buf ic 4096
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let seed home contents = write_file (config_path home) contents
let contents home = read_file (config_path home)

let contains haystack needle =
  let n = String.length needle and m = String.length haystack in
  let rec go i = i + n <= m && (String.sub haystack i n = needle || go (i + 1)) in
  go 0

let s v = T.String v
let strs xs = T.Array (List.map s xs)
let tbl fields = T.Table fields
let str_tbl pairs = T.Table (List.map (fun (k, v) -> (k, s v)) pairs)

let stdio command = tbl [ ("command", s command) ]
let http url = tbl [ ("url", s url) ]

let apply home servers =
  E.apply_blocking ~codex_home:home [ E.Replace_mcp_servers servers ]

(* load_global_mcp_servers: raw entries, each typed-decoded *)
let load home =
  match E.load_global_mcp_servers_raw ~codex_home:home with
  | Error e -> Error e
  | Ok entries ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | (name, raw) :: rest -> (
            match Ty.decode_mcp_server name raw with
            | Ok cfg -> go ((name, cfg) :: acc) rest
            | Error e -> Error e.message)
      in
      go [] entries

let round_trip home servers =
  match apply home servers with
  | Error e -> Error e
  | Ok () -> (
      match load home with
      | Error e -> Error e
      | Ok loaded ->
          if List.map fst loaded = List.map fst servers then
            Ok (contents home)
          else Error "loaded server names differ")

let round_trip_docs server =
  let home = fresh_home () in
  round_trip home [ ("docs", server) ]

let ok_text = function Ok text -> text | Error _ -> "<error>"

let () =
  (* ---------- upstream arms ---------- *)
  check "replace_mcp_servers_round_trips_entries"
    (let home = fresh_home () in
     let server =
       tbl
         [
           ("command", s "echo");
           ("args", strs [ "hello" ]);
           ("cwd", s home);
           ("enabled", T.Boolean true);
           ("environment_id", s "remote");
           ("tool_input_schema_max_bytes", T.Integer 8000L);
           ("startup_timeout_sec", T.Float 3.0);
           ("tool_timeout_sec", T.Float 5.0);
         ]
     in
     match round_trip home [ ("docs", server) ] with
     | Error _ -> false
     | Ok _ -> (
         match load home with
         | Ok [ (_, cfg) ] ->
             cfg.environment_id = "remote"
             && cfg.tool_input_schema_max_bytes = Some 8000L
             && cfg.startup_timeout_sec = Some 3.0
             && cfg.tool_timeout_sec = Some 5.0
             && cfg.cwd = Some home && cfg.command = Some "echo"
             && apply home [] = Ok ()
             && load home = Ok []
         | _ -> false));
  check_exact "replace_mcp_servers_serializes_env_sorted"
    (ok_text
       (round_trip_docs
          (tbl
             [
               ("command", s "docs-server");
               ("args", strs [ "--verbose" ]);
               ("env", str_tbl [ ("ZIG_VAR", "3"); ("ALPHA_VAR", "1") ]);
             ])))
    "[mcp_servers.docs]\ncommand = \"docs-server\"\nargs = [\"--verbose\"]\n\n\
     [mcp_servers.docs.env]\nALPHA_VAR = \"1\"\nZIG_VAR = \"3\"\n";
  check "replace_mcp_servers_serializes_env_vars"
    (contains
       (ok_text
          (round_trip_docs
             (tbl
                [
                  ("command", s "docs-server");
                  ("env_vars", strs [ "ALPHA"; "BETA" ]);
                ])))
       "env_vars = [\"ALPHA\", \"BETA\"]");
  check "replace_mcp_servers_serializes_sourced_env_vars"
    (contains
       (ok_text
          (round_trip_docs
             (tbl
                [
                  ("command", s "docs-server");
                  ( "env_vars",
                    T.Array
                      [
                        s "LEGACY";
                        tbl [ ("name", s "REMOTE_TOKEN"); ("source", s "remote") ];
                      ] );
                ])))
       "env_vars = [\"LEGACY\", { name = \"REMOTE_TOKEN\", source = \"remote\" }]");
  check "replace_mcp_servers_serializes_cwd"
    (contains
       (ok_text
          (round_trip_docs
             (tbl
                [ ("command", s "docs-server"); ("cwd", s "/tmp/codex-mcp") ])))
       "cwd = \"/tmp/codex-mcp\"");
  check_exact "replace_mcp_servers_streamable_http_serializes_bearer_token"
    (ok_text
       (round_trip_docs
          (tbl
             [
               ("url", s "https://example.com/mcp");
               ("bearer_token_env_var", s "MCP_TOKEN");
               ("startup_timeout_sec", T.Float 2.0);
             ])))
    "[mcp_servers.docs]\nurl = \"https://example.com/mcp\"\n\
     bearer_token_env_var = \"MCP_TOKEN\"\nstartup_timeout_sec = 2.0\n";
  let docs_with_headers =
    "[mcp_servers.docs]\nurl = \"https://example.com/mcp\"\n\
     bearer_token_env_var = \"MCP_TOKEN\"\nstartup_timeout_sec = 2.0\n\n\
     [mcp_servers.docs.http_headers]\nX-Doc = \"42\"\n\n\
     [mcp_servers.docs.env_http_headers]\nX-Auth = \"DOCS_AUTH\"\n"
  in
  let http_with_headers =
    tbl
      [
        ("url", s "https://example.com/mcp");
        ("bearer_token_env_var", s "MCP_TOKEN");
        ("http_headers", str_tbl [ ("X-Doc", "42") ]);
        ("env_http_headers", str_tbl [ ("X-Auth", "DOCS_AUTH") ]);
        ("startup_timeout_sec", T.Float 2.0);
      ]
  in
  check "replace_mcp_servers_streamable_http_writes_and_removes_optional_sections"
    (let home = fresh_home () in
     ok_text (round_trip home [ ("docs", http_with_headers) ])
     = docs_with_headers
     && ok_text
          (round_trip home [ ("docs", http "https://example.com/mcp") ])
        = "[mcp_servers.docs]\nurl = \"https://example.com/mcp\"\n");
  check_exact "replace_mcp_servers_streamable_http_isolates_headers_between_servers"
    (let home = fresh_home () in
     ok_text
       (round_trip home
          [
            ("docs", http_with_headers);
            ( "logs",
              tbl
                [
                  ("command", s "logs-server"); ("args", strs [ "--follow" ]);
                ] );
          ]))
    (docs_with_headers
    ^ "\n[mcp_servers.logs]\ncommand = \"logs-server\"\nargs = [\"--follow\"]\n");
  check "replace_mcp_servers_serializes_disabled_flag"
    (contains
       (ok_text
          (round_trip_docs
             (tbl [ ("command", s "docs-server"); ("enabled", T.Boolean false) ])))
       "enabled = false");
  check "replace_mcp_servers_serializes_required_flag"
    (contains
       (ok_text
          (round_trip_docs
             (tbl [ ("command", s "docs-server"); ("required", T.Boolean true) ])))
       "required = true");
  check "replace_mcp_servers_serializes_tool_filters"
    (let text =
       ok_text
         (round_trip_docs
            (tbl
               [
                 ("command", s "docs-server");
                 ("enabled_tools", strs [ "allowed" ]);
                 ("disabled_tools", strs [ "blocked" ]);
               ]))
     in
     contains text "enabled_tools = [\"allowed\"]"
     && contains text "disabled_tools = [\"blocked\"]");
  check "replace_mcp_servers_streamable_http_serializes_oauth_resource"
    (let home = fresh_home () in
     let server =
       tbl
         [
           ("url", s "https://example.com/mcp");
           ("oauth", tbl [ ("client_id", s "eci-prd-pub-codex-123") ]);
           ("oauth_resource", s "https://resource.example.com");
         ]
     in
     match round_trip home [ ("docs", server) ] with
     | Error _ -> false
     | Ok text ->
         contains text "[mcp_servers.docs.oauth]"
         && contains text "client_id = \"eci-prd-pub-codex-123\""
         && contains text "oauth_resource = \"https://resource.example.com\""
         &&
         match load home with
         | Ok [ (_, cfg) ] -> (
             match cfg.oauth with
             | Some (T.Table fields) ->
                 List.assoc_opt "client_id" fields
                 = Some (s "eci-prd-pub-codex-123")
             | _ -> false)
         | _ -> false);
  check_exact "blocking_replace_mcp_servers_round_trips"
    (let home = fresh_home () in
     ok_text
       (round_trip home
          [
            ( "ema",
              tbl
                [
                  ("url", s "https://ema.example/mcp");
                  ("auth", s "ema_auth");
                  ("scopes", strs [ "tools" ]);
                  ("oauth_resource", s "https://ema.example");
                  ( "oauth",
                    tbl
                      [
                        ("client_id", s "resource-client");
                        ("client_secret", s "fake-ema-secret-value");
                        ("token_endpoint_auth_method", s "client_secret_post");
                        ("authorization_server_issuer", s "https://as.example");
                      ] );
                ] );
            ( "http",
              tbl
                [
                  ("url", s "https://example.com");
                  ("bearer_token_env_var", s "TOKEN");
                  ("http_headers", str_tbl [ ("Z-Header", "z") ]);
                  ("http_headers_helper", s "auth-cli headers");
                  ("enabled", T.Boolean false);
                  ("startup_timeout_sec", T.Float 5.0);
                  ("disabled_tools", strs [ "forbidden" ]);
                  ( "oauth",
                    tbl
                      [
                        ("client_id", s "eci-prd-pub-codex-123");
                        ("client_secret", s "fake-http-secret-value");
                        ("callback_url", s "http://127.0.0.1/callback/example");
                        ("callback_port", T.Integer 9876L);
                      ] );
                  ("oauth_resource", s "https://resource.example.com");
                ] );
            ( "stdio",
              tbl
                [
                  ("command", s "cmd");
                  ("args", strs [ "--flag" ]);
                  ("env", str_tbl [ ("B", "2"); ("A", "1") ]);
                  ("env_vars", strs [ "FOO" ]);
                  ("supports_parallel_tool_calls", T.Boolean true);
                  ("enabled_tools", strs [ "one"; "two" ]);
                ] );
          ]))
    "[mcp_servers.ema]\nurl = \"https://ema.example/mcp\"\nauth = \"ema_auth\"\n\
     scopes = [\"tools\"]\noauth_resource = \"https://ema.example\"\n\n\
     [mcp_servers.ema.oauth]\nclient_id = \"resource-client\"\n\
     client_secret = \"fake-ema-secret-value\"\n\
     token_endpoint_auth_method = \"client_secret_post\"\n\
     authorization_server_issuer = \"https://as.example\"\n\n\
     [mcp_servers.http]\nurl = \"https://example.com\"\n\
     bearer_token_env_var = \"TOKEN\"\n\
     http_headers_helper = \"auth-cli headers\"\nenabled = false\n\
     startup_timeout_sec = 5.0\ndisabled_tools = [\"forbidden\"]\n\
     oauth_resource = \"https://resource.example.com\"\n\n\
     [mcp_servers.http.http_headers]\nZ-Header = \"z\"\n\n\
     [mcp_servers.http.oauth]\nclient_id = \"eci-prd-pub-codex-123\"\n\
     client_secret = \"fake-http-secret-value\"\n\
     callback_url = \"http://127.0.0.1/callback/example\"\n\
     callback_port = 9876\n\n\
     [mcp_servers.stdio]\ncommand = \"cmd\"\nargs = [\"--flag\"]\n\
     env_vars = [\"FOO\"]\nsupports_parallel_tool_calls = true\n\
     enabled_tools = [\"one\", \"two\"]\n\n\
     [mcp_servers.stdio.env]\nA = \"1\"\nB = \"2\"\n";
  let helper_grant names =
    let home = fresh_home () in
    let helper = Filename.concat home "header helper" in
    let seeded =
      Printf.sprintf
        "[mcp_servers.gateway]\nurl = \"https://example.com/mcp\"\n\
         http_headers_helper = \"%s\"\nhttp_headers_helper_env_vars = [%s]\n"
        helper
        (String.concat ", " (List.map (Printf.sprintf "\"%s\"") names))
    in
    seed home seeded;
    match E.load_global_mcp_servers_raw ~codex_home:home with
    | Error _ -> false
    | Ok servers -> (
        match apply home servers with
        | Error _ -> false
        | Ok () -> (
            match (T.parse (contents home), T.parse seeded) with
            | Ok a, Ok b -> a = b
            | _ -> false))
  in
  check "replace_mcp_servers_preserves_user_helper_environment_grant"
    (helper_grant [ "HTTPS_PROXY" ]);
  check "replace_mcp_servers_preserves_user_helper_environment_revocation"
    (helper_grant []);
  check_exact "blocking_replace_mcp_servers_serializes_tool_approval_overrides"
    (ok_text
       (round_trip_docs
          (tbl
             [
               ("command", s "docs-server");
               ("default_tools_approval_mode", s "prompt");
               ( "tools",
                 tbl
                   [
                     ( "search",
                       tbl
                         [
                           ("approval_mode", s "approve");
                           ("output_token_limit", T.Integer 30000L);
                         ] );
                   ] );
             ])))
    "[mcp_servers.docs]\ncommand = \"docs-server\"\n\
     default_tools_approval_mode = \"prompt\"\n\n\
     [mcp_servers.docs.tools.search]\napproval_mode = \"approve\"\n\
     output_token_limit = 30000\n";
  (* blocked arm: output_token_limit = usize::MAX exceeds i64 and
     cannot be spelled at the raw-table boundary (see header) *)
  incr blocked;
  Printf.printf
    "BLOCKED tool_approval_overrides_usize_max: needs typed serialize \
     body in partition\n%!";
  let inline_edit before server expected =
    let home = fresh_home () in
    seed home before;
    apply home [ ("foo", server) ] = Ok () && contents home = expected
  in
  check "blocking_replace_mcp_servers_preserves_inline_comments"
    (let original = "[mcp_servers]\n# keep me\nfoo = { command = \"cmd\" }\n" in
     inline_edit original (stdio "cmd") original);
  check "blocking_replace_mcp_servers_preserves_inline_comment_suffix"
    (inline_edit "[mcp_servers]\nfoo = { command = \"cmd\" } # keep me\n"
       (tbl [ ("command", s "cmd"); ("enabled", T.Boolean false) ])
       "[mcp_servers]\nfoo = { command = \"cmd\" , enabled = false } # keep me\n");
  check "blocking_replace_mcp_servers_preserves_inline_comment_after_removing_keys"
    (inline_edit
       "[mcp_servers]\nfoo = { command = \"cmd\", args = [\"--flag\"] } # keep me\n"
       (stdio "cmd") "[mcp_servers]\nfoo = { command = \"cmd\"} # keep me\n");
  check "blocking_replace_mcp_servers_preserves_inline_comment_prefix_on_update"
    (inline_edit "[mcp_servers]\n# keep me\nfoo = { command = \"cmd\" }\n"
       (tbl [ ("command", s "cmd"); ("enabled", T.Boolean false) ])
       "[mcp_servers]\n# keep me\nfoo = { command = \"cmd\" , enabled = false }\n");
  check "replace_mcp_servers_blocking_clears_table_when_empty"
    (let home = fresh_home () in
     seed home "[mcp_servers]\nfoo = { command = \"cmd\" }\n";
     apply home [] = Ok () && not (contains (contents home) "mcp_servers"));
  (* ---------- code-derived arms ---------- *)
  check "headers_sorted_multi"
    (let text =
       ok_text
         (round_trip_docs
            (tbl
               [
                 ("url", s "https://example.com/mcp");
                 ("http_headers", str_tbl [ ("Z-H", "z"); ("A-H", "a") ]);
                 ("env_http_headers", str_tbl [ ("Z-E", "ZE"); ("A-E", "AE") ]);
               ]))
     in
     contains text "[mcp_servers.docs.http_headers]\nA-H = \"a\"\nZ-H = \"z\"\n"
     && contains text
          "[mcp_servers.docs.env_http_headers]\nA-E = \"AE\"\nZ-E = \"ZE\"\n");
  check_exact "tools_sorted_nested_sections"
    (ok_text
       (round_trip_docs
          (tbl
             [
               ("command", s "docs-server");
               ( "tools",
                 tbl
                   [
                     ("zeta", tbl [ ("approval_mode", s "auto") ]);
                     ( "alpha",
                       tbl [ ("output_token_limit", T.Integer 10L) ] );
                   ] );
             ])))
    "[mcp_servers.docs]\ncommand = \"docs-server\"\n\n\
     [mcp_servers.docs.tools.alpha]\noutput_token_limit = 10\n\n\
     [mcp_servers.docs.tools.zeta]\napproval_mode = \"auto\"\n";
  check_exact "oauth_field_order_canonical"
    (ok_text
       (round_trip_docs
          (tbl
             [
               ("url", s "https://example.com/mcp");
               ( "oauth",
                 tbl
                   [
                     ("callback_port", T.Integer 9876L);
                     ("authorization_server_issuer", s "https://as.example");
                     ("callback_url", s "http://127.0.0.1/cb");
                     ("token_endpoint_auth_method", s "client_secret_basic");
                     ("client_secret", s "fake-secret-value");
                     ("client_id", s "cid");
                   ] );
             ])))
    "[mcp_servers.docs]\nurl = \"https://example.com/mcp\"\n\n\
     [mcp_servers.docs.oauth]\nclient_id = \"cid\"\n\
     client_secret = \"fake-secret-value\"\n\
     token_endpoint_auth_method = \"client_secret_basic\"\n\
     callback_url = \"http://127.0.0.1/cb\"\n\
     authorization_server_issuer = \"https://as.example\"\n\
     callback_port = 9876\n";
  check "oauth_empty_client_id_and_empty_table_dropped"
    (let text =
       ok_text
         (round_trip_docs
            (tbl
               [
                 ("url", s "https://example.com/mcp");
                 ("oauth", tbl [ ("client_id", s "") ]);
               ]))
     in
     not (contains text "oauth"));
  check "defaults_never_persist"
    (ok_text
       (round_trip_docs
          (tbl
             [
               ("command", s "cmd");
               ("enabled", T.Boolean true);
               ("required", T.Boolean false);
               ("environment_id", s "local");
               ("auth", s "oauth");
               ("startup_readiness", s "connection");
               ("supports_parallel_tool_calls", T.Boolean false);
               ("args", strs []);
               ("env", tbl []);
               ("env_vars", strs []);
               ("enabled_tools", strs []);
               ("scopes", strs []);
               ("oauth_resource", s "");
               ("bogus_unknown_field", T.Integer 1L);
             ]))
    = "[mcp_servers.docs]\ncommand = \"cmd\"\n");
  check "omit_tools_from_empty_kept"
    (contains
       (ok_text
          (round_trip_docs
             (tbl [ ("command", s "cmd"); ("omit_tools_from", strs []) ])))
       "omit_tools_from = []");
  check_exact "helper_env_vars_empty_kept_on_fresh_write"
    (ok_text
       (round_trip_docs
          (tbl
             [
               ("url", s "https://example.com/mcp");
               ("http_headers_helper", s "/bin/helper");
               ("http_headers_helper_env_vars", strs []);
             ])))
    "[mcp_servers.docs]\nurl = \"https://example.com/mcp\"\n\
     http_headers_helper = \"/bin/helper\"\n\
     http_headers_helper_env_vars = []\n";
  check "surrounding_toml_preserved_stale_server_removed"
    (let home = fresh_home () in
     seed home
       "model = \"gpt-x\"\n\n[mcp_servers.old]\ncommand = \"old\"\n\n\
        [tui]\ntheme = \"dark\"\n";
     apply home [ ("docs", stdio "cmd") ] = Ok ()
     &&
     let text = contents home in
     contains text "model = \"gpt-x\"" && contains text "[tui]"
     && contains text "theme = \"dark\""
     && not (contains text "mcp_servers.old")
     && contains text "[mcp_servers.docs]");
  check "inline_bearer_token_never_loads"
    (let home = fresh_home () in
     seed home
       "[mcp_servers.docs]\nurl = \"https://example.com/mcp\"\n\
        bearer_token = \"fake-inline-value\"\n";
     match E.load_global_mcp_servers_raw ~codex_home:home with
     | Error e ->
         e
         = "mcp_servers.docs uses unsupported `bearer_token`; set \
            `bearer_token_env_var`."
     | Ok _ -> false);
  check "inline_bearer_token_never_persists"
    (let text =
       ok_text
         (round_trip_docs
            (tbl
               [
                 ("url", s "https://example.com/mcp");
                 ("bearer_token", s "fake-inline-value");
               ]))
     in
     not (contains text "bearer_token"));
  check "ill_typed_server_decode_errors"
    (let home = fresh_home () in
     seed home "[mcp_servers.docs]\ncommand = 1\n";
     match load home with Error _ -> true | Ok _ -> false);
  check "zero_output_token_limit_decode_errors"
    (let home = fresh_home () in
     seed home
       "[mcp_servers.docs]\ncommand = \"cmd\"\n\n\
        [mcp_servers.docs.tools.search]\noutput_token_limit = 0\n";
     match load home with
     | Error e -> contains e "nonzero usize"
     | Ok _ -> false);
  check "output_token_limit_i64_max_persists"
    (contains
       (ok_text
          (round_trip_docs
             (tbl
                [
                  ("command", s "cmd");
                  ( "tools",
                    tbl
                      [
                        ( "search",
                          tbl
                            [
                              ( "output_token_limit",
                                T.Integer Int64.max_int );
                            ] );
                      ] );
                ])))
       "output_token_limit = 9223372036854775807");
  check "fractional_timeout_rendering"
    (contains
       (ok_text
          (round_trip_docs
             (tbl
                [
                  ("command", s "cmd");
                  ("startup_timeout_sec", T.Float 2.5);
                ])))
       "startup_timeout_sec = 2.5");
  check "quoted_server_name_round_trips"
    (let home = fresh_home () in
     match round_trip home [ ("my.server", stdio "cmd") ] with
     | Ok text -> contains text "[mcp_servers.\"my.server\"]"
     | Error _ -> false);
  check "chatgpt_auth_catalog_parallel_order"
    (contains
       (ok_text
          (round_trip_docs
             (tbl
                [
                  ("url", s "https://example.com/mcp");
                  ("auth", s "chatgpt");
                  ("startup_readiness", s "catalog");
                  ("supports_parallel_tool_calls", T.Boolean true);
                ])))
       "auth = \"chatgpt\"\nstartup_readiness = \"catalog\"\n\
        supports_parallel_tool_calls = true");
  check "inline_entry_removing_nested_env"
    (let home = fresh_home () in
     seed home
       "[mcp_servers]\nfoo = { command = \"cmd\", env = { A = \"1\" } } # keep\n";
     apply home [ ("foo", stdio "cmd") ] = Ok ()
     &&
     let text = contents home in
     contains text "# keep" && not (contains text "env"));
  check "inline_entry_gaining_nested_env_parsed"
    (let home = fresh_home () in
     seed home "[mcp_servers]\nfoo = { command = \"cmd\" } # keep\n";
     apply home
       [
         ( "foo",
           tbl
             [ ("command", s "cmd"); ("env", str_tbl [ ("A", "1") ]) ] );
       ]
     = Ok ()
     &&
     match load home with
     | Ok [ (_, cfg) ] -> cfg.env = [ ("A", "1") ] && contains (contents home) "# keep"
     | _ -> false);
  check "invalid_existing_document_never_overwritten"
    (let home = fresh_home () in
     let bad = "[mcp_servers.docs\ncommand = \n" in
     seed home bad;
     (match apply home [ ("docs", stdio "cmd") ] with
      | Error _ -> true
      | Ok () -> false)
     && contents home = bad);
  check "duplicate_field_in_file_errors"
    (let home = fresh_home () in
     seed home "[mcp_servers.docs]\ncommand = \"a\"\ncommand = \"b\"\n";
     match load home with Error _ -> true | Ok _ -> false);
  Printf.printf "mcp-edit unit surface: %d/%d checks, %d blocked\n%!"
    (!total - !failures) !total !blocked;
  if !failures > 0 then exit 1
