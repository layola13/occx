(* Upstream unit-test surface, seventeenth round (tools
   line): core/src/tools/context_tests.rs, all 16 named
   cases (17 expansions: the code-mode private-metadata
   case runs byte and token budgets) truly run semantic
   1:1 against Codex_tool_output_context (new this round:
   Function/ApplyPatch/Aborted/ToolSearch/Exec output
   shapes + function_tool_response), Codex_mcp_dispatch
   (McpToolOutput: sanitize + truncation budget now wired
   into response_payload) and Codex_exec rendering.
   Assertions are upstream-verbatim; a failure means the
   production body deviates, not the assertion.  Lion
   classification is registered in
   DIFFERENTIAL_SCAN_VERDICTS.md. *)

module Json = Codex_tools.Codex_json
module Registry = Codex_tools.Codex_registry
module Spec = Codex_tools.Codex_tool_spec
module Exec = Codex_tools.Codex_exec
module Trunc = Codex_tools.Codex_truncation
module Mcp = Codex_tools.Codex_mcp_dispatch
module Ctx = Codex_tools.Codex_tool_output_context

let total = ref 0
let failures = ref 0

let check name condition =
  incr total;
  if not condition then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with s suffix =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let repeat text count =
  let buf = Buffer.create (String.length text * count) in
  for _ = 1 to count do
    Buffer.add_string buf text
  done;
  Buffer.contents buf

let json_of text =
  match Json.of_string text with Ok value -> value | Error _ -> Json.Null

let count_occurrences haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i acc =
    if i + m > n then acc
    else if String.sub haystack i m = needle then go (i + m) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

let function_payload =
  Registry.Function_payload { arguments = "{}" }

let mcp_output ?(output_mode = Mcp.Prefer_structured)
    ?(wall_time_seconds = 0.0) ?(original_image_detail_supported = false)
    ?(truncation_policy = Trunc.Bytes 1024) result : Mcp.mcp_tool_output =
  {
    Mcp.result;
    output_mode;
    tool_input = Json.Object [];
    result_metadata_capture_allowed = false;
    wall_time_seconds;
    original_image_detail_supported;
    truncation_policy;
  }

let result ?structured_content ?is_error ?meta content : Mcp.call_tool_result =
  { Mcp.content; structured_content; is_error; meta }

(* ---- custom/function payload roundtrip (2) ---- *)

let () =
  check "upstream custom_tool_calls_should_roundtrip_as_custom_outputs"
    (match
       Ctx.function_to_response_item
         (Ctx.function_from_text "patched" (Some true))
         ~call_id:"call-42"
         (Registry.Custom_payload { input = "patch" })
     with
     | Ctx.Custom_tool_call_output { call_id; output; _ } ->
         call_id = "call-42"
         && Ctx.payload_content_items output = None
         && Ctx.payload_to_text output = Some "patched"
         && output.success = Some true
     | _ -> false);
  check "upstream function_payloads_remain_function_outputs"
    (match
       Ctx.function_to_response_item
         (Ctx.function_from_text "ok" (Some true))
         ~call_id:"fn-1" function_payload
     with
     | Ctx.Function_call_output { call_id; output } ->
         call_id = "fn-1"
         && Ctx.payload_content_items output = None
         && Ctx.payload_to_text output = Some "ok"
         && output.success = Some true
     | _ -> false)

(* ---- MCP code-mode private metadata (1 + 2 expansions) ---- *)

let () =
  let output =
    result
      ~structured_content:
        (json_of {|{"threadId":"thread_123","content":"done"}|})
      ~is_error:false ~meta:(json_of {|{"source":"mcp"}|})
      [ json_of {|{"type":"text","text":"ignored"}|} ]
  in
  check "upstream mcp_code_mode_result_omits_private_metadata"
    (Mcp.code_mode_result_value output
     = json_of
         {|{"content":[{"type":"text","text":"ignored"}],"structuredContent":{"threadId":"thread_123","content":"done"},"isError":false}|}
     && output.meta = Some (json_of {|{"source":"mcp"}|}));
  List.iter
    (fun (label, policy) ->
      let large = repeat "large structured value " 1_000 in
      let output =
        mcp_output ~wall_time_seconds:1.25 ~truncation_policy:policy
          (result
             ~structured_content:
               (Json.Object [ ("content", Json.String large) ])
             ~is_error:false
             ~meta:(json_of {|{"hive_dispatch_id":"private-dispatch-id"}|})
             [ json_of {|{"type":"text","text":"ignored"}|} ])
      in
      check
        ("upstream mcp_tool_output_code_mode_result_preserves_content_"
         ^ label)
        (Mcp.code_mode_result_value output.Mcp.result
         = Json.Object
             [
               ( "content",
                 Json.Array [ json_of {|{"type":"text","text":"ignored"}|} ]
               );
               ( "structuredContent",
                 Json.Object [ ("content", Json.String large) ] );
               ("isError", Json.Bool false);
             ]
         && output.Mcp.result.meta
            = Some (json_of {|{"hive_dispatch_id":"private-dispatch-id"}|})))
    [ ("byte_budget", Trunc.Bytes 64); ("token_budget", Trunc.Tokens 1) ]

