(* Protocol unit-test surface round 14 (2026-12-27, protocol
   line): MCP wire strictness cluster.  Round 54 added strict
   *_result forms for McpInvocation (protocol.rs),
   McpAppUi / McpAppDisplayMode (items.rs, camelCase) and
   CallToolResult (mcp.rs, camelCase, _meta rename), but the
   main-path total decoders stayed always-Ok defaulting:
   mcp_tool_call_result_of_json read a forged {"Ok":{}} as a
   successful empty result, an unknown display mode silently
   became inline, a missing server/tool became "", and
   call_tool_result_to_json serialized snake_case
   structured_content/is_error that an upstream camelCase
   reader would ignore (is_error lost = success).  The
   rollout persistence policy also read only the snake
   spellings, dropping a wire isError on the truncation /
   auth-challenge-strip path.  No upstream cases are
   transcribed (these types have no upstream unit cases of
   their own), so the 399 denominator is unchanged; every
   pin is the upstream production serde semantics, semantic
   1:1, no assertion weakened to pass.  The dual-spelling
   read tolerance for CallToolResult (internal snake
   fixtures) is kept; only the serializer is pinned to the
   upstream camelCase wire.
   Lion four-way: pure semantics 24 checks; mock IO 0;
   blocked 0 in this surface (the single blocked case stays
   the round-2 macOS intersection case); impl detail 0.
   Fail-open surfaces: a forged MCP result must never read
   as success with fabricated empty content or a swallowed
   isError; a forged invocation must never fabricate an
   empty server/tool; a forged app UI must never default an
   unknown display mode to inline.  Deviations are fixed in
   production bodies, never in these pins. *)

module J = Codex_json
module Payloads = Codex_event_payloads
module Persistence = Codex_rollout_persistence_policy

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
let field j k = J.find k j

(* ---------- McpInvocation (protocol.rs) ---------- *)

let checks_invocation =
  [
    ( "invocation_roundtrip_environment_omitted_when_none",
      match
        Payloads.mcp_invocation_of_json
          (parse {|{"server":"docs","tool":"lookup","arguments":{"id":"1"}}|})
      with
      | Ok i ->
          i.Payloads.mi_server = "docs" && i.Payloads.mi_tool = "lookup"
          && i.Payloads.mi_environment_id = None
          && Payloads.mcp_invocation_to_json i
             = parse {|{"server":"docs","tool":"lookup","arguments":{"id":"1"}}|}
      | Error _ -> false );
    ( "invocation_environment_and_null_arguments",
      match
        Payloads.mcp_invocation_of_json
          (parse
             {|{"server":"s","environment_id":"env-1","tool":"t","arguments":null}|})
      with
      | Ok i ->
          i.Payloads.mi_environment_id = Some "env-1"
          && i.Payloads.mi_arguments = None
          && Payloads.mcp_invocation_to_json i
             = parse
                 {|{"server":"s","environment_id":"env-1","tool":"t","arguments":null}|}
      | Error _ -> false );
    ( "invocation_required_fields_never_defaulted",
      (* server/tool required String; arguments Option<Value>
         is missing-as-None under serde Option semantics *)
      is_error
        (Payloads.mcp_invocation_of_json
           (parse {|{"tool":"t","arguments":null}|}))
      && is_error
           (Payloads.mcp_invocation_of_json
              (parse {|{"server":"s","arguments":null}|}))
      && (match
            Payloads.mcp_invocation_of_json
              (parse {|{"server":"s","tool":"t"}|})
          with
          | Ok i -> i.Payloads.mi_arguments = None
          | Error _ -> false)
      && is_error (Payloads.mcp_invocation_of_json (parse {|{}|})) );
    ( "invocation_wrong_types_and_duplicates_rejected",
      is_error
        (Payloads.mcp_invocation_of_json
           (parse {|{"server":1,"tool":"t","arguments":null}|}))
      && is_error
           (Payloads.mcp_invocation_of_json
              (parse
                 {|{"server":"s","environment_id":2,"tool":"t","arguments":null}|}))
      && is_error
           (Payloads.mcp_invocation_of_json
              (parse
                 {|{"server":"s","server":"x","tool":"t","arguments":null}|}))
      && is_error (Payloads.mcp_invocation_of_json (parse {|"s"|})) );
  ]

