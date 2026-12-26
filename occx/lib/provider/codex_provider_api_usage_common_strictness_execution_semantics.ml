(* Completeness deepening round 75 (2026-12-26):
   codex-api usage/memories/safety/guardian/error/common serde
   strictness execution本体, semantic 1:1 at 52baeae.  Upstream
   shape: endpoint/usage.rs (UsageResponse/[UsagePeriod; 1]/
   Amount, parse_usd_nanos, ties-to-even percent),
   endpoint/memories.rs + common.rs MemorySummarizeInput/Output
   (traces rename, trace_summary alias raw_memory),
   common.rs SafetyBuffering (from_value decode, retry_model
   rename, show_buffering_ui skip) and the serialize-only
   Reasoning/TextControls/ResponsesApiRequest/
   ResponseCreateWsRequest/AccessPrograms/PromptCacheOptions
   shapes, safety_buffering.rs treatment headers,
   guardian_assessment.rs, error.rs parse_terminal_provider_
   error/parse_http_provider_error/audio_input_error_kind, and
   common.rs with_tool_results typed-shape validation.
   Earlier rounds left Codex_api_endpoints.parse_usd_nanos
   fail-open (trim, missing/short/long fraction truncated,
   hex/underscore/sign spellings, wrapping overflow) with no
   decode_usage or SummarizeResponse decoder at all; the
   realtime-root decode_usage copy last-wins on duplicate known
   fields and masked wrong-typed period bounds to 0; both
   usage copies accepted OCaml i64 spellings and an
   overflowing period span; the bridge SafetyBuffering and
   misalignment decoders rejected duplicates upstream
   from_value collapses last-wins; audio number parsing
   accepted OCaml hex-float/underscore forms; custom reasoning
   effort above i64 max (or with plus/leading zeros) stayed a
   string and "-1" went out as a number in Codex_responses;
   and the endpoint with_tool_results copy read input
   last-wins without validating the typed shape of non-target
   items.  All fixed in Codex_api_endpoints,
   Codex_provider_api_endpoint_execution_semantics,
   Codex_provider_api_endpoint_realtime_root_semantics,
   Codex_provider_api_bridge_common_execution_semantics,
   Codex_api_error and Codex_responses; this module executes
   them with negative probes.  Upstream leniency is preserved
   where it exists: unknown fields are ignored, missing
   Options default to None, only an explicit null
   effective_usage_limit means uncapped, malformed
   misalignment details collapse to None while the error still
   surfaces, and an over-budget tool result is skipped rather
   than failing the splice.  Overlap registered only: the
   three decode_usage copies and two with_tool_results copies
   above; nothing replaced.  DEMO web_search/default tool
   supply and the permissions bridge are untouched.  ococ
   overlap unchanged. *)

module AE = Codex_api_endpoints
module EP = Codex_provider_api_endpoint_execution_semantics
module RR = Codex_provider_api_endpoint_realtime_root_semantics
module BR = Codex_provider_api_bridge_common_execution_semantics
module E = Codex_api_error
module SSE = Codex_sse
module R = Codex_responses
module M = Codex_models
module J = Codex_json

let ok r = Result.is_ok r
let err r = Result.is_error r

let keys = function J.Obj fields -> List.map fst fields | _ -> []

(* ---------- endpoint/usage.rs ---------- *)

let usage_body used limit =
  let limit_json =
    match limit with
    | None -> "null"
    | Some amount ->
        Printf.sprintf "{\"amount\":\"%s\",\"unit\":\"usd\"}" amount
  in
  Printf.sprintf
    "{\"reached\":false,\"usage_periods\":[{\"period\":\"month\",\"period_start\":1793491200,\"period_end\":1796083200,\"current_usage_amount\":{\"amount\":\"%s\",\"unit\":\"usd\"},\"effective_usage_limit\":%s}]}"
    used limit_json

let usage_json used limit =
  match J.of_string (usage_body used limit) with
  | Ok j -> j
  | Error _ -> J.null

let ep_percent used limit =
  match EP.decode_usage (usage_body used limit) with
  | Some spend -> spend.EP.used_percent
  | None -> Some (-1)

let ae_percent used limit =
  match AE.decode_usage (usage_json used limit) with
  | Some spend -> spend.AE.used_percent
  | None -> Some (-1)

let rr_percent used limit =
  match RR.decode_usage (usage_body used limit) with
  | Some j -> (
      match J.get "used_percent" j with
      | Some (J.Num n) -> Some (int_of_string n)
      | Some J.Null -> None
      | _ -> Some (-1))
  | None -> Some (-1)

(* ---------- memories / common summarize ---------- *)

let summarize_item =
  J.obj
    [ ("trace_summary", J.str "raw"); ("memory_summary", J.str "summary") ]

(* ---------- safety / guardian ---------- *)

let safety =
  J.obj
    [
      ("use_cases", J.arr [ J.str "a" ]);
      ("reasons", J.arr [ J.str "b" ]);
      ("retry_model", J.str "fast");
    ]

let guardian_metadata =
  J.obj
    [
      ( "guardian",
        J.obj
          [ ("item_id", J.str "item-1"); ("requires_review", J.bool true) ] );
    ]

(* ---------- error.rs ---------- *)

let terminal code status =
  E.parse_terminal_provider_error
    (Some (J.obj [ ("code", J.str code); ("message", J.str "boom") ]))
    status

(* ---------- common.rs with_tool_results ---------- *)

