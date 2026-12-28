(* Shallow-pin deepening round 4 (2026-12-24), protocol line:
   executable semantic 1:1 pins for the upstream unit tests
   the completeness round only registered as
   Registered_semantics in sanitized_git_url_tests.rs (22)
   and models/executed_tool_calls_tests.rs (16); the
   permissions target/local-alias pins of the same round live
   in Codex_permissions_target_local_alias_semantics. Each
   check is
   named by its upstream test fn and transcribes that test's
   assertion semantics against the production bodies
   (Codex_protocol_types SanitizedGitUrl/GitInfo and
   Codex_executed_tool_calls_metadata bounding/mutators).
   Deviations
   found by these pins were fixed in the production bodies,
   not in the pins (see COVERAGE.md round 4). *)

module J = Codex_json
module Proto = Codex_protocol_types
module Models = Codex_models
module Exec = Codex_executed_tool_calls_metadata
module Uri = Codex_path_uri

let parse s = J.of_string s

let rec canon = function
  | J.Object fields ->
      J.Object
        (List.sort (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (k, v) -> (k, canon v)) fields))
  | J.Array xs -> J.Array (List.map canon xs)
  | v -> v

let eq_json a b = canon a = canon b

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    if i + ln > lh then false
    else if String.sub hay i ln = needle then true
    else go (i + 1)
  in
  ln = 0 || go 0

let repeat s n =
  let buf = Buffer.create (String.length s * n) in
  for _ = 1 to n do
    Buffer.add_string buf s
  done;
  Buffer.contents buf

let scratch name =
  let dir =
    Printf.sprintf "/tmp/occx-round4-%d-%s" (Unix.getpid ()) name
  in
  let rec mkdir_p path =
    if path <> "" && path <> "/" && not (Sys.file_exists path) then begin
      mkdir_p (Filename.dirname path);
      try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
    end
  in
  mkdir_p dir;
  dir

(* ---------- sanitized_git_url ---------- *)

let sanitizes remote expected =
  Proto.sanitize_git_url remote = Ok expected

let rejects remote =
  Proto.sanitize_git_url remote = Error "invalid git remote URL"