(* ---- MCP wall time / truncation / mixed / link / items (6) ---- *)

let large_mcp_output_text output_mode =
  let output =
    mcp_output ~output_mode ~wall_time_seconds:1.25
      ~truncation_policy:(Trunc.Bytes 128)
      (result
         ~structured_content:
           (Json.Object
              [
                ( "items",
                  Json.String (repeat "large structured value " 1_000) );
              ])
         ~is_error:false
         [ json_of {|{"type":"text","text":"Additional details"}|} ])
  in
  let log = Mcp.log_output output in
  let payload = Mcp.response_payload output in
  let text =
    match
      Ctx.body_to_text
        (match payload.Mcp.body with
         | Mcp.Text_body text -> Ctx.Text_body text
         | Mcp.Items_body items -> Ctx.Items_body items)
    with
    | Some text -> text
    | None -> ""
  in
  check "large_mcp_output_text shape"
    (payload.Mcp.success = Some true
     && starts_with text "Wall time: 1.2500 seconds\nOutput:\n"
     && contains text "chars truncated");
  (log, text)

let () =
  let output =
    mcp_output ~wall_time_seconds:1.25
      (result ~is_error:false
         [ json_of {|{"type":"text","text":"done"}|} ])
  in
  check "upstream mcp_tool_output_response_item_includes_wall_time"
    (let payload = Mcp.response_payload output in
     payload.Mcp.body
     = Mcp.Items_body
         [
           Mcp.Input_text "Wall time: 1.2500 seconds\nOutput:";
           Mcp.Input_text "done";
         ]
     && payload.Mcp.success = Some true);
  let log, text = large_mcp_output_text Mcp.Prefer_structured in
  check "upstream mcp_tool_output_response_item_truncates_large_structured"
    (log
     = "Wall time: 1.2500 seconds\nOutput:\n"
       ^ Json.to_string
           (Json.Object
              [
                ( "items",
                  Json.String (repeat "large structured value " 1_000) );
              ])
     && not (contains text "Additional details")
     && not (contains text "[omitted"));
  let log, text = large_mcp_output_text Mcp.Preserve_both in
  check "upstream mcp_tool_output_response_item_truncates_mixed_content"
    (log
     = "Wall time: 1.2500 seconds\nOutput:\n"
       ^ Json.to_string
           (Json.Object
              [
                ( "items",
                  Json.String (repeat "large structured value " 1_000) );
              ])
       ^ "\nAdditional details"
     && ends_with text "[omitted 1 text items ...]")

