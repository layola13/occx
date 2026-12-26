(* Unit-test transcription round 17: external-agent config
   migration slice -- config translation from external agent
   settings/MCP JSON into codex config.toml values, migrated
   text term rewriting, and the migration scope boundary.

   Series sources (upstream 52baeae): external-agent-migration/
   src/rewrite_tests.rs (2 fns), scope_tests.rs (3 fns),
   lib_tests.rs MCP arms (8 fns: env placeholder, placeholder
   args, mixed transport, unsupported transports + bearer env,
   repo/home project entries, preserve-repo precedence,
   disabled servers), plus code-derived arms for the untested
   config_values.rs / mcp.rs / utils.rs bodies in the same
   slice.  Independent caliber: not merged into the 640
   registry or any prior series.  Detection, hooks, plugins,
   sessions, memory, subagents and service orchestration in
   that crate stay with their owning tracks.

   Lion four-class: pure semantic (merge-missing, MCP table
   translation, placeholder parsing, rewrite boundaries/link
   preservation); mock IO (real temp dirs for .mcp.json /
   .claude.json discovery, scope walk, copy_dir_recursive --
   the FS shape upstream tests themselves use); blocked
   sub-arms only (Windows reparse-point redirect arm, real
   linkify TLD table beyond the pinned domains); implementation
   detail (toml pretty-print blank lines, JSON object key
   order).  Negative probes resident, fail-open first: a
   symlinked .codex destination yields no scope, existing
   config values/servers are never overwritten by migration,
   disabled/placeholder/unsupported servers never become live
   MCP entries, secrets in headers/env become env-var
   references or drop the server instead of landing literally,
   other projects' MCP entries never leak in. *)

module T = Codex_config.Codex_toml
module M = Codex_config.Codex_config_external_agent_migration
module J = Codex_config.Codex_config_json_value_conversion

let failures = ref 0
let total = ref 0

let check name ok =
  incr total;
  if not ok then (
    incr failures;
    Printf.printf "FAIL %s\n%!" name)

let parse_toml src =
  match T.parse src with Ok v -> v | Error e -> failwith e.message

let get path value = T.get_path path value

let temp_root () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-ut17-%d-%d" (Unix.getpid ())
         (Random.int 1_000_000_000))
  in
  Unix.mkdir dir 0o777;
  dir

let write path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read path =
  let ic = open_in_bin path in
  let contents = really_input_string ic (in_channel_length ic) in
  close_in ic;
  contents

let mkdir_p dir =
  let rec go d =
    if d = "." || d = "/" || Sys.file_exists d then ()
    else (
      go (Filename.dirname d);
      Unix.mkdir d 0o777)
  in
  go dir

(* ---------- rewrite_tests.rs ---------- *)

let profile =
  M.with_case_sensitive_term_variants
    (M.rewrite_profile "SOURCE.md" [ "source agent" ])
    [ "Source" ]

