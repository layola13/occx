(* codex-api endpoint clients beyond Responses, second-pass.
   Upstream: codex-api/src/endpoint/{session,images,search,
   memories,usage,models,realtime_call}.rs, codex-api/src/
   {images,search,files,guardian_assessment,safety_buffering,
   responses_headers,telemetry,engine_timing,auth,api_bridge,
   common}.rs, codex-api/src/requests/headers.rs.
   Reuse: ococ provider_media/provider_responses carry opencode
   shapes; endpoint paths/payloads re-transcribed. Sending via
   sqrequest transport; realtime protocol/call in Codex_realtime. *)

module J = Codex_json
module T = Codex_transport

let responses_path = "/responses"
let max_response_message_bytes = 15 * 1024 * 1024
let cyber_fallback_client_metadata_key = "x-codex-cyber-fallback"

let ws_request_header_traceparent_client_metadata_key =
  "ws_request_header_traceparent"

let ws_request_header_tracestate_client_metadata_key =
  "ws_request_header_tracestate"

(* ---------- requests/headers.rs ---------- *)

let x_codex_turn_metadata_header = "x-codex-turn-metadata"

(* http crate HeaderName token / HeaderValue validity;
   insert_header drops invalid name/value pairs silently and
   insert replaces any existing value for the name. *)
let header_name_valid name =
  name <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || String.contains "!#$%&'*+-.^_`|~" c)
       name

let header_value_valid value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code <= 126) || code >= 128)
    value

let insert_header headers name value =
  if header_name_valid name && header_value_valid value then
    let lower = String.lowercase_ascii name in
    List.filter (fun (k, _) -> String.lowercase_ascii k <> lower) headers
    @ [ (name, value) ]
  else headers

let build_session_headers ~session_id ~thread_id =
  let headers = [] in
  let headers =
    match session_id with
    | Some id -> insert_header headers "session-id" id
    | None -> headers
  in
  match thread_id with
  | Some id -> insert_header headers "thread-id" id
  | None -> headers

(* build_realtime_thread_headers: only a thread_source of at
   most 256 bytes rides, as ascii JSON {thread_source}; a
   caller-supplied turn_metadata value is the already-shaped
   header value (validated like HeaderValue::from_str). *)
let build_realtime_thread_headers ~session_id ~thread_id ~turn_metadata =
  let headers =
    build_session_headers ~session_id:(Some session_id)
      ~thread_id:(Some thread_id)
  in
  match turn_metadata with
  | Some value -> insert_header headers x_codex_turn_metadata_header value
  | None -> headers

let build_realtime_thread_headers_with_source ~session_id ~thread_id
    ~thread_source =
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

(* subagent_header: SessionSource::SubAgent arms only. *)
let subagent_header = function
  | Some "review" -> Some "review"
  | Some "compact" -> Some "compact"
  | Some "memory_consolidation" -> Some "memory_consolidation"
  | Some "thread_spawn" -> Some "collab_spawn"
  | Some label -> Some label
  | None -> None

(* ---------- endpoint/session.rs generic execute ---------- *)

type endpoint_session = {
  provider : Codex_retry.api_provider;
  auth_headers : (string * string) list;
}

let execute session ~meth ~path ~extra_headers ~body =
  let url = Codex_retry.url_for_path session.provider path in
  let headers =
    session.provider.headers @ session.auth_headers @ extra_headers
  in
  let headers =
    match body with
    | Some _ -> ("content-type", "application/json") :: headers
    | None -> headers
  in
  match
    T.Sqrequest_transport.send
      {
        T.meth;
        url;
        headers;
        body = Option.map J.to_string body;
      }
  with
  | Error msg -> Error (Codex_api_error.Transport msg)
  | Ok resp ->
      if resp.T.status >= 200 && resp.T.status < 300 then Ok resp
      else
        let parsed =
          match J.of_string resp.T.body with
          | Ok j ->
              (* Round 43: HTTP envelope binds cyber response_id
                 and clears fallback on ambiguity. *)
              Codex_api_error.parse_http_provider_error j resp.T.status
          | Error _ -> None
        in
        Error
          (match parsed with
          | Some e -> e
          | None ->
              Codex_api_error.Api
                { status = resp.T.status; message = String.trim resp.T.body })

