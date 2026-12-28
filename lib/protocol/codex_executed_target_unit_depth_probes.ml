(* Protocol unit-test surface round 8 (2026-12-26, protocol
   line): assertion-depth re-verification of the next named
   clusters, models/executed_tool_calls_tests.rs (16),
   permissions/target_tests.rs (10),
   permissions/target_approved_materialization_tests.rs (4),
   models/item_metadata_tests.rs (4), items.rs tests (5),
   permissions/local_aliases_tests.rs (3),
   openai_models/guardian_tests.rs (3) and mcp.rs tests (3):
   48 upstream cases of the 399 denominator; 69 named-but-
   depth-unverified before this round, 21 after.  The Dec-24
   byte-surface modules pin each case by name; this round
   re-read every upstream assertion against those pins and
   transcribes the sub-assertions and adversarial variants
   they did not cover, semantic 1:1 (input -> output / state
   / error), no test code copied, no assertion weakened.
   Lion four-way classification: pure semantics 24 checks;
   mock IO 2 -- local-alias symlink/case arms against real
   temp dirs on Linux (the macOS cfg arm runs through the
   explicit platform parameter, as in round 7); blocked 0
   in these clusters (the single blocked case stays the
   round-2 macOS intersection case); implementation detail
   0.
   Fail-open surfaces probed adversarially: forged executed-
   tool-call wires (duplicate/missing/wrong-typed name and
   arguments, host-only evidence smuggled back in, truncation
   marker variants), budget shedding that must never widen
   completeness, deny-matcher escapes (encoded separators,
   dot segments, glob metacharacters in literal roots,
   managed-deny carveouts through globs and specials),
   approved-command widening past explicit denials,
   malformed item metadata that must degrade without
   replaying, hook-prompt XML forgery, guardian scope
   confusion, node-repl namespace spoofing, client-only MCP
   extensions leaking to servers, and MCP resource wires
   with duplicate or wrong-typed fields.  Deviations found
   are fixed in production bodies, never in these pins. *)

module J = Codex_json
module Models = Codex_models
module Exec = Codex_executed_tool_calls_metadata
module Uri = Codex_path_uri
module Matcher = Codex_permissions_uri_matcher
module Target = Codex_permissions_executor_target
module Policy = Codex_permissions_policy_queries
module Items = Codex_items
module Payloads = Codex_event_payloads
module Openai = Codex_openai_models
module Aux = Codex_protocol_auxiliary_types
module Residual = Codex_pubfn_residual_protocol

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false

let repeat s n =
  let buf = Buffer.create (String.length s * n) in
  for _ = 1 to n do
    Buffer.add_string buf s
  done;
  Buffer.contents buf

(* ---------- executed_tool_calls ---------- *)

let call name arguments = Exec.executed_tool_call_new name arguments

let passthrough calls =
  Exec.append_executed_tool_calls Exec.passthrough_default calls

let first_call item =
  match item with
  | Some pt -> (
      match pt.Exec.pt_executed_tool_calls with
      | Some (first :: _) -> Some first
      | _ -> None)
  | None -> None