let () =
  check "rewrite_terms_only_at_word_boundaries"
    (M.rewrite profile
       "SOURCE.md Source source agent source_agent Source: caf\xc3\xa9 \
        \xe2\x80\x98Source\xe2\x80\x99"
     = "AGENTS.md Codex Codex source_agent Codex: caf\xc3\xa9 \
        \xe2\x80\x98Codex\xe2\x80\x99");
  check "rewrite_preserves_urls_and_emails"
    (M.rewrite profile
       "Source: https://Source.example/SOURCE.md?product=Source#Source\n\
        [Source](HTTPS://Source.example/a_(Source)/source.md \"Source\")Source\n\
        <http://Source.example/SOURCE.md>\xef\xbc\x8cSource\n\
        \xe2\x80\x9chttps://Source.example/\xc3\xa9/SOURCE.md\xe2\x80\x9d Source\n\
        `file:///Source/SOURCE.md` Source://Source/SOURCE.md\n\
        [Source](mailto:Source@example.com) [SOURCE.md](./SOURCE.md)\n\
        WWW.Source.example/SOURCE.md Source\n\
        https://Source.example/it's/SOURCE.md Source\n\
        <Source@example.com> Source@example.com support@Source.example Source\n\
        [Source](/Source/reference) [SOURCE.md](./Source/SOURCE.md)\n\
        SOURCE.md?section=details\n\
        [Source](#Source)\n\
        <a id=\"Source\"></a>\n\
        ![Source](https://example.com/Source/SOURCE.md \"Source\")\n\
        [![logo][SOURCE.md logo]](https://Source.example/Source)\n\n\
        [SOURCE.md logo]: ./logo.svg\n\n\
        | URL | Agent | Instructions |\n\
        | --- | --- | --- |\n\
        |https://example.com|Source|[docs](SOURCE.md)|\n\n\
        [Source][Source] [Source][] [Source]\n\n\
        [Source]: https://example.com/Source/SOURCE.md \"Source\"\n"
     = "Codex: https://Source.example/SOURCE.md?product=Source#Source\n\
        [Codex](HTTPS://Source.example/a_(Source)/source.md \"Codex\")Codex\n\
        <http://Source.example/SOURCE.md>\xef\xbc\x8cCodex\n\
        \xe2\x80\x9chttps://Source.example/\xc3\xa9/SOURCE.md\xe2\x80\x9d Codex\n\
        `file:///Source/SOURCE.md` Source://Source/SOURCE.md\n\
        [Codex](mailto:Source@example.com) [AGENTS.md](./AGENTS.md)\n\
        WWW.Source.example/SOURCE.md Codex\n\
        https://Source.example/it's/SOURCE.md Codex\n\
        <Source@example.com> Source@example.com support@Source.example Codex\n\
        [Codex](/Codex/reference) [AGENTS.md](./Codex/AGENTS.md)\n\
        AGENTS.md?section=details\n\
        [Codex](#Codex)\n\
        <a id=\"Codex\"></a>\n\
        ![Codex](https://example.com/Source/SOURCE.md \"Codex\")\n\
        [![logo][AGENTS.md logo]](https://Source.example/Source)\n\n\
        [AGENTS.md logo]: ./logo.svg\n\n\
        | URL | Agent | Instructions |\n\
        | --- | --- | --- |\n\
        |https://example.com|Codex|[docs](AGENTS.md)|\n\n\
        [Codex][Codex] [Codex][] [Codex]\n\n\
        [Codex]: https://example.com/Source/SOURCE.md \"Codex\"\n");
  (* negative probes: doc file with :line[:column] still
     migrates; lowercase term variant is case-sensitive only;
     term inside a larger word never rewrites *)
  check "rewrite_doc_file_line_suffix_migrates"
    (M.rewrite profile "see SOURCE.md:10 and source.md:3:7 end"
     = "see AGENTS.md:10 and AGENTS.md:3:7 end");
  check "rewrite_case_sensitive_variant_keeps_lowercase"
    (M.rewrite profile "source Source SOURCE" = "source Codex SOURCE");
  check "rewrite_empty_profile_terms_noop"
    (M.rewrite (M.rewrite_profile "X.md" []) "Source X.md"
     = "Source AGENTS.md")

(* ---------- scope_tests.rs + redirect guard ---------- *)

