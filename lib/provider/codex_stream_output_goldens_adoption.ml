(* Provider goldens registry, root adoption trace, precision
   checks and the standing filename-naming scan for the
   assistant-stream-parsing / output-truncation-budget /
   call-identity-cancellation-backoff transcription.
   Register only: no differential execution, no
   network/login/dialogue verification. Differing goldens
   are never auto-accepted. *)

module Stream = Codex_assistant_stream_parsing
module Budget = Codex_output_truncation_budget
module Identity = Codex_call_identity_cancellation_backoff
module Naming = Codex_string_utilities_goldens_adoption
module J = Codex_json

(* Crate goldens registry extension measured at 52baeae:
   (crate, .rs files, lines, .snap files, test files).
   Inline #[cfg(test)] modules ride inside their source
   files; only separate test files count in the last column. *)
let goldens_registry_stream_output =
  [
    ("utils/stream-parser", 8, 1506, 0, 0);
    ("utils/output-truncation", 2, 1148, 0, 1);
    ("tool-call-id", 1, 53, 0, 0);
    ("async-utils", 2, 116, 0, 0);
  ]

let goldens_totals_stream_output =
  List.fold_left
    (fun (files, lines, snaps, tests) (_, f, l, s, t) ->
      (files + f, lines + l, snaps + s, tests + t))
    (0, 0, 0, 0) goldens_registry_stream_output

let goldens_registry_stream_output_valid =
  goldens_totals_stream_output = (13, 2823, 0, 1)

(* bin/main root adoption trace, provider side (bin/main
   itself stays integrator-owned and untouched): the phases
   by which the root adopts the stream/output bodies, in
   order. *)
let root_adoption_stream_output_phases =
  [
    "register stream output provider modules in dune";
    "bind Codex_assistant_stream_parsing at assistant text stream sites";
    "bind Codex_output_truncation_budget at tool output budget sites";
    "bind Codex_call_identity_cancellation_backoff at dispatch sites";
    "run filename naming scan over provider directory";
    "run differential scan registry entries for stream output surfaces";
  ]

let root_adoption_stream_output_forbidden =
  [
    "serial-number module names";
    "index-suffixed module names";
    "auto-accepted goldens";
    "network verification before hard instruction expiry";
  ]

let root_trace_stream_output_validate phases =
  let rec go expected actual =
    match (expected, actual) with
    | [], [] -> Ok ()
    | [], _ :: _ -> Error "extra phase"
    | missing :: _, [] -> Error ("missing phase: " ^ missing)
    | e :: er, a :: ar ->
        if e = a then go er ar
        else if List.mem a root_adoption_stream_output_phases then
          Error ("out of order phase: " ^ a)
        else Error ("unknown phase: " ^ a)
  in
  go root_adoption_stream_output_phases phases

(* Standing filename-naming scan (permanent registry item),
   extended registry: the previous directory listing plus
   this round's modules, judged by the executed
   filename_is_semantic scan. Violations must be empty
   before the round reports. *)
let provider_module_registry_stream_output =
  Naming.provider_module_registry
  @ [
      "codex_assistant_stream_parsing";
      "codex_output_truncation_budget";
      "codex_call_identity_cancellation_backoff";
      "codex_stream_output_goldens_adoption";
    ]

let provider_filename_scan_stream_output_violations =
  List.filter
    (fun name -> not (Naming.filename_is_semantic name))
    provider_module_registry_stream_output

let provider_filename_scan_stream_output_clean =
  provider_filename_scan_stream_output_violations = []

(* Precision checks over the new bodies and the naming scan;
   registered, not executed this round. *)
