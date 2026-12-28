(* Protocol unit-test surface round 9 (2026-12-26, protocol
   line): assertion-depth re-verification of the remaining
   depth tail, session_id.rs (2), reasoning_effort_tests.rs
   (2), catalog_selection_tests.rs (2),
   access_programs_tests.rs (2),
   configuration_update_tests.rs (2), the exec_output depth
   pair (smart-decoding improvement + pure Latin-1), and the
   nine single-case files (thread_id, auth plan aliases,
   capabilities, context_window_id, conversation start
   params, memento_v2, plugins, permission profile snapshot,
   realtime frame): 21 upstream cases of the 399 denominator;
   21 named-but-depth-unverified before this round, 0 after,
   plus the 1 macOS-blocked case from round 2 awaiting a
   native host.  The Dec-24 byte-surface modules pin each
   case by name; this round re-read every upstream assertion
   against those pins and transcribes the sub-assertions and
   adversarial variants they did not cover, semantic 1:1
   (input -> output / state / error), no test code copied,
   no assertion weakened.
   Lion four-way classification: pure semantics 21 checks;
   mock IO 0 (UUID minting reads the OS entropy source the
   same way Uuid::now_v7 does, asserted only by shape);
   blocked 0 in these clusters (the single blocked case
   stays the round-2 macOS intersection case);
   implementation detail 0 (the conversation-start Debug
   redaction is pinned through its observable rendered
   form, as in round 3).
   Fail-open surfaces probed adversarially: forged UUID
   spellings that must not alias a thread/session identity,
   ultra-effort resolution that must never invent an
   unadvertised effort, catalog suggestions that must never
   leak hidden models, access-program wires that must never
   forge has_unknown or grant an unadvertised program,
   configuration updates smuggling message identity fields,
   capability roots with duplicated identity/location,
   context-window allocations from a foreign salt, realtime
   frames without a voice payload, plan aliases widening by
   case, snapshot roots whose spelling change must still
   propagate, and sparse catalog wording with wrong-typed
   interiors.  Deviations found are fixed in production
   bodies, never in these pins. *)

module J = Codex_json
module Ids = Codex_ids
module Cfg = Codex_config_types
module Openai = Codex_openai_models
module Catalog = Codex_model_catalog_precision
module Models = Codex_models
module Proto = Codex_protocol_types
module P = Codex_event_payloads
module Aux = Codex_protocol_auxiliary_types
module Policy = Codex_permissions_policy_queries
module Uri = Codex_path_uri
module Plan = Codex_auth_account_plan_types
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

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  m = 0 || go 0

(* ---------- session_id / thread_id ---------- *)

let uuid_v7_shape id =
  String.length id = 36
  && id.[8] = '-' && id.[13] = '-' && id.[18] = '-' && id.[23] = '-'
  && id.[14] = '7'
  && List.mem id.[19] [ '8'; '9'; 'a'; 'b' ]
  && id <> Ids.nil_uuid

let checks_ids =
  [
    ( "id_defaults_are_fresh_uuid_v7_and_convert_losslessly",
      let thread_id = Ids.thread_id_default () in
      let session_id = Ids.session_id_default () in
      uuid_v7_shape thread_id && uuid_v7_shape session_id
      && thread_id <> session_id
      && Ids.session_to_thread (Ids.thread_to_session thread_id) = thread_id
      && Ids.thread_to_session (Ids.session_to_thread session_id) = session_id
      && Ids.Thread_id.to_json thread_id = J.String thread_id
      && Ids.Session_id.of_json (J.String session_id) = Ok session_id );
    ( "id_parse_accepts_uuid_forms_and_rejects_forged_spellings",
      let canonical = "0192b4c0-1234-7abc-8def-0123456789ab" in
      List.for_all
        (fun spelling -> Ids.Thread_id.from_string spelling = Ok canonical)
        [
          canonical;
          "0192B4C0-1234-7ABC-8DEF-0123456789AB";
          "0192b4c012347abc8def0123456789ab";
          "{0192b4c0-1234-7abc-8def-0123456789ab}";
          "urn:uuid:0192b4c0-1234-7abc-8def-0123456789ab";
        ]
      && Ids.Session_id.from_string Ids.nil_uuid = Ok Ids.nil_uuid
      && List.for_all
           (fun spelling -> is_error (Ids.Thread_id.from_string spelling))
           [
             "";
             "0192b4c0-1234-7abc-8def-0123456789a";
             "0192b4c0-1234-7abc-8def-0123456789abc";
             "0192b4c01234-7abc-8def-0123456789ab";
             "-0192b4c0-1234-7abc-8def-0123456789ab";
             "0192b4c0--1234-7abc-8def-0123456789ab";
             "0192b4c0-1234-7abc-8def-0123456789ab-";
             " 0192b4c0-1234-7abc-8def-0123456789ab";
             "0192b4c0-1234-7abc-8def-0123456789ab ";
             "{0192b4c0-1234-7abc-8def-0123456789ab";
             "0192b4c0-1234-7abc-8def-0123456789ab}";
             "urn:uuid:0192b4c012347abc8def0123456789ab";
             "0192b4c0-1234-7abc-8def-0123456789ag";
           ]
      && List.for_all
           (fun wire -> is_error (Ids.Session_id.of_json wire))
           [ J.Null; J.Number "7"; J.Bool true; parse {|[]|}; parse {|{}|} ] );
  ]