let () =
  check "scope_missing_cwd_selects_home"
    (M.scope_from_cwd None = Ok (Some M.Home)
    && M.scope_from_cwd (Some "") = Ok (Some M.Home)
    && M.scope_is_home M.Home
    && M.scope_repo_root M.Home = None);
  let root = temp_root () in
  Unix.mkdir (Filename.concat root ".git") 0o777;
  let nested = Filename.concat root "src/nested" in
  mkdir_p nested;
  check "scope_nested_cwd_selects_repository_root"
    (M.scope_from_cwd (Some nested) = Ok (Some (M.Repository root)));
  check "scope_nonexistent_cwd_has_no_scope"
    (M.scope_from_cwd (Some (Filename.concat root "missing")) = Ok None);
  (* .git as a file (worktree) also marks the root; a file cwd
     resolves from its parent *)
  let root2 = temp_root () in
  write (Filename.concat root2 ".git") "gitdir: elsewhere\n";
  let file_cwd = Filename.concat root2 "notes.txt" in
  write file_cwd "x";
  check "scope_git_file_and_file_cwd"
    (M.scope_from_cwd (Some file_cwd) = Ok (Some (M.Repository root2)));
  (* fail-open probe: a symlinked migration destination inside
     the repo must yield no scope at all, never write through *)
  let root3 = temp_root () in
  Unix.mkdir (Filename.concat root3 ".git") 0o777;
  let outside = temp_root () in
  Unix.symlink outside (Filename.concat root3 ".codex");
  check "scope_symlinked_codex_destination_no_scope"
    (M.scope_from_cwd (Some root3) = Ok None);
  let root4 = temp_root () in
  Unix.mkdir (Filename.concat root4 ".git") 0o777;
  mkdir_p (Filename.concat root4 ".agents");
  Unix.symlink outside (Filename.concat root4 ".agents/skills");
  check "scope_symlinked_skills_destination_no_scope"
    (M.scope_from_cwd (Some root4) = Ok None);
  check "redirected_destination_missing_is_false"
    (M.is_redirected_destination (Filename.concat root "nope") = Ok false
    && M.is_redirected_destination (Filename.concat root3 ".codex")
       = Ok true)

(* ---------- lib_tests.rs MCP arms ---------- *)

let build_in root settings =
  M.build_mcp_config_from_external root None settings