let execute_json session ~meth ~path ~extra_headers ~body ~operation =
  match execute session ~meth ~path ~extra_headers ~body with
  | Error e -> Error e
  | Ok resp -> (
      match J.of_string resp.T.body with
      | Ok j -> Ok (j, resp.T.headers)
      | Error err ->
          Error
            (Codex_api_error.Stream
               (Printf.sprintf "failed to decode %s response: %s" operation
                  err)))

(* ---------- images.rs + endpoint/images.rs ---------- *)

let max_image_metadata_bytes = 1024 * 1024
let max_image_metadata_depth = 24

type image_background = Transparent | Opaque | Auto_background

let image_background_to_string = function
  | Transparent -> "transparent"
  | Opaque -> "opaque"
  | Auto_background -> "auto"

type image_quality = Low | Medium | High | Auto_quality

let image_quality_to_string = function
  | Low -> "low"
  | Medium -> "medium"
  | High -> "high"
  | Auto_quality -> "auto"

type gif_options = {
  frame_count : int option;
  frame_duration_ms : int option;
}

type image_generation_request = {
  prompt : string;
  output_gif : gif_options option;
  background : image_background option;
  model : string;
  n : int64 option;
  quality : image_quality option;
  size : string option;
}

let image_request_to_json (r : image_generation_request) =
  let fields = [ ("prompt", J.str r.prompt) ] in
  let fields =
    match r.output_gif with
    | Some gif ->
        let fields = fields @ [ ("output_format", J.str "gif") ] in
        let fields =
          match gif.frame_count with
          | Some c -> fields @ [ ("frame_count", J.int c) ]
          | None -> fields
        in
        (match gif.frame_duration_ms with
        | Some d -> fields @ [ ("frame_duration_ms", J.int d) ]
        | None -> fields)
    | None -> fields
  in
  let fields =
    match r.background with
    | Some b ->
        fields @ [ ("background", J.str (image_background_to_string b)) ]
    | None -> fields
  in
  let fields = fields @ [ ("model", J.str r.model) ] in
  let fields =
    match r.n with Some n -> fields @ [ ("n", J.int64 n) ] | None -> fields
  in
  let fields =
    match r.quality with
    | Some q -> fields @ [ ("quality", J.str (image_quality_to_string q)) ]
    | None -> fields
  in
  let fields =
    match r.size with
    | Some s -> fields @ [ ("size", J.str s) ]
    | None -> fields
  in
  J.obj fields

(* ImageEditRequest: images first (untagged ImageReference
   {image_url} / {file_id}), then the same flattened output
   and tail fields as generation. *)
type image_reference = Image_inline of string | Image_file of string

let image_reference_to_json = function
  | Image_inline url -> J.obj [ ("image_url", J.str url) ]
  | Image_file file_id -> J.obj [ ("file_id", J.str file_id) ]

type image_edit_request = {
  edit_images : image_reference list;
  edit_prompt : string;
  edit_output_gif : gif_options option;
  edit_background : image_background option;
  edit_model : string;
  edit_n : int64 option;
  edit_quality : image_quality option;
  edit_size : string option;
}

let image_edit_request_to_json r =
  image_request_to_json
    {
      prompt = r.edit_prompt;
      output_gif = r.edit_output_gif;
      background = r.edit_background;
      model = r.edit_model;
      n = r.edit_n;
      quality = r.edit_quality;
      size = r.edit_size;
    }
  |> function
  | J.Obj fields ->
      J.obj
        (("images", J.Arr (List.map image_reference_to_json r.edit_images))
        :: fields)
  | other -> other

type image_data = {
  b64_json : string;
  generation_id : string option;
  image_metadata : (string * J.t) list;
}

type image_response = {
  created : int64;
  data : image_data list;
  background : image_background option;
  size : string option;
}

(* deserialize_image_metadata: independent of the surrounding
   image; over 1MiB raw, non-object, or any value deeper than
   24 (counted from depth 1) collapses to an empty map. *)
let rec fits_image_metadata_depth value depth =
  if depth > max_image_metadata_depth then false
  else
    match value with
    | J.Arr items ->
        List.for_all (fun v -> fits_image_metadata_depth v (depth + 1)) items
    | J.Obj fields ->
        List.for_all
          (fun (_, v) -> fits_image_metadata_depth v (depth + 1))
          fields
    | _ -> true

