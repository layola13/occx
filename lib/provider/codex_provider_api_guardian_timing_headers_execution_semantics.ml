(* Completeness deepening round 42 (2026-12-25): codex-api
   guardian/engine-timing/responses-headers/provider/request-
   headers/images execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer earlier rounds left as
   shaping helpers over supplied state — guardian_assessment.rs
   whole (response/item binding, empty-id rejection, typed
   requires_review), engine_timing.rs whole (tracker scopes
   correlating independently, completed scope/num-calls/range
   gates with Duration conversion bounds, pre-visible strict
   EngineTiming serde: camelCase names with snake_case aliases,
   duplicate-field rejection, boundary enum, version 1,
   complete-arm measurement gates), responses_headers.rs whole
   (model-refresh hint first-value precedence with to_str
   visibility, json headers insert/replace with number/bool
   stringification and invalid name/value drops), provider.rs
   whole (azure name + base-url markers), requests/headers.rs
   + requests/responses.rs whole (session/thread insert order,
   realtime thread-source 256-byte ascii-JSON arm, subagent
   label arms, Compression default), images.rs whole
   (generation/edit request field order with flattened GIF
   output, background/quality lowercase arms, GifOptions
   schema ranges/defaults, ImageResponse/Data strict decode,
   metadata 1MiB/depth-24 collapse).  Overlap registered
   only: guardian/timing shaping from Codex_sse, header
   shaping from Codex_api_endpoints, azure markers from
   Codex_provider_runtime; nothing replaced.  ococ overlap
   unchanged. *)

module J = Codex_json
module S = Codex_sse
module E = Codex_api_endpoints

let registry =
  [
    "guardian parse binding";
    "guardian empty ids rejected";
    "guardian typed fields required";
    "guardian metadata missing arms";
    "timing tracker record scopes";
    "timing tracker completed unique gate";
    "timing tracker previsible independent";
    "timing tracker take consumes";
    "timing parse response id gate";
    "timing parse either scope";
    "timing completed scope calls gate";
    "timing completed range gate";
    "timing completed ttft subtraction";
    "timing completed duration overflow";
    "timing previsible version gate";
    "timing previsible camel alias names";
    "timing previsible duplicate field";
    "timing previsible boundary enum";
    "timing previsible complete measurements";
    "timing previsible incomplete lenient";
    "headers refresh hint precedence";
    "headers refresh hint first value";
    "headers refresh hint empty invalid";
    "headers json insert replace";
    "headers json number bool text";
    "headers json invalid drops";
    "headers json non scalar drops";
    "azure name case insensitive";
    "azure base url markers";
    "azure negative hosts";
    "request headers session thread order";
    "request headers invalid dropped";
    "request headers realtime source cap";
    "request headers realtime ascii json";
    "request headers subagent arms";
    "request compression default";
    "images generation field order";
    "images generation gif flatten";
    "images edit field order";
    "images background quality arms";
    "images gif schema ranges";
    "images response strict decode";
    "images response duplicate fields";
    "images metadata size collapse";
    "images metadata depth collapse";
    "images metadata nonobject collapse";
    "images data defaults";
    "api lib reexport surface";
    "guardian requires review false arm";
    "timing previsible u32 bounds";
    "headers json header name token";
    "azure marker case folding";
    "request headers turn metadata name";
    "images reference untagged arms";
  ]

let registry_count = List.length registry

(* ---------- guardian_assessment.rs ---------- *)

type guardian_assessment = {
  guardian_response_id : string;
  guardian_item_id : string;
  guardian_requires_review : bool;
}

(* Missing/malformed stays unavailable; empty response or item
   id is malformed.  The assessment grants nothing by itself. *)
let parse_guardian_assessment ~response_id ~metadata =
  match (response_id, metadata) with
  | Some response_id, Some metadata when response_id <> "" -> (
      match J.get "guardian" metadata with
      | Some guardian -> (
          match
            ( J.get_string "item_id" guardian,
              J.get_bool "requires_review" guardian )
          with
          | Some item_id, Some requires_review when item_id <> "" ->
              Some
                {
                  guardian_response_id = response_id;
                  guardian_item_id = item_id;
                  guardian_requires_review = requires_review;
                }
          | _ -> None)
      | None -> None)
  | _ -> None

