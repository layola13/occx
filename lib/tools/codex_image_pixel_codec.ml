(* Image pixel decode/resize/encode codec semantics (tools
   side, round 9). Decision logic, header parsing and dimension
   math stay in codex_image_decision.ml; this module is the
   codec surface behind it.
   Upstream: utils/image/src/lib.rs (load_for_prompt: guessed
   format, DynamicImage::from_decoder, preserve-source-bytes,
   resize_for_prompt Triangle filter, encode_image PNG/JPEG q85/
   WebP-lossless with ICC+EXIF metadata application,
   format_to_mime), utils/image/src/sanitizer.rs (input/output
   byte caps, format gate PNG/GIF->PNG and JPEG/WebP->JPEG,
   decoded-pixel cap checked from decoder dimensions before
   decode, catch_unwind malformed-data mapping, EXIF orientation
   for JPEG only, WebP alpha dropped via into_rgb8, resize,
   moxcms ICC->sRGB conversion for Rgb8/Rgba8 only, PNG
   CompressionType::Fast + FilterType::Adaptive, JPEG quality
   90), utils/image/src/error.rs.
   No pixel is decoded here: the pipeline stages, per-format
   codec parameters and error classification are transcribed so
   a host codec (image crate equivalent) can be wired 1:1.
   ococ reuse: ococ lib/image_resize.ml is opencode-shaped and
   not reused; codex patch-budget/codec choices have no ococ
   counterpart. *)

module Decision = Codex_image_decision

type image_format = Decision.image_format

(* ---------- codec parameters ---------- *)

type resize_filter = Filter_triangle

let resize_filter = Filter_triangle

type png_compression = Png_fast | Png_default
type png_filter = Png_filter_adaptive | Png_filter_default

type encoder_params =
  | Encode_png of { compression : png_compression; filter : png_filter;
                    rgba8 : bool }
  | Encode_jpeg of { quality : int }
  | Encode_webp_lossless of { rgba8 : bool }

(* Legacy encode_image: PNG and WebP encode from an RGBA8
   buffer; JPEG encodes the image as-is at quality 85; WebP is
   lossless. Any other preferred format becomes PNG. *)
let legacy_encoder_params = function
  | Decision.Jpeg -> Encode_jpeg { quality = 85 }
  | Decision.Webp -> Encode_webp_lossless { rgba8 = true }
  | Decision.Png | Decision.Gif | Decision.Bmp | Decision.Other_format _ ->
      Encode_png
        { compression = Png_default; filter = Png_filter_default; rgba8 = true }

(* Sanitizer encode: PNG fast+adaptive, JPEG quality 90; the
   sanitizer never emits WebP or GIF. *)
let sanitizer_encoder_params = function
  | Decision.Png | Decision.Gif ->
      Encode_png
        { compression = Png_fast; filter = Png_filter_adaptive; rgba8 = false }
  | Decision.Jpeg | Decision.Webp -> Encode_jpeg { quality = 90 }
  | Decision.Bmp | Decision.Other_format _ ->
      Encode_png
        { compression = Png_fast; filter = Png_filter_adaptive; rgba8 = false }

let sanitizer_output_format = function
  | Decision.Png | Decision.Gif -> Ok Decision.Png
  | Decision.Jpeg | Decision.Webp -> Ok Decision.Jpeg
  | Decision.Bmp -> Error "image/bmp"
  | Decision.Other_format mime -> Error mime

(* ---------- color types ---------- *)

type color_type =
  | Color_l8
  | Color_la8
  | Color_rgb8
  | Color_rgba8
  | Color_l16
  | Color_la16
  | Color_rgb16
  | Color_rgba16
  | Color_rgb32f
  | Color_rgba32f

let color_channels = function
  | Color_l8 | Color_l16 -> 1
  | Color_la8 | Color_la16 -> 2
  | Color_rgb8 | Color_rgb16 | Color_rgb32f -> 3
  | Color_rgba8 | Color_rgba16 | Color_rgba32f -> 4

let color_bytes_per_channel = function
  | Color_l8 | Color_la8 | Color_rgb8 | Color_rgba8 -> 1
  | Color_l16 | Color_la16 | Color_rgb16 | Color_rgba16 -> 2
  | Color_rgb32f | Color_rgba32f -> 4

let decoded_buffer_bytes ~width ~height color =
  width * height * color_channels color * color_bytes_per_channel color

let color_has_alpha = function
  | Color_la8 | Color_rgba8 | Color_la16 | Color_rgba16 | Color_rgba32f ->
      true
  | Color_l8 | Color_rgb8 | Color_l16 | Color_rgb16 | Color_rgb32f -> false

(* ICC conversion (moxcms) applies only to 8-bit RGB/RGBA
   layouts; every other color type passes through unconverted,
   and any ICC parse/transform failure keeps the original. *)
type icc_layout = Icc_rgb | Icc_rgba

let icc_layout_of_color = function
  | Color_rgb8 -> Some Icc_rgb
  | Color_rgba8 -> Some Icc_rgba
  | _ -> None

let icc_conversion_decision ~has_icc_profile ~color ~parse_ok
    ~transform_ok =
  match (has_icc_profile, icc_layout_of_color color) with
  | true, Some _ when parse_ok && transform_ok -> `Convert_to_srgb
  | _ -> `Keep_original

