(* Live image/V8 body semantics, round 15 (tools side).
   Deepens the host-wiring long tail: the pixel-level codec
   body beneath Codex_image_decision / Codex_image_pixel_codec
   (the image crate's Triangle resize, PNG row filters and
   adaptive choice, EXIF orientation pixel transforms, JPEG
   quality scaling) and the V8 value-conversion body beneath
   Codex_code_mode_v8 (serialize_output_text, v8_value_to_json
   with its reserved-key guard, image/audio/content helper
   normalization, error-text and termination rules, promise
   and microtask ordering). Executable over injected pixels
   and JS values; no codec or isolate is run (hard rule to
   2026-12-24 07:36 CST).

   Upstream, by section:
   1. utils/image/src/lib.rs -- FilterType::Triangle for both
      ResizeToFit (resize, aspect-preserving) and
      ResizeWithLimits (resize_exact); image crate
      imageops::resize semantics: separable horizontal then
      vertical pass, kernel support scaled by the downscale
      ratio, weights normalized, channels filtered
      independently (NO alpha premultiplication), u8
      rounding/clamping. Orientation: decoder.orientation()
      applied to pixels, dimensions swapped for 90/270
      family. JPEG encode quality 85 / sanitizer 90 with the
      IJG quality-scaling of the standard quant tables;
      alpha dropped (to_rgb8) before JPEG. PNG sanitizer:
      FilterType::Adaptive (minimum-sum-of-absolute-
      differences heuristic per row over the five filters),
      Fast compression; legacy PNG RGBA8.
   2. code-mode-runtime/src/runtime/value.rs --
      serialize_output_text, normalize_output_content /
      image / audio, parse_mcp_media_block mimeType alias
      rules, v8_value_to_json (undefined -> None, reserved
      serde_json private keys rejected, stringify failure
      wording), json_to_v8, value_to_error_text (stack
      preference, exit-requested empty), throw_type_error
      termination guard. globals.rs install order is
      Codex_code_mode_v8 (reused); here the promise/microtask
      and timer ordering the isolate body must preserve.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_image_decision (format/preserve/detail decisions),
   Codex_image_pixel_codec (encoder parameters),
   Codex_code_mode_v8 (globals/timers), Codex_json (JSON
   value). ococ lib/image_resize.ml (ffmpeg) and
   codemode_exec.ml (Bun host) are opencode shapes, not
   reused. *)

module Decision = Codex_image_decision
module Codec = Codex_image_pixel_codec
module V8 = Codex_code_mode_v8
module Json = Codex_json

(* ============================================================ *)
(* 1. Triangle resize (image crate imageops)                    *)
(* ============================================================ *)

(* Triangle kernel: support 1.0 at scale 1, widened by the
   ratio when downscaling. weight(x) = max(0, 1 - |x|/support)
   in source-pixel units around the mapped center. *)
let triangle_support ~ratio = if ratio > 1.0 then ratio else 1.0

let triangle_weight ~support distance =
  let w = 1.0 -. (abs_float distance /. support) in
  if w > 0.0 then w else 0.0

type sample_span = { start : int; weights : float list }

(* For one output index: center = (out + 0.5) * ratio - 0.5
   in source coordinates; contributing inputs are those
   within support, clipped to the image; weights are
   normalized to sum 1 after clipping (edge behavior). *)
let sample_span ~in_len ~out_len out_index =
  let ratio = float_of_int in_len /. float_of_int out_len in
  let support = triangle_support ~ratio in
  let center = ((float_of_int out_index +. 0.5) *. ratio) -. 0.5 in
  let start = max 0 (int_of_float (ceil (center -. support))) in
  let stop =
    min (in_len - 1) (int_of_float (floor (center +. support)))
  in
  let raw =
    List.init (stop - start + 1) (fun i ->
        triangle_weight ~support (float_of_int (start + i) -. center))
  in
  let total = List.fold_left ( +. ) 0.0 raw in
  let weights =
    if total = 0.0 then raw else List.map (fun w -> w /. total) raw
  in
  { start; weights }

let clamp_u8 v =
  let r = int_of_float (floor (v +. 0.5)) in
  if r < 0 then 0 else if r > 255 then 255 else r

(* One separable pass over interleaved channels. Pixels are
   int arrays, row-major, [channels] per pixel; alpha is a
   channel like any other (no premultiplication -- a fully
   transparent red bleeds into neighbors exactly as the
   image crate does it). *)