(* ---------- engine_timing.rs ---------- *)

type engine_durations = { ttft_ms : float; generation_ms : float }

type pre_visible_timing = {
  pre_version : int64;
  pre_complete : bool;
  pre_boundary : string;
  pre_num_engine_calls : int64;
  pre_ttft_ms : float option;
  pre_sampling_ms : float option;
}

type response_engine_timing = {
  timing_response_id : string;
  timing_completed : engine_durations option;
  timing_pre_visible : pre_visible_timing option;
}

let json_float = function J.Num n -> float_of_string_opt n | _ -> None

(* Duration::try_from_secs_f64: finite, non-negative, and at
   most Duration::MAX (u64 seconds plus sub-second). *)
let duration_of_ms ms =
  let secs = ms /. 1000.0 in
  if Float.is_finite secs && secs >= 0.0 && secs < 1.8446744073709552e19
  then Some ms
  else None

let parse_completed path =
  match
    ( J.get_string "scope" path,
      J.get_int64 "num_engine_calls" path,
      Option.bind (J.get "engine_iapi_total_ms" path) json_float,
      Option.bind (J.get "sampling_and_stream_total_ms" path) json_float )
  with
  | Some "response", Some 1L, Some total_ms, Some generation_ms
    when Float.is_finite total_ms
         && generation_ms >= 0.0 && generation_ms <= total_ms -> (
      match (duration_of_ms total_ms, duration_of_ms generation_ms) with
      | Some total, Some generation ->
          Some { ttft_ms = total -. generation; generation_ms = generation }
      | _ -> None)
  | _ -> None

(* EngineTiming serde: camelCase field names, snake_case
   aliases for the three renamed fields; a field supplied
   under both names (or twice) is a duplicate-field error;
   version/num_engine_calls are u32, complete bool, boundary
   the snake_case enum, measurements Option<f64> (absent or
   null is None, a non-number fails). *)