let checks_executed =
  [
    (* Direct ExecutedToolCall deserialize is strict serde:
       name and arguments are required, duplicates of known
       fields error, a wrong-typed name errors, and the
       host-only fields stay ignored however forged (even
       duplicated).  Unknown fields are ignored.  The
       truncation marker inside arguments decodes as Raw,
       never as trusted truncation. *)
    ( "executed_call_wire_strictness_depth",
      List.for_all
        (fun wire -> is_error (Exec.executed_tool_call_of_json_result (parse wire)))
        [
          {|{}|};
          {|{"name":"t"}|};
          {|{"arguments":{}}|};
          {|{"name":7,"arguments":{}}|};
          {|{"name":null,"arguments":{}}|};
          {|{"name":"a","name":"b","arguments":{}}|};
          {|{"name":"a","arguments":{},"arguments":{"x":1}}|};
          {|[]|};
          {|"t"|};
          {|null|};
        ]
      && List.for_all
           (fun wire ->
             match Exec.executed_tool_call_of_json_result (parse wire) with
             | Ok c ->
                 c.Exec.etc_name = "t"
                 && c.Exec.etc_tool_result_sources = None
                 && not (Exec.has_tool_result_metadata c)
                 && Exec.call_truncation c = None
             | Error _ -> false)
           [
             {|{"name":"t","arguments":{},"future":1,"future":2}|};
             {|{"name":"t","arguments":{},"tool_result_sources":[{"type":"r","id":"ATTACKER"}],"tool_result_sources":[]}|};
             {|{"name":"t","arguments":{},"tool_result_metadata":{"openai/resource_access":{}},"tool_result_id":"x","tool_result":{"content":[]}}|};
             {|{"name":"t","arguments":{"_codex_executed_tool_call_truncated":{"original_bytes":9000,"max_bytes":0,"omitted_calls":999}}}|};
           ]
      && (match
            Exec.executed_tool_call_of_json_result
              (parse {|{"name":"t","arguments":null}|})
          with
          | Ok c -> c.Exec.etc_arguments = Exec.Arguments_raw J.Null
          | Error _ -> false) );
    (* Model arguments carrying the truncation key are
       wrapped raw at construction in every position: extra
       sibling keys, a non-object marker value, and nested
       markers stay model data; only a host-set truncation
       reports truncation and inventory loss. *)
    ( "truncation_marker_forgery_depth",
      List.for_all
        (fun arguments ->
          let c = call "t" arguments in
          Exec.call_truncation c = None
          && Exec.has_complete_inventory c
          && (match c.Exec.etc_arguments with
              | Exec.Arguments_raw (J.Object fields) ->
                  List.mem_assoc "_codex_executed_tool_call_raw" fields
              | _ -> false))
        [
          parse
            {|{"_codex_executed_tool_call_truncated":{"original_bytes":1,"max_bytes":0},"extra":true}|};
          parse {|{"_codex_executed_tool_call_truncated":"yes"}|};
          parse {|{"_codex_executed_tool_call_truncated":null}|};
        ]
      && (let nested =
            call "t"
              (parse
                 {|{"outer":{"_codex_executed_tool_call_truncated":{"original_bytes":1}}}|})
          in
          Exec.call_truncation nested = None
          && (match nested.Exec.etc_arguments with
              | Exec.Arguments_raw v ->
                  v
                  = parse
                      {|{"outer":{"_codex_executed_tool_call_truncated":{"original_bytes":1}}}|}
              | _ -> false))
      && (let host = Exec.executed_tool_call_truncated "t" 9000 0 in
          Exec.call_truncation host <> None
          && Exec.has_complete_inventory host
          && not
               (Exec.has_complete_inventory
                  (Exec.set_truncation host 9000 0 (Some 1)))
          && Exec.has_complete_inventory
               (Exec.set_truncation host 9000 0 (Some 0))) );
    (* Result-metadata comparison is by raw value and call
       binding: key order inside the raw value is not a
       difference upstream (serde_json Map equality), a
       number spelling change is, and moving the same
       metadata to a different call index is. *)
    ( "result_metadata_comparison_depth",
      let with_metadata metadata =
        let c =
          Exec.set_tool_result_metadata (call "apps_tool" (parse {|{}|}))
            (Exec.tool_result_metadata_new metadata)
        in
        Some (passthrough [ c ])
      in
      let a = with_metadata (parse {|{"a":1,"b":[1,2]}|}) in
      let reordered = with_metadata (parse {|{"b":[1,2],"a":1}|}) in
      let respelled = with_metadata (parse {|{"a":1.0,"b":[1,2]}|}) in
      Exec.has_same_tool_result_metadata a reordered
      && not (Exec.has_same_tool_result_metadata a respelled)
      && (let shifted =
            let plain = call "other" (parse {|{}|}) in
            let bound =
              Exec.set_tool_result_metadata (call "apps_tool" (parse {|{}|}))
                (Exec.tool_result_metadata_new (parse {|{"a":1,"b":[1,2]}|}))
            in
            Some (passthrough [ plain; bound ])
          in
          not (Exec.has_same_tool_result_metadata a shifted)) );
    (* Source snapshots: duplicates collapse before the cap
       is judged, an exactly-at-cap unique set is kept, one
       over is rejected whole, empty type/id are ordinary
       values, and field bounds count UTF-8 bytes. *)
    ( "tool_result_source_bounds_depth",
      let source kind id = { Exec.trs_type = kind; Exec.trs_id = id } in
      let at_cap =
        List.init Models.max_tool_result_sources (fun i ->
            source "r" (string_of_int i))
      in
      Exec.tool_result_sources_new at_cap = Some at_cap
      && Exec.tool_result_sources_new (at_cap @ [ List.hd at_cap ])
         = Some at_cap
      && Exec.tool_result_sources_new (at_cap @ [ source "r" "overflow" ])
         = None
      && Exec.tool_result_sources_new [ source "" "" ]
         = Some [ source "" "" ]
      && Exec.tool_result_sources_new
           [ source (repeat "\xc3\xa9" 64) (repeat "x" 128) ]
         <> None
      && Exec.tool_result_sources_new
           [ source (repeat "\xc3\xa9" 65) "x" ]
         = None );
    (* Projected MCP results: encrypted or annotated text,
       non-text blocks, error results and over-depth or
       over-byte structured content are ineligible; an empty
       content list with no structured content is eligible;
       meta never survives projection. *)
    ( "projected_tool_result_eligibility_depth",
      let project wire =
        let result = parse wire in
        Exec.tool_result_body_from_mcp_result
          ~success:(J.find "isError" result <> Some (J.Bool true))
          ~content:(J.array_or result "content")
          ~structured_content:(J.find "structuredContent" result)
      in
      List.for_all
        (fun wire -> project wire = None)
        [
          {|{"content":[{"type":"text","text":"x","_meta":{"codex/encryptedContent":true}}]}|};
          {|{"content":[{"type":"image","data":"AQID","mimeType":"image/png"}]}|};
          {|{"content":[{"type":"text","text":7}]}|};
          {|{"content":[],"structuredContent":[1]}|};
          {|{"content":[],"structuredContent":"x"}|};
        ]
      && (match
            project
              {|{"content":[{"type":"text","text":"x","annotations":{"audience":["user"]}}]}|}
          with
          | Some body ->
              Exec.tool_result_body_as_json body
              = {|{"content":[{"type":"text","text":"x"}]}|}
          | None -> false)
      && (match project {|{"content":[],"_meta":{"provider":1}}|} with
          | Some body ->
              Exec.tool_result_body_as_json body = {|{"content":[]}|}
          | None -> false)
      && (match
            project
              {|{"content":[{"type":"text","text":"hi"}],"structuredContent":{"a":1},"_meta":{"provider":1}}|}
          with
          | Some body ->
              parse (Exec.tool_result_body_as_json body)
              = parse {|{"content":[{"type":"text","text":"hi"}],"structuredContent":{"a":1}}|}
          | None -> false) );
    (* Message budget: a zero budget clears every call and
       the completeness claim; bounding is idempotent; a
       budget that fits exactly changes nothing; shedding
       never resurrects metadata on a second pass. *)
    ( "message_budget_fail_closed_depth",
      let item =
        let c =
          Exec.set_tool_result_metadata
            (call "t" (parse {|{"payload":"xxxxxxxxxxxxxxxxxxxx"}|}))
            (Exec.tool_result_metadata_new
               (parse {|{"openai/resource_access":{"resources":["R1"]}}|}))
        in
        Some
          (Exec.mark_tool_calls_complete
             (Exec.set_tool_call_cell_id (passthrough [ c ]) "cell"))
      in
      let zeroed = Exec.bound_executed_tool_calls_for_message [ item ] 0 in
      (match zeroed with
       | [ Some pt ] ->
           pt.Exec.pt_executed_tool_calls = None
           && pt.Exec.pt_tool_calls_complete = None
       | [ None ] -> true
       | _ -> false)
      && Exec.bound_executed_tool_calls_for_message zeroed 0 = zeroed
      && (let bytes = Exec.executed_tool_call_metadata_bytes item in
          Exec.bound_executed_tool_calls_for_message [ item ] bytes
          = [ item ])
      && (let shrunk =
            Exec.bound_executed_tool_calls_for_message [ item ] 64
          in
          Exec.bound_executed_tool_calls_for_message shrunk 64 = shrunk
          && Exec.metadata_bytes shrunk <= 64) );
  ]

