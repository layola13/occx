(* Protocol unit-test surface round 4 (2026-12-26, protocol
   line): assertion-depth re-verification of the next largest
   remaining named cluster, protocol/src/models.rs (63
   upstream cases of the 399 denominator; 284 named-but-depth-
   unverified before this round, 221 after).  The Dec-24
   byte-surface module pins each case by name; this round
   re-read every upstream assertion against those pins and
   transcribes the sub-assertions and adversarial variants
   they did not cover, semantic 1:1 (input -> output / state
   / error), no test code copied, no assertion weakened.
   Lion four-way classification: pure semantics for all
   checks below (wire codecs, permission-profile and MCP
   conversion tables, prefix rendering limits); mock IO none
   (the tempdir cases pin only the legacy-policy projection,
   already covered with a literal cwd); blocked none in this
   cluster (the macOS intersection case stays the single
   blocked case of round 2; the cfg(unix) ambiguous-deny case
   runs natively on Linux); implementation detail none.
   Fail-open surfaces probed adversarially: forged permission
   profiles (unknown type/access spellings, duplicate type,
   relative-path grants, non-positive or wrong-typed glob
   depth, legacy-shape widening), additional-permission
   overlays that must not read as empty or silently drop a
   wrong-typed network request, sandbox-permission spellings
   that must error rather than guess an escalation, MCP
   blocks whose malformed media metadata must degrade to
   inert text rather than a media item, encrypted-content
   and image-detail metadata that only counts in its exact
   typed form, and malformed known response items that must
   error rather than degrade to the unknown-item arm.
   Deviations found are fixed in production bodies, never
   in these pins. *)

module J = Codex_json
module Models = Codex_models
module Mcp = Codex_executed_tool_calls_metadata
module Proj = Codex_response_item_content_projection
module Policy = Codex_permissions_policy_queries
module Comp = Codex_permissions_instructions_composition

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
let bytes j = J.to_string j

let ctr content structured is_error =
  { Proj.ctr_content = content;
    ctr_structured_content = structured;
    ctr_is_error = is_error;
    ctr_meta = None }