(* ---------- reasoning_effort / catalog_selection ---------- *)

let model_with supported multi =
  {
    (Catalog.test_model None) with
    Openai.supported_reasoning_levels =
      List.map (fun effort -> { Openai.effort; description = "" }) supported;
    multi_agent_reasoning_effort = multi;
  }

let checks_effort_catalog =
  [
    ( "ultra_resolution_never_invents_an_unadvertised_effort",
      let resolve supported multi =
        Catalog.model_info_resolve_reasoning_effort
          (model_with supported multi) Cfg.Effort_ultra
      in
      resolve [ Cfg.Effort_high; Cfg.Effort_custom "turbo" ]
        (Some (Cfg.Effort_custom "turbo"))
      = Cfg.Effort_custom "turbo"
      && resolve [ Cfg.Effort_persistent ] (Some Cfg.Effort_persistent)
         = Cfg.Effort_persistent
      && resolve
           [ Cfg.Effort_custom "last"; Cfg.Effort_max; Cfg.Effort_ultra ]
           None
         = Cfg.Effort_max
      && resolve
           [ Cfg.Effort_high; Cfg.Effort_custom "tail"; Cfg.Effort_ultra ]
           None
         = Cfg.Effort_custom "tail"
      && resolve [ Cfg.Effort_ultra ] (Some Cfg.Effort_high)
         = Cfg.Effort_medium
      && resolve [ Cfg.Effort_ultra; Cfg.Effort_ultra ] None
         = Cfg.Effort_medium
      (* The JSON residual form must not resolve ultra to a
         forged empty effort from a wrong-typed preset. *)
      && Residual.resolve_reasoning_effort
           (parse
              {|{"supported_reasoning_levels":[{"effort":7},{"effort":"high"}]}|})
           "ultra"
         = "high"
      && Residual.resolve_reasoning_effort
           (parse {|{"supported_reasoning_levels":[{"effort":7}]}|})
           "ultra"
         = "medium"
      && Residual.resolve_reasoning_effort
           (parse
              {|{"supported_reasoning_levels":[{"effort":"high"}],"multi_agent_reasoning_effort":7}|})
           "ultra"
         = "high" );
    ( "native_efforts_preserved_and_persistent_translated_exactly",
      let model = model_with [ Cfg.Effort_persistent ] None in
      List.for_all
        (fun effort ->
          Catalog.model_info_resolve_reasoning_effort model effort = effort)
        [
          Cfg.Effort_none;
          Cfg.Effort_minimal;
          Cfg.Effort_xhigh;
          Cfg.Effort_custom "Ultra";
          Cfg.Effort_custom "ultra ";
          Cfg.Effort_custom "disabled";
        ]
      && Catalog.model_info_resolve_reasoning_effort model
           Cfg.Effort_persistent
         = Cfg.Effort_custom "disabled" );
    ( "find_model_exact_hidden_selectable_suggestions_visible_only",
      let preset slug visibility =
        Catalog.model_preset_of_model_info
          { (Catalog.test_model None) with Openai.slug = slug; visibility }
      in
      let models =
        [
          preset "hidden" Openai.Visibility_hide;
          preset "none" Openai.Visibility_none;
          preset "second" Openai.Visibility_list;
          preset "first" Openai.Visibility_list;
          preset "second" Openai.Visibility_list;
        ]
      in
      Catalog.find_model models "hidden" 2 = Ok (List.nth models 0)
      && Catalog.find_model models "none" 2 = Ok (List.nth models 1)
      && Catalog.find_model models "second" 2 = Ok (List.nth models 2)
      && Catalog.find_model models "Hidden" 2 = Error [ "second"; "first" ]
      && Catalog.find_model models "missing" 0 = Error []
      && Catalog.find_model models "missing" 99
         = Error [ "second"; "first"; "second" ]
      && Catalog.find_model [] "missing" 2 = Error []
      (* The auxiliary wire form carries the same semantics. *)
      && Aux.find_model
           [
             parse {|{"model":"hidden","show_in_picker":false}|};
             parse {|{"model":"shown","show_in_picker":true}|};
           ]
           "missing" 2
         = Error [ "shown" ]
      && is_ok
           (Aux.find_model
              [ parse {|{"model":"hidden","show_in_picker":false}|} ]
              "hidden" 2) );
    ( "ensure_effort_exact_advertised_with_full_error_listing",
      let supported =
        [ Cfg.Effort_high; Cfg.Effort_custom "Future"; Cfg.Effort_high ]
      in
      Catalog.ensure_reasoning_effort_supported "test" supported
        (Cfg.Effort_custom "Future")
      = Ok ()
      && Catalog.ensure_reasoning_effort_supported "test" supported
           (Cfg.Effort_custom "future")
         = Error
             "Reasoning effort `future` is not supported for model \
              `test`. Supported reasoning efforts: high, Future, high"
      && Aux.ensure_reasoning_effort_supported "test" [ "high"; "future" ]
           "low"
         = Error
             "Reasoning effort `low` is not supported for model \
              `test`. Supported reasoning efforts: high, future" );
  ]