let field_once fields names =
  let found =
    List.filter_map
      (fun name ->
        match List.filter (fun (key, _) -> key = name) fields with
        | [] -> None
        | [ (_, value) ] -> Some value
        | _ -> Some (J.Str "\000duplicate"))
      names
  in
  match found with [] -> `Absent | [ value ] -> `Value value | _ -> `Duplicate

let u32_of_json = function
  | J.Num n -> (
      match Int64.of_string_opt n with
      | Some value when value >= 0L && value <= 4294967295L -> Some value
      | _ -> None)
  | _ -> None

let opt_f64_of_json = function
  | `Absent -> Some None
  | `Value J.Null -> Some None
  | `Value value -> Option.map Option.some (json_float value)
  | `Duplicate -> None

let parse_pre_visible value =
  match value with
  | J.Obj fields -> (
      let version = field_once fields [ "version" ] in
      let complete = field_once fields [ "complete" ] in
      let boundary = field_once fields [ "boundary" ] in
      let calls =
        field_once fields [ "numEngineCalls"; "num_engine_calls" ]
      in
      let ttft =
        field_once fields [ "engineServiceTtftMs"; "engine_service_ttft_ms" ]
      in
      let sampling =
        field_once fields
          [ "engineServiceSamplingMs"; "engine_service_sampling_ms" ]
      in
      match (version, complete, boundary, calls) with
      | `Value version, `Value (J.Bool complete), `Value (J.Str boundary),
        `Value calls
        when boundary = "first_output_text_or_refusal"
             || boundary = "response_end" -> (
          match
            ( u32_of_json version,
              u32_of_json calls,
              opt_f64_of_json ttft,
              opt_f64_of_json sampling )
          with
          | Some 1L, Some num_engine_calls, Some ttft_ms, Some sampling_ms ->
              let measurement_ok = function
                | Some ms -> Float.is_finite ms && ms >= 0.0
                | None -> false
              in
              if
                complete
                && (num_engine_calls = 0L
                   || not (measurement_ok ttft_ms)
                   || not (measurement_ok sampling_ms))
              then None
              else
                Some
                  {
                    pre_version = 1L;
                    pre_complete = complete;
                    pre_boundary = boundary;
                    pre_num_engine_calls = num_engine_calls;
                    pre_ttft_ms = ttft_ms;
                    pre_sampling_ms = sampling_ms;
                  }
          | _ -> None)
      | _ -> None)
  | _ -> None

let parse_engine_timing value =
  match J.get_string "response_id" value with
  | Some response_id when response_id <> "" ->
      let completed =
        Option.bind (J.get "critical_path" value) parse_completed
      in
      let pre_visible =
        Option.bind (J.get "pre_visible_inference" value) parse_pre_visible
      in
      if completed = None && pre_visible = None then None
      else
        Some
          {
            timing_response_id = response_id;
            timing_completed = completed;
            timing_pre_visible = pre_visible;
          }
  | _ -> None

(* ResponseEngineTimingTracker: scopes correlate
   independently; completed needs exactly one response and one
   completed timing, pre-visible exactly one pre-visible;
   taking consumes both held scopes either way. *)
type timing_tracker = {
  mutable tracker_response_count : int;
  mutable tracker_completed_count : int;
  mutable tracker_completed : (string * engine_durations) option;
  mutable tracker_pre_visible_count : int;
  mutable tracker_pre_visible : (string * pre_visible_timing) option;
}

let create_timing_tracker () =
  {
    tracker_response_count = 0;
    tracker_completed_count = 0;
    tracker_completed = None;
    tracker_pre_visible_count = 0;
    tracker_pre_visible = None;
  }

let tracker_record_response tracker =
  tracker.tracker_response_count <- tracker.tracker_response_count + 1

let tracker_record_timing tracker timing =
  (match timing.timing_completed with
  | Some completed ->
      tracker.tracker_completed_count <-
        tracker.tracker_completed_count + 1;
      tracker.tracker_completed <-
        Some (timing.timing_response_id, completed)
  | None -> ());
  match timing.timing_pre_visible with
  | Some pre_visible ->
      tracker.tracker_pre_visible_count <-
        tracker.tracker_pre_visible_count + 1;
      tracker.tracker_pre_visible <-
        Some (timing.timing_response_id, pre_visible)
  | None -> ()

let tracker_take_for_response tracker response_id =
  let completed =
    let held = tracker.tracker_completed in
    tracker.tracker_completed <- None;
    match held with
    | Some (id, timing)
      when tracker.tracker_response_count = 1
           && tracker.tracker_completed_count = 1 && id = response_id ->
        Some timing
    | _ -> None
  in
  let pre_visible =
    let held = tracker.tracker_pre_visible in
    tracker.tracker_pre_visible <- None;
    match held with
    | Some (id, timing)
      when tracker.tracker_pre_visible_count = 1 && id = response_id ->
        Some timing
    | _ -> None
  in
  if completed = None && pre_visible = None then None
  else
    Some
      {
        timing_response_id = response_id;
        timing_completed = completed;
        timing_pre_visible = pre_visible;
      }

(* ---------- responses_headers.rs ---------- *)

type model_refresh_hint = Models_etag of string | Model_etag of string

(* HeaderValue::to_str visibility: tab and visible ASCII. *)
let header_value_to_str value =
  if
    String.for_all
      (fun c ->
        let code = Char.code c in
        code = 9 || (code >= 32 && code <= 126))
      value
  then Some value
  else None

(* headers.get reads the first value only; an empty or
   unreadable first value does not fall through to later
   occurrences, only to the other scope's header. *)
let model_refresh_hint headers =
  let read name =
    match
      List.find_opt
        (fun (key, _) -> String.lowercase_ascii key = name)
        headers
    with
    | Some (_, value) -> (
        match header_value_to_str value with
        | Some text when text <> "" -> Some text
        | _ -> None)
    | None -> None
  in
  match read "x-models-etag" with
  | Some etag -> Some (Models_etag etag)
  | None -> Option.map (fun etag -> Model_etag etag) (read "x-model-etag")

let valid_header_name name =
  name <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || String.contains "!#$%&'*+-.^_`|~" c)
       name