let image_metadata_of_raw raw =
  if String.length raw > max_image_metadata_bytes then []
  else
    match J.of_string raw with
    | Ok (J.Obj fields)
      when List.for_all
             (fun (_, v) -> fits_image_metadata_depth v 1)
             fields ->
        (* serde_json Map duplicate keys: last value wins
           (round 74); key order stays insertion order instead
           of upstream sorted order (registered). *)
        List.fold_left
          (fun acc (k, v) ->
            (k, v) :: List.filter (fun (n, _) -> n <> k) acc)
          [] fields
        |> List.rev
    | _ -> []

let image_metadata_of_json = function
  | None -> []
  | Some value -> image_metadata_of_raw (J.to_string value)

(* ImageResponse/ImageData strict serde (round 39): created
   u64, data Vec<ImageData> with required b64_json String,
   generation_id Option<String> default, background
   Option<ImageBackground> default (unknown variant fails),
   size Option<String> default, duplicate known fields fail;
   a bad item fails the whole response. *)
let image_response_of_json j =
  let fields_of = function J.Obj fields -> Some fields | _ -> None in
  let dup fields known =
    List.exists
      (fun k -> List.length (List.filter (fun (n, _) -> n = k) fields) > 1)
      known
  in
  let opt_string fields name =
    match List.assoc_opt name fields with
    | None | Some J.Null -> Ok None
    | Some (J.Str v) -> Ok (Some v)
    | Some _ -> Error ()
  in
  let data_of items =
    let rec go acc = function
      | [] -> Ok (List.rev acc)
      | item :: rest -> (
          match fields_of item with
          | None -> Error ()
          | Some fields ->
              if dup fields [ "b64_json"; "generation_id"; "image_metadata" ]
              then Error ()
              else
                (match
                   ( List.assoc_opt "b64_json" fields,
                     opt_string fields "generation_id" )
                 with
                | Some (J.Str b64_json), Ok generation_id ->
                    go
                      ({
                         b64_json;
                         generation_id;
                         image_metadata =
                           image_metadata_of_json
                             (List.assoc_opt "image_metadata" fields);
                       }
                      :: acc)
                      rest
                | _ -> Error ()))
    in
    go [] items
  in
  match fields_of j with
  | None -> Error "missing field `data`"
  | Some fields -> (
      if dup fields [ "created"; "data"; "background"; "size" ] then
        Error "missing field `data`"
      else
        let created =
          match List.assoc_opt "created" fields with
          | Some (J.Num n) -> (
              (* serde_json u64 spelling (round 74): plain
                 decimal only, no sign/leading-zero/hex/
                 underscore forms Int64.of_string_opt accepts. *)
              let len = String.length n in
              if
                len = 0
                || (len > 1 && n.[0] = '0')
                || not (String.for_all (fun c -> c >= '0' && c <= '9') n)
              then None
              else Int64.of_string_opt n)
          | _ -> None
        in
        let background =
          match List.assoc_opt "background" fields with
          | None | Some J.Null -> Ok None
          | Some (J.Str "transparent") -> Ok (Some Transparent)
          | Some (J.Str "opaque") -> Ok (Some Opaque)
          | Some (J.Str "auto") -> Ok (Some Auto_background)
          | Some _ -> Error ()
        in
        match
          ( created,
            List.assoc_opt "data" fields,
            background,
            opt_string fields "size" )
        with
        | Some created, Some (J.Arr items), Ok background, Ok size -> (
            match data_of items with
            | Ok data -> Ok { created; data; background; size }
            | Error () -> Error "missing field `data`")
        | _, None, _, _ -> Error "missing field `data`"
        | None, _, _, _ -> Error "missing field `created`"
        | _ -> Error "missing field `data`")

(* ImageResponse body decode: image_metadata is a RawValue
   upstream, so metadata nested past the serde_json recursion
   limit must not drop the images; parse with a raised limit
   and let the metadata depth/byte gates collapse it.  Depth
   past the raised limit still fails (registered residual). *)