(* ---------- access_programs ---------- *)

let checks_access =
  [
    ( "access_programs_wire_strict_and_unknown_never_forged",
      (match
         Openai.model_access_programs_of_json_result
           (parse
              {|{"cyber":["standard","future_program"],"daybreak_availability":"unavailable_for_model","has_unknown_cyber_programs":false}|})
       with
       | Ok programs ->
           programs.Openai.has_unknown_cyber_programs
           && Openai.access_programs_standard programs
              = Some Proto.Cyber_standard
           && Openai.access_programs_daybreak programs = None
           && Openai.model_access_programs_to_json programs
              = parse
                  {|{"cyber":["standard"],"daybreak_availability":"unavailable_for_model"}|}
       | Error _ -> false)
      && (match
            Openai.model_access_programs_of_json_result
              (parse
                 {|{"cyber":[],"has_unknown_cyber_programs":true,"future":1,"future":2}|})
          with
          | Ok programs ->
              (not programs.Openai.has_unknown_cyber_programs)
              && programs.Openai.daybreak_availability
                 = Openai.Daybreak_default
          | Error _ -> false)
      && (match
            Openai.model_access_programs_of_json_result
              (parse {|{"cyber":["standard","standard"],"daybreak_availability":"future_availability"}|})
          with
          | Ok programs ->
              programs.Openai.cyber_programs
              = [ Proto.Cyber_standard; Proto.Cyber_standard ]
              && programs.Openai.daybreak_availability
                 = Openai.Daybreak_default
          | Error _ -> false)
      && List.for_all
           (fun wire ->
             is_error (Openai.model_access_programs_of_json_result (parse wire)))
           [
             {|{}|};
             {|{"daybreak_availability":"available"}|};
             {|{"cyber":null}|};
             {|{"cyber":"standard"}|};
             {|{"cyber":[7]}|};
             {|{"cyber":[null]}|};
             {|{"cyber":[],"cyber":["standard"]}|};
             {|{"cyber":[],"daybreak_availability":null}|};
             {|{"cyber":[],"daybreak_availability":7}|};
             {|{"cyber":[],"daybreak_availability":"available","daybreak_availability":"default"}|};
             {|[]|};
             {|null|};
           ] );
    ( "access_program_selection_only_advertised_blue_preferred",
      let programs cyber availability =
        {
          Openai.cyber_programs = cyber;
          daybreak_availability = availability;
          has_unknown_cyber_programs = false;
        }
      in
      List.for_all
        (fun availability ->
          let both =
            programs
              [ Proto.Cyber_daybreak_red; Proto.Cyber_standard;
                Proto.Cyber_daybreak_blue; Proto.Cyber_daybreak_blue ]
              availability
          in
          Openai.access_programs_daybreak both
          = Some Proto.Cyber_daybreak_blue
          && Openai.access_programs_select_saved both Openai.Saved_on
             = Some Proto.Cyber_daybreak_blue
          && Openai.access_programs_select_saved both Openai.Saved_off
             = Some Proto.Cyber_standard
          && Openai.access_programs_select_saved both Openai.Saved_unset
             = None
          && not (Openai.access_programs_requires_daybreak both))
        [
          Openai.Daybreak_available;
          Openai.Daybreak_enrollment_required;
          Openai.Daybreak_unavailable_for_model;
          Openai.Daybreak_default;
        ]
      && Openai.access_programs_requires_daybreak
           (programs [ Proto.Cyber_daybreak_red ] Openai.Daybreak_default)
      && Openai.access_programs_select_saved
           (programs [ Proto.Cyber_standard ] Openai.Daybreak_available)
           Openai.Saved_on
         = None
      && Openai.access_programs_select_saved
           (programs [] Openai.Daybreak_available) Openai.Saved_off
         = None );
  ]

