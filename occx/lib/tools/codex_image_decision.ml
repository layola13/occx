(* Image decode/resize decision semantics (tools side).
   Upstream: utils/image/src/lib.rs (PromptImageMode,
   HIGH_DETAIL/ORIGINAL_DETAIL limits, resize_for_prompt,
   prompt_image_output_dimensions_for_limits patch math,
   can_preserve_source_bytes, encode_image format/quality,
   data-url parsing, header dimensions, cache),
   utils/image/src/sanitizer.rs (format gate, pixel cap,
   output format/quality), utils/image/src/error.rs.
   Pixel decode/resize/encode is host injection; every
   decision — format sniffing from headers, dimension math,
   preserve-vs-reencode, error classification — is
   transcribed here.
   ococ reuse: ococ lib/image_resize.ml is opencode-shaped;
   the codex patch-budget math has no ococ counterpart. *)

let image_header_bytes = 96 * 1024
let prompt_image_patch_size = 32
let max_dimension = 2048
let max_prompt_image_input_bytes = 1024 * 1024 * 1024
let max_sanitized_image_bytes = 79 * 1024 * 1024
let max_image_cache_bytes = 64 * 1024 * 1024
let max_decoded_pixels = 10_240_000

type resize_limits = { max_dimension : int; max_patches : int }

type prompt_image_mode =
  | Resize_to_fit
  | Original
  | Resize_with_limits of resize_limits

let high_detail_limits = { max_dimension = 2048; max_patches = 2_500 }
let original_detail_limits = { max_dimension = 6000; max_patches = 10_000 }
let high_detail_mode = Resize_with_limits high_detail_limits
let original_detail_mode = Resize_with_limits original_detail_limits

type prompt_image_decoder = Legacy_decoder | Sanitizer_decoder

(* ---- dimension math (verbatim) ---- *)

let div_ceil a b = (a + b - 1) / b

let dimensions_fit width height limits =
  let patches_wide = div_ceil width prompt_image_patch_size in
  let patches_high = div_ceil height prompt_image_patch_size in
  width <= limits.max_dimension
  && height <= limits.max_dimension
  && patches_wide * patches_high <= limits.max_patches

let output_dimensions_for_limits width height limits =
  let width = max width 1 in
  let height = max height 1 in
  if dimensions_fit width height limits then (width, height)
  else
    let max_dimension_scale =
      min
        (float_of_int limits.max_dimension
        /. float_of_int (max width height))
        1.0
    in
    let width =
      max (int_of_float (Float.round (float_of_int width *. max_dimension_scale))) 1
    in
    let height =
      max (int_of_float (Float.round (float_of_int height *. max_dimension_scale))) 1
    in
    if dimensions_fit width height limits then (width, height)
    else
      let width_f = float_of_int width in
      let height_f = float_of_int height in
      let patch = float_of_int prompt_image_patch_size in
      let scale =
        sqrt
          (patch *. patch *. float_of_int limits.max_patches
          /. width_f /. height_f)
      in
      let scaled_wide = width_f *. scale /. patch in
      let scaled_high = height_f *. scale /. patch in
      let scale =
        scale
        *. min
             (Float.floor scaled_wide /. scaled_wide)
             (Float.floor scaled_high /. scaled_high)
      in
      ( max (int_of_float (Float.floor (width_f *. scale))) 1,
        max (int_of_float (Float.floor (height_f *. scale))) 1 )

(* resize_for_prompt decision: None means keep source pixels. *)
let resize_decision mode width height =
  match mode with
  | Resize_to_fit when width > max_dimension || height > max_dimension ->
      let scale =
        float_of_int max_dimension /. float_of_int (max width height)
      in
      Some
        ( max (int_of_float (Float.round (float_of_int width *. scale))) 1,
          max (int_of_float (Float.round (float_of_int height *. scale))) 1 )
  | Resize_with_limits limits ->
      let target = output_dimensions_for_limits width height limits in
      if target = (width, height) then None else Some target
  | Resize_to_fit | Original -> None

(* ---- formats ---- *)

type image_format = Png | Jpeg | Gif | Webp | Bmp | Other_format of string

let format_to_mime = function
  | Png -> "image/png"
  | Jpeg -> "image/jpeg"
  | Gif -> "image/gif"
  | Webp -> "image/webp"
  | Bmp -> "image/bmp"
  | Other_format mime -> mime

(* Header sniffing (guess_format equivalent for the formats
   the pipeline accepts). *)
let guess_format bytes =
  let starts prefix =
    String.length bytes >= String.length prefix
    && String.sub bytes 0 (String.length prefix) = prefix
  in
  if starts "\x89PNG\r\n\x1a\n" then Some Png
  else if starts "\xff\xd8\xff" then Some Jpeg
  else if starts "GIF87a" || starts "GIF89a" then Some Gif
  else if
    String.length bytes >= 12
    && String.sub bytes 0 4 = "RIFF"
    && String.sub bytes 8 4 = "WEBP"
  then Some Webp
  else if starts "BM" then Some Bmp
  else None

