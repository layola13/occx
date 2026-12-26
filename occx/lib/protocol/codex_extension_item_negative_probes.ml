(* Protocol round 72: adversarial negative probes over the
   extension-item wire (ext/items/src/lib.rs ExtensionItem
   internally tagged by kind; image_generation.rs
   ImageGenerationItem / GeneratedImageRef / ImageGenerationFailure /
   ImageGenerationInputImage; sleep.rs SleepItem;
   web_search.rs WebSearchItem / WebSearchAction). Primary
   occurrence census is complete; no earlier probe round
   covered this envelope (round 54 closed the snake_case
   image_generation_end event, a different wire). Each probe
   is a wire that necessarily violates an upstream serde
   constraint (or a control pinning an upstream default /
   degradation) and asserts interception / the exact default
   on the main path (Payloads.extension_item_of_json, the
   TurnItem Extension arm in Codex_items) or the gate
   sub-path, never a fail-open downgrade: a missing id /
   status / query must not be fabricated empty, a forged
   failure / savedPathUri / input image must not be cleared
   or dropped, a wrong-typed Option must not clear to None,
   duplicate known fields (including the kind / type tags)
   error, and the serde(skip) imagegenRequestId provenance
   field never crosses the wire. Controls pin upstream
   semantics: no deny_unknown_fields anywhere on this wire
   (unknown and duplicate-unknown fields ignored), Option
   fields absent-or-null are None, the untagged flattened
   GeneratedImageRef tries File first (transitional
   fileId + result keeps the file reference, fileId null or
   wrong-typed beside a valid result falls through to
   Inline), imageMetadata is DefaultOnError (malformed
   shapes default to an empty map, duplicate keys are
   last-wins), WebSearchAction unknown type degrades to
   Other via serde(other), and serialization emits null for
   non-skipped Options (transparentBackground, failure,
   savedPathUri, generationId, action, results, action
   fields) while skipping savedPath / savedPathDisplay /
   empty inputImages / empty imageMetadata.
   ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Payloads = Codex_event_payloads
module Items = Codex_items

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* TurnItem Extension arm, rollout replay *)
  | Gate_connected_round72

let wiring_registry =
  [
    ("extension_item_of_json", Reached_inside_protocol);
    ("ext_image_generation_item_of_json", Reached_inside_protocol);
    ("ext_web_search_action_of_json", Reached_inside_protocol);
    ("extension_item_to_json", Gate_connected_round72);
    ("turn_item Extension arm", Reached_inside_protocol);
    ("extension_item_gate", Gate_connected_round72);
  ]

(* Gate sub-path: an extension item off the wire is only
   honoured when it parses strictly end to end. *)
let extension_item_gate json = Payloads.extension_item_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields
let str s = J.String s
let num i = J.Number (string_of_int i)

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let set_field fields key value =
  List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields

let without fields key = List.filter (fun (k, _) -> k <> key) fields
let dup fields key value = fields @ [ (key, value) ]

let image_fields =
  [
    ("kind", str "image_gen.generation");
    ("id", str "image-1");
    ("status", str "completed");
    ("revisedPrompt", str "A blue square");
    ("result", str "cG5n");
  ]

let sleep_fields =
  [ ("kind", str "clock.sleep"); ("id", str "sleep-1"); ("durationMs", num 1000) ]

let search_action_fields =
  [
    ("type", str "search");
    ("query", str "docs");
    ("queries", J.Array [ str "docs"; str "api" ]);
  ]

let web_fields =
  [
    ("kind", str "web.search");
    ("id", str "search-1");
    ("query", str "docs");
    ("action", obj search_action_fields);
    ("results", J.Array [ obj [ ("title", str "Docs") ] ]);
  ]

let ext fields = Payloads.extension_item_of_json (obj fields)

let image_of fields =
  match ext fields with
  | Ok (Payloads.Extension_image_generation i) -> Some i
  | _ -> None

let web_of fields =
  match ext fields with
  | Ok (Payloads.Extension_web_search i) -> Some i
  | _ -> None

let input_image_fields =
  [
    ("path", str "/tmp/reference.png");
    ("pathUri", J.Null);
    ("sha256", str "abcd");
  ]