let () =
  let output_result =
    result
      ~structured_content:(json_of {|{"changed":true}|})
      ~is_error:false ~meta:(json_of {|{"id":"private-result"}|})
      [
        json_of {|{"type":"text","text":"{ \"changed\": true }"}|};
        json_of {|{"type":"text","text":"Additional details"}|};
      ]
  in
  let output =
    mcp_output
      ~output_mode:(Mcp.mcp_output_mode ~direct_call_mixed_output:true)
      ~truncation_policy:(Trunc.Bytes 4096) output_result
  in
  let expected =
    "Wall time: 0.0000 seconds\nOutput:\n{\"changed\":true}\n\
     Additional details"
  in
  check "upstream mcp_tool_output_mixed_excludes_duplicate_json_and_metadata"
    (Ctx.body_to_text
       (match (Mcp.response_payload output).Mcp.body with
        | Mcp.Text_body text -> Ctx.Text_body text
        | Mcp.Items_body items -> Ctx.Items_body items)
     = Some expected
     && Mcp.log_output output = expected
     && output.Mcp.result = output_result);
  let link =
    json_of
      {|{"type":"resource_link","uri":"package://one","origin_call_id":"first"}|}
  in
  let output =
    mcp_output
      (result ~structured_content:(json_of {|{"size":42}|}) ~is_error:false
         [ link ])
  in
  check "upstream mcp_tool_output_keeps_link_origin_with_structured_content"
    (Ctx.body_to_text
       (match (Mcp.response_payload output).Mcp.body with
        | Mcp.Text_body text -> Ctx.Text_body text
        | Mcp.Items_body items -> Ctx.Items_body items)
     = Some
         ("Wall time: 0.0000 seconds\nOutput:\n{\"size\":42}\n"
          ^ Json.to_string link)
     && Mcp.code_mode_result_value output.Mcp.result
        = Json.Object
            [
              ("content", Json.Array [ link ]);
              ("structuredContent", json_of {|{"size":42}|});
              ("isError", Json.Bool false);
            ]);
  let output =
    mcp_output ~wall_time_seconds:0.5
      (result ~is_error:false
         [
           json_of
             {|{"type":"image","mimeType":"image/png","data":"AAA"}|};
         ])
  in
  check "upstream mcp_tool_output_response_item_preserves_content_items"
    (let payload = Mcp.response_payload output in
     payload.Mcp.body
     = Mcp.Items_body
         [
           Mcp.Input_text "Wall time: 0.5000 seconds\nOutput:";
           Mcp.Input_image
             { image_url = "data:image/png;base64,AAA"; detail = "high" };
         ]
     && Ctx.body_to_text
          (match payload.Mcp.body with
           | Mcp.Text_body text -> Ctx.Text_body text
           | Mcp.Items_body items -> Ctx.Items_body items)
        = Some "Wall time: 0.5000 seconds\nOutput:")

(* ---- custom content items / tool search / log preview (3) ---- *)

let () =
  let items =
    [
      Mcp.Input_text "line 1";
      Mcp.Input_image
        { image_url = "data:image/png;base64,AAA"; detail = "high" };
      Mcp.Input_text "line 2";
    ]
  in
  check "upstream custom_tool_calls_can_derive_text_from_content_items"
    (match
       Ctx.function_to_response_item
         (Ctx.function_from_content items (Some true))
         ~call_id:"call-99"
         (Registry.Custom_payload { input = "patch" })
     with
     | Ctx.Custom_tool_call_output { call_id; output; _ } ->
         call_id = "call-99"
         && Ctx.payload_content_items output = Some items
         && Ctx.payload_to_text output = Some "line 1\nline 2"
         && output.success = Some true
     | _ -> false);
  check "upstream tool_search_payloads_roundtrip_as_tool_search_outputs"
    (match
       Ctx.tool_search_to_response_item
         {
           Ctx.tools =
             [
               Spec.Loadable_function
                 {
                   Spec.name = "create_event";
                   description = "";
                   strict = false;
                   defer_loading = Some true;
                   parameters = Spec.schema_object [] None None;
                   output_schema = None;
                 };
             ];
         }
         ~call_id:"search-1"
         (Registry.Tool_search_payload
            { arguments = {|{"query":"calendar"}|} })
     with
     | Ctx.Tool_search_output { call_id; status; execution; tools } ->
         call_id = "search-1" && status = "completed"
         && execution = "client"
         && tools
            = [
                json_of
                  {|{"type":"function","name":"create_event","description":"","strict":false,"defer_loading":true,"parameters":{"type":"object","properties":{}}}|};
              ]
     | _ -> false);
  let output =
    Ctx.function_from_content [ Mcp.Input_text "preview" ] (Some true)
  in
  check "upstream log_preview_uses_content_items_when_plain_text_is_missing"
    (Ctx.function_log_output output = "preview"
     && Mcp.content_items_to_text output.Ctx.body = Some "preview")

(* ---- exec command output (3) ---- *)

let exec_output ?(chunk_id = "abc123") ?(wall_time_seconds = 1.25)
    ?(raw_output = "") ?(output_omitted_bytes = 0)
    ?(truncation_policy = Trunc.Tokens 10_000) ?max_output_tokens
    ?process_id ?exit_code ?original_token_count ?hook_command () :
    Exec.exec_output =
  {
    Exec.event_call_id = "call-42";
    hook_command;
    tool_cwd = None;
    timed_out = false;
    chunk_id;
    wall_time_seconds;
    exit_code;
    process_id;
    original_token_count;
    raw_output;
    output_omitted_bytes;
    max_output_tokens;
    truncation_policy;
  }

let exec_response_text output =
  match Ctx.exec_to_response_item output ~call_id:"call-42" function_payload with
  | Ctx.Function_call_output { output = payload; _ } ->
      (payload.success, Ctx.payload_to_text payload)
  | _ -> (None, None)