(* HeaderValue::from_str: tab, visible ASCII, obs-text. *)
let valid_header_value value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code <> 127))
    value

(* serde_json::Number Display: integers verbatim, floats in
   shortest round-trip form with a trailing .0 for integral
   values. *)
let number_to_string raw =
  match Int64.of_string_opt raw with
  | Some _ -> raw
  | None -> (
      match float_of_string_opt raw with
      | Some value when Float.is_finite value ->
          let text = Printf.sprintf "%.15g" value in
          if
            String.contains text '.' || String.contains text 'e'
            || String.contains text 'n'
          then text
          else text ^ ".0"
      | _ -> raw)

let json_header_value = function
  | J.Str value -> Some value
  | J.Num raw -> Some (number_to_string raw)
  | J.Bool value -> Some (if value then "true" else "false")
  | _ -> None

(* HeaderMap::insert: later duplicates replace earlier under
   the canonical lowercase name. *)
let json_headers_to_http_headers fields =
  List.fold_left
    (fun acc (name, value) ->
      if not (valid_header_name name) then acc
      else
        match json_header_value value with
        | Some text when valid_header_value text ->
            let name = String.lowercase_ascii name in
            (name, text) :: List.remove_assoc name acc
        | _ -> acc)
    [] fields
  |> List.rev

(* ---------- provider.rs ---------- *)

let is_azure_provider_name name =
  String.lowercase_ascii name = "azure"

let azure_base_url_markers =
  [
    "openai.azure.";
    "cognitiveservices.azure.";
    "aoai.azure.";
    "azure-api.";
    "azurefd.";
    "windows.net/openai";
  ]

let matches_azure_responses_base_url base_url =
  let lower = String.lowercase_ascii base_url in
  List.exists
    (fun marker ->
      let n = String.length lower and m = String.length marker in
      let rec go i = i + m <= n && (String.sub lower i m = marker || go (i + 1)) in
      go 0)
    azure_base_url_markers

let is_azure_responses_provider name base_url =
  is_azure_provider_name name
  || match base_url with
     | Some url -> matches_azure_responses_base_url url
     | None -> false

(* ---------- requests/headers.rs + requests/responses.rs ---------- *)

let x_codex_turn_metadata_header = "x-codex-turn-metadata"

let insert_header headers name value =
  if valid_header_name name && valid_header_value value then
    let lower = String.lowercase_ascii name in
    List.filter (fun (key, _) -> String.lowercase_ascii key <> lower) headers
    @ [ (name, value) ]
  else headers

let build_session_headers ~session_id ~thread_id =
  let headers =
    match session_id with
    | Some id -> insert_header [] "session-id" id
    | None -> []
  in
  match thread_id with
  | Some id -> insert_header headers "thread-id" id
  | None -> headers

(* Only a saved thread source of at most 256 bytes rides, as
   ascii JSON; a value that is not a valid header is dropped. *)
let build_realtime_thread_headers ~session_id ~thread_id ~thread_source =
  let headers =
    build_session_headers ~session_id:(Some session_id)
      ~thread_id:(Some thread_id)
  in
  match thread_source with
  | Some source when String.length source <= 256 ->
      let metadata =
        J.to_ascii_string (J.obj [ ("thread_source", J.str source) ])
      in
      insert_header headers x_codex_turn_metadata_header metadata
  | _ -> headers

type subagent_source =
  | Subagent_review
  | Subagent_compact
  | Subagent_memory_consolidation
  | Subagent_thread_spawn
  | Subagent_other of string

type session_source = Source_subagent of subagent_source | Source_other

let subagent_header = function
  | Some (Source_subagent Subagent_review) -> Some "review"
  | Some (Source_subagent Subagent_compact) -> Some "compact"
  | Some (Source_subagent Subagent_memory_consolidation) ->
      Some "memory_consolidation"
  | Some (Source_subagent Subagent_thread_spawn) -> Some "collab_spawn"
  | Some (Source_subagent (Subagent_other label)) -> Some label
  | Some Source_other | None -> None

type compression = Compression_none | Compression_zstd

