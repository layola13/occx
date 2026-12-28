(* Prompt image loading, executable core (T2 protocol,
   differential fix round 8; finding #241 local image
   content items, density 43, and #157 image dimensions).

   Upstream: utils/image/src/lib.rs load_for_prompt_bytes
   (legacy decoder): guess_format, decode, resize to fit
   MAX_DIMENSION 2048 with the Triangle filter when the
   mode is ResizeToFit, preserve source bytes byte-for-byte
   for PNG/JPEG/WebP when no resize is needed, otherwise
   re-encode (JPEG q85, WebP lossless, everything else
   PNG RGBA8) with ICC/EXIF metadata applied; errors from
   utils/image/src/error.rs (decode_error maps non-decoding
   failures to UnsupportedImageFormat with the mime guessed
   from the path extension).

   This module executes every stage that does not need a
   pixel codec: format guessing from magic bytes, header
   dimension reads (PNG IHDR, JPEG SOF scan, GIF logical
   screen, WebP VP8/VP8L/VP8X, BMP DIB), structural
   validation of the preserved formats (PNG chunk walk,
   JPEG marker walk to SOS + EOI, WebP RIFF chunk walk),
   the preserve-source-bytes path (byte-identical data
   URL), data-URL parsing/decoding with the upstream byte
   caps, encoded_dimensions with EXIF orientation swap,
   and the upstream error shapes/wording.

   The pixel stages (full decode validation, Triangle
   resize, PNG/JPEG/WebP re-encode) remain modelled: when
   a resize or re-encode is required the loader returns
   the decode-error shape instead of fabricating pixels,
   so callers surface the upstream error placeholder
   rather than a silently wrong image. ococ reuse:
   lib/image_resize.ml is opencode-shaped (ffmpeg child,
   opencode limits/errors) and is not reused; the
   subprocess-engine pattern was considered and rejected
   because upstream bundles the image crate and host
   ffmpeg presence is not part of the codex contract. *)

module Projection = Codex_response_item_content_projection

let max_dimension = 2048
let prompt_image_patch_size = 32
let max_prompt_image_input_bytes = 1024 * 1024 * 1024
let image_header_bytes = 96 * 1024

type image_format =
  | Format_png
  | Format_jpeg
  | Format_gif
  | Format_webp
  | Format_bmp
  | Format_tiff
  | Format_ico
  | Format_avif
  | Format_unknown

let format_name = function
  | Format_png -> "Png"
  | Format_jpeg -> "Jpeg"
  | Format_gif -> "Gif"
  | Format_webp -> "WebP"
  | Format_bmp -> "Bmp"
  | Format_tiff -> "Tiff"
  | Format_ico -> "Ico"
  | Format_avif -> "Avif"
  | Format_unknown -> "Unknown"

(* format_to_mime (utils/image lib.rs): only JPEG/GIF/WebP
   keep their mime, everything else reports image/png. *)
let format_to_mime = function
  | Format_jpeg -> "image/jpeg"
  | Format_gif -> "image/gif"
  | Format_webp -> "image/webp"
  | _ -> "image/png"

(* can_preserve_source_bytes: PNG/JPEG/WebP only (GIF is
   excluded because only non-animated GIF is supported). *)
let can_preserve_source_bytes = function
  | Format_png | Format_jpeg | Format_webp -> true
  | _ -> false

(* ---------- byte helpers ---------- *)

let byte s i = if i < String.length s then Char.code s.[i] else -1

let starts_with s prefix =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let u16le s i = byte s i lor (byte s (i + 1) lsl 8)
let u16be s i = (byte s i lsl 8) lor byte s (i + 1)

let u32le s i =
  byte s i lor (byte s (i + 1) lsl 8) lor (byte s (i + 2) lsl 16)
  lor (byte s (i + 3) lsl 24)

let u32be s i =
  (byte s i lsl 24) lor (byte s (i + 1) lsl 16)
  lor (byte s (i + 2) lsl 8) lor byte s (i + 3)

(* image::guess_format magic table (the formats the image
   crate guesses from bytes). *)
let guess_format bytes =
  if starts_with bytes "\x89PNG\r\n\x1a\n" then Format_png
  else if starts_with bytes "\xff\xd8\xff" then Format_jpeg
  else if starts_with bytes "GIF87a" || starts_with bytes "GIF89a"
  then Format_gif
  else if
    String.length bytes >= 12
    && String.sub bytes 0 4 = "RIFF"
    && String.sub bytes 8 4 = "WEBP"
  then Format_webp
  else if starts_with bytes "BM" then Format_bmp
  else if
    starts_with bytes "II\x2a\x00" || starts_with bytes "MM\x00\x2a"
  then Format_tiff
  else if starts_with bytes "\x00\x00\x01\x00" then Format_ico
  else if
    String.length bytes >= 12
    && String.sub bytes 4 4 = "ftyp"
    && (String.sub bytes 8 4 = "avif" || String.sub bytes 8 4 = "avis")
  then Format_avif
  else Format_unknown

(* mime_guess::from_path essence for the image extensions
   the unsupported-format error can name; anything else is
   "unknown" exactly as decode_error falls back. *)
let mime_from_path path =
  let lower = String.lowercase_ascii path in
  let has_ext ext =
    let ll = String.length lower and le = String.length ext in
    ll > le && String.sub lower (ll - le) le = ext
  in
  if has_ext ".png" then "image/png"
  else if has_ext ".jpg" || has_ext ".jpeg" then "image/jpeg"
  else if has_ext ".gif" then "image/gif"
  else if has_ext ".webp" then "image/webp"
  else if has_ext ".bmp" then "image/bmp"
  else if has_ext ".tif" || has_ext ".tiff" then "image/tiff"
  else if has_ext ".ico" then "image/x-icon"
  else if has_ext ".avif" then "image/avif"
  else if has_ext ".svg" then "image/svg+xml"
  else if has_ext ".heic" then "image/heic"
  else if has_ext ".heif" then "image/heif"
  else "unknown"

(* ---------- header dimensions ---------- *)

let png_dimensions bytes =
  if
    String.length bytes >= 24
    && String.sub bytes 12 4 = "IHDR"
  then
    let w = u32be bytes 16 and h = u32be bytes 20 in
    if w > 0 && h > 0 then Some (w, h) else None
  else None

(* JPEG marker walk: SOI, then segments until a start-of-
   frame (SOF0/1/2/3/5/6/7/9/10/11/13/14/15) carries the
   dimensions; SOS/EOI before any SOF is a decode failure. *)
let jpeg_sof_dimensions bytes =
  let len = String.length bytes in
  let is_sof m =
    match m with
    | 0xc0 | 0xc1 | 0xc2 | 0xc3 | 0xc5 | 0xc6 | 0xc7 | 0xc9 | 0xca
    | 0xcb | 0xcd | 0xce | 0xcf ->
        true
    | _ -> false
  in
  let rec walk i =
    if i + 4 > len || byte bytes i <> 0xff then None
    else
      let marker = byte bytes (i + 1) in
      if marker = 0xd8 || marker = 0x01 || (marker >= 0xd0 && marker <= 0xd7)
      then walk (i + 2)
      else if marker = 0xda || marker = 0xd9 || marker = 0x00 then None
      else
        let seg_len = u16be bytes (i + 2) in
        if seg_len < 2 || i + 2 + seg_len > len then None
        else if is_sof marker then
          if seg_len >= 7 then
            let h = u16be bytes (i + 5) and w = u16be bytes (i + 7) in
            if w > 0 && h > 0 then Some (w, h) else None
          else None
        else walk (i + 2 + seg_len)
  in
  if starts_with bytes "\xff\xd8" then walk 2 else None

let gif_dimensions bytes =
  if String.length bytes >= 10 then
    let w = u16le bytes 6 and h = u16le bytes 8 in
    if w > 0 && h > 0 then Some (w, h) else None
  else None

let webp_dimensions bytes =
  let len = String.length bytes in
  if len < 21 then None
  else
    let chunk = String.sub bytes 12 4 in
    if chunk = "VP8X" && len >= 30 then
      let w =
        1 + (byte bytes 24 lor (byte bytes 25 lsl 8)
             lor (byte bytes 26 lsl 16))
      in
      let h =
        1 + (byte bytes 27 lor (byte bytes 28 lsl 8)
             lor (byte bytes 29 lsl 16))
      in
      Some (w, h)
    else if chunk = "VP8 " && len >= 30 then
      (* frame tag 3 bytes, magic 9d 01 2a, then 14-bit
         dimensions with 2-bit scale *)
      if
        byte bytes 23 = 0x9d && byte bytes 24 = 0x01
        && byte bytes 25 = 0x2a
      then
        let w = u16le bytes 26 land 0x3fff in
        let h = u16le bytes 28 land 0x3fff in
        if w > 0 && h > 0 then Some (w, h) else None
      else None
    else if chunk = "VP8L" && len >= 25 then
      if byte bytes 20 = 0x2f then
        let bits = u32le bytes 21 in
        let w = 1 + (bits land 0x3fff) in
        let h = 1 + ((bits lsr 14) land 0x3fff) in
        Some (w, h)
      else None
    else None

let bmp_dimensions bytes =
  if String.length bytes >= 26 then
    let dib = u32le bytes 14 in
    if dib >= 40 then
      let w = u32le bytes 18 in
      let h = u32le bytes 22 in
      let h = if h > 0x7fffffff then 0x100000000 - h else h in
      if w > 0 && h > 0 then Some (w, h) else None
    else if dib = 12 then
      let w = u16le bytes 18 and h = u16le bytes 20 in
      if w > 0 && h > 0 then Some (w, h) else None
    else None
  else None

let header_dimensions format bytes =
  match format with
  | Format_png -> png_dimensions bytes
  | Format_jpeg -> jpeg_sof_dimensions bytes
  | Format_gif -> gif_dimensions bytes
  | Format_webp -> webp_dimensions bytes
  | Format_bmp -> bmp_dimensions bytes
  | Format_tiff | Format_ico | Format_avif | Format_unknown -> None

(* ---------- structural validation (preserved formats) ---------- *)

(* PNG: chunk walk from IHDR to IEND, lengths in bounds,
   at least one IDAT. CRCs are not recomputed (the image
   crate validates them during decode; a bad CRC is the
   modelled residual). *)
let png_structurally_valid bytes =
  let len = String.length bytes in
  let rec walk i saw_idat =
    if i + 8 > len then false
    else
      let size = u32be bytes i in
      let kind = String.sub bytes (i + 4) 4 in
      if size < 0 || i + 12 + size > len then false
      else if kind = "IEND" then saw_idat
      else walk (i + 12 + size) (saw_idat || kind = "IDAT")
  in
  starts_with bytes "\x89PNG\r\n\x1a\n" && walk 8 false

(* JPEG: marker walk reaches SOS and the file ends with
   EOI (trailing bytes after EOI are tolerated upstream). *)
let jpeg_structurally_valid bytes =
  let len = String.length bytes in
  let rec walk i =
    if i + 4 > len || byte bytes i <> 0xff then false
    else
      let marker = byte bytes (i + 1) in
      if marker = 0xda then
        (* scan data: search for EOI *)
        let rec scan j =
          if j + 1 >= len then false
          else if byte bytes j = 0xff && byte bytes (j + 1) = 0xd9
          then true
          else scan (j + 1)
        in
        scan (i + 2)
      else if
        marker = 0xd8 || marker = 0x01
        || (marker >= 0xd0 && marker <= 0xd7)
      then walk (i + 2)
      else if marker = 0xd9 || marker = 0x00 then false
      else
        let seg_len = u16be bytes (i + 2) in
        if seg_len < 2 || i + 2 + seg_len > len then false
        else walk (i + 2 + seg_len)
  in
  starts_with bytes "\xff\xd8" && walk 2

(* WebP: RIFF size covers the file (or the file is longer)
   and the first chunk size is in bounds. *)
let webp_structurally_valid bytes =
  let len = String.length bytes in
  len >= 21
  && String.sub bytes 0 4 = "RIFF"
  && String.sub bytes 8 4 = "WEBP"
  && u32le bytes 4 + 8 <= len + 1
  && 20 + u32le bytes 16 <= len + 1

let structurally_valid format bytes =
  match format with
  | Format_png -> png_structurally_valid bytes
  | Format_jpeg -> jpeg_structurally_valid bytes
  | Format_webp -> webp_structurally_valid bytes
  | _ -> true

(* ---------- EXIF orientation (JPEG APP1) ---------- *)

(* Orientation tag 0x0112 in IFD0; values 5-8 transpose. *)
let jpeg_exif_orientation bytes =
  let len = String.length bytes in
  let rec find_app1 i =
    if i + 4 > len || byte bytes i <> 0xff then None
    else
      let marker = byte bytes (i + 1) in
      if marker = 0xda || marker = 0xd9 then None
      else if
        marker = 0xd8 || marker = 0x01
        || (marker >= 0xd0 && marker <= 0xd7)
      then find_app1 (i + 2)
      else
        let seg_len = u16be bytes (i + 2) in
        if seg_len < 2 || i + 2 + seg_len > len then None
        else if
          marker = 0xe1 && seg_len >= 8
          && String.sub bytes (i + 4) 6 = "Exif\x00\x00"
        then Some (i + 4 + 6)
        else find_app1 (i + 2 + seg_len)
  in
  match if starts_with bytes "\xff\xd8" then find_app1 2 else None with
  | None -> None
  | Some tiff ->
      if tiff + 8 > len then None
      else
        let little =
          String.sub bytes tiff 2 = "II"
        in
        let u16 i = if little then u16le bytes i else u16be bytes i in
        let u32 i = if little then u32le bytes i else u32be bytes i in
        if u16 (tiff + 2) <> 42 then None
        else
          let ifd = tiff + u32 (tiff + 4) in
          if ifd + 2 > len then None
          else
            let count = u16 ifd in
            let rec entries k =
              if k >= count then None
              else
                let entry = ifd + 2 + (k * 12) in
                if entry + 12 > len then None
                else if u16 entry = 0x0112 then
                  Some (u16 (entry + 8))
                else entries (k + 1)
            in
            entries 0

(* image_dimensions (utils/image): bounded header read,
   zero dimensions rejected, transposing orientations swap. *)
let image_dimensions bytes =
  let header =
    if String.length bytes > image_header_bytes then
      String.sub bytes 0 image_header_bytes
    else bytes
  in
  let format = guess_format header in
  match header_dimensions format header with
  | None -> None
  | Some (0, _) | Some (_, 0) -> None
  | Some (w, h) -> (
      match (format, jpeg_exif_orientation header) with
      | Format_jpeg, Some (5 | 6 | 7 | 8) -> Some (h, w)
      | _ -> Some (w, h))

(* ---------- base64 / data URLs ---------- *)

let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode bytes =
  let len = String.length bytes in
  let buf = Buffer.create ((len + 2) / 3 * 4) in
  let rec go i =
    if i < len then begin
      let a = byte bytes i in
      let b = if i + 1 < len then byte bytes (i + 1) else 0 in
      let c = if i + 2 < len then byte bytes (i + 2) else 0 in
      Buffer.add_char buf base64_alphabet.[a lsr 2];
      Buffer.add_char buf
        base64_alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < len then
           base64_alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < len then base64_alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let base64_decode text =
  let value c =
    match c with
    | 'A' .. 'Z' -> Char.code c - Char.code 'A'
    | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  let len = String.length text in
  if len mod 4 <> 0 then Error "Invalid padding"
  else
    let buf = Buffer.create (len / 4 * 3) in
    let rec go i =
      if i >= len then Ok (Buffer.contents buf)
      else
        let last = i + 4 = len in
        let pad =
          if last && text.[i + 3] = '=' then
            if text.[i + 2] = '=' then 2 else 1
          else 0
        in
        let vals =
          List.map
            (fun k ->
              if k >= 4 - pad && pad > 0 then 0
              else value text.[i + k])
            [ 0; 1; 2; 3 ]
        in
        if List.exists (fun v -> v < 0) vals then
          Error "Invalid symbol"
        else begin
          let a = List.nth vals 0 and b = List.nth vals 1 in
          let c = List.nth vals 2 and d = List.nth vals 3 in
          Buffer.add_char buf
            (Char.chr ((a lsl 2) lor (b lsr 4)));
          if pad < 2 then
            Buffer.add_char buf
              (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
          if pad < 1 then
            Buffer.add_char buf
              (Char.chr (((c land 3) lsl 6) lor d));
          go (i + 4)
        end
    in
    go 0

(* data_url_from_bytes: wraps without decoding/validating. *)
let data_url_from_bytes mime bytes =
  "data:" ^ mime ^ ";base64," ^ base64_encode bytes

(* parse_base64_data_url + parse_base64_image_data_url. *)
let parse_base64_data_url url =
  let lower_prefix =
    if String.length url >= 5 then
      String.lowercase_ascii (String.sub url 0 5)
    else ""
  in
  if lower_prefix <> "data:" then Error "missing data: prefix"
  else
    let rest = String.sub url 5 (String.length url - 5) in
    match String.index_opt rest ',' with
    | None -> Error "missing comma separator"
    | Some comma ->
        let metadata = String.sub rest 0 comma in
        let payload =
          String.sub rest (comma + 1)
            (String.length rest - comma - 1)
        in
        let parts = String.split_on_char ';' metadata in
        if
          List.exists
            (fun part ->
              String.lowercase_ascii part = "base64")
            parts
        then Ok (metadata, payload)
        else Error "only base64 data URLs are supported"

let parse_base64_image_data_url url =
  match parse_base64_data_url url with
  | Error _ -> None
  | Ok (metadata, payload) ->
      if
        String.length metadata >= 6
        && String.lowercase_ascii (String.sub metadata 0 6)
           = "image/"
      then Some payload
      else None

(* encoded_dimensions: bounded base64 header decode. *)
let encoded_dimensions encoded =
  let take = min (String.length encoded) (image_header_bytes / 3 * 4) in
  (* upstream decodes the raw prefix; a non-multiple-of-4
     prefix fails the decode and yields None *)
  match base64_decode (String.sub encoded 0 take) with
  | Error _ -> None
  | Ok bytes -> image_dimensions bytes

(* ---------- load_for_prompt ---------- *)

type encoded_image = {
  bytes : string;
  mime : string;
  source_width : int;
  source_height : int;
  width : int;
  height : int;
}

(* resize_for_prompt decision (ResizeToFit arm; the
   ResizeWithLimits patch-budget math is transcribed in
   prompt_image_output_dimensions_for_limits below). *)
let needs_resize mode width height =
  match mode with
  | Projection.Prompt_resize_to_fit ->
      width > max_dimension || height > max_dimension
  | Projection.Prompt_original -> false

(* prompt_image_dimensions_fit + output dimensions for the
   ResizeWithLimits modes (HIGH_DETAIL 2048/2500 patches,
   ORIGINAL_DETAIL 6000/10000). *)
let prompt_image_dimensions_fit width height ~max_dim ~max_patches =
  let patches_wide = (width + prompt_image_patch_size - 1)
                     / prompt_image_patch_size in
  let patches_high = (height + prompt_image_patch_size - 1)
                     / prompt_image_patch_size in
  width <= max_dim && height <= max_dim
  && patches_wide * patches_high <= max_patches

let prompt_image_output_dimensions_for_limits width height ~max_dim
    ~max_patches =
  let width = max 1 width and height = max 1 height in
  if prompt_image_dimensions_fit width height ~max_dim ~max_patches
  then (width, height)
  else
    let scale =
      min (float_of_int max_dim /. float_of_int (max width height)) 1.0
    in
    let width =
      max 1 (int_of_float (Float.round (float_of_int width *. scale)))
    in
    let height =
      max 1 (int_of_float (Float.round (float_of_int height *. scale)))
    in
    if prompt_image_dimensions_fit width height ~max_dim ~max_patches
    then (width, height)
    else
      let wf = float_of_int width and hf = float_of_int height in
      let patch = float_of_int prompt_image_patch_size in
      let scale =
        sqrt (patch *. patch *. float_of_int max_patches /. wf /. hf)
      in
      let scaled_wide = wf *. scale /. patch in
      let scaled_high = hf *. scale /. patch in
      let scale =
        scale
        *. min
             (Float.floor scaled_wide /. scaled_wide)
             (Float.floor scaled_high /. scaled_high)
      in
      ( max 1 (int_of_float (Float.floor (wf *. scale))),
        max 1 (int_of_float (Float.floor (hf *. scale))) )

let decode_error path message =
  Projection.Image_decode
    { message =
        Printf.sprintf "failed to decode image at %s: %s" path message;
      invalid_image = true }

(* load_for_prompt_bytes (legacy decoder). Ok carries the
   EncodedImage; the preserve path is byte-identical to
   upstream. Resize/re-encode needs the pixel codec and
   returns the decode-error shape (modelled residual). *)
let load_for_prompt_bytes path file_bytes mode =
  let format = guess_format file_bytes in
  if format = Format_unknown then
    Error
      (Projection.Image_unsupported_format
         { mime = mime_from_path path })
  else
    match header_dimensions format file_bytes with
    | None ->
        (* guessed format but no readable header: upstream
           into_decoder/from_decoder fails as a decoding
           error for supported formats *)
        Error
          (decode_error path
             (Printf.sprintf "The image format %s could not be decoded"
                (format_name format)))
    | Some (width, height) ->
        if not (structurally_valid format file_bytes) then
          Error
            (decode_error path
               (Printf.sprintf
                  "The image format %s could not be decoded"
                  (format_name format)))
        else if
          can_preserve_source_bytes format
          && not (needs_resize mode width height)
        then
          Ok
            { bytes = file_bytes;
              mime = format_to_mime format;
              source_width = width;
              source_height = height;
              width;
              height }
        else
          (* Pixel codec stage: Triangle resize and/or
             re-encode (GIF/BMP/TIFF/ICO/AVIF always
             re-encode to PNG; oversize PNG/JPEG/WebP
             resize in-format). Modelled, not fabricated. *)
          Error
            (Projection.Image_decode
               { message =
                   Printf.sprintf
                     "failed to decode image at %s: pixel \
                      resize/re-encode for %s %dx%d is modelled \
                      (host codec not wired)"
                     path (format_name format) width height;
                 invalid_image = false })

(* load_data_url_for_prompt (legacy caps): InvalidDataUrl
   and ImageTooLarge wording verbatim from error.rs. *)
let load_data_url_for_prompt image_url mode =
  match parse_base64_data_url image_url with
  | Error reason ->
      Error
        (Projection.Image_invalid_data_url
           (Printf.sprintf "invalid image data URL: %s" reason))
  | Ok (_metadata, encoded) ->
      if String.length encoded > max_prompt_image_input_bytes then
        Error
          (Projection.Image_too_large
             (Printf.sprintf
                "image base64 payload is too large (%d bytes; max \
                 %d bytes)"
                (String.length encoded) max_prompt_image_input_bytes))
      else
        match base64_decode encoded with
        | Error source ->
            Error
              (Projection.Image_invalid_data_url
                 (Printf.sprintf
                    "invalid image data URL: invalid base64 \
                     payload: %s"
                    source))
        | Ok file_bytes ->
            if String.length file_bytes > max_prompt_image_input_bytes
            then
              Error
                (Projection.Image_too_large
                   (Printf.sprintf
                      "image decoded input is too large (%d bytes; \
                       max %d bytes)"
                      (String.length file_bytes)
                      max_prompt_image_input_bytes))
            else
              load_for_prompt_bytes "<data-url-image>" file_bytes mode