let checks_sanitized =
  [
    ( "removes_https_username_and_password",
      sanitizes "https://alice:secret@github.com/org/repo.git"
        "https://github.com/org/repo.git" );
    ( "http_query_and_fragment_are_outside_the_authority",
      List.for_all
        (fun (scheme, suffix) ->
          let expected = scheme ^ "://example.com" ^ suffix in
          List.for_all
            (fun authority ->
              sanitizes (scheme ^ "://" ^ authority ^ suffix) expected)
            [ "example.com"; "user:password@example.com" ])
        [ ("http", "?@github.com/a/b"); ("https", "#@github.com/a/b") ] );
    ( "non_http_credentials_can_contain_query_and_fragment_delimiters",
      List.for_all
        (fun scheme ->
          let expected = scheme ^ "://example.com/org/repo" in
          List.for_all
            (fun password ->
              sanitizes
                (scheme ^ "://user:" ^ password ^ "@example.com/org/repo")
                expected)
            [ "synthetic?value"; "synthetic#value" ])
        [ "ssh"; "git"; "file" ] );
    ( "removes_https_username_without_password",
      sanitizes "https://secret-token@github.com/org/repo.git"
        "https://github.com/org/repo.git" );
    ( "removes_percent_encoded_credentials",
      sanitizes
        "https://alice%40example.com:secret%3Atoken@github.com/org/repo.git"
        "https://github.com/org/repo.git" );
    ( "removes_file_url_credentials",
      List.for_all
        (fun (remote, expected) -> sanitizes remote expected)
        [
          ("file://alice:secret@localhost/repo.git", "file://localhost/repo.git");
          ( "file://secret-token@server/share/a%2Fb.git",
            "file://server/share/a%2Fb.git" );
          ("file://git:secret@server/share/repo.git", "file://server/share/repo.git");
        ] );
    ( "sanitizes_remote_helper_urls",
      List.for_all
        (fun (remote, expected) -> sanitizes remote expected)
        [
          ( "hg::https://example.invalid/org/repo.git",
            "hg::https://example.invalid/org/repo.git" );
          ( "hg::https://alice:secret@example.invalid/org/repo.git",
            "hg::https://example.invalid/org/repo.git" );
          ( "remote-hg::git@github.com:org/repo.git",
            "remote-hg::git@github.com:org/repo.git" );
          ( "remote-hg::file://alice:secret@server/share/repo.git",
            "remote-hg::file://server/share/repo.git" );
        ] );
    ( "sanitizes_deeply_nested_remote_helpers_without_recursion",
      let prefix = repeat "hg::" 4096 in
      sanitizes
        (prefix ^ "https://alice:secret@example.invalid/org/repo.git")
        (prefix ^ "https://example.invalid/org/repo.git") );
    ( "rejects_remote_helper_command_payloads",
      List.for_all rejects
        [
          "ext::sshpass -p secret-token ssh alice@example.com git-upload-pack /repo";
          "ext::ssh alice:secret-token@example.com git-upload-pack /repo";
        ] );
    ( "preserves_percent_encoded_path_delimiters",
      List.for_all
        (fun (remote, expected) -> sanitizes remote expected)
        [
          ( "https://example.invalid/org/a%2Fb%3Fc%23d.git",
            "https://example.invalid/org/a%2Fb%3Fc%23d.git" );
          ( "https://alice:secret@example.invalid/org/a%2Fb%3Fc%23d.git",
            "https://example.invalid/org/a%2Fb%3Fc%23d.git" );
          ( "hg::https://alice:secret@example.invalid/org/a%2Fb.git",
            "hg::https://example.invalid/org/a%2Fb.git" );
        ] );
    ( "preserves_git_ssh_username",
      List.for_all
        (fun remote -> sanitizes remote remote)
        [ "git@github.com:org/repo.git"; "ssh://git@github.com/org/repo.git" ] );
    ( "removes_ssh_password_for_git_username",
      sanitizes "ssh://git:secret@github.com/org/repo.git"
        "ssh://git@github.com/org/repo.git" );
    ( "removes_other_ssh_usernames",
      List.for_all
        (fun (remote, expected) -> sanitizes remote expected)
        [
          ("alice@github.com:org/repo.git", "github.com:org/repo.git");
          ("ssh://alice@github.com/org/repo.git", "ssh://github.com/org/repo.git");
          ("https://git@github.com/org/repo.git", "https://github.com/org/repo.git");
        ] );
    ( "sanitizes_scp_style_ipv6_remotes_with_usernames",
      List.for_all
        (fun (remote, expected) -> sanitizes remote expected)
        [
          ("git@[2001:db8::1]:org/repo.git", "git@[2001:db8::1]:org/repo.git");
          ("alice@[2001:db8::1]:org/repo.git", "[2001:db8::1]:org/repo.git");
        ] );
    ( "preserves_opaque_scp_style_ipv6_paths",
      List.for_all
        (fun (remote, expected) -> sanitizes remote expected)
        [
          ("alice@[::1]:dir name/repo", "[::1]:dir name/repo");
          ("alice@[::1]:repo%FF.git", "[::1]:repo%FF.git");
          ("git@[::1]:dir name/repo", "git@[::1]:dir name/repo");
        ] );
    ( "rejects_malformed_urls_without_exposing_input",
      match Proto.sanitize_git_url "https://alice:secret-token@[invalid" with
      | Error error ->
          error = "invalid git remote URL"
          && not (contains error "secret-token")
      | Ok _ -> false );
    ( "deserialization_sanitizes_credentials",
      (* SanitizedGitUrl Deserialize is try_from String; the
         optional legacy form is sanitize_git_url_opt. *)
      Proto.sanitize_git_url_opt
        (Some "https://alice:secret-token@github.com/org/repo.git")
      = Some "https://github.com/org/repo.git" );
    ( "preserves_https_remote_without_credentials",
      sanitizes "https://github.com/org/repo.git"
        "https://github.com/org/repo.git" );
    ( "git_info_deserialization_sanitizes_legacy_remote_credentials",
      (Proto.git_info_of_json
         (parse
            {|{"repository_url":"https://alice:secret-token@github.com/org/repo.git"}|}))
        .Proto.repository_url
      = Some "https://github.com/org/repo.git" );
    ( "git_info_deserialization_discards_malformed_legacy_remote",
      (Proto.git_info_of_json
         (parse {|{"repository_url":"https://alice:secret-token@[invalid"}|}))
        .Proto.repository_url
      = None );
    ( "git_info_deserialization_accepts_missing_repository_url",
      (Proto.git_info_of_json (parse "{}")).Proto.repository_url = None );
    ( "git_info_deserialization_accepts_null_repository_url",
      (Proto.git_info_of_json (parse {|{"repository_url":null}|}))
        .Proto.repository_url
      = None );
  ]

(* ---------- executed_tool_calls ---------- *)

let call name arguments = Exec.executed_tool_call_new name arguments

let item_of_passthrough passthrough = Some passthrough

let passthrough_with_calls calls =
  Exec.append_executed_tool_calls Exec.passthrough_default calls

let map_item item f =
  Some (f (Option.value item ~default:Exec.passthrough_default))

let first_call item =
  match item with
  | Some passthrough -> (
      match passthrough.Exec.pt_executed_tool_calls with
      | Some (first :: _) -> Some first
      | _ -> None)
  | None -> None

let with_first_call item f =
  map_item item (fun passthrough ->
      match passthrough.Exec.pt_executed_tool_calls with
      | Some (first :: rest) ->
          { passthrough with
            Exec.pt_executed_tool_calls = Some (f first :: rest) }
      | _ -> passthrough)

let passthrough_json passthrough =
  J.obj
    [
      ("turn_id", J.opt (fun s -> J.String s) passthrough.Exec.pt_turn_id);
      ( "create_time",
        J.opt (fun n -> J.Number n) passthrough.Exec.pt_create_time );
      ("cell_id", J.opt (fun s -> J.String s) passthrough.Exec.pt_cell_id);
      ( "executed_tool_calls",
        J.opt
          (fun calls ->
            J.Array (List.map Exec.executed_tool_call_to_json calls))
          passthrough.Exec.pt_executed_tool_calls );
      ( "tool_calls_complete",
        J.opt J.bool passthrough.Exec.pt_tool_calls_complete );
    ]

let item_json call_id item =
  J.obj
    [
      ("type", J.some (J.String "function_call_output"));
      ("call_id", J.some (J.String call_id));
      ("output", J.some (J.String ""));
      ( "internal_chat_message_metadata_passthrough",
        J.opt passthrough_json item );
    ]

let source kind id = { Exec.trs_type = kind; Exec.trs_id = id }