let image_response_of_body body =
  match J.of_string_with_recursion_limit 4096 body with
  | Ok json -> image_response_of_json json
  | Error err -> Error err

let images_generate session request ~extra_headers =
  match
    execute session ~meth:"POST" ~path:"images/generations" ~extra_headers
      ~body:(Some (image_request_to_json request))
  with
  | Error e -> Error e
  | Ok resp -> (
      match image_response_of_body resp.T.body with
      | Ok image ->
          Ok (image, Codex_http_client.imagegen_request_id resp.T.headers)
      | Error err ->
          Error
            (Codex_api_error.Stream
               (Printf.sprintf "failed to decode image generation response: %s"
                  err)))

(* ImageEditRequest typed entry: images are untagged
   references ({image_url} / {file_id}), not bare strings. *)
let images_edit_typed session (request : image_edit_request) ~extra_headers =
  match
    execute session ~meth:"POST" ~path:"images/edits" ~extra_headers
      ~body:(Some (image_edit_request_to_json request))
  with
  | Error e -> Error e
  | Ok resp -> (
      match image_response_of_body resp.T.body with
      | Ok image ->
          Ok (image, Codex_http_client.imagegen_request_id resp.T.headers)
      | Error err ->
          Error
            (Codex_api_error.Stream
               (Printf.sprintf "failed to decode image edit response: %s" err)))

let images_edit session ~images ~request ~extra_headers =
  images_edit_typed session
    {
      edit_images = List.map (fun url -> Image_inline url) images;
      edit_prompt = request.prompt;
      edit_output_gif = request.output_gif;
      edit_background = request.background;
      edit_model = request.model;
      edit_n = request.n;
      edit_quality = request.quality;
      edit_size = request.size;
    }
    ~extra_headers

(* ---------- search.rs + endpoint/search.rs ---------- *)

let search_endpoint = "alpha/search"
let search_mcp_connector_id = "connector_openai_search_service"
let search_mcp_context_key = "openai/search_context"

type search_context_size = Low_context | Medium_context | High_context

let search_context_size_to_string = function
  | Low_context -> "low"
  | Medium_context -> "medium"
  | High_context -> "high"

type external_web_access_mode = Cached | Indexed | Live

let external_web_access_mode_to_string = function
  | Cached -> "cached"
  | Indexed -> "indexed"
  | Live -> "live"

let search session ~body ~extra_headers =
  execute_json session ~meth:"POST" ~path:search_endpoint ~extra_headers
    ~body:(Some body) ~operation:"search"

(* search_mcp_resource_action (search.rs, round 43):
   trim_matches('/') both ends, exactly three segments,
   connector match, non-empty target and action. *)
let search_mcp_resource_action uri =
  let trim_slashes s =
    let n = String.length s in
    let i = ref 0 in
    while !i < n && s.[!i] = '/' do
      incr i
    done;
    let j = ref n in
    while !j > !i && s.[!j - 1] = '/' do
      decr j
    done;
    String.sub s !i (!j - !i)
  in
  match String.split_on_char '/' (trim_slashes uri) with
  | [ connector; target; action ]
    when connector = search_mcp_connector_id && target <> "" && action <> "" ->
      Some action
  | _ -> None

type search_response = {
  search_encrypted_output : string option;
  search_output : string;
  search_results : J.t list option;
}

(* SearchResponse strict decode (round 43): encrypted_output
   Option (missing is None), output required, results default
   opaque values preserved, duplicate known fields fail. *)
let search_response_of_json json =
  match json with
  | J.Obj fields
    when not
           (List.exists
              (fun k ->
                List.length (List.filter (fun (n, _) -> n = k) fields) > 1)
              [ "encrypted_output"; "output"; "results" ]) -> (
      let encrypted =
        match List.assoc_opt "encrypted_output" fields with
        | None | Some J.Null -> Ok None
        | Some (J.Str v) -> Ok (Some v)
        | Some _ -> Error "encrypted_output"
      in
      let output =
        match List.assoc_opt "output" fields with
        | Some (J.Str v) -> Ok v
        | _ -> Error "output"
      in
      let results =
        match List.assoc_opt "results" fields with
        | None | Some J.Null -> Ok None
        | Some (J.Arr items) -> Ok (Some items)
        | Some _ -> Error "results"
      in
      match (encrypted, output, results) with
      | Ok search_encrypted_output, Ok search_output, Ok search_results ->
          Ok { search_encrypted_output; search_output; search_results }
      | Error e, _, _ | _, Error e, _ | _, _, Error e -> Error e)
  | _ -> Error "search response"