let compression_default = Compression_none

(* ---------- images.rs ---------- *)

let max_image_metadata_bytes = 1024 * 1024
let max_image_metadata_depth = 24

type gif_options = {
  gif_frame_count : int option;
  gif_frame_duration_ms : int option;
}

(* JsonSchema ranges/defaults only; serde does not validate. *)
let gif_frame_count_range = (2, 16)
let gif_frame_count_default = 9
let gif_frame_duration_ms_range = (20, 2000)
let gif_frame_duration_ms_default = 200

type image_background = Background_transparent | Background_opaque | Background_auto

let image_background_to_string = function
  | Background_transparent -> "transparent"
  | Background_opaque -> "opaque"
  | Background_auto -> "auto"

let image_background_of_string = function
  | "transparent" -> Some Background_transparent
  | "opaque" -> Some Background_opaque
  | "auto" -> Some Background_auto
  | _ -> None

type image_quality = Quality_low | Quality_medium | Quality_high | Quality_auto

let image_quality_to_string = function
  | Quality_low -> "low"
  | Quality_medium -> "medium"
  | Quality_high -> "high"
  | Quality_auto -> "auto"

(* ImageOutput is internally tagged and flattened: output_
   format plus the GIF controls as sibling fields. *)
let image_output_fields = function
  | None -> []
  | Some gif ->
      [ ("output_format", J.str "gif") ]
      @ (match gif.gif_frame_count with
        | Some count -> [ ("frame_count", J.int count) ]
        | None -> [])
      @
      match gif.gif_frame_duration_ms with
      | Some duration -> [ ("frame_duration_ms", J.int duration) ]
      | None -> []

let image_tail_fields ~background ~model ~n ~quality ~size =
  (match background with
  | Some value -> [ ("background", J.str (image_background_to_string value)) ]
  | None -> [])
  @ [ ("model", J.str model) ]
  @ (match n with Some value -> [ ("n", J.int64 value) ] | None -> [])
  @ (match quality with
    | Some value -> [ ("quality", J.str (image_quality_to_string value)) ]
    | None -> [])
  @ match size with Some value -> [ ("size", J.str value) ] | None -> []

type image_generation_request = {
  generation_prompt : string;
  generation_output : gif_options option;
  generation_background : image_background option;
  generation_model : string;
  generation_n : int64 option;
  generation_quality : image_quality option;
  generation_size : string option;
}

let image_generation_request_to_json request =
  J.obj
    ([ ("prompt", J.str request.generation_prompt) ]
    @ image_output_fields request.generation_output
    @ image_tail_fields ~background:request.generation_background
        ~model:request.generation_model ~n:request.generation_n
        ~quality:request.generation_quality ~size:request.generation_size)

(* ImageReference is untagged: {image_url} or {file_id}. *)
type image_reference =
  | Image_inline of string
  | Image_file of string

let image_reference_to_json = function
  | Image_inline url -> J.obj [ ("image_url", J.str url) ]
  | Image_file file_id -> J.obj [ ("file_id", J.str file_id) ]

type image_edit_request = {
  edit_images : image_reference list;
  edit_prompt : string;
  edit_output : gif_options option;
  edit_background : image_background option;
  edit_model : string;
  edit_n : int64 option;
  edit_quality : image_quality option;
  edit_size : string option;
}

let image_edit_request_to_json request =
  J.obj
    ([
       ( "images",
         J.Arr (List.map image_reference_to_json request.edit_images) );
       ("prompt", J.str request.edit_prompt);
     ]
    @ image_output_fields request.edit_output
    @ image_tail_fields ~background:request.edit_background
        ~model:request.edit_model ~n:request.edit_n
        ~quality:request.edit_quality ~size:request.edit_size)

type image_data = {
  data_b64_json : string;
  data_generation_id : string option;
  data_image_metadata : (string * J.t) list;
}

type image_response = {
  response_created : int64;
  response_data : image_data list;
  response_background : image_background option;
  response_size : string option;
}