(* ---------- sanitizer pipeline ---------- *)

type sanitize_stage =
  | Stage_check_input_bytes
  | Stage_guess_format
  | Stage_format_gate
  | Stage_check_decoded_pixels
  | Stage_read_icc_and_orientation
  | Stage_decode_pixels
  | Stage_apply_orientation
  | Stage_drop_webp_alpha
  | Stage_resize_for_prompt
  | Stage_convert_icc_to_srgb
  | Stage_encode
  | Stage_check_output_bytes

let sanitize_stage_order =
  [
    Stage_check_input_bytes;
    Stage_guess_format;
    Stage_format_gate;
    Stage_check_decoded_pixels;
    Stage_read_icc_and_orientation;
    Stage_decode_pixels;
    Stage_apply_orientation;
    Stage_drop_webp_alpha;
    Stage_resize_for_prompt;
    Stage_convert_icc_to_srgb;
    Stage_encode;
    Stage_check_output_bytes;
  ]

(* The decoded-pixel cap is checked from decoder dimensions
   before any pixel decode, so a decompression bomb is rejected
   on header data alone. *)
let check_decoded_pixels ~width ~height =
  let pixels = width * height in
  if pixels > Decision.max_decoded_pixels then
    Error
      (Printf.sprintf "image has %d pixels, exceeding the maximum of %d"
         pixels Decision.max_decoded_pixels)
  else Ok pixels

let check_sanitized_bytes ~representation ~size =
  if size > Decision.max_sanitized_image_bytes then
    Error
      (Printf.sprintf "%s image is %d bytes, exceeding the maximum of %d"
         representation size Decision.max_sanitized_image_bytes)
  else Ok ()

(* A decoder panic on malformed data is caught and mapped to the
   fixed decode error instead of unwinding into the caller. *)
let malformed_data_message = "image decoder rejected malformed data"

type decode_outcome =
  | Decode_ok
  | Decode_error of string
  | Decode_panicked

let decode_outcome_to_result = function
  | Decode_ok -> Ok ()
  | Decode_error message -> Error message
  | Decode_panicked -> Error malformed_data_message

(* EXIF orientation is read for JPEG only; other formats keep
   their stored orientation. *)
let reads_orientation = function Decision.Jpeg -> true | _ -> false

(* WebP is converted to RGB8 (alpha dropped) before resize and
   JPEG encode; PNG/GIF keep alpha through the PNG encode. *)
let drops_alpha_before_encode = function
  | Decision.Webp -> true
  | _ -> false

type encoded_image = {
  mime : string;
  source_width : int;
  source_height : int;
  width : int;
  height : int;
  sanitized_color : color_type option;
}

(* source_width/height are the post-orientation dimensions;
   width/height are the final encoded dimensions. Only the
   sanitizer claims a sanitized color. *)
let make_encoded_image ~output_format ~source_width ~source_height ~width
    ~height ~sanitized_color =
  {
    mime = Decision.format_to_mime output_format;
    source_width;
    source_height;
    width;
    height;
    sanitized_color;
  }

(* ---------- legacy load pipeline ---------- *)

type legacy_stage =
  | Legacy_guess_format
  | Legacy_decode
  | Legacy_preserve_source_bytes
  | Legacy_resize
  | Legacy_apply_metadata
  | Legacy_encode

(* load_for_prompt: when no resize is needed and the format can
   preserve source bytes (PNG/JPEG/WebP), the original bytes are
   returned unchanged; otherwise the (possibly resized) image is
   re-encoded with ICC/EXIF metadata applied to the encoder.
   Metadata application failure is an encode error. *)
let legacy_pipeline ~format ~resize_needed =
  if (not resize_needed) && Decision.can_preserve_source_bytes format then
    [ Legacy_guess_format; Legacy_decode; Legacy_preserve_source_bytes ]
  else
    [ Legacy_guess_format; Legacy_decode ]
    @ (if resize_needed then [ Legacy_resize ] else [])
    @ [ Legacy_apply_metadata; Legacy_encode ]

type metadata_application =
  | Metadata_none
  | Metadata_icc
  | Metadata_exif
  | Metadata_icc_and_exif

let metadata_application ~has_icc ~has_exif =
  match (has_icc, has_exif) with
  | true, true -> Metadata_icc_and_exif
  | true, false -> Metadata_icc
  | false, true -> Metadata_exif
  | false, false -> Metadata_none

(* Resize uses resize (aspect-preserving, ResizeToFit) vs
   resize_exact (patch-budget limits), both Triangle. *)
type resize_operation =
  | Resize_aspect_fit of { max_dimension : int }
  | Resize_exact of { width : int; height : int }
  | Resize_none

let resize_operation mode ~width ~height =
  match Decision.resize_decision mode width height with
  | None -> Resize_none
  | Some (target_width, target_height) -> (
      match mode with
      | Decision.Resize_to_fit ->
          Resize_aspect_fit { max_dimension = Decision.max_dimension }
      | Decision.Original | Decision.Resize_with_limits _ ->
          Resize_exact { width = target_width; height = target_height })