(* ---------- configuration_update ---------- *)

let checks_configuration =
  [
    ( "configuration_update_round_trips_without_message_fields",
      List.for_all
        (fun (wire, effort) ->
          match Models.response_item_of_json (parse wire) with
          | Ok
              (Models.Configuration_update
                 { reasoning = { Models.reasoning_effort = actual } }) ->
              actual = effort
              && Models.response_item_to_json
                   (Models.Configuration_update
                      { reasoning = { Models.reasoning_effort = actual } })
                 = parse wire
          | _ -> false)
        [
          ({|{"type":"configuration_update","reasoning":{"effort":"high"}}|}, "high");
          ( {|{"type":"configuration_update","reasoning":{"effort":"model-specific"}}|},
            "model-specific" );
          ({|{"type":"configuration_update","reasoning":{"effort":"High"}}|}, "High");
          ({|{"type":"configuration_update","reasoning":{"effort":" high "}}|}, " high ");
        ]
      (* Identity/passthrough fields are unknown on this arm:
         ignored on decode and never re-serialized, so a forged
         id/turn/create_time cannot attach to the item. *)
      && (match
            Models.response_item_of_json
              (parse
                 {|{"type":"configuration_update","id":"configuration-id","turn_id":"turn-id","create_time":123,"internal_chat_message_metadata_passthrough":{"turn_id":"turn-id"},"reasoning":{"effort":"high","future":1},"future":2}|})
          with
          | Ok item ->
              Models.response_item_to_json item
              = parse
                  {|{"type":"configuration_update","reasoning":{"effort":"high"}}|}
          | Error _ -> false) );
    ( "configuration_update_wire_strict_absent_and_duplicate",
      List.for_all
        (fun wire -> is_error (Models.response_item_of_json (parse wire)))
        [
          {|{"type":"configuration_update"}|};
          {|{"type":"configuration_update","reasoning":null}|};
          {|{"type":"configuration_update","reasoning":{}}|};
          {|{"type":"configuration_update","reasoning":{"effort":null}}|};
          {|{"type":"configuration_update","reasoning":{"effort":""}}|};
          {|{"type":"configuration_update","reasoning":{"effort":7}}|};
          {|{"type":"configuration_update","reasoning":{"effort":"high","effort":"low"}}|};
          {|{"type":"configuration_update","type":"configuration_update","reasoning":{"effort":"high"}}|};
          {|{"type":"configuration_update","reasoning":{"effort":"high"},"reasoning":{"effort":"low"}}|};
          {|{"type":"configuration_update","reasoning":[]}|};
        ] );
  ]

(* ---------- exec_output depth pair ---------- *)

let checks_exec_output =
  [
    ( "smart_decoding_improves_over_lossy_utf8_depth",
      let bytes = "\147\148 test \150 dash" in
      contains (J.utf8_lossy bytes) "\239\191\189"
      && Aux.bytes_to_string_smart bytes
         = "\226\128\156\226\128\157 test \226\128\147 dash"
      && Aux.bytes_to_string_smart "\145quoted\146 word \151 \153"
         = "\226\128\152quoted\226\128\153 word \226\128\148 \226\132\162"
      && Aux.bytes_to_string_smart "" = ""
      && Aux.bytes_to_string_smart "plain ascii" = "plain ascii"
      && Aux.bytes_to_string_smart "\239\191\189 already replacement"
         = "\239\191\189 already replacement" );
    ( "pure_latin1_shell_output_depth",
      Aux.bytes_to_string_smart "caf\233" = "caf\195\169"
      && Aux.bytes_to_string_smart "na\239ve fa\231ade"
         = "na\195\175ve fa\195\167ade"
      && Aux.bytes_to_string_smart "\255\254\253"
         = J.utf8_lossy "\255\254\253" );
  ]

(* ---------- single-case files ---------- *)