let resize_horizontal ~width ~height ~channels ~new_width pixels =
  let out = Array.make (new_width * height * channels) 0 in
  for y = 0 to height - 1 do
    for x = 0 to new_width - 1 do
      let span = sample_span ~in_len:width ~out_len:new_width x in
      for c = 0 to channels - 1 do
        let acc = ref 0.0 in
        List.iteri
          (fun i w ->
            let src = ((y * width) + span.start + i) * channels + c in
            acc := !acc +. (w *. float_of_int pixels.(src)))
          span.weights;
        out.(((y * new_width) + x) * channels + c) <- clamp_u8 !acc
      done
    done
  done;
  out

let resize_vertical ~width ~height ~channels ~new_height pixels =
  let out = Array.make (width * new_height * channels) 0 in
  for y = 0 to new_height - 1 do
    let span = sample_span ~in_len:height ~out_len:new_height y in
    for x = 0 to width - 1 do
      for c = 0 to channels - 1 do
        let acc = ref 0.0 in
        List.iteri
          (fun i w ->
            let src = (((span.start + i) * width) + x) * channels + c in
            acc := !acc +. (w *. float_of_int pixels.(src)))
          span.weights;
        out.(((y * width) + x) * channels + c) <- clamp_u8 !acc
      done
    done
  done;
  out

(* imageops::resize_exact: horizontal pass first, then
   vertical (the intermediate is already u8-rounded). *)
let resize_exact ~width ~height ~channels ~new_width ~new_height pixels =
  let tmp =
    resize_horizontal ~width ~height ~channels ~new_width pixels
  in
  resize_vertical ~width:new_width ~height ~channels ~new_height tmp

(* DynamicImage::resize (fit): scale = min(max_w/w, max_h/h)
   but never upscale in the prompt path because the caller
   gates on exceeding MAX_DIMENSION; dimensions round and
   clamp to at least 1. *)
let resize_fit_dimensions ~width ~height ~max_width ~max_height =
  let ratio_w = float_of_int max_width /. float_of_int width in
  let ratio_h = float_of_int max_height /. float_of_int height in
  let ratio = min ratio_w ratio_h in
  let nw = max 1 (int_of_float (floor ((float_of_int width *. ratio) +. 0.5))) in
  let nh =
    max 1 (int_of_float (floor ((float_of_int height *. ratio) +. 0.5)))
  in
  (min nw max_width, min nh max_height)

let max_dimension = 2048
let prompt_image_patch_size = 32

(* ============================================================ *)
(* 1b. EXIF orientation pixel transforms                        *)
(* ============================================================ *)

(* Orientation 1..8; 5-8 transpose (dimensions swap).
   Transform maps output (x,y) to source coordinates. *)
type orientation = int

let orientation_swaps_dimensions o = o >= 5 && o <= 8

let oriented_dimensions ~width ~height o =
  if orientation_swaps_dimensions o then (height, width) else (width, height)

let orientation_source_coord ~width ~height o x y =
  match o with
  | 1 -> (x, y)
  | 2 -> (width - 1 - x, y) (* flip horizontal *)
  | 3 -> (width - 1 - x, height - 1 - y) (* rotate 180 *)
  | 4 -> (x, height - 1 - y) (* flip vertical *)
  | 5 -> (y, x) (* transpose *)
  | 6 -> (y, height - 1 - x) (* rotate 90 CW *)
  | 7 -> (width - 1 - y, height - 1 - x) (* transverse *)
  | 8 -> (width - 1 - y, x) (* rotate 90 CCW *)
  | _ -> (x, y)

let apply_orientation ~width ~height ~channels o pixels =
  if o < 1 || o > 8 || o = 1 then (width, height, pixels)
  else
    let new_width, new_height = oriented_dimensions ~width ~height o in
    let out = Array.make (new_width * new_height * channels) 0 in
    for y = 0 to new_height - 1 do
      for x = 0 to new_width - 1 do
        let sx, sy = orientation_source_coord ~width ~height o x y in
        for c = 0 to channels - 1 do
          out.(((y * new_width) + x) * channels + c) <-
            pixels.(((sy * width) + sx) * channels + c)
        done
      done
    done;
    (new_width, new_height, out)