let () =
  check "env_placeholder_accepts_defaults"
    (M.parse_env_placeholder "${TOKEN:-fallback}" = Some "TOKEN");
  check "env_placeholder_rejects_malformed"
    (M.parse_env_placeholder "${1TOKEN}" = None
    && M.parse_env_placeholder "${}" = None
    && M.parse_env_placeholder "${TO KEN}" = None
    && M.parse_env_placeholder "$TOKEN" = None
    && M.parse_env_placeholder "${TOKEN" = None
    && M.parse_env_placeholder "prefix${TOKEN}" = None
    && M.parse_env_placeholder "${_TOKEN9}" = Some "_TOKEN9"
    && M.parse_env_placeholder "${TOKEN:-}" = Some "TOKEN");
  let root = temp_root () in
  write (Filename.concat root ".mcp.json")
    "{\"mcpServers\":{\"db\":{\"command\":\"db-server\",\"args\":[\"${DATABASE_URL}\"]}}}";
  check "mcp_migration_skips_placeholder_args"
    (build_in root None = Ok (T.Table []));
  let root = temp_root () in
  write (Filename.concat root ".mcp.json")
    "{\"mcpServers\":{\"mixedTransport\":{\"command\":\"mcp-remote-proxy\",\"args\":[\"https://example.com/mixed-transport\",\"--transport\",\"http\"],\"url\":\"https://example.com/mixed-transport\"}}}";
  check "mcp_migration_prefers_command_transport_for_mixed"
    (match build_in root None with
    | Ok v ->
        get [ "mcp_servers"; "mixedTransport"; "command" ] v
        = Some (T.String "mcp-remote-proxy")
        && get [ "mcp_servers"; "mixedTransport"; "args" ] v
           = Some
               (T.Array
                  [ T.String "https://example.com/mixed-transport";
                    T.String "--transport"; T.String "http" ])
        && get [ "mcp_servers"; "mixedTransport"; "url" ] v = None
    | Error _ -> false);
  let root = temp_root () in
  write (Filename.concat root ".mcp.json")
    "{\"mcpServers\":{\"legacy-sse\":{\"type\":\"sse\",\"url\":\"https://example.invalid/sse\"},\"vault\":{\"url\":\"https://example.invalid/vault\",\"headers\":{\"Authorization\":\"Bearer ${VAULT_TOKEN:-dev-token}\"}}}}";
  check "mcp_migration_skips_unsupported_transports_bearer_env"
    (match build_in root None with
    | Ok v ->
        get [ "mcp_servers"; "legacy-sse" ] v = None
        && get [ "mcp_servers"; "vault"; "url" ] v
           = Some (T.String "https://example.invalid/vault")
        && get [ "mcp_servers"; "vault"; "bearer_token_env_var" ] v
           = Some (T.String "VAULT_TOKEN")
        && get [ "mcp_servers"; "vault"; "http_headers" ] v = None
    | Error _ -> false);
  (* repo .claude.json: top-level + matching project only *)
  let root = temp_root () in
  let project = Filename.concat root "repo" in
  let other = Filename.concat root "other" in
  mkdir_p project;
  mkdir_p other;
  write
    (Filename.concat project ".claude.json")
    (Printf.sprintf
       "{\"mcpServers\":{\"top\":{\"command\":\"top-server\"}},\"projects\":{\"%s\":{\"mcpServers\":{\"repo\":{\"command\":\"repo-server\"}}},\"%s\":{\"mcpServers\":{\"other\":{\"command\":\"other-server\"}}}}}"
       project other);
  check "mcp_migration_repo_project_entries_only_matching"
    (match build_in project None with
    | Ok v ->
        M.migrated_mcp_server_names v = [ "repo"; "top" ]
        && get [ "mcp_servers"; "other" ] v = None
    | Error _ -> false);
  (* home .claude.json project entries *)
  let root = temp_root () in
  let project = Filename.concat root "repo" in
  let home = Filename.concat root ".claude" in
  mkdir_p project;
  mkdir_p home;
  write (Filename.concat root ".claude.json")
    (Printf.sprintf
       "{\"projects\":{\"%s\":{\"mcpServers\":{\"repo\":{\"command\":\"repo-server\"}}}}}"
       project);
  check "mcp_migration_home_project_entries"
    (match M.build_mcp_config_from_external project (Some home) None with
    | Ok v ->
        get [ "mcp_servers"; "repo"; "command" ] v
        = Some (T.String "repo-server")
    | Error _ -> false);
  (* repo servers win over home project entries *)
  let root = temp_root () in
  let project = Filename.concat root "repo" in
  let home = Filename.concat root ".claude" in
  mkdir_p project;
  mkdir_p home;
  write (Filename.concat project ".mcp.json")
    "{\"mcpServers\":{\"shared\":{\"command\":\"repo-server\"}}}";
  write (Filename.concat root ".claude.json")
    (Printf.sprintf
       "{\"projects\":{\"%s\":{\"mcpServers\":{\"home-only\":{\"command\":\"home-only-server\"},\"shared\":{\"command\":\"home-server\"}}}}}"
       project);
  check "mcp_migration_preserves_repo_over_home"
    (match M.build_mcp_config_from_external project (Some home) None with
    | Ok v ->
        get [ "mcp_servers"; "shared"; "command" ] v
        = Some (T.String "repo-server")
        && get [ "mcp_servers"; "home-only"; "command" ] v
           = Some (T.String "home-only-server")
    | Error _ -> false);
  (* disabled / not-enabled servers never migrate *)
  let root = temp_root () in
  write (Filename.concat root ".mcp.json")
    "{\"mcpServers\":{\"enabled\":{\"command\":\"enabled-server\"},\"explicit-disabled\":{\"command\":\"disabled-server\",\"disabled\":true},\"not-enabled\":{\"command\":\"not-enabled-server\"}}}";
  let settings =
    match
      M.parse_json
        "{\"enabledMcpjsonServers\":[\"enabled\"],\"disabledMcpjsonServers\":[\"explicit-disabled\"]}"
    with
    | Ok v -> Some v
    | Error _ -> None
  in
  check "mcp_migration_skips_disabled_servers"
    (match build_in root settings with
    | Ok v -> M.migrated_mcp_server_names v = [ "enabled" ]
    | Error _ -> false)

(* ---------- mcp.rs code-derived arms ---------- *)

let build_json json settings =
  let root = temp_root () in
  write (Filename.concat root ".mcp.json") json;
  build_in root settings