(* ---------- memories ---------- *)

let memories_path = "memories/trace_summarize"

type raw_memory = {
  raw_memory_id : string;
  content : string;
}

let memories_summarize session ~body ~extra_headers =
  execute_json session ~meth:"POST" ~path:memories_path ~extra_headers
    ~body:(Some body) ~operation:"memory summarize"

(* MemorySummarizeInput/Output serde (common.rs, round 43):
   traces rename, reasoning skipped when None, trace_summary
   with alias raw_memory (both present fails). *)
type memory_raw = {
  memory_raw_id : string;
  memory_source_path : string;
  memory_items : J.t list;
}

type memory_summarize_input = {
  memory_model : string;
  memory_raw_memories : memory_raw list;
  memory_reasoning : J.t option;
}

let memory_summarize_input_to_json input =
  let fields =
    [
      ("model", J.str input.memory_model);
      ( "traces",
        J.arr
          (List.map
             (fun r ->
               J.obj
                 [
                   ("id", J.str r.memory_raw_id);
                   ( "metadata",
                     J.obj [ ("source_path", J.str r.memory_source_path) ] );
                   ("items", J.arr r.memory_items);
                 ])
             input.memory_raw_memories) );
    ]
  in
  J.obj
    (match input.memory_reasoning with
    | None -> fields
    | Some reasoning -> fields @ [ ("reasoning", reasoning) ])

type memory_summarize_output = {
  memory_raw_memory : string;
  memory_memory_summary : string;
}

let memory_summarize_output_of_json json =
  match json with
  | J.Obj fields
    when not
           (List.exists
              (fun k ->
                List.length (List.filter (fun (n, _) -> n = k) fields) > 1)
              [ "trace_summary"; "raw_memory"; "memory_summary" ]) -> (
      let raw =
        match
          ( List.assoc_opt "trace_summary" fields,
            List.assoc_opt "raw_memory" fields )
        with
        | Some (J.Str v), None | None, Some (J.Str v) -> Ok v
        | Some _, Some _ -> Error "duplicate field trace_summary"
        | _ -> Error "trace_summary"
      in
      let summary =
        match List.assoc_opt "memory_summary" fields with
        | Some (J.Str v) -> Ok v
        | _ -> Error "memory_summary"
      in
      match (raw, summary) with
      | Ok memory_raw_memory, Ok memory_memory_summary ->
          Ok { memory_raw_memory; memory_memory_summary }
      | Error e, _ | _, Error e -> Error e)
  | _ -> Error "output item"

(* SummarizeResponse wrapper (endpoint/memories.rs, round 75):
   output required Vec<MemorySummarizeOutput>, duplicate output
   fails, unknown fields ignored; one bad item fails all. *)
let memory_summarize_response_of_json json =
  match json with
  | J.Obj fields
    when List.length (List.filter (fun (n, _) -> n = "output") fields) = 1 -> (
      match List.assoc_opt "output" fields with
      | Some (J.Arr items) ->
          let rec go acc = function
            | [] -> Ok (List.rev acc)
            | item :: rest -> (
                match memory_summarize_output_of_json item with
                | Ok output -> go (output :: acc) rest
                | Error e -> Error e)
          in
          go [] items
      | _ -> Error "output")
  | _ -> Error "output"

(* ---------- usage.rs ---------- *)

let usage_response_limit = 64 * 1024
let nanos_per_usd = 1_000_000_000L

type current_user_spend = {
  used_usd : string;
  limit_usd : string option;
  used_percent : int option;
  reached : bool;
  period_start : int64;
  resets_at : int64;
}

(* Parse decimal USD string to nanos (usage.rs parse_usd_nanos,
   round 75 strict): exactly one dot, whole all digits (leading
   zeros allowed, must fit u64 upstream), fraction 2..=9 digits;
   no trim/sign/hex/underscore/exponent forms.  The int64
   representation rejects nanos above i64 max (registered;
   upstream carries u128). *)