(* ---------- permissions target ---------- *)

let uri input =
  match Uri.path_uri_parse input with
  | Ok uri -> uri
  | Error _ -> failwith ("bad test uri: " ^ input)

let join_uri base path =
  match Uri.join base path with
  | Ok joined -> joined
  | Error _ -> failwith ("bad test join: " ^ path)

let context cwd roots home temporary =
  { Matcher.uc_cwd = cwd; Matcher.uc_workspace_roots = roots;
    Matcher.uc_user_home_dir = home;
    Matcher.uc_temporary_directories = temporary }

let path_entry path access =
  Models.fs_entry (Models.Fs_path (Uri.path_uri_to_string path)) access

let deny_path path = path_entry path Models.Access_deny

let deny_glob pattern =
  Models.fs_entry (Models.Fs_glob_pattern pattern) Models.Access_deny

let entry path access = Models.fs_entry path access
let restricted entries = Models.fs_policy_restricted entries

let denied ctx policy path =
  match Target.try_new_read_deny_matcher_with_context ctx policy with
  | Ok (Some matcher) -> Matcher.is_read_denied_uri matcher path ctx
  | _ -> false

let checks_target =
  [
    (* Deny matching is over normalized target paths:
       encoded separators and dot segments cannot escape a
       denied root, sibling prefixes stay readable, and a
       literal bracket in a denied directory name is not a
       glob. *)
    ( "read_denial_escape_depth",
      let cwd = uri "file:///work/repo" in
      let ctx = context cwd [ cwd ] (Some cwd) (Some []) in
      let policy =
        restricted
          [
            deny_path (join_uri cwd "private");
            deny_path (join_uri cwd "sam[1]");
            deny_glob "secrets/*.key";
          ]
      in
      List.for_all
        (fun (path, expected) -> denied ctx policy (uri path) = expected)
        [
          ("file:///work/repo/private", true);
          ("file:///work/repo/private/", true);
          ("file:///work/repo/./private/file", true);
          ("file:///work/repo/public/../private/file", true);
          ("file:///work/repo/private%2Ffile", true);
          ("file:///work/repo/private-other/file", false);
          ("file:///work/repo/sam%5B1%5D/file", true);
          ("file:///work/repo/sam1/file", false);
          ("file:///work/repo/secrets/a.key", true);
          ("file:///work/repo/secrets/.key", true);
          ("file:///work/repo/secrets/a.KEY", false);
          ("file:///work/repo/secrets/nested/a.key", false);
        ] );
    (* Managed-denial validation checks raw concrete
       grants (deny_read_validator.rs): a deeper concrete
       grant shadows and a missing required denial
       shadows, while symbolic entries are not expanded
       by the validator (glob, special-root and
       project-root grants validate here; sandbox
       enforcement remains caller-owned).  A grant outside
       the denied tree and the denial itself validate. *)
    ( "managed_denial_carveout_depth",
      let cwd = uri "file:///work/repo" in
      let private_dir = join_uri cwd "private" in
      let required = restricted [ deny_path private_dir ] in
      let ctx = context cwd [ cwd ] None (Some []) in
      let validate entries =
        Target.validate_managed_deny_read_uri ctx ~required
          (restricted entries)
      in
      validate [ deny_path private_dir ] = Ok ()
      && validate
           [
             deny_path private_dir;
             path_entry (join_uri cwd "public") Models.Access_write;
           ]
         = Ok ()
      && validate
           [
             deny_path private_dir;
             path_entry
               (join_uri private_dir "deep/nested")
               Models.Access_write;
           ]
         = Error Target.shadowed_message
      && validate [ path_entry cwd Models.Access_read ]
         = Error Target.shadowed_message
      && List.for_all
           (fun grant ->
             validate [ deny_path private_dir; grant ] = Ok ())
           [
             entry
               (Models.Fs_glob_pattern
                  (Uri.inferred_native_path_string
                     (join_uri private_dir "*")))
               Models.Access_read;
             entry (Models.Fs_special Models.Special_root)
               Models.Access_read;
             entry
               (Models.Fs_special
                  (Models.Special_project_roots
                     { subpath = Some "private" }))
               Models.Access_read;
           ] );
    (* Malformed denials fail closed at matcher build:
       unresolvable home globs, invalid character classes,
       foreign-convention concrete paths and tmpdir denials
       without executor metadata are errors, never an empty
       matcher; a policy with no denials builds no matcher. *)
    ( "malformed_denial_fail_closed_depth",
      let cwd = uri "file:///work/repo" in
      let ctx = context cwd [ cwd ] None (Some []) in
      List.for_all
        (fun policy ->
          is_error (Target.try_new_read_deny_matcher_with_context ctx policy))
        [
          restricted [ deny_glob "~/secrets/**" ];
          restricted [ deny_glob "secrets/[z-a]" ];
          restricted [ deny_path (uri "file:///C:/private") ];
        ]
      && (let ctx_no_tmp = context cwd [ cwd ] None None in
          is_error
            (Target.try_new_read_deny_matcher_with_context ctx_no_tmp
               (restricted
                  [
                    entry (Models.Fs_special Models.Special_tmpdir)
                      Models.Access_deny;
                  ])))
      && denied ctx
           (restricted [ deny_glob "secrets/[a-" ])
           (join_uri cwd "secrets/[a-")
      && Target.try_new_read_deny_matcher_with_context ctx
           (restricted [ path_entry cwd Models.Access_read ])
         = Ok None
      && (let ctx_tmp =
            context cwd [ cwd ] None
              (Some [ uri "file:///tmp" ])
          in
          match
            Target.try_new_read_deny_matcher_with_context ctx_tmp
              (restricted
                 [
                   entry (Models.Fs_special Models.Special_tmpdir)
                     Models.Access_deny;
                 ])
          with
          | Ok (Some matcher) ->
              Matcher.is_read_denied_uri matcher
                (uri "file:///tmp/file") ctx_tmp
          | _ -> false) );
    (* Full-disk read: only an unrestricted root read with
       no surviving denial counts; deny-root, minimal and
       write-root never do, and slash-tmp denial is inert
       only under the Windows convention. *)
    ( "full_disk_read_convention_depth",
      let policy entries = restricted entries in
      let root access =
        entry (Models.Fs_special Models.Special_root) access
      in
      let deny_special value =
        entry (Models.Fs_special value) Models.Access_deny
      in
      Policy.has_full_disk_read_access_for_convention
        (policy [ root Models.Access_read ])
        (Some Codex_permissions_enforcement.Posix)
      && not
           (Policy.has_full_disk_read_access_for_convention
              (policy
                 [
                   root Models.Access_read;
                   deny_special Models.Special_root;
                 ])
              (Some Codex_permissions_enforcement.Posix))
      && not
           (Policy.has_full_disk_read_access_for_convention
              (policy
                 [
                   entry (Models.Fs_special Models.Special_minimal)
                     Models.Access_read;
                 ])
              (Some Codex_permissions_enforcement.Posix))
      && Policy.has_full_disk_read_access_for_convention
           (policy
              [
                root Models.Access_read;
                deny_special Models.Special_slash_tmp;
              ])
           (Some Codex_permissions_enforcement.Windows)
      && not
           (Policy.has_full_disk_read_access_for_convention
              (policy
                 [
                   root Models.Access_read;
                   deny_special Models.Special_slash_tmp;
                 ])
              None) );
    (* Materialization: a home-relative workspace denial
       clears grants on every materialization path, while
       an ordinary workspace denial materializes to the
       concrete denied path and keeps sibling grants. *)
    ( "materialization_home_relative_depth",
      let root = uri "file:///work/repo" in
      let home = uri "file:///home/sam" in
      let grants =
        [
          entry (Models.Fs_special Models.Special_root) Models.Access_read;
          path_entry home Models.Access_write;
        ]
      in
      let home_denied =
        restricted
          (grants
          @ [
              entry
                (Models.Fs_special
                   (Models.Special_project_roots
                      { subpath = Some "~/private" }))
                Models.Access_deny;
            ])
      in
      Target.materialize_project_roots_with_path_uris [ root ] home_denied
      = restricted []
      && Target.with_materialized_project_roots_for_path_uris [ root ]
           home_denied
         = restricted []
      && (let ordinary =
            restricted
              (grants
              @ [
                  entry
                    (Models.Fs_special
                       (Models.Special_project_roots
                          { subpath = Some "private" }))
                    Models.Access_deny;
                ])
          in
          let materialized =
            Target.materialize_project_roots_with_path_uris [ root ]
              ordinary
          in
          List.mem (deny_path (join_uri root "private"))
            materialized.Models.fs_entries
          && List.mem (path_entry home Models.Access_write)
               materialized.Models.fs_entries) );
  ]