let checks_executed_1 =
  [
    ( "result_metadata_comparison_tracks_raw_values_and_call_bindings",
      let empty = None in
      let without_metadata =
        item_of_passthrough
          (passthrough_with_calls
             [ call "apps_tool" (parse {|{"query":"same"}|}) ])
      in
      let binding =
        Exec.with_result_id Exec.tool_result_metadata_default
          (Some "00000000-0000-4000-8000-000000000001")
      in
      let body_only =
        with_first_call without_metadata (fun c ->
            Exec.set_tool_result_metadata c binding)
      in
      let body_only_cleared =
        map_item body_only Exec.clear_tool_result_ids
      in
      let with_metadata =
        with_first_call without_metadata (fun c ->
            Exec.set_tool_result_metadata c
              (Exec.tool_result_metadata_new (parse {|{"id":"first"}|})))
      in
      let changed =
        with_first_call with_metadata (fun c ->
            Exec.set_tool_result_metadata c
              (Exec.tool_result_metadata_new (parse {|{"id":"second"}|})))
      in
      let changed_cleared =
        map_item changed Exec.clear_tool_result_metadata
      in
      let ordinary_metadata =
        with_metadata
        |> (fun item ->
             map_item item (fun p ->
                 { p with Exec.pt_turn_id = Some "other-turn" }))
        |> (fun item ->
             map_item item (fun p -> Exec.set_tool_call_cell_id p "other-cell"))
        |> (fun item -> map_item item Exec.mark_tool_calls_complete)
        |> fun item ->
        with_first_call item (fun c ->
            fst
              (Exec.set_tool_result_sources c
                 (Exec.tool_result_sources_new
                    [ source "resource" "source" ])))
      in
      let different_call =
        with_first_call with_metadata (fun c ->
            { c with Exec.etc_name = "other_tool" })
      in
      let inserted_call =
        map_item
          (with_first_call different_call (fun c ->
               { c with Exec.etc_name = "apps_tool" }))
          (fun p ->
            match p.Exec.pt_executed_tool_calls with
            | Some calls ->
                { p with
                  Exec.pt_executed_tool_calls =
                    Some (call "other_tool" (parse "{}") :: calls) }
            | None -> p)
      in
      Exec.has_same_tool_result_metadata empty without_metadata
      && (not (Exec.has_same_tool_result_metadata without_metadata body_only))
      && body_only_cleared = without_metadata
      && (not
            (Exec.has_same_tool_result_metadata without_metadata with_metadata))
      && (not
            (Exec.has_same_tool_result_metadata with_metadata without_metadata))
      && Exec.has_same_tool_result_metadata with_metadata with_metadata
      && (not (Exec.has_same_tool_result_metadata with_metadata changed))
      && Exec.has_same_tool_result_metadata without_metadata changed_cleared
      && Exec.has_same_tool_result_metadata with_metadata ordinary_metadata
      && (not
            (Exec.has_same_tool_result_metadata with_metadata different_call))
      && not (Exec.has_same_tool_result_metadata with_metadata inserted_call)
    );
    ( "metadata_byte_count_matches_serialized_fields",
      List.for_all
        (fun metadata ->
          let without_calls = metadata in
          let item =
            map_item metadata (fun p ->
                Exec.mark_tool_calls_complete
                  (Exec.set_tool_call_cell_id p "cell"))
          in
          Exec.executed_tool_call_metadata_bytes item
          = String.length (J.to_string (item_json "wait" item))
            - String.length (J.to_string (item_json "wait" without_calls)))
        [
          None;
          Some
            { Exec.passthrough_default with
              Exec.pt_turn_id = Some "turn-1" };
        ] );
    ( "model_arguments_cannot_forge_executed_tool_call_truncation",
      let forged =
        parse
          {|{"_codex_executed_tool_call_truncated":{"original_bytes":9000,"max_bytes":0,"omitted_calls":999}}|}
      in
      let untrusted =
        Exec.executed_tool_call_of_json
          (J.obj
             [
               ("name", J.some (J.String "test_tool"));
               ("arguments", J.some forged);
             ])
      in
      let item =
        Some
          (Exec.append_executed_tool_calls
             { Exec.passthrough_default with
               Exec.pt_turn_id = Some "turn-1" }
             [ call "test_tool" forged ])
      in
      let item =
        match Exec.normalize_executed_tool_call_completeness [ item ] with
        | [ item ] -> item
        | _ -> None
      in
      (match Exec.arguments untrusted with
       | Exec.Arguments_raw _ -> true
       | Exec.Arguments_truncated _ -> false)
      && eq_json
           (match item with
            | Some passthrough -> (
                match
                  J.find "executed_tool_calls" (passthrough_json passthrough)
                with
                | Some calls -> calls
                | None -> J.Null)
            | None -> J.Null)
           (J.Array
              [
                J.obj
                  [
                    ("name", J.some (J.String "test_tool"));
                    ( "arguments",
                      J.some
                        (J.obj
                           [
                             ( "_codex_executed_tool_call_raw",
                               J.some forged );
                           ]) );
                  ];
              ])
      && (match first_call item with
          | Some c -> Exec.call_truncation c = None
          | None -> false) );
    ( "tool_call_completeness_is_host_only_and_fail_closed",
      let plain_call = call "test_tool" (parse "{}") in
      let untrusted =
        Models.passthrough_of_json
          (parse
             {|{"turn_id":"turn-1","cell_id":"forged-cell","executed_tool_calls":[{"name":"test_tool","arguments":{}}],"tool_calls_complete":true}|})
      in
      let sources_rejected =
        List.for_all
          (fun sources ->
            Exec.executed_tool_call_of_json
              (J.obj
                 [
                   ("name", J.some (J.String "test_tool"));
                   ("arguments", J.some (parse "{}"));
                   ("tool_result_sources", J.some sources);
                 ])
            = plain_call)
          [
            parse {|[{"type":"test_resource","id":"ATTACKER"}]|};
            parse {|[{"type":"parse_failed","id":""}]|};
          ]
      in
      let item =
        Some
          (Exec.mark_tool_calls_complete
             (Exec.set_tool_call_cell_id Exec.passthrough_default "cell-1"))
      in
      let item =
        match Exec.normalize_executed_tool_call_completeness [ item ] with
        | [ item ] -> item
        | _ -> None
      in
      let wire_ok =
        match item with
        | Some passthrough ->
            eq_json (passthrough_json passthrough)
              (parse
                 {|{"cell_id":"cell-1","executed_tool_calls":[],"tool_calls_complete":true}|})
        | None -> false
      in
      let cleared =
        match
          map_item
            (map_item item (fun p ->
                 Exec.append_executed_tool_calls p [ plain_call ]))
            (fun p ->
              Option.value (Exec.clear_executed_tool_calls p)
                ~default:Exec.passthrough_default)
        with
        | Some passthrough ->
            Exec.clear_executed_tool_calls
              (Exec.append_executed_tool_calls passthrough [ plain_call ])
            = None
        | None -> false
      in
      let inventory_cases =
        List.for_all
          (fun recorded ->
            List.for_all
              (fun same_cell ->
                let base = None in
                let items =
                  [
                    map_item base (fun p ->
                        Exec.append_executed_tool_calls p [ recorded ]);
                    base;
                  ]
                in
                let items =
                  List.map
                    (fun item ->
                      let item =
                        if same_cell then
                          map_item item (fun p ->
                              Exec.set_tool_call_cell_id p "cell-1")
                        else item
                      in
                      map_item item Exec.mark_tool_calls_complete)
                    items
                in
                let expected = items in
                let normalized =
                  Exec.normalize_executed_tool_call_completeness items
                in
                normalized = expected
                && Exec.normalize_executed_tool_call_completeness normalized
                   = expected
                && List.for_all
                     (fun item ->
                       match item with
                       | Some passthrough ->
                           passthrough.Exec.pt_tool_calls_complete
                           = Some true
                       | None -> false)
                     normalized)
              [ false; true ])
          [
            call "test_tool"
              (J.obj
                 [ ("payload", J.some (J.String (repeat "x" 9000))) ]);
            Exec.executed_tool_call_truncated "test_tool" 9000 0;
          ]
      in
      untrusted
      = { Models.passthrough_default with Models.pt_turn_id = Some "turn-1" }
      && sources_rejected && wire_ok && cleared && inventory_cases );
    ( "tool_result_source_snapshots_replace_atomically",
      let max_sources = Models.max_tool_result_sources in
      let max_field = Models.max_tool_result_source_field_bytes in
      let sources =
        List.init (max_sources - 1) (fun index ->
            source "test_resource" (Printf.sprintf "R%d" index))
        @ [ source "other_resource" "R0"; source "test_resource" "R0" ]
      in
      let capture = Exec.tool_result_sources_new sources in
      let truncated = List.filteri (fun i _ -> i < max_sources) sources in
      let plain_call = call "test_tool" (parse "{}") in
      let call_with_capture, kept =
        Exec.set_tool_result_sources plain_call capture
      in
      let overflow_capture =
        Exec.tool_result_sources_new
          (truncated @ [ source "test_resource" "OVERFLOW" ])
      in
      let call_after_overflow, kept_overflow =
        Exec.set_tool_result_sources call_with_capture overflow_capture
      in
      let field =
        "\xc3\xa9" ^ repeat "x" (max_field - String.length "\xc3\xa9")
      in
      let bounded = source field field in
      let oversized = field ^ "x" in
      let invalid_cases =
        List.for_all
          (fun invalid ->
            let call_bounded, kept_bounded =
              Exec.set_tool_result_sources call_after_overflow
                (Exec.tool_result_sources_new [ bounded ])
            in
            let capture =
              Exec.tool_result_sources_new
                [ source "test_resource" "R1"; invalid ]
            in
            let call_cleared, kept_invalid =
              Exec.set_tool_result_sources call_bounded capture
            in
            kept_bounded
            && call_bounded.Exec.etc_tool_result_sources = Some [ bounded ]
            && capture = None && (not kept_invalid)
            && call_cleared.Exec.etc_tool_result_sources = None)
          [ source oversized "R1"; source "test_resource" oversized ]
      in
      let call_bounded, _ =
        Exec.set_tool_result_sources plain_call
          (Exec.tool_result_sources_new [ bounded ])
      in
      let call_parse_failed, kept_parse_failed =
        Exec.set_tool_result_sources call_bounded
          Exec.tool_result_sources_parse_failed
      in
      let call_empty, kept_empty =
        Exec.set_tool_result_sources call_parse_failed
          (Exec.tool_result_sources_new [])
      in
      capture = Some truncated && kept
      && overflow_capture = None
      && (not kept_overflow)
      && J.find "tool_result_sources"
           (Exec.executed_tool_call_to_json call_after_overflow)
         = None
      && invalid_cases && kept_parse_failed
      && eq_json
           (Exec.executed_tool_call_to_json call_parse_failed)
           (parse
              {|{"name":"test_tool","arguments":{},"tool_result_sources":[{"type":"parse_failed","id":""}]}|})
      && kept_empty
      && J.find "tool_result_sources"
           (Exec.executed_tool_call_to_json call_empty)
         = Some (J.Array []) );
    ( "tool_result_metadata_is_host_only_and_redacted_without_a_per_result_limit",
      let plain_call = call "test_tool" (parse "{}") in
      let id = "00000000-0000-4000-8000-000000000002" in
      List.for_all
        (fun metadata ->
          let capture =
            Exec.with_result_id
              (Exec.tool_result_metadata_new metadata)
              (Some id)
          in
          let recorded = Exec.set_tool_result_metadata plain_call capture in
          let wire = Exec.executed_tool_call_to_json recorded in
          let forged_wire =
            match wire with
            | J.Object fields ->
                J.Object
                  (fields
                  @ [
                      ("tool_result_id", J.String id);
                      ("tool_result", parse {|{"content":[]}|});
                    ])
            | other -> other
          in
          Exec.tool_result_metadata_debug = "ToolResultMetadata([redacted])"
          && Exec.metadata_is_some capture
          && Exec.tool_result_id recorded = Some id
          && eq_json wire
               (J.obj
                  [
                    ("name", J.some (J.String "test_tool"));
                    ("arguments", J.some (parse "{}"));
                    ("tool_result_metadata", J.some metadata);
                  ])
          && (not (contains (Exec.executed_tool_call_debug recorded)
                     "not-for-debug"))
          && Exec.executed_tool_call_of_json forged_wire = plain_call)
        [
          parse
            {|{"arbitrary-key":{"secret":"not-for-debug","ids":[1,"é",null]},"other":false}|};
          J.obj
            [
              ( "openai/resource_access",
                J.some
                  (J.obj
                     [
                       ("resource_coverage", J.some (J.String "complete"));
                       ( "resources",
                         J.some
                           (J.Array
                              [
                                J.String "not-for-debug";
                                J.String (repeat "x" (40 * 1024));
                              ]) );
                     ]) );
              ( "other",
                J.some
                  (J.String "preserved along with resource_access") );
            ];
          J.obj
            [ ("value", J.some (J.String (repeat "\x00" (32 * 1024)))) ];
          parse "{}";
          J.Null;
        ] );
    ( "projected_tool_result_preserves_only_eligible_fields_within_receiver_limits",
      let rec nested depth =
        if depth <= 0 then J.Null else J.Array [ nested (depth - 1) ]
      in
      (* Receiver counts the body at depth zero and
         structuredContent at depth one: 2..MAX wraps. *)
      let nested_value = nested (Models.max_tool_result_depth - 2) in
      let structured =
        J.obj
          [
            ("nested", J.some nested_value);
            ("padding", J.some (J.String ""));
          ]
      in
      let content =
        [
          J.obj
            [
              ("type", J.some (J.String "text"));
              ("text", J.some (J.String "private \xc3\xa9\n"));
              ("annotations", J.some (parse "{}"));
            ];
          J.obj
            [
              ("type", J.some (J.String "text"));
              ("text", J.some (J.String ""));
            ];
        ]
      in
      let expected =
        J.obj
          [
            ( "content",
              J.some
                (J.Array
                   [
                     J.obj
                       [
                         ("type", J.some (J.String "text"));
                         ("text", J.some (J.String "private \xc3\xa9\n"));
                       ];
                     J.obj
                       [
                         ("type", J.some (J.String "text"));
                         ("text", J.some (J.String ""));
                       ];
                   ]) );
            ("structuredContent", J.some structured);
          ]
      in
      match
        Exec.tool_result_body_from_mcp_result ~success:true ~content
          ~structured_content:(Some structured)
      with
      | None -> false
      | Some body ->
          let projected_ok =
            eq_json (parse (Exec.tool_result_body_as_json body)) expected
            && not
                 (contains Exec.tool_result_body_debug "private")
          in
          let padded_structured =
            J.obj
              [
                ("nested", J.some nested_value);
                ( "padding",
                  J.some
                    (J.String
                       (repeat "x"
                          (Models.max_tool_result_bytes
                          - Exec.compact_bytes body))) );
              ]
          in
          (match
             Exec.tool_result_body_from_mcp_result ~success:true ~content
               ~structured_content:(Some padded_structured)
           with
           | None -> false
           | Some full_body ->
               let exact_limit =
                 String.length (Exec.tool_result_body_as_json full_body)
                 = Models.max_tool_result_bytes
               in
               let over_content =
                 [
                   List.hd content;
                   J.obj
                     [
                       ("type", J.some (J.String "text"));
                       ("text", J.some (J.String "!"));
                     ];
                 ]
               in
               let over_rejected =
                 Exec.tool_result_body_from_mcp_result ~success:true
                   ~content:over_content
                   ~structured_content:(Some padded_structured)
                 = None
               in
               let empty_content_ok =
                 Exec.tool_result_body_from_mcp_result ~success:true
                   ~content:[]
                   ~structured_content:(Some padded_structured)
                 <> None
               in
               let deeper_rejected =
                 Exec.tool_result_body_from_mcp_result ~success:true
                   ~content:[]
                   ~structured_content:
                     (Some (J.obj [ ("extra", J.some structured) ]))
                 = None
               in
               projected_ok && exact_limit && over_rejected
               && empty_content_ok && deeper_rejected) );
    ( "projected_tool_result_rejects_ineligible_results",
      let text = parse {|{"type":"text","text":"first"}|} in
      let encrypted =
        parse
          {|{"type":"text","text":"cipher","_meta":{"codex/encryptedContent":true}}|}
      in
      List.for_all
        (fun (success, content, structured) ->
          Exec.tool_result_body_from_mcp_result ~success ~content
            ~structured_content:structured
          = None)
        [
          (false, [ text ], None);
          (true, [ text ], Some (J.Array []));
          ( true,
            [
              text;
              parse
                {|{"type":"image","mimeType":"image/png","data":"AQID"}|};
            ],
            None );
          (true, [ text; encrypted ], None);
          (true, [ text; parse {|{"type":"text"}|} ], None);
        ] );
  ]