let precision_stream_output_checks =
  [
    ( "assistant stream parsing checks",
      Stream.assistant_stream_parsing_checks_pass );
    ( "output truncation budget checks",
      Budget.output_truncation_budget_checks_pass );
    ( "call identity cancellation backoff checks",
      Identity.call_identity_cancellation_backoff_checks_pass );
    ("goldens registry valid", goldens_registry_stream_output_valid);
    ( "filename scan clean",
      provider_filename_scan_stream_output_clean );
    ( "adoption trace identity",
      root_trace_stream_output_validate root_adoption_stream_output_phases
      = Ok () );
    ( "serial name rejected",
      not (Naming.filename_is_semantic "codex_stream_r99") );
    ( "index name rejected",
      not (Naming.filename_is_semantic "codex_output_2") );
    ( "semantic names accepted",
      Naming.filename_is_semantic "codex_assistant_stream_parsing"
      && Naming.filename_is_semantic "codex_output_truncation_budget"
      && Naming.filename_is_semantic
           "codex_call_identity_cancellation_backoff"
      && Naming.filename_is_semantic
           "codex_stream_output_goldens_adoption" );
    ( "citation chunk boundary buffering",
      let parser = Stream.citation_stream_parser_new () in
      let first = Stream.citation_push_str parser "abc <oai-mem-" in
      let second =
        Stream.citation_push_str parser "citation>x</oai-mem-citation>z"
      in
      first.visible_text = "abc " && first.extracted = []
      && second.visible_text = "z" && second.extracted = [ "x" ] );
    ( "inline longest opener wins",
      let parser =
        Stream.inline_hidden_tag_parser_new
          [
            {
              Stream.spec_tag = "a";
              open_delimiter = "<x>";
              close_delimiter = "</x>";
            };
            {
              Stream.spec_tag = "b";
              open_delimiter = "<x>y";
              close_delimiter = "</y>";
            };
          ]
      in
      let out = Stream.inline_push_str parser "a<x>yb</y>z" in
      out.visible_text = "az"
      && out.extracted = [ { Stream.tag = "b"; content = "b" } ] );
    ( "assistant plan after citation stripping",
      let parser = Stream.assistant_text_stream_parser_new true in
      let seeded = Stream.assistant_push_str parser "Intro\n<proposed" in
      let parsed =
        Stream.assistant_push_str parser
          "_plan>\n- step <oai-mem-citation>doc</oai-mem-citation>\n"
      in
      let tail = Stream.assistant_push_str parser "</proposed_plan>\nOutro" in
      seeded.assistant_visible_text = "Intro\n"
      && parsed.citations = [ "doc" ]
      && parsed.plan_segments
         = [
             Stream.Proposed_plan_start;
             Stream.Proposed_plan_delta "- step \n";
           ]
      && tail.assistant_visible_text = "Outro"
      && tail.plan_segments
         = [ Stream.Proposed_plan_end; Stream.Plan_normal "Outro" ] );
    ( "utf8 split code points",
      let inner =
        Stream.citation_stream_text_parser
          (Stream.citation_stream_parser_new ())
      in
      let parser = Stream.utf8_stream_parser_new inner in
      match
        ( Stream.utf8_push_bytes parser "A\xc3",
          Stream.utf8_push_bytes parser "\xa9<oai-mem-citation>\xe4",
          Stream.utf8_push_bytes parser "\xb8\xad</oai-mem-citation>Z" )
      with
      | Ok _, Ok _, Ok third ->
          third.visible_text = "Z" && third.extracted = [ "\xe4\xb8\xad" ]
      | _ -> false );
    ( "utf8 rollback on invalid chunk",
      let inner =
        Stream.citation_stream_text_parser
          (Stream.citation_stream_parser_new ())
      in
      let parser = Stream.utf8_stream_parser_new inner in
      match Stream.utf8_push_bytes parser "ok\xff" with
      | Error (Stream.Invalid_utf8 { valid_up_to = 2; error_len = 1 }) -> begin
          match Stream.utf8_push_bytes parser "!" with
          | Ok next -> next.visible_text = "!"
          | Error _ -> false
        end
      | _ -> false );
    ( "utf8 incomplete at eof",
      let inner =
        Stream.citation_stream_text_parser
          (Stream.citation_stream_parser_new ())
      in
      let parser = Stream.utf8_stream_parser_new inner in
      match Stream.utf8_push_bytes parser "\xe2\x82" with
      | Ok _ -> Stream.utf8_finish parser = Error Stream.Incomplete_utf8_at_eof
      | Error _ -> false );
    ( "boundary normalization clamps and orders",
      let items =
        [ Budget.Input_text "abcd"; Budget.Input_image (J.Obj []) ]
      in
      let boundaries =
        [
          Budget.output_boundary 5 99;
          Budget.output_boundary 0 2;
          Budget.output_boundary 1 7;
        ]
      in
      Budget.normalize_boundaries items boundaries;
      List.map
        (fun b -> (b.Budget.boundary_item_index, b.Budget.boundary_text_offset))
        boundaries
      = [ (2, 0); (2, 0); (2, 0) ] );
    ( "mixed audio omission notice",
      Budget.truncate_function_output_items_with_policy
        [ Budget.Input_audio (J.Obj []); Budget.Input_text "ab" ]
        (Budget.Tokens 2) (fun _ -> 5)
      = [
          Budget.Input_text "ab";
          Budget.Input_text "[omitted 1 audio items ...]";
        ] );
    ( "measured metadata pairing",
      Budget.truncate_measured_tool_output_with_metadata
        [ (Budget.Input_text "ab", 0, "kept"); (Budget.Input_text "cd", 0, "dropped") ]
        (Budget.Bytes 2) "default"
      = [
          (Budget.Input_text "ab", 0, "kept");
          (Budget.Input_text "[omitted 1 text items ...]", 0, "default");
        ] );
    ( "mcp plain preview bounded",
      let result =
        {
          Budget.result_content =
            [
              J.Obj
                [
                  ("type", J.Str "text");
                  ("text", J.Str (String.make 400 'x'));
                ];
            ];
          result_structured_content = None;
          result_is_error = Some false;
          result_meta = None;
        }
      in
      let truncated, replaced = Budget.truncate_mcp_tool_result result 120 in
      replaced
      && String.length (Budget.call_tool_result_serialized truncated) <= 120
      && truncated.result_is_error = Some false );
    ( "mcp within budget borrowed",
      let result =
        {
          Budget.result_content =
            [ J.Obj [ ("type", J.Str "text"); ("text", J.Str "hi") ] ];
          result_structured_content = None;
          result_is_error = None;
          result_meta = None;
        }
      in
      snd (Budget.truncate_mcp_tool_result result 1000) = false );
    ( "auth challenge stripped",
      let result =
        {
          Budget.result_content = [];
          result_structured_content = None;
          result_is_error = None;
          result_meta =
            Some
              (J.Obj
                 [
                   ("mcp/www_authenticate", J.Str "Bearer");
                   ("keep", J.Str "yes");
                 ]);
        }
      in
      let redacted, owned = Budget.without_auth_challenge result in
      owned && redacted.result_meta = Some (J.Obj [ ("keep", J.Str "yes") ]) );
    ( "backoff saturates",
      Identity.backoff_base_ms 100 = max_int
      && Identity.backoff_with_jitter 100 1.05 = max_int );
    ( "cancellation token sticky",
      let token = Identity.cancellation_token_new () in
      Identity.cancellation_token_cancel token;
      Identity.cancellation_token_cancel token;
      Identity.cancellation_token_is_cancelled token
      && Identity.or_cancel_race_of token false
         = Identity.Token_already_cancelled );
  ]

let precision_stream_output_count = List.length precision_stream_output_checks

let precision_stream_output_failures =
  List.filter_map
    (fun (name, ok) -> if ok then None else Some name)
    precision_stream_output_checks

let stream_output_stack () =
  ( goldens_totals_stream_output,
    provider_filename_scan_stream_output_clean,
    precision_stream_output_count )