(* ============================================================ *)
(* 1c. PNG row filters + adaptive choice                        *)
(* ============================================================ *)

type png_filter = Filter_none | Filter_sub | Filter_up | Filter_avg
                | Filter_paeth

let png_filter_byte = function
  | Filter_none -> 0
  | Filter_sub -> 1
  | Filter_up -> 2
  | Filter_avg -> 3
  | Filter_paeth -> 4

let paeth a b c =
  let p = a + b - c in
  let pa = abs (p - a) and pb = abs (p - b) and pc = abs (p - c) in
  if pa <= pb && pa <= pc then a else if pb <= pc then b else c

(* Filter one row; [bpp] bytes per pixel, [prev] the raw
   previous row (zeros for the first). Arithmetic mod 256. *)
let png_filter_row filter ~bpp ~prev row =
  Array.mapi
    (fun i x ->
      let left = if i >= bpp then row.(i - bpp) else 0 in
      let up = prev.(i) in
      let up_left = if i >= bpp then prev.(i - bpp) else 0 in
      let predictor =
        match filter with
        | Filter_none -> 0
        | Filter_sub -> left
        | Filter_up -> up
        | Filter_avg -> (left + up) / 2
        | Filter_paeth -> paeth left up up_left
      in
      (x - predictor) land 0xff)
    row

let png_unfilter_row filter ~bpp ~prev row =
  let out = Array.copy row in
  Array.iteri
    (fun i x ->
      let left = if i >= bpp then out.(i - bpp) else 0 in
      let up = prev.(i) in
      let up_left = if i >= bpp then prev.(i - bpp) else 0 in
      let predictor =
        match filter with
        | Filter_none -> 0
        | Filter_sub -> left
        | Filter_up -> up
        | Filter_avg -> (left + up) / 2
        | Filter_paeth -> paeth left up up_left
      in
      out.(i) <- (x + predictor) land 0xff)
    row;
  out

(* Adaptive (MSAD): score each filtered row by the sum of
   absolute values of its bytes read as signed i8; lowest
   wins, ties keep the earlier filter in None/Sub/Up/Avg/
   Paeth order. The first row has no Up advantage beyond
   zeros -- same rule, prev = zeros. *)
let msad_score filtered =
  Array.fold_left
    (fun acc b -> acc + abs (if b >= 128 then b - 256 else b))
    0 filtered

let png_adaptive_filter ~bpp ~prev row =
  let candidates =
    [ Filter_none; Filter_sub; Filter_up; Filter_avg; Filter_paeth ]
  in
  List.fold_left
    (fun (best_filter, best_score, best_row) filter ->
      let filtered = png_filter_row filter ~bpp ~prev row in
      let score = msad_score filtered in
      if score < best_score then (filter, score, filtered)
      else (best_filter, best_score, best_row))
    (Filter_none, max_int, [||])
    candidates
  |> fun (filter, _score, filtered) -> (filter, filtered)

(* Sanitizer PNG: Adaptive + Fast compression; legacy PNG:
   default filter selection, RGBA8. Encoder parameters are
   Codex_image_pixel_codec; pinned here for drift. *)
let sanitizer_png_filter = `Adaptive
let sanitizer_png_compression = `Fast
let legacy_jpeg_quality = 85
let sanitizer_jpeg_quality = 90

(* ============================================================ *)
(* 1d. JPEG quality scaling + alpha handling                    *)
(* ============================================================ *)

(* IJG scaling: quality 1..100; scale = 5000/q below 50,
   200 - 2q at/above 50; scaled = (base*scale + 50)/100
   clamped to 1..255. *)
let jpeg_quality_scale quality =
  let quality = max 1 (min 100 quality) in
  if quality < 50 then 5000 / quality else 200 - (2 * quality)

let jpeg_scaled_quant base quality =
  let scale = jpeg_quality_scale quality in
  max 1 (min 255 ((base * scale + 50) / 100))

let jpeg_luma_quant_base =
  [| 16; 11; 10; 16; 24; 40; 51; 61; 12; 12; 14; 19; 26; 58; 60; 55;
     14; 13; 16; 24; 40; 57; 69; 56; 14; 17; 22; 29; 51; 87; 80; 62;
     18; 22; 37; 56; 68; 109; 103; 77; 24; 35; 55; 64; 81; 104; 113;
     92; 49; 64; 78; 87; 103; 121; 120; 101; 72; 92; 95; 98; 112; 100;
     103; 99 |]