let failure_fields =
  [
    ("type", str "usageLimitExceeded");
    ("limitId", str "limit-1");
    ("resetsAt", num 123);
  ]

let checks =
  [
    ( "envelope_kind_tag_strict",
      is_error (ext (without sleep_fields "kind"))
      && is_error (ext (set_field sleep_fields "kind" (num 1)))
      && is_error (ext (set_field sleep_fields "kind" (str "image_gen.unknown")))
      && is_error (ext (dup sleep_fields "kind" (str "clock.sleep")))
      && is_error (Payloads.extension_item_of_json (J.Array []))
      && is_error (Payloads.extension_item_of_json (str "clock.sleep"))
      && is_ok (ext sleep_fields) );
    ( "image_identity_not_fabricated",
      is_error (ext (without image_fields "id"))
      && is_error (ext (without image_fields "status"))
      && is_error (ext (set_field image_fields "id" (num 1)))
      && is_error (ext (set_field image_fields "status" J.Null))
      && (match image_of image_fields with
          | Some i -> i.Payloads.eig_id = "image-1" && i.Payloads.eig_status = "completed"
          | None -> false) );
    ( "image_revised_prompt_option_strict",
      (match image_of (without image_fields "revisedPrompt") with
       | Some i -> i.Payloads.eig_revised_prompt = None
       | None -> false)
      && (match image_of (set_field image_fields "revisedPrompt" J.Null) with
          | Some i -> i.Payloads.eig_revised_prompt = None
          | None -> false)
      && is_error (ext (set_field image_fields "revisedPrompt" (num 1)))
      && is_error (ext (dup image_fields "revisedPrompt" J.Null)) );
    ( "image_ref_missing_or_malformed_rejected",
      is_error (ext (without image_fields "result"))
      && is_error (ext (set_field image_fields "result" J.Null))
      && is_error
           (ext (set_field (without image_fields "result") "result" (num 1)
                 |> fun f -> f @ [ ("fileId", J.Null) ]))
      && is_error
           (ext (without image_fields "result" @ [ ("fileId", num 1) ]))
      && is_error (ext (set_field image_fields "result" (num 1))) );
    ( "image_ref_transitional_file_wins_untagged_fallthrough",
      (match image_of (image_fields @ [ ("fileId", str "file-1") ]) with
       | Some i ->
           i.Payloads.eig_image
           = Payloads.Generated_image_file { file_id = "file-1" }
       | None -> false)
      && (match image_of (image_fields @ [ ("fileId", J.Null) ]) with
          | Some i ->
              i.Payloads.eig_image
              = Payloads.Generated_image_inline { result = "cG5n" }
          | None -> false)
      && (match image_of (image_fields @ [ ("fileId", num 1) ]) with
          | Some i ->
              i.Payloads.eig_image
              = Payloads.Generated_image_inline { result = "cG5n" }
          | None -> false)
      && (match
            image_of
              (set_field image_fields "result" (num 1)
              @ [ ("fileId", str "file-1") ])
          with
          | Some i ->
              i.Payloads.eig_image
              = Payloads.Generated_image_file { file_id = "file-1" }
          | None -> false) );
    ( "image_ref_duplicate_spelling_rejected",
      is_error
        (ext
           (without image_fields "result"
           @ [ ("fileId", str "file-1"); ("fileId", str "file-2") ]))
      && is_error (ext (dup image_fields "result" (str "other")))
      && (match
            image_of
              (image_fields @ [ ("fileId", str "file-1"); ("fileId", str "file-2") ])
          with
          | Some i ->
              i.Payloads.eig_image
              = Payloads.Generated_image_inline { result = "cG5n" }
          | None -> false) );
    ( "image_transparent_background_option_strict",
      (match image_of image_fields with
       | Some i -> i.Payloads.eig_transparent_background = None
       | None -> false)
      && (match
            image_of (image_fields @ [ ("transparentBackground", J.Bool true) ])
          with
          | Some i -> i.Payloads.eig_transparent_background = Some true
          | None -> false)
      && is_error (ext (image_fields @ [ ("transparentBackground", str "yes") ]))
      && is_error (ext (image_fields @ [ ("transparentBackground", num 1) ]))
      && is_error
           (ext
              (image_fields
              @ [ ("transparentBackground", J.Bool true);
                  ("transparentBackground", J.Bool false) ])) );
    ( "image_failure_forged_not_cleared",
      is_error (ext (image_fields @ [ ("failure", str "usageLimitExceeded") ]))
      && is_error
           (ext
              (image_fields
              @ [ ("failure", obj [ ("type", str "otherFailure") ]) ]))
      && is_error
           (ext (image_fields @ [ ("failure", obj [ ("limitId", str "l") ]) ]))
      && is_error
           (ext
              (image_fields
              @ [ ( "failure",
                    obj (without failure_fields "limitId") ) ]))
      && is_error
           (ext
              (image_fields
              @ [ ( "failure",
                    obj (set_field failure_fields "limitId" (num 1)) ) ]))
      && (match image_of (image_fields @ [ ("failure", J.Null) ]) with
          | Some i -> i.Payloads.eig_failure = None
          | None -> false) );
    ( "image_failure_resets_at_and_duplicates_strict",
      is_error
        (ext
           (image_fields
           @ [ ("failure", obj (set_field failure_fields "resetsAt" (str "123"))) ]))
      && is_error
           (ext
              (image_fields
              @ [ ( "failure",
                    obj (set_field failure_fields "resetsAt" (J.Number "1.5")) ) ]))
      && is_error
           (ext
              (image_fields
              @ [ ("failure", obj (dup failure_fields "limitId" (str "l2"))) ]))
      && is_error
           (ext
              (image_fields
              @ [ ("failure", obj (dup failure_fields "type" (str "usageLimitExceeded"))) ]))
      && (match
            image_of
              (image_fields
              @ [ ("failure", obj (without failure_fields "resetsAt")) ])
          with
          | Some i ->
              i.Payloads.eig_failure
              = Some
                  (Payloads.Image_failure_usage_limit_exceeded
                     { limit_id = "limit-1"; resets_at = None })
          | None -> false)
      && (match image_of (image_fields @ [ ("failure", obj failure_fields) ]) with
          | Some i ->
              i.Payloads.eig_failure
              = Some
                  (Payloads.Image_failure_usage_limit_exceeded
                     { limit_id = "limit-1"; resets_at = Some 123L })
          | None -> false) );
    ( "image_saved_path_provenance_strict",
      is_error (ext (image_fields @ [ ("savedPath", str "image.png") ]))
      && is_error (ext (image_fields @ [ ("savedPath", str "/image\000.png") ]))
      && is_error (ext (image_fields @ [ ("savedPath", num 1) ]))
      && is_error (ext (image_fields @ [ ("savedPath", J.Bool true) ]))
      && is_error
           (ext
              (image_fields
              @ [ ("savedPath", str "/tmp/a.png"); ("savedPath", str "/tmp/b.png") ]))
      && (match image_of (image_fields @ [ ("savedPath", str "/tmp/a.png") ]) with
          | Some i -> i.Payloads.eig_saved_path = Some "/tmp/a.png"
          | None -> false)
      && (match image_of (image_fields @ [ ("savedPath", J.Null) ]) with
          | Some i -> i.Payloads.eig_saved_path = None
          | None -> false) );
    ( "image_saved_path_uri_not_cleared",
      is_error (ext (image_fields @ [ ("savedPathUri", str "not-a-uri") ]))
      && is_error (ext (image_fields @ [ ("savedPathUri", num 1) ]))
      && is_error
           (ext
              (image_fields
              @ [ ("savedPathUri", str "env://local/tmp/a.png");
                  ("savedPathUri", J.Null) ]))
      && (match
            image_of (image_fields @ [ ("savedPathUri", str "env://local/tmp/a.png") ])
          with
          | Some i -> (
              match i.Payloads.eig_saved_path_uri with
              | Some u ->
                  Payloads.environment_path_uri_to_string u
                  = "env://local/tmp/a.png"
              | None -> false)
          | None -> false)
      && (match image_of image_fields with
          | Some i -> i.Payloads.eig_saved_path_uri = None
          | None -> false) );
    ( "image_display_and_generation_id_option_strict",
      is_error (ext (image_fields @ [ ("savedPathDisplay", num 1) ]))
      && is_error (ext (image_fields @ [ ("generationId", num 1) ]))
      && is_error
           (ext
              (image_fields
              @ [ ("generationId", str "gen-1"); ("generationId", str "gen-2") ]))
      && (match
            image_of
              (image_fields
              @ [ ("saved_path", str "/tmp/a.png"); ("generation_id", str "gen-1") ])
          with
          | Some i ->
              i.Payloads.eig_saved_path = None
              && i.Payloads.eig_generation_id = None
          | None -> false)
      && (match
            image_of
              (image_fields
              @ [ ("savedPathDisplay", str "a.png"); ("generationId", str "gen-1") ])
          with
          | Some i ->
              i.Payloads.eig_saved_path_display = Some "a.png"
              && i.Payloads.eig_generation_id = Some "gen-1"
          | None -> false) );
    ( "image_input_images_shape_strict",
      is_error (ext (image_fields @ [ ("inputImages", J.Null) ]))
      && is_error (ext (image_fields @ [ ("inputImages", obj input_image_fields) ]))
      && is_error (ext (image_fields @ [ ("inputImages", J.Array [ str "x" ]) ]))
      && is_error (ext (image_fields @ [ ("inputImages", J.Array [ J.Null ]) ]))
      && (match image_of image_fields with
          | Some i -> i.Payloads.eig_input_images = []
          | None -> false) );
    ( "image_input_image_fields_strict",
      is_error
        (ext
           (image_fields
           @ [ ( "inputImages",
                 J.Array [ obj (without input_image_fields "path") ] ) ]))
      && is_error
           (ext
              (image_fields
              @ [ ( "inputImages",
                    J.Array [ obj (without input_image_fields "sha256") ] ) ]))
      && is_error
           (ext
              (image_fields
              @ [ ( "inputImages",
                    J.Array
                      [ obj (set_field input_image_fields "path" (num 1)) ] ) ]))
      && is_error
           (ext
              (image_fields
              @ [ ( "inputImages",
                    J.Array
                      [ obj (set_field input_image_fields "sha256" J.Null) ] ) ]))
      && is_error
           (ext
              (image_fields
              @ [ ( "inputImages",
                    J.Array [ obj (dup input_image_fields "path" (str "/tmp/b.png")) ] )
                ]))
      && is_error
           (ext
              (image_fields
              @ [ ( "inputImages",
                    J.Array
                      [ obj (set_field input_image_fields "pathUri" (str "nope")) ] )
                ]))
      && is_error
           (ext
              (image_fields
              @ [ ( "inputImages",
                    J.Array
                      [ obj (set_field input_image_fields "pathUri" (num 1)) ] ) ]))
      && (match
            image_of
              (image_fields
              @ [ ("inputImages", J.Array [ obj input_image_fields ]) ])
          with
          | Some i -> (
              match i.Payloads.eig_input_images with
              | [ input ] ->
                  input.Payloads.igii_path = "/tmp/reference.png"
                  && input.Payloads.igii_path_uri = None
                  && input.Payloads.igii_sha256 = "abcd"
              | _ -> false)
          | None -> false) );
    ( "image_metadata_default_on_error_and_map_last_wins",
      (match image_of (image_fields @ [ ("imageMetadata", str "bad") ]) with
       | Some i -> i.Payloads.eig_image_metadata = []
       | None -> false)
      && (match image_of (image_fields @ [ ("imageMetadata", J.Null) ]) with
          | Some i -> i.Payloads.eig_image_metadata = []
          | None -> false)
      && (match image_of (image_fields @ [ ("imageMetadata", J.Array []) ]) with
          | Some i -> i.Payloads.eig_image_metadata = []
          | None -> false)
      && (match
            image_of
              (image_fields
              @ [ ( "imageMetadata",
                    obj [ ("k", num 1); ("k", num 2); ("future", J.Bool true) ] ) ])
          with
          | Some i ->
              List.sort compare i.Payloads.eig_image_metadata
              = [ ("future", J.Bool true); ("k", num 2) ]
          | None -> false) );
    ( "image_forged_request_id_never_crosses_wire",
      (match
         image_of (image_fields @ [ ("imagegenRequestId", str "req-forged") ])
       with
       | Some i ->
           i.Payloads.eig_imagegen_request_id = None
           && J.find "imagegenRequestId"
                (Payloads.extension_item_to_json
                   (Payloads.Extension_image_generation i))
              = None
       | None -> false)
      && is_ok
           (ext
              (image_fields
              @ [ ("futureField", J.Bool true); ("futureField", J.Bool false) ])) );
    ( "image_duplicate_known_fields_rejected",
      is_error (ext (dup image_fields "id" (str "image-2")))
      && is_error (ext (dup image_fields "status" (str "failed")))
      && is_error
           (ext
              (image_fields
              @ [ ("failure", J.Null); ("failure", obj failure_fields) ]))
      && is_error
           (ext
              (image_fields
              @ [ ("inputImages", J.Array []); ("inputImages", J.Array []) ]))
      && is_error
           (ext
              (image_fields
              @ [ ("imageMetadata", obj []); ("imageMetadata", obj []) ])) );
    ( "image_serialization_nulls_skips_roundtrip",
      (match image_of image_fields with
       | Some i ->
           let json =
             Payloads.extension_item_to_json
               (Payloads.Extension_image_generation i)
           in
           J.find "transparentBackground" json = Some J.Null
           && J.find "failure" json = Some J.Null
           && J.find "savedPathUri" json = Some J.Null
           && J.find "generationId" json = Some J.Null
           && J.find "savedPath" json = None
           && J.find "savedPathDisplay" json = None
           && J.find "inputImages" json = None
           && J.find "imageMetadata" json = None
           && Payloads.extension_item_of_json json
              = Ok (Payloads.Extension_image_generation i)
       | None -> false)
      && (match
            image_of (set_field image_fields "revisedPrompt" J.Null)
          with
          | Some i ->
              J.find "revisedPrompt"
                (Payloads.extension_item_to_json
                   (Payloads.Extension_image_generation i))
              = Some J.Null
          | None -> false) );
    ( "sleep_identity_and_duration_not_fabricated",
      is_error (ext (without sleep_fields "id"))
      && is_error (ext (without sleep_fields "durationMs"))
      && is_error (ext (set_field sleep_fields "id" (num 1)))
      && is_error (ext (set_field sleep_fields "durationMs" (str "1000")))
      && is_error (ext (set_field sleep_fields "durationMs" J.Null))
      && is_error
           (ext (without sleep_fields "durationMs" @ [ ("duration_ms", num 5) ])) );
    ( "sleep_duration_u64_and_duplicates_strict",
      is_error (ext (set_field sleep_fields "durationMs" (num (-1))))
      && is_error (ext (set_field sleep_fields "durationMs" (J.Number "1.5")))
      && is_error (ext (dup sleep_fields "id" (str "sleep-2")))
      && is_error (ext (dup sleep_fields "durationMs" (num 5)))
      && (match ext (set_field sleep_fields "durationMs" (num 0)) with
          | Ok (Payloads.Extension_sleep s) ->
              s.Payloads.sleep_id = "sleep-1" && s.Payloads.sleep_duration_ms = 0L
          | _ -> false)
      && is_ok (ext (sleep_fields @ [ ("future", J.Bool true) ])) );
    ( "web_identity_and_action_option_strict",
      is_error (ext (without web_fields "id"))
      && is_error (ext (without web_fields "query"))
      && is_error (ext (set_field web_fields "query" (num 1)))
      && is_error (ext (set_field web_fields "action" (str "search")))
      && is_error (ext (set_field web_fields "action" (num 1)))
      && is_error (ext (set_field web_fields "action" (J.Array [])))
      && (match web_of (without web_fields "action") with
          | Some i -> i.Payloads.ews_action = None
          | None -> false)
      && (match web_of (set_field web_fields "action" J.Null) with
          | Some i -> i.Payloads.ews_action = None
          | None -> false) );
    ( "web_results_option_vec_value_strict",
      is_error (ext (set_field web_fields "results" (obj [])))
      && is_error (ext (set_field web_fields "results" (str "docs")))
      && is_error (ext (set_field web_fields "results" (num 1)))
      && is_error (ext (dup web_fields "results" J.Null))
      && (match web_of (without web_fields "results") with
          | Some i -> i.Payloads.ews_results = None
          | None -> false)
      && (match
            web_of
              (set_field web_fields "results"
                 (J.Array [ J.Null; num 1; str "x" ]))
          with
          | Some i -> i.Payloads.ews_results = Some [ J.Null; num 1; str "x" ]
          | None -> false) );
    ( "web_action_search_fields_strict",
      is_error
        (ext
           (set_field web_fields "action"
              (obj (set_field search_action_fields "query" (num 1)))))
      && is_error
           (ext
              (set_field web_fields "action"
                 (obj (set_field search_action_fields "queries" (str "docs")))))
      && is_error
           (ext
              (set_field web_fields "action"
                 (obj
                    (set_field search_action_fields "queries"
                       (J.Array [ str "docs"; num 1 ])))))
      && is_error
           (ext
              (set_field web_fields "action"
                 (obj (dup search_action_fields "query" J.Null))))
      && is_error
           (ext
              (set_field web_fields "action"
                 (obj (dup search_action_fields "type" (str "search")))))
      && (match
            web_of
              (set_field web_fields "action" (obj [ ("type", str "search") ]))
          with
          | Some i ->
              i.Payloads.ews_action
              = Some (Payloads.Ext_search { query = None; queries = None })
          | None -> false) );
    ( "web_action_variants_and_other_degradation",
      is_error
        (ext
           (set_field web_fields "action"
              (obj [ ("type", str "openPage"); ("url", num 1) ])))
      && is_error
           (ext
              (set_field web_fields "action"
                 (obj
                    [ ("type", str "findInPage"); ("url", str "u");
                      ("pattern", J.Bool true) ])))
      && is_error
           (ext (set_field web_fields "action" (obj [ ("query", str "docs") ])))
      && is_error
           (ext (set_field web_fields "action" (obj [ ("type", num 1) ])))
      && (match
            web_of
              (set_field web_fields "action"
                 (obj [ ("type", str "futureAction"); ("query", num 1) ]))
          with
          | Some i -> i.Payloads.ews_action = Some Payloads.Ext_other
          | None -> false)
      && (match
            web_of
              (set_field web_fields "action"
                 (obj [ ("type", str "openPage"); ("url", str "https://x") ]))
          with
          | Some i ->
              i.Payloads.ews_action
              = Some (Payloads.Ext_open_page { url = Some "https://x" })
          | None -> false) );
    ( "web_serialization_nulls_and_roundtrip",
      (match web_of (without (without web_fields "action") "results") with
       | Some i ->
           let json =
             Payloads.extension_item_to_json (Payloads.Extension_web_search i)
           in
           J.find "action" json = Some J.Null
           && J.find "results" json = Some J.Null
           && Payloads.extension_item_of_json json
              = Ok (Payloads.Extension_web_search i)
       | None -> false)
      && (match
            web_of
              (set_field web_fields "action" (obj [ ("type", str "search") ]))
          with
          | Some i -> (
              match
                J.find "action"
                  (Payloads.extension_item_to_json
                     (Payloads.Extension_web_search i))
              with
              | Some action ->
                  J.find "query" action = Some J.Null
                  && J.find "queries" action = Some J.Null
              | None -> false)
          | None -> false)
      && (match web_of web_fields with
          | Some i ->
              Payloads.extension_item_of_json
                (Payloads.extension_item_to_json
                   (Payloads.Extension_web_search i))
              = Ok (Payloads.Extension_web_search i)
          | None -> false) );
    ( "gate_and_turn_item_main_path_intercept_forged",
      is_error (extension_item_gate (obj (without sleep_fields "durationMs")))
      && is_error
           (extension_item_gate
              (obj (image_fields @ [ ("failure", str "forged") ])))
      && is_ok (extension_item_gate (obj web_fields))
      && (match
            Items.turn_item_of_json
              (obj (("type", str "Extension") :: sleep_fields))
          with
          | Ok (Items.Item_extension (Payloads.Extension_sleep s)) ->
              s.Payloads.sleep_duration_ms = 1000L
          | _ -> false)
      && is_error
           (Items.turn_item_of_json
              (obj
                 (("type", str "Extension")
                 :: set_field sleep_fields "durationMs" (num (-5)))))
      && is_error
           (Items.turn_item_of_json
              (obj (("type", str "Extension") :: dup sleep_fields "kind" (str "clock.sleep"))))
      && List.length wiring_registry = 6 );
  ]

let check_count = List.length checks