(* Header dimensions without pixel decode: PNG IHDR, GIF
   logical screen, WebP VP8X/VP8L/VP8, JPEG SOF scan. *)
let be32 s i =
  (Char.code s.[i] lsl 24)
  lor (Char.code s.[i + 1] lsl 16)
  lor (Char.code s.[i + 2] lsl 8)
  lor Char.code s.[i + 3]

let le16 s i = Char.code s.[i] lor (Char.code s.[i + 1] lsl 8)

let header_dimensions bytes =
  let header =
    if String.length bytes > image_header_bytes then
      String.sub bytes 0 image_header_bytes
    else bytes
  in
  match guess_format header with
  | Some Png when String.length header >= 24 ->
      Some (be32 header 16, be32 header 20)
  | Some Gif when String.length header >= 10 ->
      Some (le16 header 6, le16 header 8)
  | Some Webp when String.length header >= 30 ->
      if String.sub header 12 4 = "VP8X" then
        let w =
          Char.code header.[24]
          lor (Char.code header.[25] lsl 8)
          lor (Char.code header.[26] lsl 16)
        in
        let h =
          Char.code header.[27]
          lor (Char.code header.[28] lsl 8)
          lor (Char.code header.[29] lsl 16)
        in
        Some (w + 1, h + 1)
      else None
  | Some Jpeg ->
      let len = String.length header in
      let rec scan i =
        if i + 9 >= len then None
        else if header.[i] <> '\xff' then scan (i + 1)
        else
          let marker = Char.code header.[i + 1] in
          if marker = 0xc0 || marker = 0xc1 || marker = 0xc2 then
            let h =
              (Char.code header.[i + 5] lsl 8) lor Char.code header.[i + 6]
            in
            let w =
              (Char.code header.[i + 7] lsl 8) lor Char.code header.[i + 8]
            in
            Some (w, h)
          else if marker = 0xd8 || marker = 0x01
                  || (marker >= 0xd0 && marker <= 0xd7)
          then scan (i + 2)
          else
            let segment_len =
              (Char.code header.[i + 2] lsl 8)
              lor Char.code header.[i + 3]
            in
            scan (i + 2 + segment_len)
      in
      scan 0
  | _ -> None

(* Orientation: quarter turns swap display dimensions. *)
type orientation =
  | No_rotation
  | Rotate90
  | Rotate180
  | Rotate270
  | Flip_horizontal
  | Rotate90_flip_h
  | Rotate270_flip_h

let display_dimensions orientation (width, height) =
  match orientation with
  | Rotate90 | Rotate270 | Rotate90_flip_h | Rotate270_flip_h ->
      (height, width)
  | No_rotation | Rotate180 | Flip_horizontal -> (width, height)

(* ---- preserve / encode decisions ---- *)

(* can_preserve_source_bytes (utils/image/src/lib.rs): preserve
   byte-for-byte only for formats safely passed through; public
   API docs call out non-animated GIF support only, so Gif is
   NOT preserved (round 10 fix: earlier transcription wrongly
   included Gif; a Gif source re-encodes to Png). *)
let can_preserve_source_bytes = function
  | Png | Jpeg | Webp -> true
  | Gif | Bmp | Other_format _ -> false

(* encode_image target: jpeg stays jpeg, webp stays webp,
   everything else png. JPEG quality 85 legacy / 90 sanitizer;
   WebP lossless; PNG fast+adaptive in the sanitizer. *)
let encode_target_format = function
  | Jpeg -> Jpeg
  | Webp -> Webp
  | _ -> Png

let jpeg_quality = function Legacy_decoder -> 85 | Sanitizer_decoder -> 90

type prepare_decision =
  | Preserve_source_bytes of image_format
  | Reencode of { format : image_format; resize : (int * int) option }
  | Reject of string

let prepare_decision ~decoder ~mode ~format ~width ~height ~byte_len =
  match decoder with
  | Sanitizer_decoder ->
      if byte_len > max_sanitized_image_bytes then
        Reject
          (Printf.sprintf "image input is too large (%d bytes; max %d bytes)"
             byte_len max_sanitized_image_bytes)
      else if width * height > max_decoded_pixels then
        Reject
          (Printf.sprintf "image has too many decoded pixels (%d; max %d)"
             (width * height) max_decoded_pixels)
      else
        (match format with
         | Png | Gif ->
             Reencode
               { format = Png;
                 resize = resize_decision mode width height }
         | Jpeg | Webp ->
             Reencode
               { format = Jpeg;
                 resize = resize_decision mode width height }
         | Bmp | Other_format _ ->
             Reject
               (Printf.sprintf "unsupported image `%s`"
                  (format_to_mime format)))
  | Legacy_decoder ->
      let resize = resize_decision mode width height in
      if can_preserve_source_bytes format && resize = None then
        Preserve_source_bytes format
      else
        Reencode
          { format =
              (if can_preserve_source_bytes format then format
               else encode_target_format format);
            resize }

(* WebP alpha is dropped before JPEG output in the sanitizer;
   EXIF orientation is read only for JPEG; ICC conversion only
   for 8-bit RGB/RGBA. *)