let jpeg_chroma_quant_base =
  [| 17; 18; 24; 47; 99; 99; 99; 99; 18; 21; 26; 66; 99; 99; 99; 99;
     24; 26; 56; 99; 99; 99; 99; 99; 47; 66; 99; 99; 99; 99; 99; 99;
     99; 99; 99; 99; 99; 99; 99; 99; 99; 99; 99; 99; 99; 99; 99; 99;
     99; 99; 99; 99; 99; 99; 99; 99; 99; 99; 99; 99; 99; 99; 99; 99 |]

let jpeg_quant_table base quality =
  Array.map (fun b -> jpeg_scaled_quant b quality) base

(* to_rgb8 before JPEG: alpha is dropped, not composited --
   a transparent pixel keeps its raw RGB. *)
let drop_alpha_rgba pixels =
  let n = Array.length pixels / 4 in
  let out = Array.make (n * 3) 0 in
  for i = 0 to n - 1 do
    out.(i * 3) <- pixels.(i * 4);
    out.(i * 3 + 1) <- pixels.(i * 4 + 1);
    out.(i * 3 + 2) <- pixels.(i * 4 + 2)
  done;
  out

(* WebP legacy encode is lossless; PNG legacy is RGBA8 even
   for opaque sources. Format/preserve decisions are
   Codex_image_decision. *)
let reused_codec_filter = Codec.resize_filter
let reused_decision_owner = Decision.can_preserve_source_bytes

(* ============================================================ *)
(* 2. V8 value conversion body                                  *)
(* ============================================================ *)

(* JS value model sufficient for the conversion decisions:
   primitives serialize via ToString, objects via
   JSON.stringify with its exact drop/null rules. *)
type js_value =
  | Js_undefined
  | Js_null
  | Js_bool of bool
  | Js_number of float
  | Js_bigint of string
  | Js_string of string
  | Js_array of js_value list
  | Js_object of (string * js_value) list
  | Js_function of string (* name, for ToString *)
  | Js_symbol of string
  | Js_circular (* stringify throws *)
  | Js_with_stack of { stack : string; text : string }