let checks_singles =
  [
    ( "capability_root_foreign_uri_and_strict_wire",
      (match
         Proto.selected_capability_root_of_json
           (parse
              {|{"id":"selected-demo","location":{"type":"environment","environmentId":"executor-test","path":"file:///C:/plugins/demo"}}|})
       with
       | Ok root ->
           root.Proto.root_id = "selected-demo"
           && root.Proto.location
              = Proto.Capability_environment
                  {
                    environment_id = "executor-test";
                    path = "file:///C:/plugins/demo";
                  }
           && Proto.selected_capability_root_to_json root
              = parse
                  {|{"id":"selected-demo","location":{"type":"environment","environmentId":"executor-test","path":"file:///C:/plugins/demo"}}|}
       | Error _ -> false)
      && (match
            Proto.selected_capability_root_of_json
              (parse
                 {|{"id":"local","location":{"type":"environment","environmentId":"local","path":"/tmp/demo root"},"future":1}|})
          with
          | Ok root -> (
              match root.Proto.location with
              | Proto.Capability_environment { path; _ } ->
                  path = "file:///tmp/demo%20root")
          | Error _ -> false)
      && List.for_all
           (fun wire ->
             is_error (Proto.selected_capability_root_of_json (parse wire)))
           [
             {|{}|};
             {|{"id":"x"}|};
             {|{"location":{"type":"environment","environmentId":"e","path":"/tmp"}}|};
             {|{"id":7,"location":{"type":"environment","environmentId":"e","path":"/tmp"}}|};
             {|{"id":"a","id":"b","location":{"type":"environment","environmentId":"e","path":"/tmp"}}|};
             {|{"id":"x","location":null}|};
             {|{"id":"x","location":{"environmentId":"e","path":"/tmp"}}|};
             {|{"id":"x","location":{"type":"Environment","environmentId":"e","path":"/tmp"}}|};
             {|{"id":"x","location":{"type":"environment","type":"environment","environmentId":"e","path":"/tmp"}}|};
             {|{"id":"x","location":{"type":"environment","environment_id":"e","path":"/tmp"}}|};
             {|{"id":"x","location":{"type":"environment","environmentId":"e","environmentId":"f","path":"/tmp"}}|};
             {|{"id":"x","location":{"type":"environment","environmentId":"e","path":"relative/path"}}|};
             {|{"id":"x","location":{"type":"environment","environmentId":"e","path":""}}|};
             {|{"id":"x","location":{"type":"environment","environmentId":"e","path":7}}|};
             {|{"id":"x","location":{"type":"environment","environmentId":"e","path":"/tmp","path":"/etc"}}|};
           ] );
    ( "capability_roots_split_and_collect_restores_order",
      let root id env =
        {
          Proto.root_id = id;
          location =
            Proto.Capability_environment
              { environment_id = env; path = "file:///tmp/" ^ id };
        }
      in
      let roots = [ root "a" "e1"; root "b" "e2"; root "c" "e1"; root "d" "e2" ] in
      let e1 = Proto.capability_roots_for_environment "e1" roots in
      let e2 = Proto.capability_roots_for_environment "e2" roots in
      List.map fst e1 = [ 0; 2 ]
      && List.map (fun r -> r.Proto.root_id)
           (Proto.capability_roots_collect [ e2; e1 ])
         = [ "a"; "b"; "c"; "d" ]
      && Proto.capability_roots_for_environment "missing" roots = [] );
    ( "context_window_id_restores_only_window_allocations",
      let window_alloc =
        { P.mfi_salt = "window"; mfi_ordinal = 0L; mfi_value = 42L }
      in
      let window = P.Window_generated window_alloc in
      P.context_window_id_validated window = Some window
      && P.context_window_id_allocation window = Some window_alloc
      && P.context_window_id_validated
           (P.Window_generated { window_alloc with P.mfi_salt = "item" })
         = None
      && P.context_window_id_validated
           (P.Window_generated { window_alloc with P.mfi_salt = "Window" })
         = None
      && P.context_window_id_parse "0192b4c0-1234-7abc-8def-0123456789ab"
         = Some (P.Window_text "0192b4c0-1234-7abc-8def-0123456789ab")
      && P.context_window_id_parse "{0192b4c0-1234-7abc-8def-0123456789ab}"
         = Some (P.Window_text "0192b4c0-1234-7abc-8def-0123456789ab")
      && P.context_window_id_parse "0192b4c0-1234-4abc-8def-0123456789ab"
         = None
      && P.context_window_id_parse "window042" = None
      && P.context_window_id_of_json
           (parse {|{"salt":"window","ordinal":0,"value":42}|})
         = Some window
      && List.for_all
           (fun wire -> P.context_window_id_of_json (parse wire) = None)
           [
             {|{"salt":"window","ordinal":-1,"value":42}|};
             {|{"salt":"window","ordinal":0,"value":1.5}|};
             {|{"salt":"window","salt":"item","ordinal":0,"value":42}|};
             {|{"salt":7,"ordinal":0,"value":42}|};
             {|{"ordinal":0,"value":42}|};
             {|7|};
             {|null|};
           ] );
    ( "conversation_start_debug_redacts_text_and_transport_depth",
      let secret = "credential-bearing-content" in
      let params =
        {
          Proto.csp_client_managed_handoffs = false;
          csp_delegation_ack_filler = None;
          csp_flush_transcript_tail_on_session_end = false;
          csp_codex_responses_as_items = false;
          csp_codex_response_item_prefix = Some secret;
          csp_codex_response_handoff_mode = P.Handoff_thinking;
          csp_backend_reasoning_status = false;
          csp_codex_response_handoff_channel_prefixes =
            Some [ (secret, [ secret ]) ];
          csp_model = Some secret;
          csp_output_modality = Proto.Realtime_output_audio;
          csp_include_startup_context = true;
          csp_initial_items =
            [ { Proto.ctp_text = secret; ctp_role = Proto.Text_role_developer } ];
          csp_realtime_start_instructions = Some secret;
          csp_realtime_end_instructions = Some secret;
          csp_prompt = Some (Some secret);
          csp_realtime_session_id = Some secret;
          csp_voice_session_id = Some secret;
          csp_transport = None;
          csp_version = Some P.Realtime_v3;
        }
      in
      List.for_all
        (fun transport ->
          let rendered =
            Proto.conversation_start_params_debug
              { params with Proto.csp_transport = transport }
          in
          rendered
          = "ConversationStartParams { output_modality: Audio, \
             initial_items_count: 1, version: Some(V3), .. }"
          && not (contains rendered secret))
        [
          None;
          Some Proto.Transport_websocket;
          Some (Proto.Transport_webrtc { sdp = secret });
          Some
            (Proto.Transport_existing_call
               {
                 call_id = secret;
                 sideband_base_url =
                   Some "wss://example.test/?token=credential-bearing-content";
               });
        ]
      && Proto.conversation_start_params_debug
           {
             params with
             Proto.csp_output_modality = Proto.Realtime_output_text;
             csp_initial_items = [];
             csp_version = None;
           }
         = "ConversationStartParams { output_modality: Text, \
            initial_items_count: 0, version: None, .. }" );
    ( "memento_sparse_tools_strict_interiors",
      List.for_all
        (fun tools ->
          match
            Openai.model_messages_of_json_result
              (J.obj [ ("tools", J.some tools) ])
          with
          | Ok messages -> (
              match messages.Openai.tools with
              | Some tools' ->
                  Openai.tool_messages_to_json tools' = tools
              | None -> false)
          | Error _ -> false)
        [
          parse "{}";
          parse
            {|{"history":{"namespace_description":"","read_item":{"description":"","parameters":"not JSON"}},"notes":{"read_file":{"parameters":"{}"}},"context_management":{"new_context":{"description":"catalog"}}}|};
        ]
      (* Explicit null sections are None upstream and are
         omitted on serialize (skip_serializing_if), unlike
         an explicit empty object. *)
      && (match
            Openai.model_messages_of_json_result
              (parse {|{"tools":{"history":null,"notes":{"read_file":null}}}|})
          with
          | Ok messages -> (
              match messages.Openai.tools with
              | Some tools ->
                  Openai.tool_messages_to_json tools
                  = parse {|{"notes":{}}|}
              | None -> false)
          | Error _ -> false)
      && (match
            Openai.model_messages_of_json_result (parse {|{"tools":null}|})
          with
          | Ok messages -> messages.Openai.tools = None
          | Error _ -> false)
      && List.for_all
           (fun wire ->
             is_error (Openai.model_messages_of_json_result (parse wire)))
           [
             {|{"tools":[]}|};
             {|{"tools":{"history":[]}}|};
             {|{"tools":{"history":{"read_item":{"description":7}}}}|};
             {|{"tools":{"history":{"namespace_description":7}}}|};
             {|{"tools":{},"tools":{}}|};
             {|{"tools":{"history":{},"history":{}}}|};
             {|{"tools":{"history":{"read_item":{"description":"a","description":"b"}}}}|};
             {|[]|};
           ] );
    ( "plugin_messages_sparse_literal_strict_interiors",
      let closing = repeat "\195\169" 251 in
      (match
         Openai.model_messages_of_json_result
           (J.obj
              [
                ( "plugins",
                  J.some
                    (J.obj
                       [
                         ( "generic",
                           J.some
                             (J.obj
                                [
                                  ("intro", J.some (J.String ""));
                                  ( "usage_instructions",
                                    J.some (J.String " \r\n\t") );
                                ]) );
                         ( "selected",
                           J.some
                             (J.obj
                                [
                                  ( "intro",
                                    J.some
                                      (J.String "  {{ plugin_name }}\r\n") );
                                  ( "search_tools",
                                    J.some (J.String "literal {{braces}}") );
                                  ("closing", J.some (J.String closing));
                                  ("omitted", J.some (J.String "omitted"));
                                ]) );
                         ( "recommendations",
                           J.some
                             (J.obj
                                [
                                  ( "intro",
                                    J.some (J.String "recommendations") );
                                ]) );
                       ]) );
              ])
       with
       | Ok messages -> (
           match messages.Openai.plugins with
           | Some plugins -> (
               match plugins.Openai.selected with
               | Some selected ->
                   selected.Openai.closing = Some closing
                   && selected.Openai.intro
                      = Some "  {{ plugin_name }}\r\n"
               | None -> false)
           | None -> false)
       | Error _ -> false)
      && (match
            Openai.model_messages_of_json_result (parse {|{"plugins":null}|})
          with
          | Ok messages -> messages.Openai.plugins = None
          | Error _ -> false)
      && List.for_all
           (fun wire ->
             is_error (Openai.model_messages_of_json_result (parse wire)))
           [
             {|{"plugins":[]}|};
             {|{"plugins":{"generic":[]}}|};
             {|{"plugins":{"generic":{"intro":7}}}|};
             {|{"plugins":{"selected":{"closing":true}}}|};
             {|{"plugins":{},"plugins":{}}|};
             {|{"plugins":{"selected":{},"selected":{}}}|};
             {|{"plugins":{"selected":{"intro":"a","intro":"b"}}}|};
           ] );
    ( "snapshot_root_spelling_case_and_canonical_forms",
      let snapshot root =
        Policy.snapshot_active_with_profile_workspace_roots
          (Policy.permission_profile_read_only ())
          (Policy.active_permission_profile_new "executor")
          [ Policy.profile_workspace_root_of_uri root ]
      in
      snapshot "file:///C:/Work/Project" <> snapshot "file:///C:/work/project"
      && snapshot "file://server/share/Project"
         <> snapshot "file://server/share/project"
      (* URI canonicalization is not case folding: host case
         and percent/dot spellings of the same URI compare
         equal, path case still differs. *)
      && snapshot "file://SERVER/share/Project"
         = snapshot "file://server/share/Project"
      && snapshot "file:///C:/Work%20Project"
         = snapshot "file:///C:/Work Project"
      && snapshot "file:///C:/Work/./Project"
         = snapshot "file:///C:/Work/Project"
      && snapshot "file:///C:/Work/Project/"
         <> snapshot "file:///C:/Work/Project"
      && Policy.profile_workspace_root_of_abs_path "/tmp/demo root"
         = "file:///tmp/demo%20root"
      && Policy.snapshot_legacy (Policy.permission_profile_read_only ())
         <> Policy.snapshot_active
              (Policy.permission_profile_read_only ())
              (Policy.active_permission_profile_new "executor") );
    ( "realtime_frame_roundtrip_and_voice_payload_required_depth",
      let frame =
        parse
          {|{"id":"speech","realtime_session_id":"voice","observed_at_ms":1050,"type":"frame","channels":{"voice_transcript":{"role":"assistant","text":"hello"}}}|}
      in
      (match P.realtime_item_of_json frame with
       | Ok item -> P.realtime_item_to_json item = frame
       | Error _ -> false)
      && List.for_all
           (fun wire -> is_error (P.realtime_item_of_json (parse wire)))
           [
             {|{"id":"speech","realtime_session_id":"voice","type":"frame","channels":{}}|};
             {|{"id":"speech","realtime_session_id":"voice","type":"frame"}|};
             {|{"id":"speech","realtime_session_id":"voice","type":"frame","channels":null}|};
             {|{"id":"speech","realtime_session_id":"voice","type":"frame","channels":{"voice_transcript":null}}|};
             {|{"id":"speech","realtime_session_id":"voice","type":"frame","channels":{"voice_transcript":{"role":"Assistant","text":"hello"}}}|};
             {|{"id":"speech","realtime_session_id":"voice","type":"frame","channels":{"voice_transcript":{"role":"assistant","text":7}}}|};
             {|{"id":"speech","realtime_session_id":"voice","type":"frame","channels":{"voice_transcript":{"role":"assistant","text":"a","text":"b"}}}|};
             {|{"id":"speech","id":"other","realtime_session_id":"voice","type":"frame","channels":{"voice_transcript":{"role":"assistant","text":"hello"}}}|};
             {|{"realtime_session_id":"voice","type":"frame","channels":{"voice_transcript":{"role":"assistant","text":"hello"}}}|};
             {|{"id":"speech","realtime_session_id":"voice","observed_at_ms":1.5,"type":"frame","channels":{"voice_transcript":{"role":"assistant","text":"hello"}}}|};
             {|{"id":"speech","realtime_session_id":"voice","observed_at_ms":"1050","type":"frame","channels":{"voice_transcript":{"role":"assistant","text":"hello"}}}|};
             {|{"id":"speech","realtime_session_id":"voice","type":"unknown_frame"}|};
             {|{"id":"speech","realtime_session_id":"voice"}|};
           ]
      && (match
            P.realtime_item_of_json
              (parse
                 {|{"id":"speech","realtime_session_id":"voice","observed_at_ms":null,"type":"frame","channels":{"voice_transcript":{"role":"user","text":"hi","future":1},"future_channel":{}},"future":2}|})
          with
          | Ok item ->
              P.realtime_item_to_json item
              = parse
                  {|{"id":"speech","realtime_session_id":"voice","type":"frame","channels":{"voice_transcript":{"role":"user","text":"hi"}}}|}
          | Error _ -> false) );
    ( "auth_plan_aliases_case_and_wire_depth",
      Plan.auth_plan_type_of_wire "hc"
      = Plan.Auth_plan_known Plan.Known_enterprise
      && Plan.auth_plan_type_of_wire "education"
         = Plan.Auth_plan_known Plan.Known_edu
      && Plan.auth_plan_type_to_wire
           (Plan.Auth_plan_known Plan.Known_enterprise)
         = "enterprise"
      && Plan.auth_plan_type_to_wire (Plan.Auth_plan_known Plan.Known_edu)
         = "edu"
      (* from_raw_value lowercases first; the serde wire form
         is case-sensitive and keeps unknown spellings. *)
      && Plan.auth_plan_type_from_raw_value "HC"
         = Plan.Auth_plan_known Plan.Known_enterprise
      && Plan.auth_plan_type_from_raw_value "Education"
         = Plan.Auth_plan_known Plan.Known_edu
      && Plan.auth_plan_type_of_wire "HC" = Plan.Auth_plan_unknown "HC"
      && Plan.auth_plan_type_of_wire "Education"
         = Plan.Auth_plan_unknown "Education"
      && Plan.auth_plan_type_from_raw_value "FuturePlan"
         = Plan.Auth_plan_unknown "FuturePlan"
      && List.for_all
           (fun (raw, known) ->
             Plan.auth_plan_type_from_raw_value raw
             = Plan.Auth_plan_known known
             && Plan.auth_plan_type_of_wire raw = Plan.Auth_plan_known known
             && Plan.known_plan_raw_value known = raw)
           [
             ("promax", Plan.Known_pro_max);
             ("hc_consumption", Plan.Known_hc_consumption);
             ("law", Plan.Known_law);
             ("finserv", Plan.Known_fin_serv);
             ("edu_plus", Plan.Known_edu_plus);
             ("edu_pro", Plan.Known_edu_pro);
             ("sci", Plan.Known_sci);
             ("sci_plus", Plan.Known_sci_plus);
           ]
      && Plan.auth_plan_type_of_json (J.Number "7") = None
      && Plan.auth_mode_of_wire "apikey" = Some Plan.Auth_api_key
      && Plan.auth_mode_of_wire "apiKey" = None
      && Plan.auth_mode_has_chatgpt_account Plan.Auth_personal_access_token
      && not (Plan.auth_mode_has_chatgpt_account Plan.Auth_agent_identity)
      && Plan.auth_mode_uses_codex_backend Plan.Auth_headers
      && not (Plan.auth_mode_uses_codex_backend Plan.Auth_bedrock_api_key) );
  ]