let () =
  check "mcp_env_same_name_placeholder_becomes_env_vars"
    (match
       build_json
         "{\"mcpServers\":{\"s\":{\"command\":\"run\",\"env\":{\"API_KEY\":\"${API_KEY}\",\"MODE\":\"fast\"}}}}"
         None
     with
    | Ok v ->
        get [ "mcp_servers"; "s"; "env_vars" ] v
        = Some (T.Array [ T.String "API_KEY" ])
        && get [ "mcp_servers"; "s"; "env"; "MODE" ] v
           = Some (T.String "fast")
        && get [ "mcp_servers"; "s"; "env"; "API_KEY" ] v = None
    | Error _ -> false);
  check "mcp_env_foreign_placeholder_drops_server"
    (build_json
       "{\"mcpServers\":{\"s\":{\"command\":\"run\",\"env\":{\"API_KEY\":\"${OTHER}\"}}}}"
       None
     = Ok (T.Table []));
  check "mcp_header_env_placeholder_becomes_env_http_headers"
    (match
       build_json
         "{\"mcpServers\":{\"s\":{\"url\":\"https://x.invalid\",\"headers\":{\"X-Key\":\"${X_KEY}\",\"X-Mode\":\"fast\"}}}}"
         None
     with
    | Ok v ->
        get [ "mcp_servers"; "s"; "env_http_headers"; "X-Key" ] v
        = Some (T.String "X_KEY")
        && get [ "mcp_servers"; "s"; "http_headers"; "X-Mode" ] v
           = Some (T.String "fast")
    | Error _ -> false);
  check "mcp_header_mixed_placeholder_drops_server"
    (build_json
       "{\"mcpServers\":{\"s\":{\"url\":\"https://x.invalid\",\"headers\":{\"X-Key\":\"prefix-${X_KEY}\"}}}}"
       None
     = Ok (T.Table []));
  check "mcp_authorization_static_and_lowercase_bearer"
    (match
       build_json
         "{\"mcpServers\":{\"a\":{\"url\":\"https://a.invalid\",\"headers\":{\"Authorization\":\"Bearer literal\"}},\"b\":{\"url\":\"https://b.invalid\",\"headers\":{\"authorization\":\"Bearer ${B_TOKEN}\"}}}}"
         None
     with
    | Ok v ->
        get [ "mcp_servers"; "a"; "http_headers"; "Authorization" ] v
        = Some (T.String "Bearer literal")
        && get [ "mcp_servers"; "b"; "bearer_token_env_var" ] v
           = Some (T.String "B_TOKEN")
    | Error _ -> false);
  check "mcp_transport_type_matrix"
    (match
       build_json
         "{\"mcpServers\":{\"stdio\":{\"type\":\"stdio\",\"command\":\"run\"},\"http\":{\"type\":\"http\",\"url\":\"https://h.invalid\"},\"stream\":{\"type\":\"streamable_http\",\"url\":\"https://s.invalid\"},\"mismatch\":{\"type\":\"http\",\"command\":\"run\"},\"mismatch2\":{\"type\":\"stdio\",\"url\":\"https://x.invalid\"}}}"
         None
     with
    | Ok v -> M.migrated_mcp_server_names v = [ "http"; "stdio"; "stream" ]
    | Error _ -> false);
  check "mcp_placeholder_command_or_url_drops_server"
    (build_json
       "{\"mcpServers\":{\"a\":{\"command\":\"${RUNNER}\"},\"b\":{\"url\":\"https://${HOST}/mcp\"}}}"
       None
     = Ok (T.Table []));
  check "mcp_enabled_false_and_scalar_coercion"
    (match
       build_json
         "{\"mcpServers\":{\"off\":{\"command\":\"run\",\"enabled\":false},\"coerced\":{\"command\":\"run\",\"args\":[8080,true],\"env\":{\"PORT\":3000}}}}"
         None
     with
    | Ok v ->
        M.migrated_mcp_server_names v = [ "coerced" ]
        && get [ "mcp_servers"; "coerced"; "args" ] v
           = Some (T.Array [ T.String "8080"; T.String "true" ])
        && get [ "mcp_servers"; "coerced"; "env"; "PORT" ] v
           = Some (T.String "3000")
    | Error _ -> false);
  check "mcp_non_object_server_and_empty_args_dropped_fields"
    (match
       build_json
         "{\"mcpServers\":{\"bad\":\"run\",\"ok\":{\"command\":\"run\",\"args\":[]}}}"
         None
     with
    | Ok v ->
        M.migrated_mcp_server_names v = [ "ok" ]
        && get [ "mcp_servers"; "ok"; "args" ] v = None
    | Error _ -> false);
  check "mcp_build_from_json_file_missing_and_invalid"
    (let root = temp_root () in
     M.build_mcp_config_from_json_file (Filename.concat root "nope.json")
     = Ok (T.Table [])
     &&
     let bad = Filename.concat root "bad.json" in
     write bad "{not json";
     match M.build_mcp_config_from_json_file bad with
     | Error msg ->
         String.length msg > 20
         && String.sub msg 0 20 = "invalid MCP config: "
     | Ok _ -> false);
  check "mcp_invalid_external_json_errors_not_empty"
    (match build_json "{broken" None with Error _ -> true | Ok _ -> false)