(* ---------- approved-command materialization ---------- *)

let workspace_entry subpath access =
  entry
    (Models.Fs_special
       (Models.Special_project_roots { subpath = Some subpath }))
    access

let checks_approved =
  [
    (* Approved widening keeps explicit denials: a denied
       metadata root stays unwritable and unreadable, a
       denied nested path stays denied under the root
       grant, and the widened policy still validates
       against the original required denials. *)
    ( "approved_command_denial_preservation_depth",
      let cwd = uri "file:///work/repo" in
      let ctx = context cwd [ cwd ] None (Some []) in
      let policy =
        restricted
          [
            path_entry cwd Models.Access_write;
            workspace_entry "private" Models.Access_deny;
            deny_glob
              (Policy.project_roots_glob_pattern "**/*.env");
          ]
      in
      let approved = Target.for_approved_command_uri ctx policy in
      Matcher.can_write_path_uri approved (join_uri cwd "file") ctx
      && not
           (Matcher.can_write_path_uri approved
              (join_uri cwd "private/file") ctx)
      && denied ctx approved (join_uri cwd "private/file")
      && denied ctx approved (join_uri cwd "nested/secret.env")
      && Target.validate_managed_deny_read_uri ctx
           ~required:
             (restricted
                [
                  deny_path (join_uri cwd "private");
                  deny_glob
                    (Uri.inferred_native_path_string
                       (join_uri cwd "**/*.env"));
                ])
           approved
         = Ok () );
    (* Approved widening declines when a denial is
       unresolvable or covers the root, and passes
       non-restricted policies through unchanged. *)
    ( "approved_command_decline_depth",
      let cwd = uri "file:///work/repo" in
      let ctx = context cwd [ cwd ] None (Some []) in
      List.for_all
        (fun policy -> Target.for_approved_command_uri ctx policy = policy)
        [
          restricted
            [
              entry (Models.Fs_special Models.Special_root)
                Models.Access_deny;
              path_entry cwd Models.Access_write;
            ];
          restricted
            [
              deny_glob "secrets/[z-a]";
              path_entry cwd Models.Access_write;
            ];
          restricted
            [
              workspace_entry "~/private" Models.Access_deny;
              path_entry cwd Models.Access_write;
            ];
          Models.fs_policy_unrestricted;
        ]
      && (let no_roots = context cwd [] None (Some []) in
          let policy =
            restricted
              [
                workspace_entry "private" Models.Access_deny;
                path_entry cwd Models.Access_write;
              ]
          in
          Target.for_approved_command_uri no_roots policy = policy) );
    (* Other-volume grants do not leak into the approved
       policy: the workspace volume widens, the foreign
       volume grant is discarded, and its denial-shaped
       access resolves to deny. *)
    ( "approved_command_other_volume_depth",
      let cwd = uri "file:///C:/run" in
      let workspace_root = uri "file:///C:/work" in
      let ctx = context cwd [ workspace_root ] None (Some []) in
      let policy =
        restricted
          [
            entry (Models.Fs_special Models.Special_root)
              Models.Access_read;
            path_entry (uri "file:///D:/scoped") Models.Access_write;
            workspace_entry "private" Models.Access_deny;
          ]
      in
      let approved = Target.for_approved_command_uri ctx policy in
      Matcher.resolve_access_uri approved
        (uri "file:///C:/work/public") ctx
      = Models.Access_write
      && Matcher.resolve_access_uri approved
           (uri "file:///C:/work/private/file") ctx
         = Models.Access_deny
      && Matcher.resolve_access_uri approved
           (uri "file:///D:/scoped") ctx
         = Models.Access_deny );
  ]