let parse_usd_nanos value =
  let all_digits s =
    s <> "" && String.for_all (fun c -> c >= '0' && c <= '9') s
  in
  match String.index_opt value '.' with
  | None -> None
  | Some dot ->
      let whole = String.sub value 0 dot in
      let fraction =
        String.sub value (dot + 1) (String.length value - dot - 1)
      in
      if
        (not (all_digits whole))
        || String.length fraction < 2
        || String.length fraction > 9
        || not (all_digits fraction)
      then None
      else
        (* whole must fit u64 upstream; nanos must fit i64 here *)
        let strip_zeros s =
          let i = ref 0 in
          while !i < String.length s - 1 && s.[!i] = '0' do
            incr i
          done;
          String.sub s !i (String.length s - !i)
        in
        let whole_norm = strip_zeros whole in
        if
          String.length whole_norm > 20
          || (String.length whole_norm = 20
             && whole_norm > "18446744073709551615")
        then None
        else
          let fraction_nanos =
            fraction ^ String.make (9 - String.length fraction) '0'
          in
          let nanos = strip_zeros (whole_norm ^ fraction_nanos) in
          if
            String.length nanos > 19
            || (String.length nanos = 19 && nanos > "9223372036854775807")
          then None
          else Int64.of_string_opt nanos

(* decode_usage (endpoint/usage.rs, round 75): from_slice
   strictness — duplicate known fields fail at every level,
   usage_periods is exactly [UsagePeriod; 1], period/unit are
   the lowercase month/usd arms only, period_start/period_end
   are plain-decimal i64 with period_end > period_start and a
   checked subtraction, and effective_usage_limit is a required
   key (deserialize_with Option::deserialize) where only an
   explicit null means uncapped.  Unknown fields are ignored.
   Percent rounds ties-to-even like the backend. *)