let tool_json =
  "{\"input\":[{\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":[{\"name\":\"f\",\"arguments\":\"{}\"},{\"name\":\"g\",\"arguments\":\"{}\"}]}}]}"

let bridge_body =
  { BR.compact_bytes = 7; as_json = "{\"ok\":1}"; nested_call_id_json = None }

let endpoint_body =
  {
    EP.tool_result_json = "{\"ok\":1}";
    tool_result_compact_bytes = 7;
    nested_call_id_json = None;
  }

let probes =
  [
    (* parse_usd_nanos grammar (all copies) *)
    ( "usd nanos valid two digit fraction",
      AE.parse_usd_nanos "12.50" = Some 12_500_000_000L );
    ( "usd nanos format round trip",
      match AE.parse_usd_nanos "12.50" with
      | Some n -> AE.format_usd_nanos n = "12.5"
      | None -> false );
    ("usd nanos one digit fraction rejected", AE.parse_usd_nanos "12.5" = None);
    ("usd nanos no fraction rejected", AE.parse_usd_nanos "12" = None);
    ( "usd nanos ten digit fraction rejected",
      AE.parse_usd_nanos "1.0000000000" = None );
    ( "usd nanos nine digit fraction valid",
      AE.parse_usd_nanos "0.000000099" = Some 99L );
    ("usd nanos trimmed rejected", AE.parse_usd_nanos " 1.00 " = None);
    ("usd nanos negative rejected", AE.parse_usd_nanos "-1.00" = None);
    ("usd nanos plus rejected", AE.parse_usd_nanos "+1.00" = None);
    ("usd nanos hex rejected", AE.parse_usd_nanos "0x10.00" = None);
    ("usd nanos underscore rejected", AE.parse_usd_nanos "1_0.00" = None);
    ("usd nanos exponent rejected", AE.parse_usd_nanos "1.00e2" = None);
    ("usd nanos empty whole rejected", AE.parse_usd_nanos ".50" = None);
    ("usd nanos empty fraction rejected", AE.parse_usd_nanos "1." = None);
    ("usd nanos nan rejected", AE.parse_usd_nanos "NaN" = None);
    ( "usd nanos leading zeros whole valid",
      AE.parse_usd_nanos "0001.00" = Some 1_000_000_000L );
    ( "usd nanos above i64 rejected in endpoints copy",
      AE.parse_usd_nanos "18446744073709551615.99" = None );
    ( "usd nanos u64 max whole valid in endpoint copy",
      EP.parse_usd_nanos "18446744073709551615.999999999" <> None );
    ( "usd nanos above u64 whole rejected in endpoint copy",
      EP.parse_usd_nanos "18446744073709551616.00" = None );
    ( "usd nanos leading zeros u64 max valid in endpoint copy",
      EP.parse_usd_nanos "00018446744073709551615.00" <> None );
    ( "usd nanos leading zeros u64 max valid in realtime copy",
      RR.parse_usd_nanos "00018446744073709551615.00" <> None );
    (* decode_usage percent + shape (three copies agree) *)
    ("usage percent plain", ep_percent "78.42" (Some "100.00") = Some 78);
    ("usage percent rounds up", ep_percent "74.60" (Some "100.00") = Some 75);
    ( "usage percent ties to even up",
      ep_percent "8.95" (Some "10.00") = Some 90 );
    ( "usage percent ties to even down",
      ep_percent "8.85" (Some "10.00") = Some 88 );
    ("usage percent eighth ties down", ep_percent "1.00" (Some "8.00") = Some 12);
    ("usage percent eighth ties up", ep_percent "3.00" (Some "8.00") = Some 38);
    ("usage percent zero limit reached", ep_percent "0.00" (Some "0.00") = Some 100);
    ("usage percent over limit", ep_percent "101.99" (Some "100.00") = Some 100);
    ("usage uncapped percent none", ep_percent "70.00" None = None);
    ("usage endpoints copy percent agrees", ae_percent "8.95" (Some "10.00") = Some 90);
    ("usage realtime copy percent agrees", rr_percent "8.85" (Some "10.00") = Some 88);
    ("usage realtime copy uncapped", rr_percent "70.00" None = None);
    ( "usage empty periods rejected",
      EP.decode_usage "{\"reached\":true,\"usage_periods\":[]}" = None );
    ( "usage two periods rejected",
      let period =
        "{\"period\":\"month\",\"period_start\":100,\"period_end\":200,\"current_usage_amount\":{\"amount\":\"1.00\",\"unit\":\"usd\"},\"effective_usage_limit\":null}"
      in
      EP.decode_usage
        ("{\"reached\":false,\"usage_periods\":[" ^ period ^ "," ^ period
       ^ "]}")
      = None );
    ( "usage missing limit key rejected endpoints",
      AE.decode_usage
        (J.obj
           [
             ("reached", J.bool false);
             ( "usage_periods",
               J.arr
                 [
                   J.obj
                     [
                       ("period", J.str "month");
                       ("period_start", J.int 100);
                       ("period_end", J.int 200);
                       ( "current_usage_amount",
                         J.obj
                           [ ("amount", J.str "1.00"); ("unit", J.str "usd") ]
                       );
                     ];
                 ] );
           ])
      = None );
    ( "usage missing limit key rejected realtime",
      RR.decode_usage
        "{\"reached\":false,\"usage_periods\":[{\"period\":\"month\",\"period_start\":100,\"period_end\":200,\"current_usage_amount\":{\"amount\":\"1.00\",\"unit\":\"usd\"}}]}"
      = None );
    ( "usage duplicate reached rejected realtime",
      RR.decode_usage
        "{\"reached\":false,\"reached\":true,\"usage_periods\":[{\"period\":\"month\",\"period_start\":100,\"period_end\":200,\"current_usage_amount\":{\"amount\":\"1.00\",\"unit\":\"usd\"},\"effective_usage_limit\":null}]}"
      = None );
    ( "usage duplicate amount rejected endpoint",
      EP.decode_usage
        "{\"reached\":false,\"usage_periods\":[{\"period\":\"month\",\"period_start\":100,\"period_end\":200,\"current_usage_amount\":{\"amount\":\"1.00\",\"amount\":\"2.00\",\"unit\":\"usd\"},\"effective_usage_limit\":null}]}"
      = None );
    ( "usage wrong typed period start not masked realtime",
      RR.decode_usage
        "{\"reached\":false,\"usage_periods\":[{\"period\":\"month\",\"period_start\":\"100\",\"period_end\":200,\"current_usage_amount\":{\"amount\":\"1.00\",\"unit\":\"usd\"},\"effective_usage_limit\":null}]}"
      = None );
    ( "usage hex period start rejected endpoint",
      EP.decode_usage
        "{\"reached\":false,\"usage_periods\":[{\"period\":\"month\",\"period_start\":0x64,\"period_end\":200,\"current_usage_amount\":{\"amount\":\"1.00\",\"unit\":\"usd\"},\"effective_usage_limit\":null}]}"
      = None );
    ( "usage underscore period start rejected endpoints",
      AE.decode_usage
        (J.obj
           [
             ("reached", J.bool false);
             ( "usage_periods",
               J.arr
                 [
                   J.obj
                     [
                       ("period", J.str "month");
                       ("period_start", J.Num "1_00");
                       ("period_end", J.int 200);
                       ( "current_usage_amount",
                         J.obj
                           [ ("amount", J.str "1.00"); ("unit", J.str "usd") ]
                       );
                       ("effective_usage_limit", J.null);
                     ];
                 ] );
           ])
      = None );
    ( "usage overflowing period span rejected endpoint",
      EP.decode_usage
        "{\"reached\":false,\"usage_periods\":[{\"period\":\"month\",\"period_start\":-9223372036854775808,\"period_end\":9223372036854775807,\"current_usage_amount\":{\"amount\":\"1.00\",\"unit\":\"usd\"},\"effective_usage_limit\":null}]}"
      = None );
    ( "usage overflowing period span rejected realtime",
      RR.decode_usage
        "{\"reached\":false,\"usage_periods\":[{\"period\":\"month\",\"period_start\":-9223372036854775808,\"period_end\":9223372036854775807,\"current_usage_amount\":{\"amount\":\"1.00\",\"unit\":\"usd\"},\"effective_usage_limit\":null}]}"
      = None );
    ( "usage end before start rejected",
      EP.decode_usage
        "{\"reached\":false,\"usage_periods\":[{\"period\":\"month\",\"period_start\":200,\"period_end\":200,\"current_usage_amount\":{\"amount\":\"1.00\",\"unit\":\"usd\"},\"effective_usage_limit\":null}]}"
      = None );
    ( "usage day period rejected",
      EP.decode_usage
        "{\"reached\":false,\"usage_periods\":[{\"period\":\"day\",\"period_start\":100,\"period_end\":200,\"current_usage_amount\":{\"amount\":\"1.00\",\"unit\":\"usd\"},\"effective_usage_limit\":null}]}"
      = None );
    ( "usage credits unit rejected",
      EP.decode_usage
        "{\"reached\":false,\"usage_periods\":[{\"period\":\"month\",\"period_start\":100,\"period_end\":200,\"current_usage_amount\":{\"amount\":\"1.00\",\"unit\":\"credits\"},\"effective_usage_limit\":null}]}"
      = None );
    ( "usage unknown fields ignored",
      EP.decode_usage
        "{\"reached\":false,\"extra\":1,\"usage_periods\":[{\"period\":\"month\",\"period_start\":100,\"period_end\":200,\"current_usage_amount\":{\"amount\":\"1.00\",\"unit\":\"usd\",\"extra\":2},\"effective_usage_limit\":null,\"extra\":3}]}"
      <> None );
    ( "usage trailing garbage rejected",
      EP.decode_usage (usage_body "1.00" None ^ "x") = None );
    (* memories summarize *)
    ( "summarize output trace summary",
      match AE.memory_summarize_output_of_json summarize_item with
      | Ok o -> o.AE.memory_raw_memory = "raw"
      | Error _ -> false );
    ( "summarize output alias raw memory",
      ok
        (AE.memory_summarize_output_of_json
           (J.obj
              [ ("raw_memory", J.str "raw"); ("memory_summary", J.str "s") ])) );
    ( "summarize output both names rejected",
      err
        (AE.memory_summarize_output_of_json
           (J.obj
              [
                ("trace_summary", J.str "a");
                ("raw_memory", J.str "b");
                ("memory_summary", J.str "s");
              ])) );
    ( "summarize output duplicate summary rejected bridge",
      err
        (BR.memory_summarize_output_of_json
           (J.obj
              [
                ("trace_summary", J.str "a");
                ("memory_summary", J.str "s");
                ("memory_summary", J.str "t");
              ])) );
    ( "summarize output missing summary rejected",
      err
        (AE.memory_summarize_output_of_json
           (J.obj [ ("trace_summary", J.str "a") ])) );
    ( "summarize output wrong type rejected",
      err
        (AE.memory_summarize_output_of_json
           (J.obj
              [ ("trace_summary", J.int 1); ("memory_summary", J.str "s") ])) );
    ( "summarize output unknown ignored",
      ok
        (AE.memory_summarize_output_of_json
           (J.obj
              [
                ("trace_summary", J.str "a");
                ("memory_summary", J.str "s");
                ("extra", J.int 1);
              ])) );
    ( "summarize response wrapper valid",
      match
        AE.memory_summarize_response_of_json
          (J.obj [ ("output", J.arr [ summarize_item ]) ])
      with
      | Ok [ o ] -> o.AE.memory_memory_summary = "summary"
      | _ -> false );
    ( "summarize response empty output valid",
      AE.memory_summarize_response_of_json (J.obj [ ("output", J.arr []) ])
      = Ok [] );
    ( "summarize response duplicate output rejected",
      err
        (AE.memory_summarize_response_of_json
           (J.obj [ ("output", J.arr []); ("output", J.arr []) ])) );
    ( "summarize response missing output rejected",
      err (AE.memory_summarize_response_of_json (J.obj [])) );
    ( "summarize response non array output rejected",
      err
        (AE.memory_summarize_response_of_json
           (J.obj [ ("output", J.obj []) ])) );
    ( "summarize response bad item fails all",
      err
        (AE.memory_summarize_response_of_json
           (J.obj
              [
                ( "output",
                  J.arr [ summarize_item; J.obj [ ("trace_summary", J.str "x") ] ]
                );
              ])) );
    ( "summarize input traces rename reasoning skipped",
      keys
        (AE.memory_summarize_input_to_json
           {
             AE.memory_model = "m";
             memory_raw_memories =
               [
                 {
                   AE.memory_raw_id = "t1";
                   memory_source_path = "/tmp/t.json";
                   memory_items = [];
                 };
               ];
             memory_reasoning = None;
           })
      = [ "model"; "traces" ] );
    ( "summarize input reasoning present last",
      keys
        (AE.memory_summarize_input_to_json
           {
             AE.memory_model = "m";
             memory_raw_memories = [];
             memory_reasoning = Some (J.obj []);
           })
      = [ "model"; "traces"; "reasoning" ] );
    (* safety buffering from_value semantics *)
    ( "safety valid bridge",
      match BR.safety_buffering_of_json safety with
      | Ok b -> b.BR.faster_model = Some "fast" && not b.BR.show_buffering_ui
      | Error () -> false );
    ( "safety duplicate use cases last wins bridge",
      ok
        (BR.safety_buffering_of_json
           (J.obj
              [
                ("use_cases", J.str "bad");
                ("use_cases", J.arr [ J.str "a" ]);
                ("reasons", J.arr []);
              ])) );
    ( "safety duplicate use cases last bad rejected bridge",
      err
        (BR.safety_buffering_of_json
           (J.obj
              [
                ("use_cases", J.arr [ J.str "a" ]);
                ("use_cases", J.str "bad");
                ("reasons", J.arr []);
              ])) );
    ( "safety duplicate retry model last wins sse",
      match
        SSE.safety_buffering_of_json
          (J.obj
             [
               ("use_cases", J.arr []);
               ("reasons", J.arr []);
               ("retry_model", J.str "first");
               ("retry_model", J.str "second");
             ])
      with
      | Some b -> b.SSE.faster_model = Some "second"
      | None -> false );
    ( "safety missing reasons rejected",
      err
        (BR.safety_buffering_of_json
           (J.obj [ ("use_cases", J.arr []) ])) );
    ( "safety retry model wrong type rejected",
      err
        (BR.safety_buffering_of_json
           (J.obj
              [
                ("use_cases", J.arr []);
                ("reasons", J.arr []);
                ("retry_model", J.int 1);
              ])) );
    ( "safety retry model null none",
      match
        BR.safety_buffering_of_json
          (J.obj
             [
               ("use_cases", J.arr []);
               ("reasons", J.arr []);
               ("retry_model", J.null);
             ])
      with
      | Ok b -> b.BR.faster_model = None
      | Error () -> false );
    ( "safety show buffering ui input ignored",
      match
        BR.safety_buffering_of_json
          (J.obj
             [
               ("use_cases", J.arr []);
               ("reasons", J.arr []);
               ("show_buffering_ui", J.bool true);
             ])
      with
      | Ok b -> not b.BR.show_buffering_ui
      | Error () -> false );
    ( "safety non string use case rejected",
      err
        (BR.safety_buffering_of_json
           (J.obj
              [ ("use_cases", J.arr [ J.int 1 ]); ("reasons", J.arr []) ])) );
    ( "safety treatment neither header none",
      AE.safety_buffering_treatment_from_headers [] = None );
    ( "safety treatment enabled false still faster model",
      match
        AE.safety_buffering_treatment_from_headers
          [
            ("x-codex-safety-buffering-enabled", "false");
            ("x-codex-safety-buffering-faster-model", "fast");
          ]
      with
      | Some t -> t.AE.faster_model = Some "fast"
      | None -> false );
    ( "safety treatment only enabled some none",
      match
        AE.safety_buffering_treatment_from_headers
          [ ("X-Codex-Safety-Buffering-Enabled", "true") ]
      with
      | Some t -> t.AE.faster_model = None
      | None -> false );
    ( "safety treatment invalid header value dropped",
      match
        AE.safety_buffering_treatment_from_headers
          [ ("x-codex-safety-buffering-faster-model", "bad\001model") ]
      with
      | Some t -> t.AE.faster_model = None
      | None -> false );
    (* guardian assessment *)
    ( "guardian valid",
      match
        AE.parse_guardian_assessment ~response_id:(Some "r1")
          ~metadata:(Some guardian_metadata)
      with
      | Some g -> g.AE.ga_item_id = "item-1" && g.AE.requires_review
      | None -> false );
    ( "guardian empty response rejected",
      AE.parse_guardian_assessment ~response_id:(Some "")
        ~metadata:(Some guardian_metadata)
      = None );
    ( "guardian missing response rejected",
      AE.parse_guardian_assessment ~response_id:None
        ~metadata:(Some guardian_metadata)
      = None );
    ( "guardian empty item rejected",
      AE.parse_guardian_assessment ~response_id:(Some "r1")
        ~metadata:
          (Some
             (J.obj
                [
                  ( "guardian",
                    J.obj
                      [
                        ("item_id", J.str "");
                        ("requires_review", J.bool false);
                      ] );
                ]))
      = None );
    ( "guardian requires review wrong type rejected",
      AE.parse_guardian_assessment ~response_id:(Some "r1")
        ~metadata:
          (Some
             (J.obj
                [
                  ( "guardian",
                    J.obj
                      [
                        ("item_id", J.str "i");
                        ("requires_review", J.str "yes");
                      ] );
                ]))
      = None );
    ( "guardian duplicate item last wins",
      match
        AE.parse_guardian_assessment ~response_id:(Some "r1")
          ~metadata:
            (Some
               (J.obj
                  [
                    ( "guardian",
                      J.obj
                        [
                          ("item_id", J.str "first");
                          ("item_id", J.str "second");
                          ("requires_review", J.bool false);
                        ] );
                  ]))
      with
      | Some g -> g.AE.ga_item_id = "second"
      | None -> false );
    ( "guardian non object metadata rejected",
      AE.parse_guardian_assessment ~response_id:(Some "r1")
        ~metadata:(Some (J.arr []))
      = None );
    ( "guardian unknown fields ignored",
      AE.parse_guardian_assessment ~response_id:(Some "r1")
        ~metadata:
          (Some
             (J.obj
                [
                  ( "guardian",
                    J.obj
                      [
                        ("item_id", J.str "i");
                        ("requires_review", J.bool false);
                        ("extra", J.int 1);
                      ] );
                ]))
      <> None );
    (* error.rs terminal parsing *)
    ( "terminal quota stream arm",
      terminal "insufficient_quota" None = Some E.Quota_exceeded );
    ( "terminal quota http status not terminal",
      terminal "insufficient_quota" (Some 429) = None );
    ( "terminal spend limit 429",
      terminal "api_key_spend_limit_exceeded" (Some 429)
      = Some (E.Spend_limit_exceeded E.Api_key_scope) );
    ( "terminal spend limit 400 not terminal",
      terminal "api_key_spend_limit_exceeded" (Some 400) = None );
    ( "terminal context length 400",
      terminal "context_length_exceeded" (Some 400)
      = Some E.Context_window_exceeded );
    ( "terminal context length 403 not terminal",
      terminal "context_length_exceeded" (Some 403) = None );
    ( "terminal unknown code none", terminal "whatever" None = None );
    ( "terminal missing code none",
      E.parse_terminal_provider_error (Some (J.obj [])) None = None );
    ( "terminal non string code none",
      E.parse_terminal_provider_error
        (Some (J.obj [ ("code", J.int 1) ]))
        None
      = None );
    ( "terminal blank message defaults",
      match
        E.parse_terminal_provider_error
          (Some
             (J.obj
                [ ("code", J.str "bio_policy"); ("message", J.str "  ") ]))
          None
      with
      | Some (E.Bio_policy { message }) ->
          message = "This content was flagged for possible biological risk."
      | _ -> false );
    ( "terminal invalid prompt blank message preserved",
      match
        E.parse_terminal_provider_error
          (Some
             (J.obj
                [ ("code", J.str "invalid_prompt"); ("message", J.str "  ") ]))
          None
      with
      | Some (E.Invalid_prompt { message }) -> message = "  "
      | _ -> false );
    ( "terminal model not found subreason 400 only",
      match
        E.parse_terminal_provider_error
          (Some
             (J.obj
                [
                  ("code", J.str "model_not_found");
                  ("message", J.str "nope");
                  ("subreason", J.str "model_not_in_accessible_catalog");
                ]))
          (Some 403)
      with
      | Some (E.Model_not_found { subreason; _ }) -> subreason = None
      | _ -> false );
    ( "terminal cyber fallback marker binds",
      match
        E.parse_terminal_provider_error
          (Some
             (J.obj
                [
                  ("code", J.str "cyber_policy");
                  ("message", J.str "flagged");
                  ("codex_cyber_fallback", J.str "daybreak_blue_v1");
                ]))
          None
      with
      | Some (E.Cyber_policy { context; _ }) -> context.E.fallback <> None
      | _ -> false );
    ( "terminal cyber fallback cleared by recovery",
      match
        E.parse_terminal_provider_error
          (Some
             (J.obj
                [
                  ("code", J.str "cyber_policy");
                  ("message", J.str "flagged");
                  ("codex_cyber_fallback", J.str "daybreak_blue_v1");
                  ("daybreak_recovery", J.obj []);
                ]))
          None
      with
      | Some (E.Cyber_policy { context; _ }) -> context.E.fallback = None
      | _ -> false );
    ( "http envelope binds response id",
      match
        E.parse_http_provider_error
          (J.obj
             [
               ( "error",
                 J.obj
                   [
                     ("code", J.str "cyber_policy");
                     ("message", J.str "flagged");
                     ("codex_cyber_fallback", J.str "daybreak_blue_v1");
                   ] );
               ("response_id", J.str "resp-1");
             ])
          400
      with
      | Some (E.Cyber_policy { context; _ }) ->
          context.E.response_id = Some "resp-1" && context.E.fallback <> None
      | _ -> false );
    ( "http envelope ambiguous response clears fallback",
      match
        E.parse_http_provider_error
          (J.obj
             [
               ( "error",
                 J.obj
                   [
                     ("code", J.str "cyber_policy");
                     ("message", J.str "flagged");
                     ("codex_cyber_fallback", J.str "daybreak_blue_v1");
                   ] );
               ("response_id", J.str "resp-1");
               ("response", J.obj []);
             ])
          400
      with
      | Some (E.Cyber_policy { context; _ }) -> context.E.fallback = None
      | _ -> false );
    ( "http envelope blank response id clears fallback",
      match
        E.parse_http_provider_error
          (J.obj
             [
               ( "error",
                 J.obj
                   [
                     ("code", J.str "cyber_policy");
                     ("message", J.str "flagged");
                     ("codex_cyber_fallback", J.str "daybreak_blue_v1");
                   ] );
               ("response_id", J.str " ");
             ])
          400
      with
      | Some (E.Cyber_policy { context; _ }) ->
          context.E.response_id = None && context.E.fallback = None
      | _ -> false );
    (* audio input error kind *)
    ( "audio combined exact",
      E.audio_input_error_kind "audio_too_large"
        (Some "The combined audio input is too large.")
      = E.Combined_too_large );
    ( "audio duration exact format",
      E.audio_input_error_kind "audio_too_large"
        (Some "Audio duration 61.5 exceeds maximum duration of 60.")
      = E.Recording_too_long );
    ( "audio duration hex rejected unknown",
      E.audio_input_error_kind "audio_too_large"
        (Some "Audio duration 0x1p6 exceeds maximum duration of 60.")
      = E.Unknown_size_limit );
    ( "audio duration underscore rejected unknown",
      E.audio_input_error_kind "audio_too_large"
        (Some "Audio duration 6_1 exceeds maximum duration of 60.")
      = E.Unknown_size_limit );
    ( "audio duration leading dot valid",
      E.audio_input_error_kind "audio_too_large"
        (Some "Audio duration .5 exceeds maximum duration of .25.")
      = E.Recording_too_long );
    ( "audio duration exponent valid",
      E.audio_input_error_kind "audio_too_large"
        (Some "Audio duration 6e1 exceeds maximum duration of 59.")
      = E.Recording_too_long );
    ( "audio duration not over limit unknown",
      E.audio_input_error_kind "audio_too_large"
        (Some "Audio duration 60 exceeds maximum duration of 60.")
      = E.Unknown_size_limit );
    ( "audio duration inf unknown",
      E.audio_input_error_kind "audio_too_large"
        (Some "Audio duration inf exceeds maximum duration of 60.")
      = E.Unknown_size_limit );
    ( "audio size format recording",
      E.audio_input_error_kind "audio_too_large"
        (Some "Audio must be less than 25 MB in size.")
      = E.Recording );
    ( "audio size hex unknown",
      E.audio_input_error_kind "audio_too_large"
        (Some "Audio must be less than 0x19 MB in size.")
      = E.Unknown_size_limit );
    ( "audio other code recording",
      E.audio_input_error_kind "invalid_audio" (Some "whatever") = E.Recording );
    (* misalignment from_value semantics *)
    ( "misalignment duplicate error type last wins",
      match
        E.misalignment_details_of_json
          (J.obj
             [
               ("error_type", J.str "first");
               ("error_type", J.str "second");
             ])
      with
      | Some d -> d.E.error_type = Some "second"
      | None -> false );
    ( "misalignment steer duplicate message last wins",
      match
        E.misalignment_details_of_json
          (J.obj
             [
               ( "steer",
                 J.obj
                   [ ("message", J.str "first"); ("message", J.str "second") ]
               );
             ])
      with
      | Some d -> d.E.steer_message = Some "second"
      | None -> false );
    ( "misalignment steer missing message none",
      E.misalignment_details_of_json
        (J.obj [ ("steer", J.obj []) ])
      = None );
    ( "misalignment wrong type none",
      E.misalignment_details_of_json
        (J.obj [ ("error_type", J.int 1) ])
      = None );
    ( "misalignment empty object some",
      E.misalignment_details_of_json (J.obj []) <> None );
    (* common.rs serialize shapes *)
    ( "reasoning custom leading zeros number bridge",
      BR.reasoning_effort_to_json (BR.Effort_custom "007") = J.Num "7" );
    ( "reasoning custom plus number bridge",
      BR.reasoning_effort_to_json (BR.Effort_custom "+7") = J.Num "7" );
    ( "reasoning custom negative string bridge",
      BR.reasoning_effort_to_json (BR.Effort_custom "-1") = J.str "-1" );
    ( "reasoning custom u64 max number bridge",
      BR.reasoning_effort_to_json (BR.Effort_custom "18446744073709551615")
      = J.Num "18446744073709551615" );
    ( "reasoning custom above u64 string bridge",
      BR.reasoning_effort_to_json (BR.Effort_custom "18446744073709551616")
      = J.str "18446744073709551616" );
    ( "reasoning custom hex string bridge",
      BR.reasoning_effort_to_json (BR.Effort_custom "0x10") = J.str "0x10" );
    ( "reasoning custom leading zeros number responses",
      R.reasoning_effort_json (M.Custom "007") = J.Num "7" );
    ( "reasoning custom negative string responses",
      R.reasoning_effort_json (M.Custom "-1") = J.str "-1" );
    ( "reasoning custom u64 max number responses",
      R.reasoning_effort_json (M.Custom "18446744073709551615")
      = J.Num "18446744073709551615" );
    ( "access programs arms",
      BR.access_programs_to_json BR.Daybreak_blue
      = J.obj [ ("cyber", J.str "daybreak_blue") ]
      && BR.access_programs_to_json BR.Standard
         = J.obj [ ("cyber", J.str "standard") ] );
    ( "prompt cache ttl arms",
      BR.prompt_cache_options_to_json BR.Thirty_minutes
      = J.obj [ ("ttl", J.str "30m") ]
      && BR.prompt_cache_options_to_json BR.Twelve_hours
         = J.obj [ ("ttl", J.str "12h") ] );
    ( "text param neither none",
      BR.create_text_param_for_request None None false = None );
    ( "text param schema name and strict",
      match
        BR.create_text_param_for_request None (Some (J.obj [])) true
      with
      | Some c -> (
          match c.BR.format with
          | Some f -> f.BR.format_name = "codex_output_schema" && f.BR.strict
          | None -> false)
      | None -> false );
    ( "client metadata empty none",
      BR.response_create_client_metadata None None = None );
    ( "client metadata trace overwrites",
      match
        BR.response_create_client_metadata
          (Some [ ("ws_request_header_traceparent", "old") ])
          (Some { BR.traceparent = Some "new"; tracestate = None })
      with
      | Some [ ("ws_request_header_traceparent", "new") ] -> true
      | _ -> false );
    ( "responses request field order and skips",
      let request =
        {
          BR.model = "m";
          stream = true;
          service_tier = None;
          input = [];
          tools = None;
          tool_choice = "auto";
          parallel_tool_calls = false;
          request_reasoning = None;
          store = false;
          stream_options = None;
          include_fields = [];
          prompt_cache_key = None;
          prompt_cache_options = None;
          text = None;
          client_metadata = None;
          access_programs = None;
          request_country = BR.Country_omitted;
        }
      in
      keys (BR.responses_api_request_to_json request)
      = [
          "model";
          "stream";
          "input";
          "tool_choice";
          "parallel_tool_calls";
          "reasoning";
          "store";
          "include";
        ] );
    ( "responses request reasoning null present",
      let request =
        {
          BR.model = "m";
          stream = true;
          service_tier = Some "flex";
          input = [];
          tools = None;
          tool_choice = "auto";
          parallel_tool_calls = false;
          request_reasoning = None;
          store = false;
          stream_options = Some BR.Sequential_cutoff;
          include_fields = [ "reasoning.encrypted_content" ];
          prompt_cache_key = Some "k";
          prompt_cache_options = Some BR.Twelve_hours;
          text = Some BR.default_text_controls;
          client_metadata = Some [ ("a", "b") ];
          access_programs = Some BR.Daybreak_red;
          request_country = BR.Country_unknown;
        }
      in
      let json = BR.responses_api_request_to_json request in
      J.get "reasoning" json = Some J.null
      && J.get "request_country" json = Some J.null
      && keys json
         = [
             "model";
             "stream";
             "service_tier";
             "input";
             "tool_choice";
             "parallel_tool_calls";
             "reasoning";
             "store";
             "stream_options";
             "include";
             "prompt_cache_key";
             "prompt_cache_options";
             "text";
             "client_metadata";
             "access_programs";
             "request_country";
           ] );
    ( "ws request type tag first",
      let request =
        {
          BR.model = "m";
          stream = true;
          service_tier = None;
          input = [];
          tools = None;
          tool_choice = "auto";
          parallel_tool_calls = false;
          request_reasoning = None;
          store = false;
          stream_options = None;
          include_fields = [];
          prompt_cache_key = None;
          prompt_cache_options = None;
          text = None;
          client_metadata = None;
          access_programs = None;
          request_country = BR.Country_known "US";
        }
      in
      let ws = BR.response_create_ws_request_of_request request in
      keys (BR.responses_ws_request_to_json (BR.Response_create ws))
      = [
          "type";
          "model";
          "stream";
          "input";
          "tool_choice";
          "parallel_tool_calls";
          "reasoning";
          "store";
          "include";
          "request_country";
        ] );
    (* with_tool_results splice + typed shape *)
    ( "tool results splice bridge",
      BR.with_tool_results tool_json [ (0, 0, bridge_body) ]
      = Some
          "{\"input\":[{\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":[{\"name\":\"f\",\"arguments\":\"{}\",\"tool_result\":{\"ok\":1}},{\"name\":\"g\",\"arguments\":\"{}\"}]}}]}" );
    ( "tool results splice endpoint",
      EP.with_tool_results tool_json [ (0, 1, endpoint_body) ]
      = Some
          "{\"input\":[{\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":[{\"name\":\"f\",\"arguments\":\"{}\"},{\"name\":\"g\",\"arguments\":\"{}\",\"tool_result\":{\"ok\":1}}]}}]}" );
    ( "tool results nested call id bridge",
      BR.with_tool_results tool_json
        [
          ( 0,
            0,
            {
              BR.compact_bytes = 7 + 4;
              as_json = "{\"ok\":1}";
              nested_call_id_json = Some "\"c1\"";
            } );
        ]
      = Some
          "{\"input\":[{\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":[{\"name\":\"f\",\"arguments\":\"{}\",\"tool_result\":{\"ok\":1},\"tool_result_call_id\":\"c1\"},{\"name\":\"g\",\"arguments\":\"{}\"}]}}]}" );
    ( "tool results over budget skipped only",
      BR.with_tool_results tool_json
        [
          (0, 0, { bridge_body with BR.compact_bytes = 20_000_000 });
          (0, 1, bridge_body);
        ]
      = Some
          "{\"input\":[{\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":[{\"name\":\"f\",\"arguments\":\"{}\"},{\"name\":\"g\",\"arguments\":\"{}\",\"tool_result\":{\"ok\":1}}]}}]}" );
    ( "tool results all over budget none",
      BR.with_tool_results tool_json
        [ (0, 0, { bridge_body with BR.compact_bytes = 20_000_000 }) ]
      = None );
    ( "tool results empty results none",
      BR.with_tool_results tool_json [] = None );
    ( "tool results duplicate input rejected bridge",
      BR.with_tool_results
        "{\"input\":[],\"input\":[{\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":[{\"name\":\"f\"}]}}]}"
        [ (0, 0, bridge_body) ]
      = None );
    ( "tool results duplicate input rejected endpoint",
      EP.with_tool_results
        "{\"input\":[],\"input\":[{\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":[{\"name\":\"f\"}]}}]}"
        [ (0, 0, endpoint_body) ]
      = None );
    ( "tool results wrong typed metadata non target rejected endpoint",
      EP.with_tool_results
        "{\"input\":[{\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":[{\"name\":\"f\",\"arguments\":\"{}\"}]}},{\"internal_chat_message_metadata_passthrough\":\"bad\"}]}"
        [ (0, 0, endpoint_body) ]
      = None );
    ( "tool results wrong typed calls non target rejected bridge",
      BR.with_tool_results
        "{\"input\":[{\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":[{\"name\":\"f\",\"arguments\":\"{}\"}]}},{\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":\"bad\"}}]}"
        [ (0, 0, bridge_body) ]
      = None );
    ( "tool results empty row rejected",
      BR.with_tool_results
        "{\"input\":[{\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":[{}]}}]}"
        [ (0, 0, bridge_body) ]
      = None );
    ( "tool results non object row rejected",
      BR.with_tool_results
        "{\"input\":[{\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":[\"x\"]}}]}"
        [ (0, 0, bridge_body) ]
      = None );
    ( "tool results missing item rejected",
      BR.with_tool_results tool_json [ (3, 0, bridge_body) ] = None );
    ( "tool results null calls rejected",
      BR.with_tool_results
        "{\"input\":[{\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":null}}]}"
        [ (0, 0, bridge_body) ]
      = None );
    ( "tool results missing input rejected",
      BR.with_tool_results "{}" [ (0, 0, bridge_body) ] = None );
    ( "tool results trailing garbage rejected",
      BR.with_tool_results (tool_json ^ "x") [ (0, 0, bridge_body) ] = None );
    ( "tool results unknown item fields ignored",
      BR.with_tool_results
        "{\"input\":[{\"role\":\"user\",\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":[{\"name\":\"f\",\"arguments\":\"{}\"}]}}]}"
        [ (0, 0, bridge_body) ]
      <> None );
    (* additional strictness arms *)
    ( "usage reached wrong type rejected",
      EP.decode_usage
        "{\"reached\":\"false\",\"usage_periods\":[{\"period\":\"month\",\"period_start\":100,\"period_end\":200,\"current_usage_amount\":{\"amount\":\"1.00\",\"unit\":\"usd\"},\"effective_usage_limit\":null}]}"
      = None );
    ( "usage float period start rejected",
      EP.decode_usage
        "{\"reached\":false,\"usage_periods\":[{\"period\":\"month\",\"period_start\":100.0,\"period_end\":200,\"current_usage_amount\":{\"amount\":\"1.00\",\"unit\":\"usd\"},\"effective_usage_limit\":null}]}"
      = None );
    ( "usage malformed limit amount rejected not uncapped",
      ep_percent "1.00" (Some "1.0") = Some (-1) );
    ( "usage limit wrong unit rejected",
      EP.decode_usage
        "{\"reached\":false,\"usage_periods\":[{\"period\":\"month\",\"period_start\":100,\"period_end\":200,\"current_usage_amount\":{\"amount\":\"1.00\",\"unit\":\"usd\"},\"effective_usage_limit\":{\"amount\":\"2.00\",\"unit\":\"credits\"}}]}"
      = None );
    ( "summarize input raw memory shape",
      match
        AE.memory_summarize_input_to_json
          {
            AE.memory_model = "m";
            memory_raw_memories =
              [
                {
                  AE.memory_raw_id = "t1";
                  memory_source_path = "/tmp/t.json";
                  memory_items = [ J.obj [ ("type", J.str "message") ] ];
                };
              ];
            memory_reasoning = None;
          }
      with
      | J.Obj fields -> (
          match List.assoc_opt "traces" fields with
          | Some (J.Arr [ trace ]) ->
              keys trace = [ "id"; "metadata"; "items" ]
          | _ -> false)
      | _ -> false );
    ( "safety duplicate reasons last wins bridge",
      match
        BR.safety_buffering_of_json
          (J.obj
             [
               ("use_cases", J.arr []);
               ("reasons", J.arr [ J.str "first" ]);
               ("reasons", J.arr [ J.str "second" ]);
             ])
      with
      | Ok b -> b.BR.reasons = [ "second" ]
      | Error () -> false );
    ( "guardian sse copy valid",
      SSE.parse_guardian_assessment ~response_id:(Some "r1")
        ~metadata:(Some guardian_metadata)
      <> None );
    ( "terminal flex 429",
      terminal "flex_unavailable" (Some 429) = Some E.Flex_unavailable );
    ( "terminal flex 400 not terminal",
      terminal "flex_unavailable" (Some 400) = None );
    ( "terminal inference hook 403",
      match terminal "inference_hook_denied" (Some 403) with
      | Some (E.Inference_hook_denied _) -> true
      | _ -> false );
    ( "terminal inference hook 400 not terminal",
      terminal "inference_hook_denied" (Some 400) = None );
    ( "terminal strong session stream arm",
      match terminal "daybreak_red_strong_session_required" None with
      | Some (E.Strong_session_required { message }) -> message = "boom"
      | _ -> false );
    ( "reasoning summary and context arms",
      BR.reasoning_to_json
        {
          BR.effort = Some BR.Effort_high;
          summary = Some BR.Summary_concise;
          context = Some BR.Current_turn;
        }
      = J.obj
          [
            ("effort", J.str "high");
            ("summary", J.str "concise");
            ("context", J.str "current_turn");
          ] );
    ( "text controls verbosity before format",
      keys
        (BR.text_controls_to_json
           {
             BR.verbosity = Some BR.Verbosity_low;
             format = Some BR.default_text_format;
           })
      = [ "verbosity"; "format" ] );
    ( "client metadata tracestate only",
      BR.response_create_client_metadata None
        (Some { BR.traceparent = None; tracestate = Some "s" })
      = Some [ ("ws_request_header_tracestate", "s") ] );
  ]

let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