let rec fits_metadata_depth value depth =
  if depth > max_image_metadata_depth then false
  else
    match value with
    | J.Arr items ->
        List.for_all (fun item -> fits_metadata_depth item (depth + 1)) items
    | J.Obj fields ->
        List.for_all
          (fun (_, item) -> fits_metadata_depth item (depth + 1))
          fields
    | _ -> true

(* deserialize_image_metadata reads the raw field alone: over
   1MiB, non-object, or too deep collapses to an empty map
   without invalidating the surrounding image. *)
let image_metadata_of_raw raw =
  if String.length raw > max_image_metadata_bytes then []
  else
    match J.of_string raw with
    | Ok (J.Obj fields)
      when List.for_all (fun (_, value) -> fits_metadata_depth value 1) fields
      ->
        fields
    | _ -> []

let duplicate_known fields known =
  List.exists
    (fun key -> List.length (List.filter (fun (name, _) -> name = key) fields) > 1)
    known

let opt_string_field fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Str value) -> Ok (Some value)
  | Some _ -> Error ()

(* ImageResponse/ImageData strict serde: required created u64
   and data, required b64_json, defaulted optionals, unknown
   background variant fails, duplicate known fields fail. *)
let image_response_of_json json =
  let data_of items =
    let rec go acc = function
      | [] -> Ok (List.rev acc)
      | J.Obj fields :: rest ->
          if duplicate_known fields [ "b64_json"; "generation_id"; "image_metadata" ]
          then Error ()
          else (
            match
              ( List.assoc_opt "b64_json" fields,
                opt_string_field fields "generation_id" )
            with
            | Some (J.Str b64_json), Ok generation_id ->
                let metadata =
                  match List.assoc_opt "image_metadata" fields with
                  | None -> []
                  | Some value -> image_metadata_of_raw (J.to_string value)
                in
                go
                  ({
                     data_b64_json = b64_json;
                     data_generation_id = generation_id;
                     data_image_metadata = metadata;
                   }
                  :: acc)
                  rest
            | _ -> Error ())
      | _ :: _ -> Error ()
    in
    go [] items
  in
  match json with
  | J.Obj fields
    when not (duplicate_known fields [ "created"; "data"; "background"; "size" ])
    -> (
      let created =
        match List.assoc_opt "created" fields with
        | Some (J.Num raw) -> (
            match Int64.of_string_opt raw with
            | Some value when value >= 0L -> Some value
            | _ -> None)
        | _ -> None
      in
      let background =
        match List.assoc_opt "background" fields with
        | None | Some J.Null -> Ok None
        | Some (J.Str value) -> (
            match image_background_of_string value with
            | Some parsed -> Ok (Some parsed)
            | None -> Error ())
        | Some _ -> Error ()
      in
      match
        ( created,
          List.assoc_opt "data" fields,
          background,
          opt_string_field fields "size" )
      with
      | Some created, Some (J.Arr items), Ok background, Ok size -> (
          match data_of items with
          | Ok data ->
              Ok
                {
                  response_created = created;
                  response_data = data;
                  response_background = background;
                  response_size = size;
                }
          | Error () -> Error "image response decode")
      | _ -> Error "image response decode")
  | _ -> Error "image response decode"

(* codex-api lib.rs re-export surface (names only; the search
   endpoint wiring is untouched this round). *)
let api_lib_reexports =
  [
    "Provider";
    "RetryConfig";
    "is_azure_responses_provider";
    "GuardianAssessment";
    "ResponseEngineTiming";
    "ImageGenerationRequest";
    "ImageEditRequest";
    "ImageResponse";
    "Compression";
  ]

(* Production agreement spot-checks used by the selftest. *)
let production_agrees () =
  E.parse_guardian_assessment ~response_id:(Some "r")
    ~metadata:
      (Some
         (J.obj
            [
              ( "guardian",
                J.obj
                  [
                    ("item_id", J.str "i");
                    ("requires_review", J.bool true);
                  ] );
            ]))
  <> None
  && S.model_refresh_hint [ ("x-models-etag", ""); ("x-model-etag", "m") ]
     = Some (S.Model_etag "m")
  && S.model_refresh_hint
       [ ("x-models-etag", ""); ("x-models-etag", "late") ]
     = None