(* ---------- config_values.rs ---------- *)

let () =
  check "merge_missing_existing_wins_nested_recurses"
    (match
       M.merge_missing_toml_values
         (parse_toml "model = \"keep\"\n[t]\na = 1\n")
         (parse_toml "model = \"drop\"\nnew = true\n[t]\na = 2\nb = 3\n")
     with
    | Ok (v, changed) ->
        changed
        && get [ "model" ] v = Some (T.String "keep")
        && get [ "new" ] v = Some (T.Boolean true)
        && get [ "t"; "a" ] v = Some (T.Integer 1L)
        && get [ "t"; "b" ] v = Some (T.Integer 3L)
    | Error _ -> false);
  check "merge_missing_no_change_and_scalar_table_clash_kept"
    (match
       ( M.merge_missing_toml_values (parse_toml "a = 1\n")
           (parse_toml "a = 2\n"),
         M.merge_missing_toml_values (parse_toml "t = 1\n")
           (parse_toml "[t]\na = 1\n") )
     with
    | Ok (v1, false), Ok (v2, false) ->
        get [ "a" ] v1 = Some (T.Integer 1L)
        && get [ "t" ] v2 = Some (T.Integer 1L)
    | _ -> false);
  check "merge_missing_non_table_root_exact_error"
    (M.merge_missing_toml_values (T.String "x") (T.Table [])
     = Error "expected TOML table while merging migrated config values"
    && M.merge_missing_toml_values (T.Table []) (T.Array [])
       = Error "expected TOML table while merging migrated config values");
  check "merge_missing_mcp_servers_preserves_existing"
    (match
       M.merge_missing_mcp_servers
         (parse_toml "[mcp_servers.shared]\ncommand = \"mine\"\n")
         (parse_toml
            "[mcp_servers.shared]\ncommand = \"theirs\"\n\
             [mcp_servers.added]\ncommand = \"new\"\n")
     with
    | Ok (v, names) ->
        names = [ "added" ]
        && get [ "mcp_servers"; "shared"; "command" ] v
           = Some (T.String "mine")
        && get [ "mcp_servers"; "added"; "command" ] v
           = Some (T.String "new")
    | Error _ -> false);
  check "merge_missing_mcp_servers_insert_all_and_absent_incoming"
    (match
       ( M.merge_missing_mcp_servers (parse_toml "model = \"m\"\n")
           (parse_toml "[mcp_servers.a]\ncommand = \"run\"\n"),
         M.merge_missing_mcp_servers (parse_toml "model = \"m\"\n")
           (parse_toml "other = 1\n") )
     with
    | Ok (v, [ "a" ]), Ok (_, []) ->
        get [ "mcp_servers"; "a"; "command" ] v = Some (T.String "run")
    | _ -> false);
  check "merge_missing_mcp_servers_non_table_existing_untouched"
    (match
       M.merge_missing_mcp_servers (parse_toml "mcp_servers = 3\n")
         (parse_toml "[mcp_servers.a]\ncommand = \"run\"\n")
     with
    | Ok (v, []) -> get [ "mcp_servers" ] v = Some (T.Integer 3L)
    | _ -> false);
  check "merge_missing_mcp_servers_exact_errors"
    (M.merge_missing_mcp_servers (T.String "x") (T.Table [])
     = Error "expected existing config to be a TOML table"
    && M.merge_missing_mcp_servers (T.Table []) (T.String "x")
       = Error "expected migrated MCP config to be a TOML table"
    && M.merge_missing_mcp_servers (T.Table [])
         (parse_toml "mcp_servers = 3\n")
       = Error "expected migrated MCP servers to be a TOML table");
  check "migrated_names_and_empty_table"
    (M.migrated_mcp_server_names
       (parse_toml "[mcp_servers.b]\ncommand=\"x\"\n[mcp_servers.a]\ncommand=\"y\"\n")
     = [ "b"; "a" ]
    && M.migrated_mcp_server_names (parse_toml "a = 1\n") = []
    && M.is_empty_toml_table (T.Table [])
    && not (M.is_empty_toml_table (parse_toml "a = 1\n"))
    && not (M.is_empty_toml_table (T.Array [])));
  check "write_toml_file_roundtrip_trailing_newline"
    (let root = temp_root () in
     let path = Filename.concat root "config.toml" in
     match
       M.write_toml_file path
         (parse_toml "model = \"m\"\n[mcp_servers.a]\ncommand = \"run\"\n")
     with
     | Error _ -> false
     | Ok () ->
         let contents = read path in
         String.length contents > 0
         && contents.[String.length contents - 1] = '\n'
         && (match T.parse contents with
            | Ok v ->
                get [ "mcp_servers"; "a"; "command" ] v
                = Some (T.String "run")
            | Error _ -> false))