let decode_usage json =
  let fields_of = function J.Obj fields -> Some fields | _ -> None in
  let strict_field fields name =
    match List.filter (fun (k, _) -> k = name) fields with
    | [ (_, value) ] -> Some value
    | _ -> None
  in
  let i64_of_json = function
    | J.Num text ->
        let digits =
          if String.length text > 0 && text.[0] = '-' then
            String.sub text 1 (String.length text - 1)
          else text
        in
        if
          digits = ""
          || (String.length digits > 1 && digits.[0] = '0')
          || not (String.for_all (fun c -> c >= '0' && c <= '9') digits)
        then None
        else Int64.of_string_opt text
    | _ -> None
  in
  let amount_of value =
    match fields_of value with
    | Some af -> (
        match (strict_field af "amount", strict_field af "unit") with
        | Some (J.Str amount), Some (J.Str "usd") -> Some amount
        | _ -> None)
    | None -> None
  in
  (* ties-to-even percent on int64 nanos without overflow:
     compare used*100 against q*limit by splitting into
     quotient/remainder over limit *)
  let used_percent_of used limit =
    if used >= limit then 100
    else
      (* percent = floor(used*100/limit), remainder for rounding;
         used < limit so percent < 100.  Long division on the
         decimal spelling keeps every step exact. *)
      let scaled = Int64.to_string used ^ "00" in
      let divisor = Int64.to_string limit in
      let cmp_nat a b =
        if String.length a <> String.length b then
          compare (String.length a) (String.length b)
        else String.compare a b
      in
      let sub_nat a b =
        let la = String.length a in
        let digits =
          Array.init la (fun i -> Char.code a.[i] - Char.code '0')
        in
        let borrow = ref 0 in
        for i = 0 to la - 1 do
          let idx = la - 1 - i in
          let b_digit =
            if i < String.length b then
              Char.code b.[String.length b - 1 - i] - Char.code '0'
            else 0
          in
          let sub = b_digit + !borrow in
          if digits.(idx) < sub then begin
            digits.(idx) <- digits.(idx) + 10 - sub;
            borrow := 1
          end
          else begin
            digits.(idx) <- digits.(idx) - sub;
            borrow := 0
          end
        done;
        let result =
          String.init la (fun i -> Char.chr (digits.(i) + Char.code '0'))
        in
        let i = ref 0 in
        while !i < String.length result - 1 && result.[!i] = '0' do
          incr i
        done;
        String.sub result !i (String.length result - !i)
      in
      let quotient = Buffer.create 4 in
      let remainder = ref "0" in
      String.iter
        (fun c ->
          remainder :=
            (if !remainder = "0" then String.make 1 c
             else !remainder ^ String.make 1 c);
          let digit = ref 0 in
          while cmp_nat !remainder divisor >= 0 do
            remainder := sub_nat !remainder divisor;
            incr digit
          done;
          Buffer.add_char quotient (Char.chr (Char.code '0' + !digit)))
        scaled;
      let percent = int_of_string (Buffer.contents quotient) in
      (* twice remainder vs limit, remainder < limit <= i64 max *)
      let twice =
        let r = !remainder in
        let carry = ref 0 in
        let chars =
          Array.init (String.length r) (fun i ->
              let d =
                ((Char.code r.[String.length r - 1 - i] - Char.code '0') * 2)
                + !carry
              in
              carry := d / 10;
              Char.chr ((d mod 10) + Char.code '0'))
        in
        let reversed =
          String.init (Array.length chars) (fun i ->
              chars.(Array.length chars - 1 - i))
        in
        if !carry > 0 then string_of_int !carry ^ reversed else reversed
      in
      let cmp = cmp_nat twice divisor in
      if cmp > 0 || (cmp = 0 && percent mod 2 = 1) then percent + 1
      else percent
  in
  match fields_of json with
  | None -> None
  | Some fields -> (
      match
        (strict_field fields "reached", strict_field fields "usage_periods")
      with
      | Some (J.Bool reached), Some (J.Arr [ period ]) -> (
          match fields_of period with
          | None -> None
          | Some pf -> (
              match
                ( strict_field pf "period",
                  strict_field pf "period_start",
                  strict_field pf "period_end",
                  strict_field pf "current_usage_amount",
                  strict_field pf "effective_usage_limit" )
              with
              | ( Some (J.Str "month"),
                  Some start_json,
                  Some end_json,
                  Some current,
                  Some limit_json ) -> (
                  match
                    ( i64_of_json start_json,
                      i64_of_json end_json,
                      amount_of current )
                  with
                  | Some period_start, Some period_end, Some used_usd
                    when period_end > period_start
                         && Int64.sub period_end period_start > 0L -> (
                      match parse_usd_nanos used_usd with
                      | None -> None
                      | Some used -> (
                          let limit_usd =
                            match limit_json with
                            | J.Null -> Some None
                            | other ->
                                Option.map (fun a -> Some a) (amount_of other)
                          in
                          match limit_usd with
                          | None -> None
                          | Some limit_usd -> (
                              match limit_usd with
                              | None ->
                                  Some
                                    {
                                      used_usd;
                                      limit_usd;
                                      used_percent = None;
                                      reached;
                                      period_start;
                                      resets_at = period_end;
                                    }
                              | Some amount -> (
                                  match parse_usd_nanos amount with
                                  | None -> None
                                  | Some limit ->
                                      Some
                                        {
                                          used_usd;
                                          limit_usd;
                                          used_percent =
                                            Some (used_percent_of used limit);
                                          reached;
                                          period_start;
                                          resets_at = period_end;
                                        }))))
                  | _ -> None)
              | _ -> None))
      | _ -> None)

let format_usd_nanos nanos =
  let whole = Int64.div nanos nanos_per_usd in
  let frac = Int64.rem nanos nanos_per_usd in
  if frac = 0L then Int64.to_string whole
  else
    let frac_str = Printf.sprintf "%09Ld" frac in
    let rec trim_end s =
      if s <> "" && s.[String.length s - 1] = '0' then
        trim_end (String.sub s 0 (String.length s - 1))
      else s
    in
    Printf.sprintf "%Ld.%s" whole (trim_end frac_str)

(* ---------- files.rs ---------- *)

let openai_file_uri_prefix = "sediment://"
let openai_file_upload_limit_bytes = 512 * 1024 * 1024
let openai_file_request_timeout_seconds = 60
let openai_file_blob_upload_timeout_seconds = 5 * 60
let max_blob_upload_attempts = 5
let openai_file_finalize_timeout_seconds = 30
let openai_file_finalize_retry_delay_ms = 250
let openai_file_use_case = "codex"