(* ---------- McpAppUi (items.rs camelCase) ---------- *)

let checks_app_ui =
  [
    ( "app_ui_roundtrip_both_modes",
      (match
         Payloads.mcp_app_ui_of_json
           (parse
              {|{"resourceUri":"ui://w","preferredModelDisplayMode":"fullscreen"}|})
       with
       | Ok u ->
           u.Payloads.mau_resource_uri = "ui://w"
           && u.Payloads.mau_preferred_model_display_mode
              = Payloads.Mcp_display_fullscreen
           && Payloads.mcp_app_ui_to_json u
              = parse
                  {|{"resourceUri":"ui://w","preferredModelDisplayMode":"fullscreen"}|}
       | Error _ -> false)
      && (match
            Payloads.mcp_app_ui_of_json
              (parse
                 {|{"resourceUri":"ui://w","preferredModelDisplayMode":"inline"}|})
          with
          | Ok u ->
              u.Payloads.mau_preferred_model_display_mode
              = Payloads.Mcp_display_inline
          | Error _ -> false) );
    ( "app_ui_unknown_mode_never_defaults_inline",
      is_error
        (Payloads.mcp_app_ui_of_json
           (parse
              {|{"resourceUri":"ui://w","preferredModelDisplayMode":"overlay"}|}))
      && is_error
           (Payloads.mcp_app_ui_of_json
              (parse
                 {|{"resourceUri":"ui://w","preferredModelDisplayMode":"Fullscreen"}|})));
    ( "app_ui_required_fields_never_defaulted",
      is_error
        (Payloads.mcp_app_ui_of_json
           (parse {|{"preferredModelDisplayMode":"inline"}|}))
      && is_error
           (Payloads.mcp_app_ui_of_json (parse {|{"resourceUri":"ui://w"}|}))
      && is_error
           (Payloads.mcp_app_ui_of_json
              (parse
                 {|{"resourceUri":1,"preferredModelDisplayMode":"inline"}|}))
      && is_error
           (Payloads.mcp_app_ui_of_json
              (parse
                 {|{"resourceUri":"ui://w","resourceUri":"ui://x","preferredModelDisplayMode":"inline"}|})) );
  ]

(* ---------- CallToolResult (mcp.rs camelCase) ---------- *)