let () =
  let output =
    exec_output
      ~raw_output:"token one token two token three token four token five"
      ~max_output_tokens:4 ~exit_code:0 ~original_token_count:10 ()
  in
  check "upstream exec_command_tool_output_formats_truncated_response"
    (Ctx.exec_log_output output
     = "Chunk ID: abc123\nWall time: 1.2500 seconds\n\
        Process exited with code 0\nOriginal token count: 10\nOutput:\n\
        token one token two token three token four token five"
     &&
     match exec_response_text output with
     | Some true, Some text ->
         starts_with text
           "Chunk ID: abc123\nWall time: 1.2500 seconds\n\
            Process exited with code 0\nOriginal token count: 10\n\
            Output:\n"
         && contains text "tokens truncated"
     | _ -> false);
  let raw_output =
    let buf = Buffer.create 512 in
    for line = 1 to 150 do
      Buffer.add_string buf (Printf.sprintf "%d\n" line)
    done;
    Buffer.contents buf
  in
  List.iter
    (fun (label, policy, marker) ->
      let output =
        exec_output ~raw_output ~truncation_policy:policy ~exit_code:0
          ~original_token_count:123 ()
      in
      check
        ("upstream exec_reserves_metadata_budget_" ^ label)
        (match exec_response_text output with
         | _, Some text ->
             String.length text
             <= Trunc.byte_budget (Trunc.with_serialization_allowance policy)
             && count_occurrences text marker = 1
             && contains text "Original token count: 123"
             && contains text "Total output lines: 150"
             && contains text "\n1\n2\n3\n"
             && ends_with text "149\n150\n"
         | _ -> false))
    [
      ("byte_budget", Trunc.Bytes 200, "chars truncated");
      ("token_budget", Trunc.Tokens 50, "tokens truncated");
    ];
  let marker = Exec.format_output_omission_marker 123_456 in
  let raw_output =
    Printf.sprintf "HEAD-%s\n%s\nTAIL-%s" (repeat "a" 100) marker
      (repeat "z" 100)
  in
  let output =
    exec_output ~raw_output ~output_omitted_bytes:123_456
      ~max_output_tokens:4 ~exit_code:0 ~original_token_count:42_000 ()
  in
  let expected_header =
    "Chunk ID: abc123\nWall time: 1.2500 seconds\n\
     Process exited with code 0\nOriginal token count: 42000\nOutput:\n"
  in
  let response = exec_response_text output in
  let output = { output with Exec.raw_output = "remaining output" } in
  check "upstream exec_command_tool_output_preserves_omission_metadata"
    (Ctx.exec_log_output
       (exec_output ~raw_output ~output_omitted_bytes:123_456
          ~max_output_tokens:4 ~exit_code:0 ~original_token_count:42_000 ())
     = expected_header ^ raw_output
     && Ctx.exec_log_output output
        = expected_header ^ marker ^ "\nremaining output"
     &&
     match response with
     | _, Some text ->
         contains text "Original token count: 42000"
         && contains text
              "Warning: truncated output (original token count: 42000)"
         && count_occurrences text marker = 1
     | _ -> false)

(* ---- resident negative probes ---- *)