(* Hosted file upload three-step flow: Codex_files_upload. *)

(* ---------- safety_buffering.rs / guardian ---------- *)

let x_codex_safety_buffering_enabled_header =
  "x-codex-safety-buffering-enabled"

let x_codex_safety_buffering_faster_model_header =
  "x-codex-safety-buffering-faster-model"

type safety_buffering_treatment = { faster_model : string option }

let safety_buffering_treatment_from_headers headers =
  let has name =
    List.exists
      (fun (k, _) -> String.lowercase_ascii k = name)
      headers
  in
  if
    (not (has x_codex_safety_buffering_enabled_header))
    && not (has x_codex_safety_buffering_faster_model_header)
  then None
  else
    Some
      {
        (* Round 43: HeaderValue::to_str visibility (tab or
           32..=126) on the first value; header_text is stricter
           (33..=126) and dropped space-bearing model names. *)
        faster_model =
          (match
             List.find_opt
               (fun (k, _) ->
                 String.lowercase_ascii k
                 = x_codex_safety_buffering_faster_model_header)
               headers
           with
          | Some (_, value)
            when String.for_all
                   (fun c ->
                     let code = Char.code c in
                     code = 9 || (code >= 32 && code <= 126))
                   value ->
              Some value
          | _ -> None);
      }

(* GuardianAssessment (guardian_assessment.rs): response/item
   binding plus requires_review; parse in Codex_sse. *)
type guardian_assessment = {
  ga_response_id : string;
  ga_item_id : string;
  requires_review : bool;
}

let parse_guardian_assessment ~response_id ~metadata =
  match (response_id, metadata) with
  | Some rid, Some md when rid <> "" -> (
      match J.get "guardian" md with
      | Some g -> (
          match (J.get_string "item_id" g, J.get_bool "requires_review" g) with
          | Some item_id, Some requires_review when item_id <> "" ->
              Some { ga_response_id = rid; ga_item_id = item_id; requires_review }
          | _ -> None)
      | None -> None)
  | _ -> None

(* ---------- realtime paths (endpoint/realtime_websocket) ---------- *)

type realtime_session_mode = Realtime_v1 | Realtime_v2 | Frameless_bidi

let realtime_websocket_path mode base_path =
  let path = base_path in
  match mode with
  | Frameless_bidi ->
      if path = "" || path = "/" || path = "/v1" || path = "/v1/" then
        "/v1/live"
      else
        let trimmed = Codex_retry.trim_end_slashes path in
        let suffix = "/realtime" in
        if
          String.length trimmed >= String.length suffix
          && String.sub trimmed
               (String.length trimmed - String.length suffix)
               (String.length suffix)
             = suffix
        then
          String.sub trimmed 0 (String.length trimmed - String.length suffix)
          ^ "/live"
        else path
  | Realtime_v1 | Realtime_v2 ->
      if path = "" || path = "/" then "/v1/realtime"
      else if
        String.length path >= 9
        && String.sub path (String.length path - 9) 9 = "/realtime"
      then path
      else if
        String.length path >= 10
        && String.sub path (String.length path - 10) 10 = "/realtime/"
      then String.sub path 0 (String.length path - 1)
      else if
        String.length path >= 3
        && String.sub path (String.length path - 3) 3 = "/v1"
      then path ^ "/realtime"
      else path

(* Realtime call + websocket protocol: Codex_realtime. *)

(* ---------- telemetry.rs / engine_timing.rs names ---------- *)

type sse_telemetry = {
  on_sse_poll : attempt:int64 -> duration_ms:int64 -> unit;
}

type websocket_telemetry = {
  on_ws_connect : attempt:int64 -> duration_ms:int64 -> unit;
}

type response_engine_durations = {
  time_to_first_token_ms : int64 option;
  total_duration_ms : int64 option;
}

(* auth.rs AuthError surface *)
type auth_error =
  | Missing_auth
  | Invalid_auth_header of string
  | Auth_refresh_failed of string

let auth_error_to_string = function
  | Missing_auth -> "missing authentication"
  | Invalid_auth_header msg -> "invalid auth header: " ^ msg
  | Auth_refresh_failed msg -> "auth refresh failed: " ^ msg