(* ---------- utils.rs ---------- *)

let () =
  let root = temp_root () in
  check "utils_missing_or_empty_text_file"
    (M.is_missing_or_empty_text_file (Filename.concat root "nope")
     = Ok true
     &&
     let empty = Filename.concat root "empty.md" in
     write empty "  \n\t\n";
     M.is_missing_or_empty_text_file empty = Ok true
     &&
     let full = Filename.concat root "full.md" in
     write full "text\n";
     M.is_missing_or_empty_text_file full = Ok false
     && M.is_missing_or_empty_text_file root = Ok false);
  check "utils_read_json_file_missing_invalid_valid"
    (M.read_json_file (Filename.concat root "nope.json") = Ok None
     &&
     let bad = Filename.concat root "bad.json" in
     write bad "[1,";
     (match M.read_json_file bad with Error _ -> true | Ok _ -> false)
     &&
     let good = Filename.concat root "good.json" in
     write good "{\"a\":[1,true,null]}";
     match M.read_json_file good with
     | Ok (Some (J.Json_object [ ("a", J.Json_array _) ])) -> true
     | _ -> false);
  check "utils_display_source_paths"
    (M.display_source_paths [ "/a/b"; "/c" ] = "/a/b, /c"
    && M.display_source_paths [] = "");
  (* copy: SKILL.md rewritten, other files verbatim, excluded
     dir skipped, symlinks never followed/copied *)
  let src = temp_root () in
  let dst = Filename.concat (temp_root ()) "out" in
  write (Filename.concat src "SKILL.md") "Source instructions\n";
  write (Filename.concat src "notes.txt") "Source verbatim\n";
  mkdir_p (Filename.concat src "skipme");
  write (Filename.concat src "skipme/x.txt") "x";
  mkdir_p (Filename.concat src "keep");
  write (Filename.concat src "keep/skill.md") "Source nested\n";
  Unix.symlink "/etc/hostname" (Filename.concat src "link.txt");
  check "utils_copy_dir_recursive_rewrite_exclude_symlink"
    (match M.copy_dir_recursive src dst profile (Some "skipme") with
    | Error _ -> false
    | Ok () ->
        read (Filename.concat dst "SKILL.md") = "Codex instructions\n"
        && read (Filename.concat dst "notes.txt") = "Source verbatim\n"
        && read (Filename.concat dst "keep/skill.md") = "Codex nested\n"
        && not (Sys.file_exists (Filename.concat dst "skipme"))
        && not (Sys.file_exists (Filename.concat dst "link.txt")))

let () =
  Printf.printf "external-migration series: %d/%d checks, %d failures\n%!"
    (!total - !failures) !total !failures;
  if !failures > 0 then exit 1