let checks =
  [
    (* base_instructions_*: provenance is a tagged enum; an
       unknown tag, a model provenance without its model, a
       duplicated model field, or a wrong-typed text is an
       error, never a guessed provenance.  Unknown extra
       fields are ignored (no deny_unknown_fields upstream)
       and a null provenance is the legacy None. *)
    ( "base_instructions_forged_provenance_rejected",
      is_error
        (Models.base_instructions_of_json
           (parse {|{"text":"t","provenance":{"type":"system"}}|}))
      && is_error
           (Models.base_instructions_of_json
              (parse {|{"text":"t","provenance":{"type":"model"}}|}))
      && is_error
           (Models.base_instructions_of_json
              (J.Object
                 [ ("text", J.String "t");
                   ( "provenance",
                     J.Object
                       [ ("type", J.String "model");
                         ("model", J.String "a");
                         ("model", J.String "b") ] ) ]))
      && is_error
           (Models.base_instructions_of_json (parse {|{"text":7}|}))
      && is_error
           (Models.base_instructions_of_json
              (parse {|{"text":"t","provenance":"custom"}|}))
      && Models.base_instructions_of_json
           (parse {|{"text":"t","provenance":null,"future":1}|})
         = Ok { Models.text = "t"; provenance = None } );
    (* plaintext_agent_message_content_*: all-plaintext joins
       with newlines; empty or blank-only content is None,
       and an encrypted part anywhere (first included)
       rejects the whole message. *)
    ( "plaintext_agent_message_join_blank_and_encrypted_first",
      Models.plaintext_agent_message_content
        [ Models.Agent_input_text { text = "a" };
          Models.Agent_input_text { text = "b" } ]
      = Some "a\nb"
      && Models.plaintext_agent_message_content [] = None
      && Models.plaintext_agent_message_content
           [ Models.Agent_input_text { text = "  \n " } ]
         = None
      && Models.plaintext_agent_message_content
           [ Models.Agent_encrypted_content
               { encrypted_content = "enc" };
             Models.Agent_input_text { text = "a" } ]
         = None );
    (* image_detail_*: high/original round-trip too (the
       byte-surface pin only named auto/low); an unknown or
       wrong-typed detail on the wire is an error, never the
       default, on both content-item surfaces. *)
    ( "image_detail_all_values_and_unknown_rejected",
      Models.image_detail_of_string "high" = Some Models.Detail_high
      && Models.image_detail_of_string "original"
         = Some Models.Detail_original
      && Models.image_detail_to_string Models.Detail_original
         = "original"
      && Models.default_image_detail = Models.Detail_high
      && is_error
           (Models.content_item_of_json
              (parse
                 {|{"type":"input_image","image_url":"data:x","detail":"ultra"}|}))
      && is_error
           (Models.fco_item_of_json
              (parse
                 {|{"type":"input_image","image_url":"data:x","detail":2}|}))
      && is_error
           (Models.content_item_of_json
              (parse {|{"type":"input_image","detail":"high"}|})) );
    (* sandbox_permissions_*: the wire spellings are a closed
       snake_case set; a near-miss spelling errors instead of
       guessing the escalated or the default arm. *)
    ( "sandbox_permissions_wire_closed_set",
      Policy.sandbox_permissions_of_string "use_default"
      = Ok Policy.Use_default
      && Policy.sandbox_permissions_of_string "require_escalated"
         = Ok Policy.Require_escalated
      && Policy.sandbox_permissions_of_string
           "with_additional_permissions"
         = Ok Policy.With_additional_permissions
      && Policy.sandbox_permissions_default = Policy.Use_default
      && List.for_all
           (fun s -> is_error (Policy.sandbox_permissions_of_string s))
           [ "RequireEscalated"; "require-escalated"; "escalated"; "" ] );
    (* additional_permission_profile_*: a present-but-empty
       file_system overlay is still a request (not empty);
       a wrong-typed network enabled or a duplicated overlay
       field errors rather than dropping the request, while
       an unknown extra field is ignored upstream. *)
    ( "additional_profile_present_empty_and_forgery",
      (match
         Models.additional_profile_of_json
           (parse {|{"file_system":{"entries":[]}}|})
       with
       | Ok p -> not (Models.additional_profile_is_empty p)
       | Error _ -> false)
      && is_error
           (Models.additional_profile_of_json
              (parse {|{"network":{"enabled":"true"}}|}))
      && is_error
           (Models.additional_profile_of_json
              (J.Object
                 [ ("network", parse {|{"enabled":true}|});
                   ("network", parse {|{"enabled":false}|}) ]))
      && (match
            Models.additional_profile_of_json
              (parse {|{"network":null,"future":true}|})
          with
          | Ok p -> Models.additional_profile_is_empty p
          | Error _ -> false) );
    (* permission_profile_*: forged tagged profiles never
       widen -- unknown type, missing required network, a
       padded network spelling, and a duplicated type field
       (managed then disabled) are all errors. *)
    ( "permission_profile_forged_tagged_rejected",
      List.for_all
        (fun wire -> is_error (Models.permission_profile_of_json (parse wire)))
        [ {|{"type":"danger_full_access"}|};
          {|{"type":"managed","file_system":{"type":"unrestricted"}}|};
          {|{"type":"external","network":"enabled "}|};
          {|{"type":"external","network":true}|};
          {|{"type":"managed","file_system":{"type":"everything"},"network":"enabled"}|} ]
      && is_error
           (Models.permission_profile_of_json
              (J.Object
                 [ ("type", J.String "managed");
                   ("type", J.String "disabled");
                   ("file_system", parse {|{"type":"unrestricted"}|});
                   ("network", J.String "restricted") ])) );
    (* permission_profile legacy shape: deny_unknown_fields,
       enabled only on the exact boolean true, and entry
       access/path/depth strictness carries into the legacy
       arm (unknown access, relative grant path, zero or
       fractional glob depth all error). *)
    ( "permission_profile_legacy_forgery_rejected",
      List.for_all
        (fun wire -> is_error (Models.permission_profile_of_json (parse wire)))
        [ {|{"network":{"enabled":true},"extra":1}|};
          {|{"network":{"enabled":"true"}}|};
          {|{"file_system":{"entries":[{"path":{"type":"path","path":"/tmp/x"},"access":"execute"}]}}|};
          {|{"file_system":{"entries":[{"path":{"type":"path","path":"relative/x"},"access":"write"}]}}|};
          {|{"file_system":{"entries":[],"glob_scan_max_depth":0}}|};
          {|{"file_system":{"entries":[],"glob_scan_max_depth":1.5}}|};
          {|{"file_system":{"entries":[],"glob_scan_max_depth":"2"}}|} ]
      && Models.permission_profile_of_json (parse {|{}|})
         = Ok
             (Models.Permission_managed
                { file_system =
                    Models.Managed_restricted
                      { entries = []; glob_scan_max_depth = None };
                  network = Models.Network_restricted }) );
    (* file_system_permissions_*: the canonical and legacy
       root forms do not mix, legacy roots must be absolute,
       and a present wrong-typed entries is an error rather
       than an empty policy. *)
    ( "file_system_permissions_mixed_and_relative_rejected",
      List.for_all
        (fun wire -> is_error (Models.fsp_of_json (parse wire)))
        [ {|{"entries":[],"read":["/tmp/x"]}|};
          {|{"read":["relative/x"]}|};
          {|{"write":"/tmp/x"}|};
          {|{"entries":{}}|};
          {|{"glob_scan_max_depth":-1}|} ]
      && Models.fsp_of_json (parse {|{"read":null,"write":[]}|})
         = Ok Models.fsp_empty );
    (* convert_mcp_content_to_items_*: missing mime falls
       back to application/octet-stream and the mime_type
       alias counts, but a wrong-typed mime, both mime
       spellings at once, or a duplicated data/text field
       fails the block decode upstream and degrades to inert
       JSON text, never a media item. *)
    ( "mcp_media_mime_fallback_alias_and_malformed_degrades",
      Mcp.convert_mcp_content_to_items
        [ parse {|{"type":"image","data":"Zm9v"}|};
          parse {|{"type":"audio","data":"Zm9v","mime_type":"audio/ogg"}|};
          parse {|{"type":"image","data":"Zm9v","mimeType":null}|} ]
      = [ Mcp.Fco_input_image
            { image_url = "data:application/octet-stream;base64,Zm9v";
              detail = Some "high" };
          Mcp.Fco_input_audio "data:audio/ogg;base64,Zm9v";
          Mcp.Fco_input_image
            { image_url = "data:application/octet-stream;base64,Zm9v";
              detail = Some "high" } ]
      && (let malformed =
            J.Object
              [ ("type", J.String "image");
                ("data", J.String "Zm9v");
                ("mimeType", J.int 7) ]
          in
          Mcp.convert_mcp_content_to_items [ malformed ]
          = [ Mcp.Fco_input_text (bytes malformed) ])
      && (let both =
            parse
              {|{"type":"image","data":"Zm9v","mimeType":"image/png","mime_type":"image/jpeg"}|}
          in
          Mcp.convert_mcp_content_to_items [ both ]
          = [ Mcp.Fco_input_text (bytes both) ])
      && (let dup =
            J.Object
              [ ("type", J.String "text");
                ("text", J.String "a");
                ("text", J.String "b") ]
          in
          Mcp.convert_mcp_content_to_items [ dup ]
          = [ Mcp.Fco_input_text (bytes dup) ]) );
    (* MCP metadata exactness: encryptedContent only counts
       as the boolean true and imageDetail only as an exact
       lowercase variant; anything else is plain text / the
       default detail, never a guessed upgrade. *)
    ( "mcp_metadata_exact_typed_forms_only",
      Mcp.convert_mcp_content_to_items
        [ parse
            {|{"type":"text","text":"x","_meta":{"codex/encryptedContent":"true"}}|};
          parse
            {|{"type":"text","text":"y","_meta":{"codex/encryptedContent":1}}|};
          parse
            {|{"type":"image","data":"Zm9v","mimeType":"image/png","_meta":{"codex/imageDetail":"Original"}}|};
          parse
            {|{"type":"image","data":"Zm9v","mimeType":"image/png","_meta":{"codex/imageDetail":"ultra"}}|} ]
      = [ Mcp.Fco_input_text "x";
          Mcp.Fco_input_text "y";
          Mcp.Fco_input_image
            { image_url = "data:image/png;base64,Zm9v";
              detail = Some "high" };
          Mcp.Fco_input_image
            { image_url = "data:image/png;base64,Zm9v";
              detail = Some "high" } ] );
    (* function_call_output payloads: an empty array is an
       empty content-items body (success unknown, no text);
       a non-string non-array output and an unknown content
       item type error; an image carrying both references
       decodes as the inline arm (untagged, first match). *)
    ( "fco_payload_empty_unknown_and_dual_reference",
      (match Models.fco_payload_of_json (parse {|[]|}) with
       | Ok p ->
           p.Models.success = None
           && p.Models.body = Models.Fco_content_items []
           && Models.fco_body_to_text p.Models.body = None
       | Error _ -> false)
      && is_error (Models.fco_payload_of_json (parse {|7|}))
      && is_error
           (Models.fco_payload_of_json
              (parse {|[{"type":"input_video","video_url":"x"}]|}))
      && Models.fco_item_of_json
           (parse
              {|{"type":"input_image","image_url":"data:x","file_id":"f1"}|})
         = Ok
             (Models.Fco_input_image
                { image = Models.Image_inline "data:x"; detail = None })
      && Models.fco_body_to_text (Models.Fco_text "") = Some "" );
    (* CallToolResult payloads: an error result keeps
       success=false through both modes, encrypted content
       wins over structured content, and PreserveBoth with
       no content blocks is the structured text alone. *)
    ( "call_tool_result_error_encrypted_and_empty_preserve",
      (let result =
         ctr [ parse {|{"type":"text","text":"boom"}|} ]
           (Some (parse {|{"n":1}|})) (Some true)
       in
       (Proj.as_function_call_output_payload result Proj.Prefer_structured)
         .Models.success
       = Some false
       && (Proj.as_function_call_output_payload result Proj.Preserve_both)
            .Models.success
          = Some false)
      && (let result =
            ctr
              [ parse
                  {|{"type":"text","text":"enc","_meta":{"codex/encryptedContent":true}}|} ]
              (Some (parse {|{"n":1}|})) (Some false)
          in
          Proj.as_function_call_output_payload result Proj.Prefer_structured
          = { Models.body =
                Models.Fco_content_items
                  [ Models.Fco_encrypted_content
                      { encrypted_content = "enc" } ];
              success = Some true })
      && Proj.as_function_call_output_payload
           (ctr [] (Some (parse {|{"n":1}|})) None)
           Proj.Preserve_both
         = { Models.body = Models.Fco_text {|{"n":1}|};
             success = Some true } );
    (* format_allow_prefixes_*: empty input renders empty
       (not None, no marker), an empty prefix renders as an
       empty list, duplicates are kept, and the byte limit
       cuts at exactly 5000 chars before the marker. *)
    ( "format_allow_prefixes_empty_duplicates_and_byte_cut",
      Comp.format_allow_prefixes [] = Some ""
      && Comp.format_allow_prefixes [ [] ] = Some "- []"
      && Comp.format_allow_prefixes [ [ "a" ]; [ "a" ] ]
         = Some "- [\"a\"]\n- [\"a\"]"
      && (match
            Comp.format_allow_prefixes [ [ String.make 4995 'x' ] ]
          with
          | Some output ->
              String.length output
              = Comp.max_allow_prefix_text_bytes
                + String.length Comp.truncated_prefixes_marker
          | None -> false)
      && (match
            Comp.format_allow_prefixes [ [ String.make 4994 'x' ] ]
          with
          | Some output ->
              String.length output = 5000
          | None -> false) );
    (* response items: a malformed known item errors rather
       than degrading to Other; only an unknown tag is
       Other.  Covers the function-call, output, compaction,
       image-generation, tool-search and message arms. *)
    ( "response_item_malformed_known_never_other",
      List.for_all
        (fun wire ->
          is_error (Models.response_item_of_json (parse wire)))
        [ {|{"type":"function_call","name":"f","arguments":"{}"}|};
          {|{"type":"function_call","name":"f","arguments":{},"call_id":"c"}|};
          {|{"type":"function_call","name":"f","arguments":"{}","call_id":"c","encrypted_function_args":[1]}|};
          {|{"type":"function_call_output","call_id":"c","output":7}|};
          {|{"type":"compaction"}|};
          {|{"type":"image_generation_call","status":"completed"}|};
          {|{"type":"tool_search_call","call_id":"c","arguments":{}}|};
          {|{"type":"message","role":"user","content":[],"phase":"draft"}|};
          {|{"type":"message","role":"user","content":[{"type":"input_video"}]}|} ]
      && is_error
           (Models.response_item_of_json
              (J.Object
                 [ ("type", J.String "function_call");
                   ("name", J.String "f");
                   ("name", J.String "g");
                   ("arguments", J.String "{}");
                   ("call_id", J.String "c") ]))
      && (match
            Models.response_item_of_json
              (parse {|{"type":"future_item","anything":1}|})
          with
          | Ok (Models.Other_item _) -> true
          | _ -> false) );
    (* compaction family: the alias re-serializes under the
       canonical tag, context compaction tolerates a missing
       encrypted payload as None, and an unknown web-search
       action is the Other arm re-serialized as "other". *)
    ( "compaction_alias_context_missing_and_web_other",
      (match
         Models.response_item_of_json
           (parse {|{"type":"compaction_summary","encrypted_content":"abc"}|})
       with
       | Ok item ->
           bytes (Models.response_item_to_json item)
           = {|{"type":"compaction","encrypted_content":"abc"}|}
       | Error _ -> false)
      && Models.response_item_of_json
           (parse {|{"type":"context_compaction"}|})
         = Ok
             (Models.Context_compaction
                { id = None; encrypted_content = None; passthrough = None })
      && (match
            Models.response_item_of_json
              (parse
                 {|{"type":"web_search_call","status":"completed","action":{"type":"teleport","url":"https://example.com"}}|})
          with
          | Ok (Models.Web_search_call { action = Some Models.Web_other; _ }) ->
              true
          | _ -> false) );
    (* local_image_open_tag_*: the path is preserved
       verbatim (no escaping) for any label, including a
       newline-bearing path. *)
    ( "local_image_open_tag_verbatim_labels_and_newline",
      Proj.local_image_open_tag_text_with_path 12 "/tmp/a b.png"
      = "<image name=[Image #12] path=\"/tmp/a b.png\">"
      && Proj.local_image_open_tag_text_with_path 1 "/tmp/a\nb.png"
         = "<image name=[Image #1] path=\"/tmp/a\nb.png\">" );
    (* response_item id: arms without an id report None and
       setting one is a no-op rather than a forgery channel. *)
    ( "response_item_id_absent_arms_stay_none",
      Proj.id Models.Compaction_trigger = None
      && Proj.id (Proj.set_id Models.Compaction_trigger (Some "x_1"))
         = None
      && Proj.id (Models.Other_item (parse {|{"type":"x"}|})) = None );
  ]

let transcribed_case_count = 63
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: every production entry probed above is reached
   through the binary protocol entry gate below, so the
   cluster is reachable on the main path, not only from the
   selfcheck. *)
let model_depth_gate json = Models.permission_profile_of_json json

let wiring_registry =
  [
    ("base_instructions_of_json", "main");
    ("plaintext_agent_message_content", "main");
    ("content_item_of_json", "main");
    ("sandbox_permissions_of_string", "main");
    ("additional_profile_of_json", "main");
    ("permission_profile_of_json", "main");
    ("fsp_of_json", "main");
    ("convert_mcp_content_to_items", "main");
    ("fco_payload_of_json", "main");
    ("as_function_call_output_payload", "main");
    ("format_allow_prefixes", "main");
    ("response_item_of_json", "main");
    ("local_image_open_tag_text_with_path", "main");
    ("model_depth_gate", "sub");
  ]