(* JS Number::toString for the values code-mode emits:
   integers without a decimal point, -0 as "0", NaN and
   infinities spelled out. Full shortest-round-trip float
   formatting is the precision module's concern. *)
let js_number_to_string f =
  if Float.is_nan f then "NaN"
  else if f = Float.infinity then "Infinity"
  else if f = Float.neg_infinity then "-Infinity"
  else if f = 0.0 then "0"
  else if Float.is_integer f && abs_float f < 1e21 then
    Printf.sprintf "%.0f" f
  else Printf.sprintf "%g" f

let js_to_string = function
  | Js_undefined -> "undefined"
  | Js_null -> "null"
  | Js_bool b -> if b then "true" else "false"
  | Js_number f -> js_number_to_string f
  | Js_bigint s -> s
  | Js_string s -> s
  | Js_array items ->
      items
      |> List.map (function
           | Js_undefined | Js_null -> ""
           | v -> (
               match v with
               | Js_object _ -> "[object Object]"
               | _ -> ""))
      |> String.concat ","
  | Js_object _ -> "[object Object]"
  | Js_function name -> Printf.sprintf "function %s() { [native code] }" name
  | Js_symbol desc -> Printf.sprintf "Symbol(%s)" desc
  | Js_circular -> "[object Object]"
  | Js_with_stack { text; _ } -> text

(* JSON.stringify semantics: undefined/function/symbol object
   members are dropped, array elements become null, NaN and
   infinities become null, bigint and circular throw. *)
type stringify_result =
  | Stringified of string option (* None = undefined result *)
  | Stringify_threw of string

let rec js_to_json = function
  | Js_undefined | Js_function _ | Js_symbol _ -> Ok None
  | Js_null -> Ok (Some Json.Null)
  | Js_bool b -> Ok (Some (Json.Bool b))
  | Js_number f ->
      if Float.is_nan f || Float.is_infinite f then Ok (Some Json.Null)
      else if Float.is_integer f && abs_float f <= 9007199254740991.0 then
        Ok (Some (Json.Int (int_of_float f)))
      else Ok (Some (Json.Float f))
  | Js_bigint _ ->
      Error "TypeError: Do not know how to serialize a BigInt"
  | Js_string s -> Ok (Some (Json.String s))
  | Js_circular ->
      Error
        "TypeError: Converting circular structure to JSON"
  | Js_with_stack { text; _ } -> Ok (Some (Json.String text))
  | Js_array items ->
      let rec go acc = function
        | [] -> Ok (Some (Json.Array (List.rev acc)))
        | item :: rest -> (
            match js_to_json item with
            | Error e -> Error e
            | Ok None -> go (Json.Null :: acc) rest
            | Ok (Some v) -> go (v :: acc) rest)
      in
      go [] items
  | Js_object fields ->
      let rec go acc = function
        | [] -> Ok (Some (Json.Object (List.rev acc)))
        | (key, value) :: rest -> (
            match js_to_json value with
            | Error e -> Error e
            | Ok None -> go acc rest
            | Ok (Some v) -> go ((key, v) :: acc) rest)
      in
      go [] fields

let stringify_js value =
  match js_to_json value with
  | Error e -> Stringify_threw e
  | Ok None -> Stringified None
  | Ok (Some json) -> Stringified (Some (Json.to_string json))

(* serialize_output_text: primitives (incl. bigint and
   string) go through ToString directly; everything else
   tries JSON.stringify first and falls back to ToString
   only when stringify yields undefined (functions,
   symbols); a stringify throw propagates as the error. *)
let serialize_output_text value =
  match value with
  | Js_undefined | Js_null | Js_bool _ | Js_number _ | Js_bigint _
  | Js_string _ ->
      Ok (js_to_string value)
  | _ -> (
      match stringify_js value with
      | Stringified (Some text) -> Ok text
      | Stringified None -> Ok (js_to_string value)
      | Stringify_threw e -> Error e)

(* v8_value_to_json: termination check first (re-entering V8
   during termination can replace it with a catchable
   exception); undefined is None before stringify (V8 would
   emit the non-JSON text "undefined"); the reserved
   serde_json private-key guard runs on the compact JSON
   text before serde parses it. *)
let reserved_json_keys =
  [ "{\"$serde_json::private::RawValue\":";
    ",\"$serde_json::private::RawValue\":";
    "{\"$serde_json::private::Number\":";
    ",\"$serde_json::private::Number\":" ]

let contains_substring haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let v8_value_to_json ~terminating value =
  if terminating then Error "JavaScript execution terminated"
  else if value = Js_undefined then Ok None
  else
    match stringify_js value with
    | Stringify_threw e -> Error e
    | Stringified None -> Ok None
    | Stringified (Some text) ->
        if List.exists (contains_substring text) reserved_json_keys then
          Error
            "failed to serialize JavaScript value: reserved JSON object key"
        else
          (match js_to_json value with
           | Ok json -> Ok json
           | Error e ->
               Error
                 (Printf.sprintf "failed to serialize JavaScript value: %s" e))

(* json_to_v8: serde compact text, then V8 JSON.parse; any
   failure is None (no error channel). *)
let json_to_v8_text json = Json.to_string json

(* value_to_error_text: an object with a string stack yields
   the stack; if exit was requested during the stack getter,
   the empty string (send_scope_result reports successful
   exit and preserves prior stores); otherwise ToString. *)
let value_to_error_text ~exit_requested value =
  match value with
  | Js_with_stack { stack; _ } ->
      if exit_requested then "" else stack
  | _ -> if exit_requested then "" else js_to_string value

(* throw_type_error: never replace uncatchable termination
   with a JS error; a failed message allocation throws
   nothing. *)
type throw_action = Throw_message of string | Throw_nothing

let throw_type_error ~terminating ~message_allocates message =
  if terminating || not message_allocates then Throw_nothing
  else Throw_message message

(* ============================================================ *)
(* 2b. output helper normalization (value.rs)                   *)
(* ============================================================ *)

let content_helper_expects = "content expects one MCP ContentBlock"
let image_helper_expects =
  "image expects a non-empty image URL string, an object with \
   image_url and optional detail, or a raw MCP image block"
let audio_helper_expects =
  "audio expects a non-empty audio URL string, an object with \
   audio_url, or a raw MCP audio block"
let remote_image_url_error =
  "Tool call failed: remote image URLs are not supported in tool \
   outputs. Pass a base64 data URI instead"
let invalid_image_url_error =
  "Tool call failed: invalid image output. Pass a base64 data URI instead"
let invalid_audio_url_error =
  "Tool call failed: invalid audio output. Pass a base64 data URI instead"
let encrypted_content_error = "content cannot emit encrypted MCP text"
let image_detail_error =
  "image detail must be one of: auto, low, high, original"
let image_detail_type_error = "image detail must be a string when provided"
let default_image_detail = "high"

type output_item =
  | Out_text of string
  | Out_image of { image_url : string; detail : string }
  | Out_audio of string

let scheme_of_url url =
  match String.index_opt url ':' with
  | None -> None
  | Some i -> Some (String.sub url 0 i)

let parse_image_detail = function
  | None -> Ok None
  | Some Js_null | Some Js_undefined -> Ok None
  | Some (Js_string s) -> Ok (Some s)
  | Some _ -> Error image_detail_type_error

let validate_image_detail detail =
  let lowered = String.lowercase_ascii detail in
  if List.mem lowered [ "auto"; "low"; "high"; "original" ] then
    Ok lowered
  else Error image_detail_error

(* MCP media block: type must match exactly, data must be a
   non-empty string, mime_type is folded into mimeType only
   when mimeType is absent, and an empty/non-string mimeType
   is removed (treated as absent). The data URI is then
   data:<mimeType or default>;base64,<data> per
   McpToolOutput::from_content_block. *)
let mcp_media_data_uri ~expected_type ~expects_message block =
  let get key = List.assoc_opt key block in
  match get "type" with
  | Some (Json.String t) when t = expected_type -> (
      match get "data" with
      | Some (Json.String data) when data <> "" ->
          let mime =
            match get "mimeType" with
            | Some (Json.String m) when m <> "" -> Some m
            | _ -> (
                match get "mime_type" with
                | Some (Json.String m) when m <> "" -> Some m
                | _ -> None)
          in
          let mime =
            match mime with
            | Some m -> m
            | None ->
                if expected_type = "image" then "image/png"
                else "audio/wav"
          in
          Ok (Printf.sprintf "data:%s;base64,%s" mime data)
      | _ ->
          Error
            (Printf.sprintf "%s expected MCP %s data" expected_type
               expected_type))
  | Some (Json.String t) ->
      Error
        (Printf.sprintf "%s only accepts MCP %s blocks, got \"%s\""
           expected_type expected_type t)
  | _ -> Error expects_message

let normalize_output_image ~detail_override value =
  let explicit = parse_image_detail detail_override in
  match explicit with
  | Error e -> Error e
  | Ok explicit -> (
      let parsed =
        match value with
        | Js_string url -> Ok (url, None, explicit)
        | Js_object fields -> (
            match List.assoc_opt "image_url" fields with
            | Some (Js_string url) -> (
                match parse_image_detail (List.assoc_opt "detail" fields) with
                | Ok detail ->
                    Ok
                      ( url,
                        None,
                        (match explicit with
                         | Some _ -> explicit
                         | None -> detail) )
                | Error e -> Error e)
            | Some Js_undefined | None -> (
                (* fall through to MCP block shape *)
                match js_to_json value with
                | Ok (Some (Json.Object block)) -> (
                    match
                      mcp_media_data_uri ~expected_type:"image"
                        ~expects_message:image_helper_expects block
                    with
                    | Ok uri -> Ok (uri, None, explicit)
                    | Error e -> Error e)
                | _ -> Error image_helper_expects)
            | Some _ -> Error image_helper_expects)
        | _ -> Error image_helper_expects
      in
      match parsed with
      | Error e -> Error e
      | Ok (image_url, mcp_detail, explicit) ->
          if image_url = "" then Error image_helper_expects
          else
            (match scheme_of_url image_url with
             | None -> Error invalid_image_url_error
             | Some scheme ->
                 let scheme = String.lowercase_ascii scheme in
                 if scheme = "http" || scheme = "https" then
                   Error remote_image_url_error
                 else if scheme <> "data" then
                   Error invalid_image_url_error
                 else
                   let detail =
                     match explicit with
                     | Some d -> validate_image_detail d
                     | None ->
                         Ok (Option.value mcp_detail ~default:default_image_detail)
                   in
                   (match detail with
                    | Ok detail -> Ok (Out_image { image_url; detail })
                    | Error e -> Error e)))

(* Audio: data: scheme only (no remote variant message);
   clips under 25 ms are replaced by the omission text. *)
let audio_omitted_text =
  "Audio output omitted because the clip is shorter than 25 ms; use a \
   longer clip."
let audio_min_duration_s = 0.025

let normalize_output_audio ~wav_duration_s value =
  let parsed =
    match value with
    | Js_string url -> Ok url
    | Js_object fields -> (
        match List.assoc_opt "audio_url" fields with
        | Some (Js_string url) -> Ok url
        | Some Js_undefined | None -> (
            match js_to_json value with
            | Ok (Some (Json.Object block)) ->
                mcp_media_data_uri ~expected_type:"audio"
                  ~expects_message:audio_helper_expects block
            | _ -> Error audio_helper_expects)
        | Some _ -> Error audio_helper_expects)
    | _ -> Error audio_helper_expects
  in
  match parsed with
  | Error e -> Error e
  | Ok audio_url ->
      if audio_url = "" then Error audio_helper_expects
      else
        (match scheme_of_url audio_url with
         | Some scheme when String.lowercase_ascii scheme = "data" ->
             (match wav_duration_s audio_url with
              | Some d when d < audio_min_duration_s ->
                  Ok (Out_text audio_omitted_text)
              | _ -> Ok (Out_audio audio_url))
         | _ -> Error invalid_audio_url_error)

(* content(): must convert to a JSON object that parses as
   an MCP content block; encrypted text is refused. *)
let normalize_output_content value =
  match v8_value_to_json ~terminating:false value with
  | Ok (Some (Json.Object block)) -> (
      match List.assoc_opt "type" block with
      | Some (Json.String "text") -> (
          match List.assoc_opt "text" block with
          | Some (Json.String text) -> Ok (Out_text text)
          | _ -> Error content_helper_expects)
      | Some (Json.String "image") -> (
          match
            mcp_media_data_uri ~expected_type:"image"
              ~expects_message:content_helper_expects block
          with
          | Ok uri ->
              Ok (Out_image { image_url = uri; detail = default_image_detail })
          | Error e -> Error e)
      | Some (Json.String "audio") -> (
          match
            mcp_media_data_uri ~expected_type:"audio"
              ~expects_message:content_helper_expects block
          with
          | Ok uri -> Ok (Out_audio uri)
          | Error e -> Error e)
      | Some (Json.String "encrypted_text") -> Error encrypted_content_error
      | _ -> Error content_helper_expects)
  | _ -> Error content_helper_expects

(* ============================================================ *)
(* 2c. promise / microtask / timer ordering                     *)
(* ============================================================ *)

(* The isolate runs a microtask checkpoint after each
   command (Codex_process_socket_host_body); promise reactions queue in
   settlement order, a reaction queued during the checkpoint
   runs in the same checkpoint, and timers fire only from
   the command loop, never inside a checkpoint. *)
type task_kind = Microtask of string | Timer_task of string

type task_queue = task_kind list

let enqueue_microtask queue name = queue @ [ Microtask name ]

let run_microtask_checkpoint queue =
  let rec go ran = function
    | [] -> (List.rev ran, [])
    | Microtask name :: rest -> go (name :: ran) rest
    | Timer_task _ :: _ as remaining -> (List.rev ran, remaining)
  in
  go [] queue

type promise_state =
  | Promise_pending
  | Promise_fulfilled of js_value
  | Promise_rejected of string

(* Settling an already-settled promise is a no-op; reactions
   attached after settlement queue immediately. *)
let settle_promise state outcome =
  match state with
  | Promise_pending -> (outcome, true)
  | settled -> (settled, false)

let reaction_queues_immediately = function
  | Promise_pending -> false
  | Promise_fulfilled _ | Promise_rejected _ -> true

(* Timer heap order: earliest deadline, ties by insertion
   sequence; delay normalization is Codex_code_mode_v8. *)
type timer_entry = { id : int; deadline_ms : int; sequence : int }

let timer_order a b =
  match compare a.deadline_ms b.deadline_ms with
  | 0 -> compare a.sequence b.sequence
  | c -> c

let sort_timers timers = List.sort timer_order timers

let reused_v8_deleted_globals = V8.deleted_globals