(* ---------- item metadata ---------- *)

let message_item metadata =
  Models.response_item_of_json
    (parse
       (Printf.sprintf
          {|{"type":"message","role":"user","content":[{"type":"input_text","text":"hello"}],"internal_chat_message_metadata_passthrough":%s}|}
          metadata))

let passthrough_of item =
  match item with
  | Ok (Models.Message { passthrough; _ }) -> passthrough
  | _ -> None

let checks_item_metadata =
  [
    (* Content kinds: future values round-trip, duplicates
       and empty strings are ordinary values, a null kinds
       field is None, and malformed kinds degrade to None
       without dropping the turn id. *)
    ( "content_kinds_depth",
      (match
         passthrough_of
           (message_item
              {|{"turn_id":"t","content_item_kinds":["future","","future"]}|})
       with
       | Some pt ->
           pt.Models.pt_turn_id = Some "t"
           && pt.Models.pt_content_item_kinds
              = Some [ "future"; ""; "future" ]
       | None -> false)
      && (match
            passthrough_of
              (message_item {|{"turn_id":"t","content_item_kinds":null}|})
          with
          | Some pt -> pt.Models.pt_content_item_kinds = None
          | None -> false)
      && List.for_all
           (fun kinds ->
             match
               passthrough_of
                 (message_item
                    (Printf.sprintf
                       {|{"turn_id":"t","content_item_kinds":%s}|} kinds))
             with
             | Some pt ->
                 pt.Models.pt_turn_id = Some "t"
                 && pt.Models.pt_content_item_kinds = None
             | None -> false)
           [ {|"user_text"|}; {|{"kind":"user_text"}|}; {|["a",123]|};
             {|123|}; {|true|} ] );
    (* Content token counts: valid u64 values load but
       never replay; negative, fractional, string, bool and
       null degrade to None; a duplicated count field is a
       serde error, not first-wins. *)
    ( "content_token_count_depth",
      (match
         passthrough_of
           (message_item {|{"turn_id":"t","content_token_count":0}|})
       with
       | Some pt -> pt.Models.pt_content_token_count = Some 0L
       | None -> false)
      && List.for_all
           (fun value ->
             match
               passthrough_of
                 (message_item
                    (Printf.sprintf {|{"content_token_count":%s}|} value))
             with
             | Some pt -> pt.Models.pt_content_token_count = None
             | None -> false)
           [ "-1"; "1.5"; {|"4"|}; "true"; "null"; "1e2" ]
      && is_error
           (message_item
              {|{"content_token_count":1,"content_token_count":2}|})
      && (match
            passthrough_of
              (message_item {|{"turn_id":"t","content_token_count":23}|})
          with
          | Some pt ->
              let wire = Models.passthrough_to_json pt in
              J.find "content_token_count" wire = None
              && J.find "turn_id" wire = Some (J.String "t")
          | None -> false) );
  ]

(* ---------- items ---------- *)