let checks_call_tool_result =
  [
    ( "call_tool_result_camel_roundtrip",
      match
        Payloads.call_tool_result_of_json
          (parse
             {|{"content":[{"type":"text","text":"ok"}],"structuredContent":{"a":1},"isError":true,"_meta":{"trace":"1"}}|})
      with
      | Ok r ->
          r.Payloads.ctr_is_error = Some true
          && r.Payloads.ctr_structured_content = Some (parse {|{"a":1}|})
          && r.Payloads.ctr_meta = Some (parse {|{"trace":"1"}|})
          && Payloads.call_tool_result_to_json r
             = parse
                 {|{"content":[{"type":"text","text":"ok"}],"structuredContent":{"a":1},"isError":true,"_meta":{"trace":"1"}}|}
      | Error _ -> false );
    ( "call_tool_result_serializer_is_camel_never_snake",
      (* an upstream camelCase reader must see isError;
         snake is_error would be ignored = read as success *)
      let wire =
        Payloads.call_tool_result_to_json
          {
            Payloads.ctr_content = [];
            ctr_structured_content = Some (parse {|{"a":1}|});
            ctr_is_error = Some true;
            ctr_meta = None;
          }
      in
      field wire "isError" = Some (J.Bool true)
      && field wire "is_error" = None
      && field wire "structuredContent" = Some (parse {|{"a":1}|})
      && field wire "structured_content" = None );
    ( "call_tool_result_content_required_array",
      is_error (Payloads.call_tool_result_of_json (parse {|{}|}))
      && is_error
           (Payloads.call_tool_result_of_json
              (parse {|{"content":"ok","isError":false}|}))
      && is_error
           (Payloads.call_tool_result_of_json (parse {|{"content":null}|})) );
    ( "call_tool_result_is_error_wrong_type_never_success",
      is_error
        (Payloads.call_tool_result_of_json
           (parse {|{"content":[],"isError":"true"}|}))
      && is_error
           (Payloads.call_tool_result_of_json
              (parse {|{"content":[],"is_error":1}|})) );
    ( "call_tool_result_optionals_default_and_null",
      match Payloads.call_tool_result_of_json (parse {|{"content":[]}|}) with
      | Ok r ->
          r.Payloads.ctr_structured_content = None
          && r.Payloads.ctr_is_error = None && r.Payloads.ctr_meta = None
          && Payloads.call_tool_result_to_json r = parse {|{"content":[]}|}
      | Error _ -> false );
    ( "call_tool_result_dual_spelling_and_duplicates_rejected",
      is_error
        (Payloads.call_tool_result_of_json
           (parse {|{"content":[],"isError":true,"is_error":false}|}))
      && is_error
           (Payloads.call_tool_result_of_json
              (parse {|{"content":[],"content":[]}|})) );
    ( "call_tool_result_snake_fixture_still_reads",
      (* internal legacy fixtures carry snake spellings;
         reading them must keep is_error, not drop it *)
      match
        Payloads.call_tool_result_of_json
          (parse
             {|{"content":[],"structured_content":{"a":1},"is_error":true,"meta":{"t":"1"}}|})
      with
      | Ok r ->
          r.Payloads.ctr_is_error = Some true
          && r.Payloads.ctr_structured_content = Some (parse {|{"a":1}|})
      | Error _ -> false );
  ]

(* ---------- Result<CallToolResult, String> externally tagged ---------- *)

let checks_tool_call_result =
  [
    ( "tool_call_result_ok_roundtrip",
      match
        Payloads.mcp_tool_call_result_of_json
          (parse {|{"Ok":{"content":[],"isError":false}}|})
      with
      | Ok (Payloads.Mcp_result_ok r) ->
          Payloads.mcp_tool_call_result_is_success
            (Payloads.Mcp_result_ok r)
          && Payloads.mcp_tool_call_result_to_json (Payloads.Mcp_result_ok r)
             = parse {|{"Ok":{"content":[],"isError":false}}|}
      | _ -> false );
    ( "tool_call_result_forged_ok_never_success",
      is_error (Payloads.mcp_tool_call_result_of_json (parse {|{"Ok":{}}|}))
      && is_error
           (Payloads.mcp_tool_call_result_of_json
              (parse {|{"Ok":{"content":"x"}}|}))
      && is_error
           (Payloads.mcp_tool_call_result_of_json
              (parse {|{"Ok":{"content":[],"isError":"yes"}}|})) );
    ( "tool_call_result_is_error_not_success",
      match
        Payloads.mcp_tool_call_result_of_json
          (parse {|{"Ok":{"content":[],"isError":true}}|})
      with
      | Ok r -> not (Payloads.mcp_tool_call_result_is_success r)
      | Error _ -> false );
    ( "tool_call_result_err_and_unknown_variant",
      (match
         Payloads.mcp_tool_call_result_of_json (parse {|{"Err":"boom"}|})
       with
       | Ok (Payloads.Mcp_result_err "boom") -> true
       | _ -> false)
      && is_error
           (Payloads.mcp_tool_call_result_of_json (parse {|{"Err":1}|}))
      && is_error
           (Payloads.mcp_tool_call_result_of_json (parse {|{"ok":{}}|}))
      && is_error
           (Payloads.mcp_tool_call_result_of_json
              (parse {|{"Ok":{"content":[]},"Err":"x"}|})) );
  ]