let resource_access_value =
  J.obj
    [
      ("resource_coverage", J.some (J.String "complete"));
      ("resources", J.some (J.Array []));
    ]

let resource_only_metadata =
  J.obj [ ("openai/resource_access", J.some resource_access_value) ]

let checks_executed_2 =
  [
    ( "wire_budget_helpers_preserve_resource_evidence_markers_and_small_values",
      let result_id = Some "00000000-0000-4000-8000-000000000003" in
      let metadata_values =
        [
          Exec.with_result_id
            (Exec.tool_result_metadata_new
               (J.obj
                  [
                    ("openai/resource_access", J.some resource_access_value);
                    ("payload", J.some (J.String (repeat "x" 512)));
                  ]))
            result_id;
          Exec.tool_result_metadata_new
            (J.obj
               [
                 ( "omitted_due_to_size_limit",
                   J.some
                     (J.obj
                        [ ("overage_bytes", J.some (J.Number "1")) ]) );
                 ("payload", J.some (J.String (repeat "x" 512)));
               ]);
          Exec.tool_result_metadata_new (parse "{}");
          Exec.tool_result_metadata_new
            (J.String "omitted_due_to_size_limit");
          Exec.omitted_due_to_size_limit 123456;
          Exec.tool_result_metadata_default;
        ]
      in
      let calls =
        List.map
          (fun metadata ->
            let recorded =
              Exec.set_tool_result_metadata
                (call "test_tool" (parse "{}"))
                metadata
            in
            fst
              (Exec.set_tool_result_sources recorded
                 Exec.tool_result_sources_parse_failed))
          metadata_values
      in
      let item =
        Some
          (Exec.mark_tool_calls_complete
             (Exec.set_tool_call_cell_id
                (passthrough_with_calls calls)
                "exec"))
      in
      let replace_call item index f =
        map_item item (fun passthrough ->
            match passthrough.Exec.pt_executed_tool_calls with
            | Some calls ->
                { passthrough with
                  Exec.pt_executed_tool_calls =
                    Some
                      (List.mapi
                         (fun i c -> if i = index then f c else c)
                         calls) }
            | None -> passthrough)
      in
      let expected =
        item
        |> (fun item ->
             replace_call item 0 (fun c ->
                 Exec.set_tool_result_metadata c
                   (Exec.with_result_id
                      (Exec.tool_result_metadata_new resource_only_metadata)
                      result_id)))
        |> fun item ->
        replace_call item 1 (fun c ->
            Exec.set_tool_result_metadata c
              (Exec.omitted_due_to_size_limit 77))
      in
      let retained =
        map_item item (fun p ->
            Exec.retain_tool_resource_access_or_omit_metadata p 77)
      in
      let retained_again =
        map_item retained (fun p ->
            Exec.retain_tool_resource_access_or_omit_metadata p 1234)
      in
      let expected_omitted =
        replace_call expected 0 (fun c ->
            Exec.set_tool_result_metadata c
              (Exec.with_result_id
                 (Exec.omitted_due_to_size_limit 1)
                 result_id))
      in
      let omitted =
        map_item retained_again (fun p -> Exec.omit_tool_result_metadata p 1)
      in
      let omitted_again =
        map_item omitted (fun p -> Exec.omit_tool_result_metadata p 99999)
      in
      let cleared =
        map_item omitted_again Exec.clear_tool_result_metadata
      in
      (not (Exec.passthrough_has_tool_result_metadata None))
      && Exec.passthrough_has_tool_result_metadata item
      && retained = expected && retained_again = expected
      && omitted = expected_omitted && omitted_again = expected_omitted
      && (not (Exec.passthrough_has_tool_result_metadata cleared))
      && (match first_call cleared with
          | Some c -> Exec.tool_result_id c = result_id
          | None -> false) );
    ( "message_budget_keeps_smaller_resource_evidence_when_larger_evidence_must_be_shed",
      List.for_all
        (fun (sizes, larger_index) ->
          let items =
            List.map
              (fun size ->
                let recorded =
                  call
                    (Printf.sprintf "tool_%d" size)
                    (parse {|{"query":"kept"}|})
                in
                let recorded =
                  fst
                    (Exec.set_tool_result_sources recorded
                       (Exec.tool_result_sources_new
                          [
                            source "test_resource"
                              (Printf.sprintf "resource-%d" size);
                          ]))
                in
                let recorded =
                  Exec.set_tool_result_metadata recorded
                    (Exec.tool_result_metadata_new
                       (J.obj
                          [
                            ( "openai/resource_access",
                              J.some
                                (J.obj
                                   [
                                     ( "opaque",
                                       J.some
                                         (J.String
                                            (repeat "\xc3\xa9" size)) );
                                   ]) );
                          ]))
                in
                Some
                  (Exec.mark_tool_calls_complete
                     (Exec.set_tool_call_cell_id
                        (passthrough_with_calls [ recorded ])
                        (Printf.sprintf "cell-%d" size))))
              sizes
          in
          let expected =
            List.map
              (fun item ->
                with_first_call item (fun c ->
                    { c with Exec.etc_tool_result_sources = None }))
              items
          in
          let budget = Exec.metadata_bytes expected - 128 in
          let expected =
            List.mapi
              (fun index item ->
                if index = larger_index then
                  with_first_call item (fun c ->
                      Exec.set_tool_result_metadata c
                        (Exec.omitted_due_to_size_limit 128))
                else item)
              expected
          in
          let bounded =
            Exec.bound_executed_tool_calls_for_message items budget
          in
          bounded = expected
          && Exec.metadata_bytes bounded <= budget
          && Exec.bound_executed_tool_calls_for_message bounded budget
             = expected)
        [ ([ 1024; 512 ], 0); ([ 512; 1024 ], 1) ] );
    ( "message_budget_drops_only_the_sources_needed_to_fit",
      let items =
        List.map
          (fun id ->
            let recorded =
              call ("tool_" ^ id) (parse {|{"query":"kept"}|})
            in
            let recorded =
              fst
                (Exec.set_tool_result_sources recorded
                   (Exec.tool_result_sources_new
                      [ source "test_resource" id ]))
            in
            let recorded =
              Exec.set_tool_result_metadata recorded
                (Exec.tool_result_metadata_new resource_only_metadata)
            in
            Some
              (Exec.mark_tool_calls_complete
                 (Exec.set_tool_call_cell_id
                    (passthrough_with_calls [ recorded ])
                    id)))
          [ "first"; "second" ]
      in
      let expected =
        List.mapi
          (fun index item ->
            if index = 0 then
              with_first_call item (fun c ->
                  { c with Exec.etc_tool_result_sources = None })
            else item)
          items
      in
      let budget = Exec.metadata_bytes expected in
      Exec.metadata_bytes items > budget
      && Exec.bound_executed_tool_calls_for_message items budget = expected
      && Exec.bound_executed_tool_calls_for_message expected budget
         = expected );
    ( "message_budget_removes_generic_fields_before_resources_in_the_same_output",
      List.for_all
        (fun generic ->
          let metadata_values =
            [
              J.obj
                [
                  ( "openai/resource_access",
                    J.some
                      (J.obj
                         [
                           ( "opaque",
                             J.some (J.String (repeat "\xc3\xa9" 256)) );
                         ]) );
                ];
              generic;
              generic;
            ]
          in
          let calls =
            List.map
              (fun metadata ->
                Exec.set_tool_result_metadata
                  (call "read" (parse "{}"))
                  (Exec.tool_result_metadata_new metadata))
              metadata_values
          in
          let item =
            Some
              (Exec.mark_tool_calls_complete
                 (Exec.set_tool_call_cell_id
                    (passthrough_with_calls calls)
                    "cell"))
          in
          let expected =
            map_item item (fun passthrough ->
                match passthrough.Exec.pt_executed_tool_calls with
                | Some calls ->
                    { passthrough with
                      Exec.pt_executed_tool_calls =
                        Some
                          (List.mapi
                             (fun index c ->
                               if index = 1 then
                                 Exec.set_tool_result_metadata c
                                   Exec.tool_result_metadata_default
                               else c)
                             calls) }
                | None -> passthrough)
          in
          let budget = Exec.executed_tool_call_metadata_bytes expected in
          Exec.bound_executed_tool_calls_for_message [ item ] budget
          = [ expected ])
        [ parse "{}"; J.Null; J.String "omitted_due_to_size_limit" ] );
    ( "message_budget_preserves_call_inventory_when_arguments_are_truncated",
      let arguments =
        J.obj
          [ ("payload", J.some (J.String (repeat "\xc3\xa9" 256))) ]
      in
      let argument_bytes = String.length (J.to_string arguments) in
      let first =
        Exec.set_tool_result_metadata
          (call "first_\xc3\xa9\"" arguments)
          (Exec.tool_result_metadata_new
             (parse {|{"openai/resource_access":{"resources":["R1"]}}|}))
      in
      let exec_item =
        passthrough_with_calls [ first; call "second" arguments ]
      in
      let decorate passthrough =
        let passthrough =
          Exec.mark_tool_calls_complete
            (Exec.set_tool_call_cell_id passthrough "cell_\xc3\xa9\"")
        in
        { passthrough with
          Exec.pt_turn_id = Some "turn_\xc3\xa9\"";
          Exec.pt_create_time = Some "123" }
      in
      let original =
        [ Some (decorate exec_item); Some (decorate Exec.passthrough_default) ]
      in
      let original_metadata_bytes = Exec.metadata_bytes original in
      List.for_all
        (fun budget ->
          let expected =
            if budget = 0 then
              List.map
                (fun item ->
                  match item with
                  | Some passthrough ->
                      Exec.clear_executed_tool_calls passthrough
                  | None -> None)
                original
            else
              List.mapi
                (fun index item ->
                  if index = 0 then
                    with_first_call item (fun c ->
                        Exec.set_truncation c argument_bytes
                          (argument_bytes
                          - (original_metadata_bytes - budget))
                          None)
                  else item)
                original
          in
          let bounded =
            Exec.bound_executed_tool_calls_for_message original budget
          in
          let bounded_metadata_bytes = Exec.metadata_bytes bounded in
          let wire_len items =
            String.length
              (J.to_string
                 (J.Array
                    (List.mapi
                       (fun index item ->
                         item_json
                           (if index = 0 then "exec" else "wait")
                           item)
                       items)))
          in
          bounded = expected && bounded_metadata_bytes <= budget
          && wire_len original - wire_len bounded
             = original_metadata_bytes - bounded_metadata_bytes)
        [
          original_metadata_bytes - 64;
          original_metadata_bytes - (argument_bytes - 128);
          0;
        ] );
    ( "message_budget_carries_argument_savings_across_outputs",
      let arguments =
        J.obj
          [
            ( "payload",
              J.some (J.String (repeat "\xc3\xa9\"" 256)) );
          ]
      in
      let argument_bytes = String.length (J.to_string arguments) in
      let decorate calls =
        Some
          (Exec.mark_tool_calls_complete
             (Exec.set_tool_call_cell_id
                (passthrough_with_calls calls)
                "cell"))
      in
      let items =
        [
          decorate
            [ call "first" arguments; call "small" (parse "{}") ];
          decorate
            [ call "second" arguments; call "kept" arguments ];
        ]
      in
      let expected =
        List.mapi
          (fun index item ->
            if index = 0 then
              with_first_call item (fun c ->
                  Exec.set_truncation c argument_bytes 0 None)
            else item)
          items
      in
      let remaining_overage = 256 in
      let budget = Exec.metadata_bytes expected - remaining_overage in
      let expected =
        List.mapi
          (fun index item ->
            if index = 1 then
              with_first_call item (fun c ->
                  Exec.set_truncation c argument_bytes
                    (argument_bytes - remaining_overage)
                    None)
            else item)
          expected
      in
      let bounded =
        Exec.bound_executed_tool_calls_for_message items budget
      in
      bounded = expected && Exec.metadata_bytes bounded <= budget );
    ( "inventory_loss_still_clears_completeness",
      List.for_all
        (fun (omitted_calls, original_name_bytes) ->
          let recorded =
            Exec.set_truncation_with_name
              (call "test_tool" (parse "{}"))
              9000 0 omitted_calls original_name_bytes
          in
          let item =
            Some
              (Exec.mark_tool_calls_complete
                 (passthrough_with_calls [ recorded ]))
          in
          match Exec.normalize_executed_tool_call_completeness [ item ] with
          | [ Some passthrough ] ->
              passthrough.Exec.pt_tool_calls_complete = None
          | _ -> false)
        [ (Some 1, None); (None, Some 20) ] );
    ( "result_metadata_shedding_keeps_smaller_results_within_one_output",
      let budget = 2 * 1024 * 1024 in
      List.for_all
        (fun (metadata_values, reduced_index, replacement) ->
          let metadata_values =
            metadata_values
            @ List.init 6 (fun _ ->
                  J.obj
                    [
                      ( "padding",
                        J.some (J.String (repeat "x" 17000)) );
                    ])
          in
          let name_padding =
            (budget - (128 * 1024)) / List.length metadata_values
          in
          let calls =
            List.mapi
              (fun index metadata ->
                let recorded =
                  call
                    (Printf.sprintf "tool_%d%s" index
                       (repeat "x" name_padding))
                    (J.obj
                       [
                         ( "argument",
                           J.some (J.Number (string_of_int index)) );
                       ])
                in
                let recorded =
                  fst
                    (Exec.set_tool_result_sources recorded
                       (Exec.tool_result_sources_new
                          [
                            source "test_resource"
                              (Printf.sprintf "R%d" index);
                          ]))
                in
                Exec.set_tool_result_metadata recorded
                  (Exec.tool_result_metadata_new metadata))
              metadata_values
          in
          let item =
            Some
              (Exec.mark_tool_calls_complete
                 (Exec.set_tool_call_cell_id
                    (passthrough_with_calls calls)
                    "exec"))
          in
          let replacement =
            match replacement with
            | Some metadata -> metadata
            | None ->
                Exec.omitted_due_to_size_limit
                  (Exec.executed_tool_call_metadata_bytes item - budget)
          in
          let expected =
            map_item item (fun passthrough ->
                match passthrough.Exec.pt_executed_tool_calls with
                | Some calls ->
                    { passthrough with
                      Exec.pt_executed_tool_calls =
                        Some
                          (List.mapi
                             (fun index c ->
                               if index = reduced_index then
                                 Exec.set_tool_result_metadata c replacement
                               else c)
                             calls) }
                | None -> passthrough)
          in
          let bounded =
            Exec.bound_executed_tool_calls_for_message [ item ] budget
          in
          Exec.executed_tool_call_metadata_bytes item > budget
          && bounded = [ expected ]
          && Exec.metadata_bytes bounded <= budget
          && Exec.bound_executed_tool_calls_for_message bounded budget
             = [ expected ])
        [
          ( [
              parse "{}";
              J.obj
                [
                  ( "value",
                    J.some (J.String (repeat "\xc3\xa9" 10000)) );
                ];
              J.obj
                [
                  ( "value",
                    J.some (J.String (repeat "\xc3\xa9" 10000)) );
                ];
            ],
            1,
            None );
          ( [
              parse "{}";
              J.obj
                [ ("value", J.some (J.String (repeat "x" 8000))) ];
              J.obj
                [ ("value", J.some (J.String (repeat "\x00" 4500))) ];
            ],
            2,
            None );
          ( [
              parse "{}";
              J.obj
                [ ("value", J.some (J.String (repeat "x" 8000))) ];
              J.obj
                [
                  ("value", J.some (J.String (repeat "\x00" 4500)));
                  ("openai/resource_access", J.some resource_access_value);
                ];
            ],
            2,
            Some (Exec.tool_result_metadata_new resource_only_metadata) );
        ] );
  ]


let checks = checks_sanitized @ checks_executed_1 @ checks_executed_2

let check_count = List.length checks