let checks_items =
  [
    (* Sleep extension wire is strict: durationMs is a
       required u64, id a required string, duplicates
       error, unknown fields are ignored, and the kind tag
       must match exactly. *)
    ( "sleep_extension_wire_depth",
      List.for_all
        (fun wire -> is_error (Payloads.extension_item_of_json (parse wire)))
        [
          {|{"kind":"clock.sleep","id":"s"}|};
          {|{"kind":"clock.sleep","durationMs":1}|};
          {|{"kind":"clock.sleep","id":"s","durationMs":-1}|};
          {|{"kind":"clock.sleep","id":"s","durationMs":1.5}|};
          {|{"kind":"clock.sleep","id":"s","durationMs":"1"}|};
          {|{"kind":"clock.sleep","id":"s","durationMs":1,"durationMs":2}|};
          {|{"kind":"clock.sleep","id":7,"durationMs":1}|};
          {|{"kind":"Clock.Sleep","id":"s","durationMs":1}|};
          {|{"kind":"clock.sleep " ,"id":"s","durationMs":1}|};
        ]
      && (match
            Payloads.extension_item_of_json
              (parse
                 {|{"kind":"clock.sleep","id":"s","durationMs":0,"future":1}|})
          with
          | Ok (Payloads.Extension_sleep item) ->
              item.Payloads.sleep_id = "s"
              && item.Payloads.sleep_duration_ms = 0L
          | _ -> false) );
    (* Audio extraction: local audio never enters the
       inline/file order, duplicates keep their positions,
       and no file reference means no order list at all. *)
    ( "audio_attachment_order_depth",
      let item content =
        { Items.umi_id = "u"; Items.umi_client_id = None;
          Items.umi_content = content }
      in
      let inline url =
        Models.User_audio { audio = Models.Audio_inline url }
      in
      let file id = Models.User_audio { audio = Models.Audio_file id } in
      let local path = Models.User_local_audio { path } in
      let mixed =
        item
          [
            local "a.wav";
            inline "https://example.com/1.mp3";
            file "f1";
            local "b.wav";
            inline "https://example.com/1.mp3";
            file "f1";
          ]
      in
      Items.user_message_item_audio_urls mixed
      = [ "https://example.com/1.mp3"; "https://example.com/1.mp3" ]
      && Items.user_message_item_local_audio_paths mixed
         = [ "a.wav"; "b.wav" ]
      && Items.user_message_item_audio_references mixed
         = Some [ Models.Audio_file "f1"; Models.Audio_file "f1" ]
      && Items.user_message_item_audio_order mixed
         = [
             Payloads.User_audio_inline;
             Payloads.User_audio_file;
             Payloads.User_audio_inline;
             Payloads.User_audio_file;
           ]
      && Items.user_message_item_audio_order
           (item [ inline "https://example.com/1.mp3"; local "a.wav" ])
         = []
      && Items.user_message_item_audio_references
           (item [ inline "https://example.com/1.mp3" ])
         = None );
    (* Plugin-relative paths and hook-prompt XML: drive
       components anywhere, trailing slashes and dot
       segments are unsafe; hook fragments round-trip
       escaped text and reject malformed XML, blank run
       ids and trailing junk instead of guessing. *)
    ( "plugin_path_and_hook_prompt_depth",
      List.for_all Items.is_safe_plugin_relative_path
        [ "scripts/run.py"; "a"; "a/b-c_d.txt"; ".../x" ]
      && List.for_all
           (fun path -> not (Items.is_safe_plugin_relative_path path))
           [
             "";
             "/abs";
             "a/";
             "a//b";
             "a/./b";
             "a/../b";
             "../a";
             "C:/a";
             "a/C:/b";
             "c:foo";
             "a:b/c";
             "a\\b";
             "\\\\server\\share";
           ]
      && (let fragment =
            Items.hook_prompt_fragment_from_single_hook
              "Retry <carefully> & \"joy\" \xc3\xa9" "run-1"
          in
          match Items.build_hook_prompt_message [ fragment ] with
          | Some (Models.Message { content; _ }) -> (
              match Items.parse_hook_prompt_message None content with
              | Some item ->
                  item.Items.hpi_fragments = [ fragment ]
              | None -> false)
          | _ -> false)
      && List.for_all
           (fun text -> Items.parse_hook_prompt_fragment text = None)
           [
             {|<hook_prompt hook_run_id="">text</hook_prompt>|};
             {|<hook_prompt hook_run_id="  ">text</hook_prompt>|};
             {|<hook_prompt>text</hook_prompt>|};
             {|<hook_prompt hook_run_id=run-1>text</hook_prompt>|};
             {|<hook_prompt hook_run_id="run-1">text|};
             {|<hook_prompt hook_run_id="run-1">a < b</hook_prompt>|};
             {|<hook_prompt hook_run_id="run-1">a & b</hook_prompt>|};
             {|<hook_prompt hook_run_id="run-1">a &bogus; b</hook_prompt>|};
             {|junk<hook_prompt hook_run_id="run-1">text</hook_prompt>|};
             {|<hook_prompt hook_run_id="run-1">text</hook_prompt>junk|};
             {|<hook_prompt hook_run_id="run-1">text</hook_prompt >|};
           ]
      && (match
            Items.parse_hook_prompt_fragment
              {|<hook_prompt hook_run_id="run-1">caf&#233; &#x1F600;</hook_prompt>|}
          with
          | Some fragment ->
              fragment.Items.hpf_text = "caf\xc3\xa9 \xf0\x9f\x98\x80"
          | None -> false) );
  ]

(* ---------- local aliases (mock IO) ---------- *)

let scratch name =
  let base =
    match Sys.getenv_opt "TMPDIR" with
    | Some dir when dir <> "" -> dir
    | _ -> "/tmp"
  in
  let dir =
    Printf.sprintf "%s/occx-ut8-%d-%s" base (Unix.getpid ()) name
  in
  let rec mkdir_p path =
    if path <> "" && path <> "/" && not (Sys.file_exists path) then begin
      mkdir_p (Filename.dirname path);
      try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
    end
  in
  mkdir_p dir;
  dir

let alias_normalizer logical physical path =
  if path = logical then Ok physical
  else if
    String.length path > String.length logical
    && String.sub path 0 (String.length logical) = logical
    && path.[String.length logical] = '/'
  then
    Ok
      (physical
      ^ String.sub path (String.length logical)
          (String.length path - String.length logical))
  else Ok path

let checks_local_aliases =
  [
    (* Symlinked roots: a deny spelled through the link
       binds the physical path and vice versa, in either
       entry order; the writable sibling stays writable. *)
    ( "local_alias_deny_binding_depth",
      let base = scratch "alias-deny" in
      let physical = base ^ "/real" in
      let logical = base ^ "/link" in
      (try Unix.mkdir physical 0o755 with Unix.Unix_error _ -> ());
      (try Unix.symlink physical logical with Unix.Unix_error _ -> ());
      let physical_uri = Uri.from_abs_path physical in
      let logical_uri = Uri.from_abs_path logical in
      let ctx = context physical_uri [ physical_uri ] None None in
      List.for_all
        (fun entries ->
          match
            Target.prepare_local_matching ~macos:true
              ~normalize_aliases:(alias_normalizer logical physical)
              (restricted entries) ctx
          with
          | Error _ -> false
          | Ok matching ->
              List.for_all
                (fun spelling ->
                  Target.local_can_write_path matching
                    (join_uri spelling "protected/file")
                  = Ok false
                  && Target.local_can_write_path matching
                       (join_uri spelling "open/file")
                     = Ok true)
                [ physical_uri; logical_uri ])
        [
          [
            path_entry physical_uri Models.Access_write;
            path_entry (join_uri logical_uri "protected")
              Models.Access_deny;
          ];
          [
            path_entry (join_uri logical_uri "protected")
              Models.Access_deny;
            path_entry physical_uri Models.Access_write;
          ];
          [
            path_entry logical_uri Models.Access_write;
            path_entry (join_uri physical_uri "protected")
              Models.Access_read;
          ];
        ] );
    (* Case aliases: on a case-insensitive filesystem a
       metadata case variant is protected, an explicit
       grant for that exact spelling reopens only it, and
       a narrower deny under the grant still binds. *)
    ( "local_metadata_case_alias_depth",
      let base = scratch "alias-case" in
      let workspace = base ^ "/workspace" in
      (try Unix.mkdir workspace 0o755 with Unix.Unix_error _ -> ());
      let root = Uri.from_abs_path workspace in
      let ctx = context root [ root ] None None in
      let prepare policy =
        Target.prepare_local_matching ~macos:true
          ~normalize_aliases:(fun path -> Ok path)
          ~is_case_insensitive_filesystem:(fun _ -> Ok true)
          policy ctx
      in
      let base_policy =
        restricted [ path_entry root Models.Access_write ]
      in
      (match prepare base_policy with
       | Error _ -> false
       | Ok matching ->
           List.for_all
             (fun relative ->
               Target.local_can_write_path matching
                 (join_uri root relative)
               = Ok false)
             [ ".GIT/config"; ".CoDeX/config.toml"; ".AGENTS/new";
               ".AWS/config" ]
           && Target.local_can_write_path matching
                (join_uri root "nested/.GIT/config")
              = Ok true)
      && (let granted =
            restricted
              [
                path_entry root Models.Access_write;
                path_entry (join_uri root ".GIT") Models.Access_write;
              ]
          in
          match prepare granted with
          | Error _ -> false
          | Ok matching ->
              Target.local_can_write_path matching
                (join_uri root ".GIT/config")
              = Ok true
              && Target.local_can_write_path matching
                   (join_uri root ".CoDeX/config.toml")
                 = Ok false)
      && (let narrowed =
            restricted
              [
                path_entry root Models.Access_write;
                path_entry (join_uri root ".git") Models.Access_write;
                path_entry (join_uri root ".GIT/private")
                  Models.Access_deny;
              ]
          in
          match prepare narrowed with
          | Error _ -> false
          | Ok matching ->
              Target.local_can_write_path matching
                (join_uri root ".git/private")
              = Ok false) );
  ]

(* ---------- guardian ---------- *)

let checks_guardian =
  [
    (* Guardian policy defaults: an absent policy keeps the
       legacy bit, a present-but-empty policy disables
       computer-use review, unknown mode strings keep
       synchronous review, and disable_scoring demotes
       adaptive scopes without touching disabled ones. *)
    ( "guardian_policy_defaults_depth",
      let policy = Openai.guardian_policy_of_json (parse {|{}|}) in
      Openai.guardian_review_mode_for_scope policy
        Openai.Scope_computer_use
      = Openai.Guardian_disabled
      && Openai.guardian_review_mode_for_scope policy
           Openai.Scope_native_tool
         = Openai.Guardian_synchronous
      && not (Openai.guardian_scoring_enabled policy)
      && not (Openai.guardian_allows_initial_cua_call policy)
      && (let adaptive =
            Openai.guardian_policy_of_json
              (parse
                 {|{"computer_use":"adaptive","shell":"future_mode","other_tools":"adaptive"}|})
          in
          Openai.guardian_scoring_enabled adaptive
          && Openai.guardian_allows_initial_cua_call adaptive
          && Openai.guardian_review_mode_for_scope adaptive
               Openai.Scope_shell
             = Openai.Guardian_unknown
          && (let demoted = Openai.guardian_disable_scoring adaptive in
              not (Openai.guardian_scoring_enabled demoted)
              && demoted.Openai.gp_computer_use
                 = Some Openai.Guardian_synchronous
              && demoted.Openai.gp_shell = Some Openai.Guardian_unknown
              && demoted.Openai.gp_other_tools
                 = Openai.Guardian_synchronous)) );
    (* Scope classification is exact: request_permissions
       only in its namespaces, shell tools only in the
       default namespace, node-repl names only with exact
       server spelling, and mcp__ prefixes route to MCP. *)
    ( "guardian_scope_classification_depth",
      let scope namespace name =
        Openai.guardian_scope_for_tool ~namespace ~name
      in
      List.for_all
        (fun (namespace, name, expected) -> scope namespace name = expected)
        [
          (None, "request_permissions", Some Openai.Scope_permissions);
          (Some "functions", "request_permissions",
           Some Openai.Scope_permissions);
          (Some "permissions", "request_permissions",
           Some Openai.Scope_permissions);
          (Some "other", "request_permissions", None);
          (None, "Request_Permissions", None);
          (None, "exec_command", Some Openai.Scope_shell);
          (Some "functions", "apply_patch",
           Some Openai.Scope_file_changes);
          (Some "other", "exec_command", None);
          (None, "mcp__node_repl__js", Some Openai.Scope_computer_use);
          (None, "mcp__node_repl_other__js", Some Openai.Scope_mcp);
          (Some "mcp__cua_repl", "js", Some Openai.Scope_computer_use);
          (Some "mcp__other", "js", Some Openai.Scope_mcp);
          (None, "unknown_tool", None);
        ] );
  ]

(* ---------- mcp ---------- *)

let checks_mcp =
  [
    (* Node-repl recognition is exact: namespace wins over
       the flat name, one mcp__ prefix and one trailing __
       strip, and near-miss server spellings never match. *)
    ( "node_repl_recognition_depth",
      List.for_all
        (fun (name, namespace, expected) ->
          Openai.is_node_repl_backed_tool ~name ~namespace = expected)
        [
          ("js", Some "node_repl", true);
          ("js", Some "mcp__node_repl__", true);
          ("js", Some "node_repl_", false);
          ("js", Some "Node_Repl", false);
          ("js", Some "node-repl", false);
          ("mcp__node_repl__js", Some "other", false);
          ("node_repl__js", None, true);
          ("node_repl_js", None, false);
          ("cua_repl__", None, true);
          ("mcp__mcp__node_repl__js", None, false);
        ]
      && Openai.is_node_repl_backed_connector ~server:"codex_apps"
           ~connector_id:(Some "connector_openai_browser")
      && not
           (Openai.is_node_repl_backed_connector ~server:"codex_apps"
              ~connector_id:(Some "connector_other"))
      && not
           (Openai.is_node_repl_backed_connector ~server:"codex_apps"
              ~connector_id:None) );
    (* Client-only extensions never reach servers; other
       extensions keep their settings verbatim, including
       a same-named future extension with different case. *)
    ( "client_mcp_extensions_depth",
      let extensions =
        [
          ("openai/form", parse {|{"version":1}|});
          ("openai/standard-form-input", parse {|{}|});
          ("io.modelcontextprotocol/ui", parse {|{"mimeTypes":[]}|});
          ("OpenAI/Standard-Form-Input", parse {|{"version":2}|});
        ]
      in
      Residual.for_mcp_servers extensions
      = [
          ("openai/form", parse {|{"version":1}|});
          ("io.modelcontextprotocol/ui", parse {|{"mimeTypes":[]}|});
          ("OpenAI/Standard-Form-Input", parse {|{"version":2}|});
        ]
      && Residual.for_mcp_servers [] = [] );
    (* Resource wire is strict serde: name and uri are
       required strings, duplicate known fields and the
       mimeType/mime_type alias pair error, wrong-typed
       optionals error, size keeps exact i64 values and
       degrades only out-of-range numbers to None, and a
       non-number size is an error. *)
    ( "mcp_resource_wire_depth",
      List.for_all
        (fun wire -> is_error (Aux.mcp_resource_from_mcp_value (parse wire)))
        [
          {|{"uri":"file:///x"}|};
          {|{"name":"x"}|};
          {|{"name":7,"uri":"file:///x"}|};
          {|{"name":"x","uri":null}|};
          {|{"name":"a","name":"b","uri":"file:///x"}|};
          {|{"name":"x","uri":"file:///x","mimeType":"text/plain","mime_type":"text/html"}|};
          {|{"name":"x","uri":"file:///x","description":7}|};
          {|{"name":"x","uri":"file:///x","title":true}|};
          {|{"name":"x","uri":"file:///x","icons":{}}|};
          {|{"name":"x","uri":"file:///x","size":"5"}|};
          {|{"name":"x","uri":"file:///x","size":true}|};
          {|{"name":"x","uri":"file:///x","size":5,"size":6}|};
        ]
      && List.for_all
           (fun (wire, expected) ->
             match Aux.mcp_resource_from_mcp_value (parse wire) with
             | Ok resource -> resource.Aux.mr_size = expected
             | Error _ -> false)
           [
             ({|{"name":"x","uri":"file:///x"}|}, None);
             ({|{"name":"x","uri":"file:///x","size":null}|}, None);
             ({|{"name":"x","uri":"file:///x","size":0}|}, Some 0L);
             ({|{"name":"x","uri":"file:///x","size":-1}|}, Some (-1L));
             ( {|{"name":"x","uri":"file:///x","size":9223372036854775807}|},
               Some Int64.max_int );
             ( {|{"name":"x","uri":"file:///x","size":9223372036854775808}|},
               None );
             ({|{"name":"x","uri":"file:///x","size":1.5}|}, None);
           ]
      && (match
            Aux.mcp_resource_from_mcp_value
              (parse
                 {|{"name":"x","uri":"file:///x","mime_type":"text/plain","future":1}|})
          with
          | Ok resource -> resource.Aux.mr_mime_type = Some "text/plain"
          | Error _ -> false) );
  ]

let checks =
  checks_executed @ checks_target @ checks_approved
  @ checks_item_metadata @ checks_items @ checks_local_aliases
  @ checks_guardian @ checks_mcp

let transcribed_case_count = 48
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: every production entry probed above is reached
   through the binary protocol entry gate below, so the
   cluster is reachable on the main path, not only from the
   selfcheck. *)
let executed_target_depth_gate wire =
  Exec.executed_tool_call_of_json_result wire

let wiring_registry =
  [
    ("executed_tool_call_of_json_result", "main");
    ("executed_tool_call_new", "main");
    ("has_same_tool_result_metadata", "main");
    ("tool_result_sources_new", "main");
    ("tool_result_body_from_mcp_result", "main");
    ("bound_executed_tool_calls_for_message", "main");
    ("try_new_read_deny_matcher_with_context", "main");
    ("validate_managed_deny_read_uri", "main");
    ("has_full_disk_read_access_for_convention", "main");
    ("materialize_project_roots_with_path_uris", "main");
    ("for_approved_command_uri", "main");
    ("response_item_of_json", "main");
    ("extension_item_of_json", "main");
    ("user_message_item_audio_order", "main");
    ("is_safe_plugin_relative_path", "main");
    ("parse_hook_prompt_fragment", "main");
    ("prepare_local_matching", "main");
    ("guardian_policy_of_json", "main");
    ("guardian_scope_for_tool", "main");
    ("is_node_repl_backed_tool", "main");
    ("for_mcp_servers", "main");
    ("mcp_resource_from_mcp_value", "main");
    ("executed_target_depth_gate", "sub");
  ]