(* ---------- Rollout persistence policy read path ---------- *)

let checks_persistence =
  [
    ( "persistence_reads_camel_is_error",
      let r =
        Persistence.call_tool_result_of_json
          (parse
             {|{"content":[],"structuredContent":{"a":1},"isError":true,"_meta":{"t":"1"}}|})
      in
      r.Payloads.ctr_is_error = Some true
      && r.Payloads.ctr_structured_content = Some (parse {|{"a":1}|})
      && r.Payloads.ctr_meta = Some (parse {|{"t":"1"}|}) );
    ( "persistence_null_optionals_are_none",
      let r =
        Persistence.call_tool_result_of_json
          (parse
             {|{"content":[],"structuredContent":null,"isError":null,"_meta":null}|})
      in
      r.Payloads.ctr_is_error = None
      && r.Payloads.ctr_structured_content = None
      && r.Payloads.ctr_meta = None );
    ( "persistence_snake_fixture_still_reads",
      let r =
        Persistence.call_tool_result_of_json
          (parse {|{"content":[],"structured_content":{"a":1},"is_error":true}|})
      in
      r.Payloads.ctr_is_error = Some true
      && r.Payloads.ctr_structured_content = Some (parse {|{"a":1}|}) );
  ]

(* ---------- Strict *_result forms agree with total decoders ---------- *)

let checks_result_forms_agree =
  [
    ( "result_forms_reject_same_forgeries",
      is_error (Payloads.mcp_invocation_of_json_result (parse {|{}|}))
      && is_error (Payloads.mcp_app_ui_of_json_result (parse {|{}|}))
      && is_error (Payloads.call_tool_result_of_json_result (parse {|{}|}))
      && is_error
           (Payloads.mcp_tool_call_result_of_json_result
              (parse {|{"Ok":{}}|})) );
    ( "result_forms_accept_wire",
      (match
         Payloads.mcp_invocation_of_json_result
           (parse {|{"server":"s","tool":"t","arguments":null}|})
       with
       | Ok i -> i.Payloads.mi_server = "s"
       | Error _ -> false)
      && (match
            Payloads.call_tool_result_of_json_result
              (parse {|{"content":[],"isError":true}|})
          with
          | Ok r -> r.Payloads.ctr_is_error = Some true
          | Error _ -> false) );
    ( "unknown_fields_ignored_like_serde",
      (match
         Payloads.mcp_invocation_of_json
           (parse
              {|{"server":"s","tool":"t","arguments":null,"future":1}|})
       with
       | Ok i -> i.Payloads.mi_tool = "t"
       | Error _ -> false)
      && (match
            Payloads.call_tool_result_of_json
              (parse {|{"content":[],"future":1}|})
          with
          | Ok _ -> true
          | Error _ -> false) );
  ]

let checks =
  checks_invocation @ checks_app_ui @ checks_call_tool_result
  @ checks_tool_call_result @ checks_persistence @ checks_result_forms_agree

(* Zero upstream cases for these types: nothing transcribed
   into the 399 denominator, which stays unchanged. *)
let transcribed_case_count = 0
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: the gate re-exports the strict CallToolResult
   decoder so the cluster is reachable on the sub path, not
   only from the selfcheck. *)
let mcp_wire_strict_depth_gate wire = Payloads.call_tool_result_of_json wire

let wiring_registry =
  [
    ("mcp_invocation_of_json", "main");
    ("mcp_app_ui_of_json", "main");
    ("call_tool_result_of_json", "main");
    ("call_tool_result_to_json", "main");
    ("mcp_tool_call_result_of_json", "main");
    ("persistence_call_tool_result_of_json", "main");
    ("mcp_wire_strict_depth_gate", "sub");
  ]