let sanitizer_drops_alpha = function Webp -> true | _ -> false
let reads_exif_orientation = function Jpeg -> true | _ -> false

let icc_conversion_applies ~bits_per_channel ~channels =
  bits_per_channel = 8 && (channels = 3 || channels = 4)

(* ---- errors (error.rs wording) ---- *)

type image_error =
  | Read_error of { path : string; source : string }
  | Decode_error of { path : string; source : string }
  | Encode_error of { format : image_format; source : string }
  | Unsupported_format of string
  | Invalid_data_url of string
  | Too_many_pixels of { pixels : int; max : int }
  | Too_large of { representation : string; size : int; max : int }

let image_error_message = function
  | Read_error { path; source } ->
      Printf.sprintf "failed to read image at %s: %s" path source
  | Decode_error { path; source } ->
      Printf.sprintf "failed to decode image at %s: %s" path source
  | Encode_error { format; source } ->
      Printf.sprintf "failed to encode image as %s: %s"
        (format_to_mime format) source
  | Unsupported_format mime ->
      Printf.sprintf "unsupported image `%s`" mime
  | Invalid_data_url reason ->
      Printf.sprintf "invalid image data URL: %s" reason
  | Too_many_pixels { pixels; max } ->
      Printf.sprintf "image has too many decoded pixels (%d; max %d)"
        pixels max
  | Too_large { representation; size; max } ->
      Printf.sprintf "image %s is too large (%d bytes; max %d bytes)"
        representation size max

(* decode_error classification: genuine decoding failures stay
   Decode, everything else is UnsupportedImageFormat with the
   guessed mime (or unknown). is_invalid_image only for the
   former. *)
let classify_decode_error ~path ~is_decoding_error ~source ~guessed_mime =
  if is_decoding_error then Decode_error { path; source }
  else
    Unsupported_format
      (match guessed_mime with Some mime -> mime | None -> "unknown")

let is_invalid_image = function Decode_error _ -> true | _ -> false

(* ---- data URLs ---- *)

let parse_base64_data_url url =
  let lower = String.lowercase_ascii url in
  if String.length url < 5 || String.sub lower 0 5 <> "data:" then
    Error "missing data: prefix"
  else
    let rest = String.sub url 5 (String.length url - 5) in
    match String.index_opt rest ',' with
    | None -> Error "missing comma separator"
    | Some comma ->
        let metadata = String.sub rest 0 comma in
        let payload =
          String.sub rest (comma + 1) (String.length rest - comma - 1)
        in
        let parts = String.split_on_char ';' metadata in
        if
          List.exists
            (fun part -> String.lowercase_ascii part = "base64")
            parts
        then Ok (metadata, payload)
        else Error "only base64 data URLs are supported"

let parse_base64_image_data_url url =
  match parse_base64_data_url url with
  | Error _ -> None
  | Ok (metadata, payload) ->
      if
        String.length metadata >= 6
        && String.lowercase_ascii (String.sub metadata 0 6) = "image/"
      then Some payload
      else None

(* decode_data_url byte caps per decoder. *)
let data_url_byte_caps = function
  | Legacy_decoder ->
      (max_prompt_image_input_bytes, max_prompt_image_input_bytes)
  | Sanitizer_decoder ->
      (* upstream: MAX_SANITIZED_IMAGE_BYTES.div_ceil(3) * 4 *)
      (((max_sanitized_image_bytes + 2) / 3) * 4, max_sanitized_image_bytes)

let check_data_url_sizes decoder ~encoded_len ~decoded_len =
  let max_encoded, max_decoded = data_url_byte_caps decoder in
  if encoded_len > max_encoded then
    Error
      (Too_large
         { representation = "base64 payload"; size = encoded_len; max = max_encoded })
  else if decoded_len > max_decoded then
    Error
      (Too_large
         { representation = "decoded input"; size = decoded_len; max = max_decoded })
  else Ok ()

(* ---- cache ---- *)

(* BlockingLruCache bounded by total bytes; source entries
   cost their encoded length, encoded entries their capacity.
   Eviction is LRU until within budget. *)
type cache = {
  mutable entries : (string * int) list;
  mutable total_bytes : int;
}

let create_cache () = { entries = []; total_bytes = 0 }

let cache_insert cache key cost =
  (match List.assoc_opt key cache.entries with
   | Some old -> cache.total_bytes <- cache.total_bytes - old
   | None -> ());
  cache.entries <-
    List.filter (fun (k, _) -> k <> key) cache.entries @ [ (key, cost) ];
  cache.total_bytes <- cache.total_bytes + cost;
  let rec evict () =
    if cache.total_bytes > max_image_cache_bytes then
      match cache.entries with
      | (oldest_key, oldest_cost) :: rest ->
          cache.entries <- rest;
          cache.total_bytes <- cache.total_bytes - oldest_cost;
          ignore oldest_key;
          evict ()
      | [] -> ()
  in
  evict ()

let cache_lookup cache key =
  match List.assoc_opt key cache.entries with
  | None -> None
  | Some cost ->
      cache.entries <-
        List.filter (fun (k, _) -> k <> key) cache.entries
        @ [ (key, cost) ];
      Some cost