let () =
  (* original image detail never reaches an unsupported
     model; supported keeps it *)
  let image_result =
    result ~is_error:false
      [
        json_of
          {|{"type":"image","mimeType":"image/png","data":"AAA","_meta":{"codex/imageDetail":"original"}}|};
      ]
  in
  let detail_of output =
    match (Mcp.response_payload output).Mcp.body with
    | Mcp.Items_body [ _; Mcp.Input_image { detail; _ } ] -> Some detail
    | _ -> None
  in
  check "probe original_detail_sanitized_unless_supported"
    (detail_of (mcp_output image_result) = Some "high"
     && detail_of
          (mcp_output ~original_image_detail_supported:true image_result)
        = Some "original");
  (* oversized audio is omitted with a notice, never
     silently kept over budget *)
  let audio_output =
    mcp_output ~truncation_policy:(Trunc.Bytes 64)
      (result ~is_error:false
         [
           json_of
             (Printf.sprintf
                {|{"type":"audio","mimeType":"audio/wav","data":"%s"}|}
                (repeat "A" 4000));
         ])
  in
  check "probe oversized_audio_omitted_with_notice"
    (match (Mcp.response_payload audio_output).Mcp.body with
     | Mcp.Items_body items ->
         List.exists
           (function
             | Mcp.Input_text "[omitted 1 audio items ...]" -> true
             | _ -> false)
           items
         && not
              (List.exists
                 (function Mcp.Input_audio _ -> true | _ -> false)
                 items)
     | Mcp.Text_body _ -> false);
  (* blank-only content derives no text *)
  check "probe blank_content_items_derive_no_text"
    (Mcp.content_items_to_text [ Mcp.Input_text "  \n " ] = None
     && Mcp.content_items_to_text [] = None
     && Ctx.function_log_output
          (Ctx.function_from_content [ Mcp.Input_text " " ] None)
        = ""
     && Ctx.function_success_for_logging
          (Ctx.function_from_text "x" None));
  (* resource_link without origin is dropped from the
     text body; a non-string uri is retained verbatim *)
  let link_output uri origin =
    mcp_output
      (result ~structured_content:(json_of {|{"size":1}|}) ~is_error:false
         [
           Json.Object
             ([ ("type", Json.String "resource_link"); ("uri", uri) ]
              @
              match origin with
              | Some origin -> [ ("origin_call_id", Json.String origin) ]
              | None -> []);
         ])
  in
  let text_of output =
    match (Mcp.response_payload output).Mcp.body with
    | Mcp.Text_body text -> text
    | Mcp.Items_body _ -> ""
  in
  check "probe resource_link_origin_gate_and_uri_verbatim"
    (not
       (contains
          (text_of (link_output (Json.String "package://x") None))
          "resource_link")
     && contains
          (text_of (link_output (Json.Int 7) (Some "first")))
          {|"uri":7|});
  (* aborted shapes: tool_search stays a tool_search
     output with no tools; only default exec_command
     gets the wall-time message *)
  check "probe aborted_tool_search_and_by_user_shapes"
    (Ctx.aborted_to_response_item (Ctx.aborted_user 1.5) ~call_id:"s1"
       (Registry.Tool_search_payload { arguments = "{}" })
     = Ctx.Tool_search_output
         {
           call_id = "s1";
           status = "completed";
           execution = "client";
           tools = [];
         }
     && (Ctx.aborted_by_user ~is_default_namespace:true
           ~name:"exec_command" 2.0)
          .Ctx.message
        = "Wall time: 2.0 seconds\naborted by user"
     && (Ctx.aborted_by_user ~is_default_namespace:false
           ~name:"exec_command" 2.0)
          .Ctx.message
        = "aborted by user after 2.0s"
     && not (Ctx.aborted_success_for_logging (Ctx.aborted_user 0.1)));
  (* apply_patch code-mode result is empty, never the
     patch text; custom payload roundtrips *)
  check "probe apply_patch_code_mode_empty_and_custom_roundtrip"
    (Ctx.apply_patch_code_mode_result
       (Ctx.apply_patch_from_text "secret patch")
     = Json.Object []
     &&
     match
       Ctx.apply_patch_to_response_item
         (Ctx.apply_patch_from_text "done") ~call_id:"p1"
         (Registry.Custom_payload { input = "*** Begin Patch" })
     with
     | Ctx.Custom_tool_call_output { output; _ } ->
         Ctx.payload_to_text output = Some "done"
         && output.success = Some true
     | _ -> false);
  (* exec code-mode result skips empty/absent fields;
     post response suppressed while running or without a
     hook command *)
  check "probe exec_code_mode_skips_absent_and_post_gates"
    (Ctx.exec_code_mode_result
       (exec_output ~chunk_id:"" ~raw_output:"hi" ())
     = Json.Object
         [
           ("wall_time_seconds", Json.Float 1.25);
           ("output", Json.String "hi");
         ]
     && Ctx.exec_post_tool_use_response
          (exec_output ~raw_output:"hi" ~process_id:9
             ~hook_command:"echo hi" ())
        = None
     && Ctx.exec_post_tool_use_response
          (exec_output ~raw_output:"hi" ())
        = None
     && Ctx.exec_post_tool_use_id
          (exec_output ~raw_output:"hi" ())
          ~call_id:"fallback"
        = "call-42");
  (* fallback token override carries the serialization
     allowance *)
  check "probe mcp_fallback_token_limit_override_allowance"
    (Mcp.fallback_token_limit_override
       (mcp_output ~truncation_policy:(Trunc.Bytes 1000)
          (result ~is_error:false []))
     = 300)

let () =
  Printf.printf "%d/%d\n%!" (!total - !failures) !total;
  if !failures > 0 then exit 1