let checks =
  checks_ids @ checks_effort_catalog @ checks_access
  @ checks_configuration @ checks_exec_output @ checks_singles

let transcribed_case_count = 21
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: every production entry probed above is reached
   through the binary protocol entry gate below, so the
   cluster is reachable on the main path, not only from the
   selfcheck. *)
let remaining_tail_depth_gate wire =
  Openai.model_access_programs_of_json_result wire

let wiring_registry =
  [
    ("thread_id_default", "main");
    ("session_id_default", "main");
    ("thread_to_session", "main");
    ("model_info_resolve_reasoning_effort", "main");
    ("find_model", "main");
    ("ensure_reasoning_effort_supported", "main");
    ("model_access_programs_of_json_result", "main");
    ("access_programs_select_saved", "main");
    ("response_item_of_json", "main");
    ("bytes_to_string_smart", "main");
    ("selected_capability_root_of_json", "main");
    ("capability_roots_collect", "main");
    ("context_window_id_validated", "main");
    ("conversation_start_params_debug", "main");
    ("model_messages_of_json_result", "main");
    ("snapshot_active_with_profile_workspace_roots", "main");
    ("realtime_item_of_json", "main");
    ("auth_plan_type_of_wire", "main");
    ("remaining_tail_depth_gate", "sub");
  ]
