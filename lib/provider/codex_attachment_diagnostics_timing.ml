(* Provider attachment diagnostics timing semantics.
   Attachment store, diagnostics, direct tool timing, bin/main
   root wiring semantics (provider side), crate goldens and
   precision corners V. See codex_cloud_wire_tcp_tunnel.ml for scope and
   the copy-style reuse note (sqrequest subprocess engine, no
   ocaml_opencode_lib link, embedded constants copied 1:1 with
   credential values only in code, transcription only). *)
module Cloud_wire = Codex_cloud_wire_tcp_tunnel
module Analytics_events = Codex_analytics_events_traces
module Statsig_boundary = Codex_statsig_native_boundary
module Analytics_otel = Codex_analytics_statsig_otel
module Cloud_oauth = Codex_cloud_oauth_feedback
module Live_interpreter = Codex_live_interpreter
module J = Codex_json

let starts_with = Cloud_wire.starts_with

(* Rust Debug for str: quoted, quote/backslash/control escaped
   (\n \r \t \0, other Cc as \u{..}), printable non-ASCII kept. *)
let rust_debug_string value =
  let buf = Buffer.create (String.length value + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\000' -> Buffer.add_string buf "\\0"
      | c when Char.code c < 0x20 || Char.code c = 0x7f ->
          Buffer.add_string buf
            (Printf.sprintf "\\u{%x}" (Char.code c))
      | c -> Buffer.add_char buf c)
    value;
  Buffer.add_char buf '"';
  Buffer.contents buf

(* u64 fields (size_bytes, duration_ms) carried as int64 bits. *)
let attachment_u64_of_decimal raw =
  let n = String.length raw in
  if n = 0 || (n > 1 && raw.[0] = '0') then None
  else
    let rec go i acc =
      if i = n then Some acc
      else
        let c = raw.[i] in
        if c < '0' || c > '9' then None
        else
          let digit = Int64.of_int (Char.code c - Char.code '0') in
          if Int64.unsigned_compare acc 1844674407370955161L > 0
             || (Int64.unsigned_compare acc 1844674407370955161L = 0
                 && digit > 5L)
          then None
          else go (i + 1) Int64.(add (mul acc 10L) digit)
    in
    go 0 0L

let attachment_u64_to_decimal value =
  if value = 0L then "0"
  else
    let buf = Buffer.create 20 in
    let rec go v =
      if v <> 0L then begin
        go (Int64.unsigned_div v 10L);
        Buffer.add_char buf
          (Char.chr
             (Char.code '0'
              + Int64.to_int (Int64.unsigned_rem v 10L)))
      end
    in
    go value;
    Buffer.contents buf

(* ================================================================== *)
(* 4. Attachment store (attachment-store/src/lib.rs)                  *)
(* ================================================================== *)

type sanitized_image_color =
  | Color_rgb8
  | Color_rgba8
  | Color_l8
  | Color_la8
  | Color_other

let sanitized_image_color_name = function
  | Color_rgb8 -> "Rgb8"
  | Color_rgba8 -> "Rgba8"
  | Color_l8 -> "L8"
  | Color_la8 -> "La8"
  | Color_other -> "Other"

type prepared_image_info = {
  pii_width : int; (* u32 *)
  pii_height : int;
  pii_sanitized_color : sanitized_image_color option;
}

type upload_content =
  | Upload_image of {
      file_name : string option;
      tags : (string * string) list;
      data : string;
    }
  | Upload_tool_audio of { declared_mime_type : string; data : string }

(* Debug redacts data bytes in both variants. *)
let upload_content_debug = function
  | Upload_image { file_name; tags; _ } ->
      Printf.sprintf "Image { file_name: %s, tags: {%s}, data: \"<redacted>\" }"
        (match file_name with
         | Some n -> "Some(" ^ rust_debug_string n ^ ")"
         | None -> "None")
        (String.concat ", "
           (List.map
              (fun (k, v) ->
                rust_debug_string k ^ ": " ^ rust_debug_string v)
              tags))
  | Upload_tool_audio { declared_mime_type; _ } ->
      Printf.sprintf
        "ToolAudio { declared_mime_type: %s, data: \"<redacted>\" }"
        (rust_debug_string declared_mime_type)

type upload_request = {
  ur_thread_id : string;
  ur_ephemeral : bool;
  ur_content : upload_content;
}

let upload_request_debug req =
  Printf.sprintf "UploadRequest { thread_id: %s, ephemeral: %b, content: %s }"
    (rust_debug_string req.ur_thread_id) req.ur_ephemeral
    (upload_content_debug req.ur_content)

(* ResolveRequest: download_url_ttl absent -> file_url must be
   omitted, cached metadata allowed; present -> URL valid for at
   least the TTL after resolve completes. *)
type resolve_request = {
  rr_file_id : string;
  rr_tags : (string * string) list;
  rr_download_url_ttl_ms : int option;
}

type image_metadata = { im_width : int option; im_height : int option }
type audio_metadata = { am_duration_ms : int64 option }

type format_specific_metadata =
  | Format_image of image_metadata
  | Format_audio of audio_metadata

type attachment_metadata = {
  amd_file_name : string option;
  amd_digest : string option; (* MD5 *)
  amd_size_bytes : int64 option;
  amd_mime_type : string option;
  amd_format_specific : format_specific_metadata option;
  amd_file_url : string option;
}

let attachment_metadata_default =
  {
    amd_file_name = None;
    amd_digest = None;
    amd_size_bytes = None;
    amd_mime_type = None;
    amd_format_specific = None;
    amd_file_url = None;
  }

(* Serde shape: every field default + skip_serializing_if None,
   declaration order; format_specific internally tagged
   kind=image|audio (lowercase), nested fields flattened into
   the tagged object, also skip-None. *)
let attachment_metadata_to_json m =
  let fields = ref [] in
  let add name value = fields := !fields @ [ (name, value) ] in
  (match m.amd_file_name with Some v -> add "file_name" (J.str v) | None -> ());
  (match m.amd_digest with Some v -> add "digest" (J.str v) | None -> ());
  (match m.amd_size_bytes with
   | Some v -> add "size_bytes" (J.Num (attachment_u64_to_decimal v))
   | None -> ());
  (match m.amd_mime_type with Some v -> add "mime_type" (J.str v) | None -> ());
  (match m.amd_format_specific with
   | Some (Format_image im) ->
       let inner = [ ("kind", J.str "image") ] in
       let inner =
         match im.im_width with
         | Some w -> inner @ [ ("width", J.int w) ]
         | None -> inner
       in
       let inner =
         match im.im_height with
         | Some h -> inner @ [ ("height", J.int h) ]
         | None -> inner
       in
       add "format_specific" (J.obj inner)
   | Some (Format_audio am) ->
       let inner = [ ("kind", J.str "audio") ] in
       let inner =
         match am.am_duration_ms with
         | Some d ->
             inner
             @ [ ("duration_ms", J.Num (attachment_u64_to_decimal d)) ]
         | None -> inner
       in
       add "format_specific" (J.obj inner)
   | None -> ());
  (match m.amd_file_url with Some v -> add "file_url" (J.str v) | None -> ());
  J.obj !fields

(* Strict serde decode: every field Option (missing/null -> None,
   wrong type -> error), duplicate known fields rejected, unknown
   fields ignored, size_bytes/duration_ms u64, width/height u32,
   format_specific internally tagged kind=image|audio with any
   other/missing kind an error.  The previous decode silently
   mapped every malformed shape to None fields. *)
let attachment_metadata_of_json j =
  let opt_string = function
    | J.Null -> Some None
    | J.Str v -> Some (Some v)
    | _ -> None
  in
  let opt_u64 = function
    | J.Null -> Some None
    | J.Num raw -> (
        match attachment_u64_of_decimal raw with
        | Some v -> Some (Some v)
        | None -> None)
    | _ -> None
  in
  let opt_u32 = function
    | J.Null -> Some None
    | J.Num raw -> (
        match attachment_u64_of_decimal raw with
        | Some v
          when Int64.unsigned_compare v 4294967295L <= 0 ->
            Some (Some (Int64.to_int v))
        | _ -> None)
    | _ -> None
  in
  let format_specific_of_json = function
    | J.Null -> Some None
    | J.Obj fields -> begin
        let rec go kind width height duration seen = function
          | [] -> begin
              match kind with
              | Some "image" ->
                  Some
                    (Some
                       (Format_image
                          { im_width = width; im_height = height }))
              | Some "audio" ->
                  Some
                    (Some
                       (Format_audio { am_duration_ms = duration }))
              | _ -> None
            end
          | ("kind", J.Str v) :: rest ->
              if List.mem "kind" seen then None
              else go (Some v) width height duration ("kind" :: seen) rest
          | ("kind", _) :: _ -> None
          | ("width", v) :: rest ->
              if List.mem "width" seen then None
              else begin
                match opt_u32 v with
                | Some parsed ->
                    go kind parsed height duration ("width" :: seen)
                      rest
                | None -> None
              end
          | ("height", v) :: rest ->
              if List.mem "height" seen then None
              else begin
                match opt_u32 v with
                | Some parsed ->
                    go kind width parsed duration ("height" :: seen)
                      rest
                | None -> None
              end
          | ("duration_ms", v) :: rest ->
              if List.mem "duration_ms" seen then None
              else begin
                match opt_u64 v with
                | Some parsed ->
                    go kind width height parsed
                      ("duration_ms" :: seen) rest
                | None -> None
              end
          | _ :: rest -> go kind width height duration seen rest
        in
        go None None None None [] fields
      end
    | _ -> None
  in
  match j with
  | J.Obj fields ->
      let rec go acc seen = function
        | [] -> Some acc
        | (name, value) :: rest ->
            if
              List.mem name
                [ "file_name"; "digest"; "size_bytes"; "mime_type";
                  "format_specific"; "file_url" ]
              && List.mem name seen
            then None
            else begin
              let seen = name :: seen in
              match name with
              | "file_name" -> begin
                  match opt_string value with
                  | Some v ->
                      go { acc with amd_file_name = v } seen rest
                  | None -> None
                end
              | "digest" -> begin
                  match opt_string value with
                  | Some v -> go { acc with amd_digest = v } seen rest
                  | None -> None
                end
              | "size_bytes" -> begin
                  match opt_u64 value with
                  | Some v ->
                      go { acc with amd_size_bytes = v } seen rest
                  | None -> None
                end
              | "mime_type" -> begin
                  match opt_string value with
                  | Some v ->
                      go { acc with amd_mime_type = v } seen rest
                  | None -> None
                end
              | "format_specific" -> begin
                  match format_specific_of_json value with
                  | Some v ->
                      go { acc with amd_format_specific = v } seen rest
                  | None -> None
                end
              | "file_url" -> begin
                  match opt_string value with
                  | Some v -> go { acc with amd_file_url = v } seen rest
                  | None -> None
                end
              | _ -> go acc seen rest
            end
      in
      go attachment_metadata_default [] fields
  | _ -> None

(* Debug: file_url redacted, other fields shown. *)
let attachment_metadata_debug m =
  let opt_s = function
    | Some v -> "Some(" ^ rust_debug_string v ^ ")"
    | None -> "None"
  in
  let opt_u64 = function
    | Some v -> "Some(" ^ attachment_u64_to_decimal v ^ ")"
    | None -> "None"
  in
  let opt_int = function
    | Some v -> "Some(" ^ string_of_int v ^ ")"
    | None -> "None"
  in
  Printf.sprintf
    "AttachmentMetadata { file_name: %s, digest: %s, size_bytes: %s, \
     mime_type: %s, format_specific: %s, file_url: %s }"
    (opt_s m.amd_file_name) (opt_s m.amd_digest)
    (opt_u64 m.amd_size_bytes) (opt_s m.amd_mime_type)
    (match m.amd_format_specific with
     | Some (Format_image im) ->
         Printf.sprintf
           "Some(Image(ImageMetadata { width: %s, height: %s }))"
           (opt_int im.im_width) (opt_int im.im_height)
     | Some (Format_audio am) ->
         Printf.sprintf
           "Some(Audio(AudioMetadata { duration_ms: %s }))"
           (opt_u64 am.am_duration_ms)
     | None -> "None")
    (match m.amd_file_url with
     | Some _ -> "Some(\"<redacted>\")"
     | None -> "None")

type upload_result =
  | Upload_inline of string (* original bytes *)
  | Upload_file of string (* file_id *)

(* UploadResult serde: externally tagged enum, Inline { bytes }
   as byte array, File { file_id }. *)
let upload_result_to_json = function
  | Upload_inline bytes ->
      J.obj
        [ ( "Inline",
            J.obj
              [ ( "bytes",
                  J.arr
                    (List.init (String.length bytes) (fun i ->
                         J.int (Char.code bytes.[i]))) ) ] ) ]
  | Upload_file file_id ->
      J.obj [ ("File", J.obj [ ("file_id", J.str file_id) ]) ]

(* Strict externally-tagged decode: exactly one variant key,
   Inline bytes a JSON array of u8, File file_id a string,
   duplicate inner fields rejected, unknown inner fields
   ignored by the serde derive. *)
let upload_result_of_json = function
  | J.Obj [ ("Inline", J.Obj fields) ] ->
      let rec go bytes seen = function
        | [] -> (
            match bytes with
            | Some data -> Some (Upload_inline data)
            | None -> None)
        | ("bytes", J.Arr items) :: rest ->
            if seen then None
            else begin
              let buf = Buffer.create (List.length items) in
              let rec bytes_go = function
                | [] -> Some (Buffer.contents buf)
                | J.Num raw :: rest -> begin
                    match attachment_u64_of_decimal raw with
                    | Some v
                      when Int64.unsigned_compare v 255L <= 0 ->
                        Buffer.add_char buf
                          (Char.chr (Int64.to_int v));
                        bytes_go rest
                    | _ -> None
                  end
                | _ :: _ -> None
              in
              match bytes_go items with
              | Some data -> go (Some data) true rest
              | None -> None
            end
        | ("bytes", _) :: _ -> None
        | _ :: rest -> go bytes seen rest
      in
      go None false fields
  | J.Obj [ ("File", J.Obj fields) ] ->
      let rec go file_id seen = function
        | [] -> (
            match file_id with
            | Some id -> Some (Upload_file id)
            | None -> None)
        | ("file_id", J.Str id) :: rest ->
            if seen then None else go (Some id) true rest
        | ("file_id", _) :: _ -> None
        | _ :: rest -> go file_id seen rest
      in
      go None false fields
  | _ -> None

let upload_result_debug = function
  | Upload_inline _ -> "Inline { bytes: \"<redacted>\" }"
  | Upload_file file_id ->
      Printf.sprintf "File { file_id: %s }" (rust_debug_string file_id)

type attachment_error_kind =
  | Attachment_not_found
  | Attachment_invalid
  | Attachment_backend

let attachment_error_kind_name = function
  | Attachment_not_found -> "NotFound"
  | Attachment_invalid -> "InvalidAttachment"
  | Attachment_backend -> "Backend"

type attachment_error = { ae_kind : attachment_error_kind; ae_message : string }

let attachment_error_to_string e = e.ae_message

(* Trait defaults: upload_prepared_image delegates to upload
   (info ignored); is_resolvable defaults true -- retain all
   references including provider-owned ids; authoritative
   stores return false only on confirmed missing, backend and
   access errors retain. *)
let attachment_default_is_resolvable _file_id = true

let attachment_is_resolvable_decision = function
  | `Confirmed_missing -> false
  | `Present | `Backend_error | `Access_error | `Unknown_provider_id -> true

(* InlineAttachmentStore: upload returns the exact bytes inline
   (image or tool audio); resolve always NotFound with wording
   verbatim; is_resolvable inherits the default true. *)
let inline_store_upload req =
  match req.ur_content with
  | Upload_image { data; _ } -> Ok (Upload_inline data)
  | Upload_tool_audio { data; _ } -> Ok (Upload_inline data)

let inline_store_resolve req =
  Error
    {
      ae_kind = Attachment_not_found;
      ae_message =
        Printf.sprintf "attachment `%s` was not found" req.rr_file_id;
    }

(* Store contract invariants a backend must keep. *)
let attachment_store_contract =
  [ "file_references_from_upload_resolvable_by_resolve";
    "prepared_image_dimensions_describe_exact_encoded_bytes";
    "tool_audio_declared_mime_verified_against_bytes_by_persistent_backend";
    "file_url_omitted_when_ttl_absent";
    "file_url_valid_at_least_ttl_after_resolve_when_present";
    "is_resolvable_false_only_on_confirmed_missing" ]

(* ================================================================== *)
(* 5. Diagnostics (diagnostics/src/lib.rs)                            *)
(* ================================================================== *)

(* Gauge: registers itself on first increment/track (Once),
   decrement saturates at zero and does NOT register; guard
   increments for its lifetime, drop decrements. Registry lock
   poisoning recovers the inner value. *)
type gauge = {
  g_name : string;
  mutable g_value : int64;
  mutable g_registered : bool;
}

let gauge_registry : gauge list ref = ref []

let gauge_create name = { g_name = name; g_value = 0L; g_registered = false }

let gauge_register g =
  if not g.g_registered then (
    g.g_registered <- true;
    gauge_registry := !gauge_registry @ [ g ])

(* Value is an AtomicU64 held in an int64 bit pattern:
   increment wraps modulo 2^64 (fetch_add), decrement is
   saturating_sub, so values above i64::MAX still decrement
   (round 56: the signed > 0 test froze them). *)
let gauge_increment g =
  gauge_register g;
  g.g_value <- Int64.add g.g_value 1L

let gauge_decrement g =
  if g.g_value <> 0L then g.g_value <- Int64.sub g.g_value 1L

let gauge_track g =
  gauge_increment g;
  g

let gauge_guard_drop g = gauge_decrement g

type process_snapshot = {
  ps_id : int;
  ps_resident_memory_bytes : int64 option;
  ps_physical_footprint_bytes : int64 option;
}

(* Linux body executed for real: page size via sysconf is the
   caller's value here (Unix has no sysconf binding); resident
   pages are field 2 (index 1) of /proc/self/statm; resident =
   pages * page_size saturating; footprint always None on
   Linux. Parse failure anywhere -> None. *)
(* Rust split_whitespace splits on Unicode White_Space;
   parse::<u64> accepts an optional leading '+' and decimal
   digits only, over the full u64 range (round 56: OCaml's
   Int64 parser also accepted hex/underscores and rejected
   values above i64::MAX, and only ' ' separated fields). *)
let diagnostics_is_unicode_whitespace cp =
  (cp >= 0x09 && cp <= 0x0d)
  || cp = 0x20 || cp = 0x85 || cp = 0xa0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200a)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202f || cp = 0x205f
  || cp = 0x3000

let diagnostics_split_whitespace text =
  let len = String.length text in
  let fields = ref [] in
  let start = ref None in
  let i = ref 0 in
  let flush upto =
    match !start with
    | Some first ->
        fields := String.sub text first (upto - first) :: !fields;
        start := None
    | None -> ()
  in
  while !i < len do
    let byte = Char.code text.[!i] in
    let width, cp =
      if byte < 0x80 then (1, byte)
      else if byte >= 0xc2 && byte <= 0xdf && !i + 1 < len then
        (2, ((byte land 0x1f) lsl 6) lor (Char.code text.[!i + 1] land 0x3f))
      else if byte >= 0xe0 && byte <= 0xef && !i + 2 < len then
        ( 3,
          ((byte land 0x0f) lsl 12)
          lor ((Char.code text.[!i + 1] land 0x3f) lsl 6)
          lor (Char.code text.[!i + 2] land 0x3f) )
      else if byte >= 0xf0 && byte <= 0xf4 && !i + 3 < len then
        ( 4,
          ((byte land 0x07) lsl 18)
          lor ((Char.code text.[!i + 1] land 0x3f) lsl 12)
          lor ((Char.code text.[!i + 2] land 0x3f) lsl 6)
          lor (Char.code text.[!i + 3] land 0x3f) )
      else (1, byte)
    in
    if diagnostics_is_unicode_whitespace cp then flush !i
    else if !start = None then start := Some !i;
    i := !i + width
  done;
  flush len;
  List.rev !fields

let diagnostics_parse_u64 text =
  let len = String.length text in
  let first = if len > 0 && text.[0] = '+' then 1 else 0 in
  if first >= len then None
  else
    let rec go i acc =
      if i = len then Some acc
      else
        let c = text.[i] in
        if c < '0' || c > '9' then None
        else
          let digit = Int64.of_int (Char.code c - Char.code '0') in
          (* acc * 10 + digit <= u64::MAX, unsigned compare *)
          if
            Int64.unsigned_compare acc 1844674407370955161L > 0
            || (acc = 1844674407370955161L && digit > 5L)
          then None
          else go (i + 1) (Int64.add (Int64.mul acc 10L) digit)
    in
    go first 0L

let diagnostics_parse_statm statm =
  match diagnostics_split_whitespace statm with
  | _ :: resident :: _ -> diagnostics_parse_u64 resident
  | _ -> None

let diagnostics_linux_snapshot ~pid ~page_size ~statm =
  let resident =
    match (diagnostics_parse_statm statm, page_size) with
    | Some pages, Some size
      when Int64.unsigned_compare size 0L > 0 ->
        (* u64 saturating_mul *)
        if
          pages <> 0L
          && Int64.unsigned_compare
               (Int64.unsigned_div (-1L) pages)
               size
             < 0
        then Some (-1L)
        else Some (Int64.mul pages size)
    | _ -> None
  in
  {
    ps_id = pid;
    ps_resident_memory_bytes = resident;
    ps_physical_footprint_bytes = None;
  }

let diagnostics_linux_snapshot_live ~page_size =
  let statm =
    try
      let ic = open_in "/proc/self/statm" in
      let line = input_line ic in
      close_in ic;
      line
    with _ -> ""
  in
  diagnostics_linux_snapshot ~pid:(Unix.getpid ()) ~page_size ~statm

(* Platform arms: macOS proc_pid_rusage RUSAGE_INFO_V0 gives
   resident + physical footprint, failure -> both None;
   Windows K32GetProcessMemoryInfo working set -> resident,
   footprint None, failure -> both None; other OSes empty. *)
let diagnostics_platform_arms =
  [ ("macos", "proc_pid_rusage_v0", "resident+footprint");
    ("linux", "proc_self_statm_field2_x_pagesize", "resident_only");
    ("windows", "k32_get_process_memory_info_working_set", "resident_only");
    ("other", "empty", "none") ]

(* snapshot(): gauges sorted by name (sort_unstable_by_key),
   values loaded Relaxed; content-free. *)
let diagnostics_snapshot process =
  let gauges =
    List.map (fun g -> (g.g_name, g.g_value)) !gauge_registry
    |> List.sort (fun (a, _) (b, _) -> String.compare a b)
  in
  (process, gauges)

(* ================================================================== *)
(* 6. Direct tool timing (direct-tool-timing)                         *)
(* ================================================================== *)

(* CriticalPath is the utils crate's value; here a path is the
   ordered segment list the recorder builds: (start, end, kind)
   with dependency joins carrying the joined path. *)
type work_kind =
  | Work_sampling
  | Work_compaction
  | Work_auto_review
  | Work_user_wait
  | Work_tools
  | Work_overhead
  | Work_unknown

let work_kind_name = function
  | Work_sampling -> "sampling"
  | Work_compaction -> "compaction"
  | Work_auto_review -> "auto_review"
  | Work_user_wait -> "user_wait"
  | Work_tools -> "tools"
  | Work_overhead -> "overhead"
  | Work_unknown -> "unknown"

type path_segment = {
  seg_start : int;
  seg_end : int;
  seg_kind : work_kind;
  seg_reviews : int list; (* review execution ids, auto-review only *)
}

type critical_path = path_segment list

let path_end = function
  | [] -> None
  | segments -> Some (List.nth segments (List.length segments - 1)).seg_end

let path_origin = function
  | [] -> None
  | first :: _ -> Some first.seg_start

let path_max_depth = 16_384

(* CriticalPath::append: the start clips to the previous end,
   empty/reversed segments are ignored, and exceeding the depth
   limit collapses the whole retained interval (from the origin)
   into one Unknown segment. *)
let path_append path start finish kind reviews =
  let start =
    match path_end path with
    | Some previous -> max previous start
    | None -> start
  in
  if start >= finish then path
  else if List.length path + 1 > path_max_depth then
    let origin = Option.value (path_origin path) ~default:start in
    [ { seg_start = origin; seg_end = finish; seg_kind = Work_unknown;
        seg_reviews = [] } ]
  else
    path
    @ [ { seg_start = start; seg_end = finish; seg_kind = kind;
          seg_reviews = reviews } ]

let path_work path start finish kind =
  path_append path start finish kind []

let path_auto_review path start finish reviews =
  path_append path start finish Work_auto_review reviews

(* latest: the later-finishing path wins, self on a tie (an empty
   path ends before any recorded one). *)
let path_latest path other =
  match (path_end path, path_end other) with
  | _, None -> path
  | None, Some _ -> other
  | Some a, Some b -> if b > a then other else path

(* join: keep the full branch that released the wait (latest of
   self/dependency), then resume as Tools from the later of that
   branch's end and the join start; the exposed waiting tail is
   not a separate Unknown segment. *)
let path_join path start finish dependency =
  let selected = path_latest path dependency in
  let resumed =
    max (Option.value (path_end selected) ~default:start) start
  in
  path_work selected resumed finish Work_tools

(* durations: attribute [start, finish) exclusively; unrecorded
   gaps (before, between and after segments) are Overhead, and
   any Unknown segment in the window voids the auto-review
   overhead / sampling-engine subcomponents (modelled by the
   caller through the unknown total).  Segment kinds outside
   the window contribute nothing. *)
type path_durations = {
  pd_sampling : int;
  pd_compaction : int;
  pd_auto_review : int;
  pd_user_wait : int;
  pd_tools : int;
  pd_overhead : int;
  pd_unknown : int;
}

let path_durations path start finish =
  let totals =
    { pd_sampling = 0; pd_compaction = 0; pd_auto_review = 0;
      pd_user_wait = 0; pd_tools = 0; pd_overhead = 0; pd_unknown = 0 }
  in
  if finish <= start then totals
  else begin
    let acc = ref totals in
    let record kind amount =
      if amount > 0 then
        acc :=
          match kind with
          | Work_sampling ->
              { !acc with pd_sampling = !acc.pd_sampling + amount }
          | Work_compaction ->
              { !acc with pd_compaction = !acc.pd_compaction + amount }
          | Work_auto_review ->
              { !acc with pd_auto_review = !acc.pd_auto_review + amount }
          | Work_user_wait ->
              { !acc with pd_user_wait = !acc.pd_user_wait + amount }
          | Work_tools -> { !acc with pd_tools = !acc.pd_tools + amount }
          | Work_overhead ->
              { !acc with pd_overhead = !acc.pd_overhead + amount }
          | Work_unknown ->
              { !acc with pd_unknown = !acc.pd_unknown + amount }
    in
    let cursor = ref finish in
    List.iter
      (fun segment ->
        if !cursor > start then begin
          let segment_end = min !cursor segment.seg_end in
          let segment_start = max start segment.seg_start in
          if !cursor > segment.seg_end then
            record Work_overhead
              (!cursor - max start segment.seg_end);
          if segment_start < segment_end then
            record segment.seg_kind (segment_end - segment_start);
          cursor := min !cursor segment.seg_start
        end)
      (List.rev path);
    if start < !cursor then record Work_overhead (!cursor - start);
    !acc
  end

type completed_work = { cw_ended_at : int; cw_path : critical_path option }

(* ToolBatchTiming: pending count + latest finisher (strictly
   later ended_at replaces; ties keep the earlier record);
   completed() only when pending = 0. *)
type tool_batch = {
  mutable tb_pending : int;
  mutable tb_latest : completed_work option;
}

let tool_batch_create () = { tb_pending = 0; tb_latest = None }
let tool_batch_started batch = batch.tb_pending <- batch.tb_pending + 1

let tool_batch_record batch work =
  batch.tb_pending <- batch.tb_pending - 1;
  match batch.tb_latest with
  | None -> batch.tb_latest <- Some work
  | Some previous ->
      if previous.cw_ended_at < work.cw_ended_at then
        batch.tb_latest <- Some work

let tool_batch_completed batch =
  if batch.tb_pending = 0 then batch.tb_latest else None

(* DirectToolTimings registry keyed by external call id.
   Identity is a fresh token per invocation; duplicate call ids
   invalidate attribution for every invocation under that id
   (paths cleared, new one starts pathless) while completions
   stay separate per guard. *)
type tool_invocation = {
  ti_identity : int;
  mutable ti_path : critical_path option;
  mutable ti_segment_started_at : int;
  mutable ti_active_reviews : int list;
  mutable ti_active_user_waits : int;
  ti_batch : tool_batch;
  mutable ti_runtime_owner : (string * int) option;
    (* turn_id, guard identity; weak upstream *)
}

type direct_tool_timings = {
  mutable dtt_calls : (string * tool_invocation list) list;
  mutable dtt_next_identity : int;
  mutable dtt_next_review : int;
  mutable dtt_sealed_reviews : int list;
  mutable dtt_observed_reviews : int list;
}

let direct_tool_timings_create () =
  {
    dtt_calls = [];
    dtt_next_identity = 0;
    dtt_next_review = 0;
    dtt_sealed_reviews = [];
    dtt_observed_reviews = [];
  }

let dtt_find timings call_id = List.assoc_opt call_id timings.dtt_calls

let dtt_replace timings call_id invocations =
  timings.dtt_calls <-
    (if invocations = [] then
       List.filter (fun (id, _) -> id <> call_id) timings.dtt_calls
     else
       (call_id, invocations)
       :: List.filter (fun (id, _) -> id <> call_id) timings.dtt_calls)

(* path_at: user wait beats auto review beats tools; overlap
   attributed once, to the human wait. *)
let invocation_path_at inv path now =
  if inv.ti_active_user_waits > 0 then
    path_work path inv.ti_segment_started_at now Work_user_wait
  else if inv.ti_active_reviews <> [] then
    path_auto_review path inv.ti_segment_started_at now inv.ti_active_reviews
  else path_work path inv.ti_segment_started_at now Work_tools

let invocation_record_until inv now =
  inv.ti_path <- Option.map (fun path -> invocation_path_at inv path now) inv.ti_path;
  inv.ti_segment_started_at <- now

let invocation_join inv start finish dependency =
  invocation_record_until inv start;
  inv.ti_path <-
    Option.map
      (fun path ->
        match dependency with
        | Some dep -> path_join path start finish dep
        | None -> path_work path start finish Work_unknown)
      inv.ti_path;
  inv.ti_segment_started_at <- finish

(* start_direct_call: batch.started first; prefix extended by a
   Tools segment from prefix end (or started_at) to started_at;
   duplicate id clears existing paths and starts pathless. *)
let start_direct_call timings ~call_id ~batch ~started_at ~prefix =
  tool_batch_started batch;
  let path =
    Option.map
      (fun prefix ->
        let previous =
          match path_end prefix with Some e -> e | None -> started_at
        in
        path_work prefix previous started_at Work_tools)
      prefix
  in
  timings.dtt_next_identity <- timings.dtt_next_identity + 1;
  let identity = timings.dtt_next_identity in
  let existing = match dtt_find timings call_id with Some l -> l | None -> [] in
  let path =
    if existing = [] then path
    else (
      List.iter (fun inv -> inv.ti_path <- None) existing;
      None)
  in
  let inv =
    {
      ti_identity = identity;
      ti_path = path;
      ti_segment_started_at = started_at;
      ti_active_reviews = [];
      ti_active_user_waits = 0;
      ti_batch = batch;
      ti_runtime_owner = None;
    }
  in
  dtt_replace timings call_id (existing @ [ inv ]);
  identity

let dtt_unique timings call_id =
  match dtt_find timings call_id with
  | Some [ inv ] -> Some inv
  | _ -> None

let dtt_by_identity timings call_id identity =
  match dtt_find timings call_id with
  | Some invocations ->
      List.find_opt (fun inv -> inv.ti_identity = identity) invocations
  | None -> None

(* join: unique call id only; missing/duplicate is a no-op. *)
let direct_tool_join timings ~call_id ~start ~finish ~dependency =
  match dtt_unique timings call_id with
  | Some inv -> invocation_join inv start finish dependency
  | None -> ()

(* start_turn_direct_call records (turn_id, weak guard) as the
   runtime owner on the exact invocation identity. *)
let start_turn_direct_call timings ~call_id ~turn_id ~batch ~started_at ~prefix =
  let identity =
    start_direct_call timings ~call_id ~batch ~started_at ~prefix
  in
  (match dtt_by_identity timings call_id identity with
   | Some inv -> inv.ti_runtime_owner <- Some (turn_id, identity)
   | None -> ());
  identity

(* owner_for_turn: unique invocation, owner turn must match,
   weak upgrade must succeed (guard still alive). *)
let owner_for_turn timings ~call_id ~turn_id ~guard_alive =
  match dtt_unique timings call_id with
  | Some inv -> (
      match inv.ti_runtime_owner with
      | Some (owner_turn, identity) ->
          if owner_turn <> turn_id then None
          else if guard_alive identity then Some identity
          else None
      | None -> None)
  | None -> None

(* finish: identity-keyed removal (swap_remove), record until
   now, seal active reviews, batch.record; second finish and
   drop-after-finish are no-ops. *)
let direct_tool_finish timings ~call_id ~identity ~now =
  match dtt_find timings call_id with
  | None -> None
  | Some invocations -> (
      match
        List.find_opt (fun inv -> inv.ti_identity = identity) invocations
      with
      | None -> None
      | Some inv ->
          let remaining =
            List.filter (fun other -> other.ti_identity <> identity) invocations
          in
          dtt_replace timings call_id remaining;
          invocation_record_until inv now;
          List.iter
            (fun review ->
              timings.dtt_sealed_reviews <- review :: timings.dtt_sealed_reviews)
            inv.ti_active_reviews;
          let completed = { cw_ended_at = now; cw_path = inv.ti_path } in
          tool_batch_record inv.ti_batch completed;
          Some completed)

(* snapshot_at: cutoff before current segment start cannot
   project; pathless invocation projects None. *)
let tool_snapshot_at timings ~call_id ~identity ~cutoff =
  match dtt_by_identity timings call_id identity with
  | None -> None
  | Some inv ->
      if cutoff < inv.ti_segment_started_at then None
      else Option.map (fun path -> invocation_path_at inv path cutoff) inv.ti_path

type blocking_kind = Blocking_auto_review | Blocking_user_wait

(* start_blocking: record until now first, then register the
   review execution / bump user waits. Works after call-id
   reuse because it is identity-keyed. *)
let start_blocking timings ~call_id ~identity ~kind ~now =
  match dtt_by_identity timings call_id identity with
  | None -> None
  | Some inv ->
      invocation_record_until inv now;
      let review =
        match kind with
        | Blocking_auto_review ->
            timings.dtt_next_review <- timings.dtt_next_review + 1;
            let review = timings.dtt_next_review in
            inv.ti_active_reviews <- inv.ti_active_reviews @ [ review ];
            Some review
        | Blocking_user_wait ->
            inv.ti_active_user_waits <- inv.ti_active_user_waits + 1;
            None
      in
  Some (kind, review)

let start_review timings ~call_id ~identity ~now =
  start_blocking timings ~call_id ~identity ~kind:Blocking_auto_review ~now

let start_user_wait timings ~call_id ~identity ~now =
  start_blocking timings ~call_id ~identity ~kind:Blocking_user_wait ~now

let start_review_for_turn timings ~call_id ~turn_id ~guard_alive ~now =
  match owner_for_turn timings ~call_id ~turn_id ~guard_alive with
  | None -> None
  | Some identity -> start_review timings ~call_id ~identity ~now

(* review_execution: observe() before returning the observer;
   human waits have none. Call before submitting child work,
   including cached reviews that run no child. *)
let blocking_review_execution timings = function
  | _, Some review ->
      timings.dtt_observed_reviews <- review :: timings.dtt_observed_reviews;
      Some review
  | _, None -> None

(* Blocking guard drop: seal review first, then record until
   now and unregister (review retained-out by identity, user
   waits saturating-sub). If the invocation already finished,
   the drop cannot affect another call. *)
let blocking_guard_drop timings ~call_id ~identity ~guard ~now =
  let kind, review = guard in
  (match review with
   | Some review ->
       timings.dtt_sealed_reviews <- review :: timings.dtt_sealed_reviews
   | None -> ());
  match dtt_by_identity timings call_id identity with
  | None -> ()
  | Some inv ->
      invocation_record_until inv now;
      (match kind with
       | Blocking_auto_review ->
           inv.ti_active_reviews <-
             List.filter (fun r -> Some r <> review) inv.ti_active_reviews
       | Blocking_user_wait ->
           inv.ti_active_user_waits <- max 0 (inv.ti_active_user_waits - 1))

(* Runtime gate: Parallel depends on the last Exclusive writer,
   Exclusive depends on the latest completion overall; join
   only when dependency ended after this start (wait recorded
   started_at..now with the dependency path, missing path ->
   Unknown). Admission guard drop finishes the work BEFORE the
   execution lock is released, then updates writer (Exclusive
   only) and latest (strictly later wins). *)
type tool_admission = Admission_parallel | Admission_exclusive

type tool_gate = {
  mutable tg_latest : completed_work option;
  mutable tg_writer : completed_work option;
}

let tool_gate_create () = { tg_latest = None; tg_writer = None }

let tool_gate_admit timings gate ~call_id ~admission ~started_at ~now =
  let dependency =
    match admission with
    | Admission_parallel -> gate.tg_writer
    | Admission_exclusive -> gate.tg_latest
  in
  match dependency with
  | Some dep when dep.cw_ended_at > started_at ->
      direct_tool_join timings ~call_id ~start:started_at ~finish:now
        ~dependency:dep.cw_path
  | _ -> ()

let admitted_tool_drop timings gate ~call_id ~identity ~admission ~now =
  match direct_tool_finish timings ~call_id ~identity ~now with
  | None -> ()
  | Some completed ->
      if admission = Admission_exclusive then
        gate.tg_writer <- Some completed;
      (match gate.tg_latest with
       | None -> gate.tg_latest <- Some completed
       | Some previous ->
           if previous.cw_ended_at < completed.cw_ended_at then
             gate.tg_latest <- Some completed)

(* ================================================================== *)
(* 7. bin/main root wiring semantics (provider side)                  *)
(* ================================================================== *)

(* Adoption executor trace binding this round's surfaces into
   the live_interpreter main_execute / cloud_oauth transport-host / analytics_otel telemetry /
   analytics_events provider plans. bin/main stays integrator-owned; this is
   the checkable provider-side contract it adopts. Each step:
   (phase, provider surface, forbidden shortcut). *)
let root_adoption_cloud_wire =
  [ ("cloud_wire_encode", "Cloud_wire.cloud_add_request/cloud_turns_request",
     "hand-rolled JSON for gRPC envelopes");
    ("cloud_wire_decode", "Cloud_wire.cloud_notification_select+merge",
     "decoding every notification variant eagerly");
    ("cloud_raw_preserve", "Cloud_wire.pb_decode_fields pf_raw",
     "re-encoding raw rows and dropping unknown fields");
    ("tunnel_admit", "Cloud_wire.tunnel_open_execute over injected dialers",
     "dialling direct when a system proxy is configured");
    ("tunnel_credentials", "Cloud_wire.tunnel_request_poll_rule",
     "polling the token before gateway TLS verification");
    ("tunnel_token_file", "Cloud_wire.tunnel_token_file_plan",
     "reading the token before removing the one-use file");
    ("trace_bridge_start", "Cloud_wire.trace_ws_start_plan",
     "binding only one listener before reporting startup");
    ("trace_bridge_drop", "Cloud_wire.trace_ws_drop_semantics",
     "draining queued batches on drop");
    ("attachment_store", "inline_store_upload/resolve defaults",
     "returning file references the store cannot resolve");
    ("diagnostics_snapshot", "diagnostics_snapshot sorted gauges",
     "including content-bearing values in diagnostics");
    ("tool_timing_start", "start_direct_call duplicate-id rule",
     "attributing by call id after reuse");
    ("tool_timing_gate", "tool_gate_admit/admitted_tool_drop",
     "releasing the execution lock before finishing timing");
    ("telemetry_root", "Analytics_otel/Analytics_events telemetry root plan",
     "constructing statsig before metrics install");
    ("transport_root", "Live_interpreter main_execute + Cloud_oauth host root",
     "bypassing sqrequest with a second HTTP engine") ]

let root_adoption_r16_phases = List.map (fun (p, _, _) -> p) root_adoption_cloud_wire

(* Trace validator: unknown / duplicate / out-of-order / missing
   phases against the adoption order. *)
let root_trace_validate trace =
  let order = root_adoption_r16_phases in
  let index phase =
    let rec go i = function
      | [] -> None
      | p :: rest -> if p = phase then Some i else go (i + 1) rest
    in
    go 0 order
  in
  let rec go last seen = function
    | [] ->
        let missing =
          List.filter (fun p -> not (List.mem p seen)) order
        in
        if missing = [] then Ok ()
        else Error ("missing: " ^ String.concat "," missing)
    | phase :: rest -> (
        match index phase with
        | None -> Error ("unknown: " ^ phase)
        | Some i ->
            if List.mem phase seen then Error ("duplicate: " ^ phase)
            else if i < last then Error ("out-of-order: " ^ phase)
            else go i (phase :: seen) rest)
  in
  go (-1) [] trace

(* Root derivation reuse: equal derivation reuses the live root,
   changed derivation replaces and drains the old one (cloud_oauth host
   root + analytics_otel telemetry root rule, restated for cloud_wire surfaces). *)
let root_derivation_decision ~previous ~next =
  if previous = next then `Reuse else `Replace_and_drain

(* ================================================================== *)
(* 8. Crate goldens registry (measured at 52baeae)                    *)
(* ================================================================== *)

(* (crate, .rs files, test files, .snap files, total .rs lines,
   golden kind). Measured from the upstream tree this round;
   differing goldens are never auto-accepted (live_interpreter rule). *)
let goldens_registry_cloud_wire =
  [ ("cloud-client", 28, 7, 0, 8635, "unit_assertions");
    ("tcp-tunnel", 10, 4, 0, 2165, "unit_assertions");
    ("otel-trace-websocket", 1, 0, 0, 179, "none");
    ("attachment-store", 2, 1, 0, 448, "unit_assertions");
    ("diagnostics", 2, 1, 0, 268, "unit_assertions");
    ("direct-tool-timing", 5, 2, 0, 942, "unit_assertions");
    ("connectors", 22, 6, 0, 6324, "unit_assertions") ]

let goldens_totals_cloud_wire =
  List.fold_left
    (fun (files, lines, snaps) (_, f, _, s, l, _) ->
      (files + f, lines + l, snaps + s))
    (0, 0, 0) goldens_registry_cloud_wire

let goldens_registry_r16_valid =
  let names = List.map (fun (n, _, _, _, _, _) -> n) goldens_registry_cloud_wire in
  List.length names = List.length (List.sort_uniq String.compare names)
  && List.for_all
       (fun (_, files, tests, snaps, lines, _) ->
         files > 0 && tests <= files && snaps = 0 && lines > 0)
       goldens_registry_cloud_wire

(* Golden diff decision layered on live_interpreter acceptance: unknown crate
   is distinct, differs never auto-accepted. *)
let goldens_diff_decision_cloud_wire ~crate ~differs =
  if not (List.exists (fun (n, _, _, _, _, _) -> n = crate) goldens_registry_cloud_wire)
  then `Unknown_crate
  else if differs then `Reject_never_auto_accept
  else `Accept_identical

(* ================================================================== *)
(* 9. Precision corners V                                              *)
(* ================================================================== *)

let precision_r16_checks =
  [ ("optional empty string encodes",
     Cloud_wire.pb_enc_opt_string 3 (Some "") = "\x1a\x00"
     && Cloud_wire.pb_enc_plain_string 3 "" = "");
    ("optional false encodes",
     Cloud_wire.pb_enc_opt_bool 7 (Some false) = "\x38\x00"
     && Cloud_wire.pb_enc_plain_bool 7 false = "");
    ("oneof empty bytes encodes",
     Cloud_wire.pb_enc_oneof_len 2 "" = "\x12\x00");
    ("negative int32 ten-byte varint",
     Cloud_wire.pb_varint_len (-1L) = 10
     && String.length (Cloud_wire.pb_enc_opt_int32 4 (Some (-1))) = 11);
    ("varint non-canonical accepted",
     Cloud_wire.pb_decode_varint_at "\x80\x00" 0 = Ok (0L, 2));
    ("varint overflow rejected",
     (match
        Cloud_wire.pb_decode_varint_at
          "\xff\xff\xff\xff\xff\xff\xff\xff\xff\x7f" 0
      with
      | Error Cloud_wire.Pb_varint_overflow -> true
      | _ -> false));
    ("tag zero rejected",
     (match Cloud_wire.pb_decode_key_at "\x00" 0 with
      | Error (Cloud_wire.Pb_invalid_tag _) -> true
      | _ -> false));
    ("wire type 6 rejected",
     (match Cloud_wire.pb_decode_key_at "\x0e" 0 with
      | Error (Cloud_wire.Pb_invalid_wire_type 6) -> true
      | _ -> false));
    ("unknown field raw preserved",
     (match Cloud_wire.pb_decode_fields "\x0a\x01a\x48\x01" with
      | Ok [ _; unknown ] -> unknown.Cloud_wire.pf_raw = "\x48\x01"
      | _ -> false));
    ("singular last wins",
     (match Cloud_wire.pb_decode_fields "\x0a\x01a\x0a\x01b" with
      | Ok fields -> Cloud_wire.pb_field_string fields 1 = Ok (Some "b")
      | Error _ -> false));
    ("wrong wire type named",
     (match Cloud_wire.pb_decode_fields "\x08\x01" with
      | Ok fields -> (
          match Cloud_wire.pb_field_string fields 1 with
          | Error (Cloud_wire.Pb_wrong_wire_type { field = 1; expected = 2; actual = 0 }) ->
              true
          | _ -> false)
      | Error _ -> false));
    ("btree map sorted deduped",
     let encoded =
       Cloud_wire.cloud_additional_context
         [ ("b", (Some 1, Some "2")); ("a", (Some 0, Some "1"));
           ("b", (Some 1, Some "3")) ]
     in
     (match Cloud_wire.pb_decode_fields encoded with
      | Ok entries -> List.length entries = 2
      | Error _ -> false));
    ("attach oneof last wins",
     Cloud_wire.cloud_attach_decode "\x0a\x01x\x12\x01y"
     = Ok (Some (Cloud_wire.Cloud_attach_server_request "y")));
    ("notification repeated tag keeps earliest start",
     let input =
       Cloud_wire.pb_enc_oneof_len 5 "a" ^ Cloud_wire.pb_enc_oneof_len 5 "b"
       ^ Cloud_wire.pb_enc_oneof_len 90 "z"
     in
     Cloud_wire.cloud_notification_select input = Ok (Some (5, 0)));
    ("notification later variant replaces",
     let input = Cloud_wire.pb_enc_oneof_len 5 "a" ^ Cloud_wire.pb_enc_oneof_len 6 "b" in
     (match Cloud_wire.cloud_notification_select input with
      | Ok (Some (6, offset)) -> offset = 3
      | _ -> false));
    ("notification wrong wire rejected",
     (match Cloud_wire.cloud_notification_select "\x08\x01" with
      | Error (Cloud_wire.Pb_wrong_wire_type _) -> true
      | _ -> false));
    ("registry valid", Cloud_wire.cloud_wire_registry_valid);
    ("registry thread tags",
     (match Cloud_wire.cloud_wire_lookup "Thread" 34 with
      | Some (_, 34, "listing_scope", "int32", "optional") -> true
      | _ -> false));
    ("connect blocked zscaler only",
     Cloud_wire.tunnel_connect_rejection ~status:403 ~server_header:(Some "Zscaler/1")
     = Cloud_wire.Tunnel_connect_blocked 403
     && Cloud_wire.tunnel_connect_rejection ~status:403 ~server_header:(Some "nginx")
        = Cloud_wire.Tunnel_rejected 403
     && Cloud_wire.tunnel_connect_rejection ~status:405 ~server_header:None
        = Cloud_wire.Tunnel_connect_blocked 405);
    ("environment id bounds",
     Cloud_wire.tunnel_environment_id_valid "a"
     && not (Cloud_wire.tunnel_environment_id_valid "")
     && not (Cloud_wire.tunnel_environment_id_valid "a b")
     && Cloud_wire.tunnel_environment_id_valid (String.make 256 'a')
     && not (Cloud_wire.tunnel_environment_id_valid (String.make 257 'a')));
    ("bearer charset and padding",
     Cloud_wire.tunnel_oauth_bearer_valid "abc-._~+/=="
     && Cloud_wire.tunnel_oauth_bearer_valid "abc="
     && not (Cloud_wire.tunnel_oauth_bearer_valid "===")
     && not (Cloud_wire.tunnel_oauth_bearer_valid "")
     && not (Cloud_wire.tunnel_oauth_bearer_valid "a b"));
    ("token file private mode",
     Cloud_wire.tunnel_token_file_check ~is_file:true ~len:10 ~unix_mode:(Some 0o600)
     = Ok ()
     && Cloud_wire.tunnel_token_file_check ~is_file:true ~len:10
          ~unix_mode:(Some 0o644)
        = Error "token file must be private"
     && Cloud_wire.tunnel_token_file_check ~is_file:true
          ~len:Cloud_wire.tunnel_max_token_bytes ~unix_mode:(Some 0o600)
        = Error "invalid private token file");
    ("alpn readiness connect mode",
     Cloud_wire.tunnel_connection_ready ~alpn:(Some "http/1.1")
       ~mode:Cloud_wire.Tunnel_connect
     = Error "unsupported gateway ALPN"
     && Cloud_wire.tunnel_connection_ready ~alpn:None ~mode:Cloud_wire.Tunnel_auto
        = Ok Cloud_wire.Tunnel_conn_websocket);
    ("ws relay duplicate eof",
     let state, _ =
       match Cloud_wire.tunnel_ws_relay_step Cloud_wire.tunnel_ws_relay_init
               (Cloud_wire.Tunnel_ws_binary 0) with
       | Ok r -> r
       | Error _ -> (Cloud_wire.tunnel_ws_relay_init, [])
     in
     Cloud_wire.tunnel_ws_relay_step state (Cloud_wire.Tunnel_ws_binary 0)
     = Error "duplicate tunnel EOF"
     && Cloud_wire.tunnel_ws_relay_step state (Cloud_wire.Tunnel_ws_binary 3)
        = Error "tunnel data after EOF"
     && (match Cloud_wire.tunnel_ws_relay_step state (Cloud_wire.Tunnel_ws_close (Some 1000)) with
         | Ok _ -> true
         | Error _ -> false));
    ("safe error collapses blocked",
     Cloud_wire.tunnel_safe_error
       (Cloud_wire.Tunnel_setup_failed (Cloud_wire.Tunnel_connect_blocked 403))
     = "CONNECT rejected with status 403"
     && Cloud_wire.tunnel_safe_error (Cloud_wire.Tunnel_transport_failed "peer text")
        = "SSH tunnel stream failed");
    ("trace ws url parse",
     Cloud_wire.trace_ws_parse_listen_url "ws://127.0.0.1:0" = Ok ("127.0.0.1", 0)
     && Cloud_wire.trace_ws_parse_listen_url "ws://[::1]:4318" = Ok ("::1", 4318)
     && (match Cloud_wire.trace_ws_parse_listen_url "wss://127.0.0.1:1" with
         | Error _ -> true
         | Ok _ -> false)
     && (match Cloud_wire.trace_ws_parse_listen_url "ws://localhost:1" with
         | Error _ -> true
         | Ok _ -> false));
    ("broadcast lag accounting",
     let bus = Cloud_wire.trace_broadcast_create () in
     for i = 1 to Cloud_wire.trace_ws_channel_capacity + 3 do
       ignore (Cloud_wire.trace_broadcast_send bus (string_of_int i))
     done;
     (match Cloud_wire.trace_broadcast_recv bus 0 with
      | `Lagged (3, 3) -> true
      | _ -> false));
    ("origin rejected 403",
     Cloud_wire.trace_ws_origin_verdict ~has_origin:true = Error 403
     && Cloud_wire.trace_ws_origin_verdict ~has_origin:false = Ok ());
    ("attachment metadata serde skip none",
     J.to_string (attachment_metadata_to_json attachment_metadata_default)
     = "{}"
     && J.to_string
          (attachment_metadata_to_json
             {
               attachment_metadata_default with
               amd_format_specific =
                 Some (Format_image { im_width = Some 3; im_height = None });
             })
        = "{\"format_specific\":{\"kind\":\"image\",\"width\":3}}");
    ("inline store resolve wording",
     (match
        inline_store_resolve
          { rr_file_id = "f1"; rr_tags = []; rr_download_url_ttl_ms = None }
      with
      | Error e ->
          e.ae_kind = Attachment_not_found
          && e.ae_message = "attachment `f1` was not found"
      | Ok _ -> false));
    ("is resolvable retention",
     attachment_is_resolvable_decision `Confirmed_missing = false
     && attachment_is_resolvable_decision `Backend_error = true
     && attachment_default_is_resolvable "provider-id" = true);
    ("gauge decrement no register saturates",
     let saved = !gauge_registry in
     let g = gauge_create "precision_r16_gauge" in
     gauge_decrement g;
     let before = (not g.g_registered) && g.g_value = 0L in
     gauge_increment g;
     let after = g.g_registered && g.g_value = 1L in
     gauge_registry := saved;
     before && after);
    ("statm resident field",
     diagnostics_parse_statm "100 25 3 0 0 0 0" = Some 25L
     && diagnostics_parse_statm "100" = None
     && (diagnostics_linux_snapshot ~pid:1 ~page_size:(Some 4096L)
           ~statm:"100 25 3")
          .ps_resident_memory_bytes
        = Some 102400L);
    ("batch latest tie keeps earlier",
     let batch = tool_batch_create () in
     tool_batch_started batch;
     tool_batch_started batch;
     tool_batch_record batch { cw_ended_at = 10; cw_path = None };
     tool_batch_completed batch = None
     &&
     (tool_batch_record batch
        { cw_ended_at = 10; cw_path = Some [] };
      match tool_batch_completed batch with
      | Some work -> work.cw_path = None
      | None -> false));
    ("duplicate call id invalidates attribution",
     let timings = direct_tool_timings_create () in
     let batch = tool_batch_create () in
     let first =
       start_direct_call timings ~call_id:"c" ~batch ~started_at:0
         ~prefix:(Some [])
     in
     let _second =
       start_direct_call timings ~call_id:"c" ~batch ~started_at:1
         ~prefix:(Some [])
     in
     tool_snapshot_at timings ~call_id:"c" ~identity:first ~cutoff:2 = None
     && direct_tool_join timings ~call_id:"c" ~start:2 ~finish:3
          ~dependency:None
        = ());
    ("user wait precedence over review",
     let timings = direct_tool_timings_create () in
     let batch = tool_batch_create () in
     let identity =
       start_direct_call timings ~call_id:"c" ~batch ~started_at:0
         ~prefix:(Some [])
     in
     ignore (start_review timings ~call_id:"c" ~identity ~now:1);
     ignore (start_user_wait timings ~call_id:"c" ~identity ~now:2);
     (match tool_snapshot_at timings ~call_id:"c" ~identity ~cutoff:5 with
      | Some segments ->
          (List.nth segments (List.length segments - 1)).seg_kind
          = Work_user_wait
      | None -> false));
    ("finish once only",
     let timings = direct_tool_timings_create () in
     let batch = tool_batch_create () in
     let identity =
       start_direct_call timings ~call_id:"c" ~batch ~started_at:0
         ~prefix:(Some [])
     in
     direct_tool_finish timings ~call_id:"c" ~identity ~now:3 <> None
     && direct_tool_finish timings ~call_id:"c" ~identity ~now:4 = None);
    ("gate parallel depends on writer",
     let timings = direct_tool_timings_create () in
     let batch = tool_batch_create () in
     let gate = tool_gate_create () in
     gate.tg_writer <- Some { cw_ended_at = 10; cw_path = Some [] };
     gate.tg_latest <- Some { cw_ended_at = 20; cw_path = Some [] };
     let identity =
       start_direct_call timings ~call_id:"c" ~batch ~started_at:5
         ~prefix:(Some [])
     in
     tool_gate_admit timings gate ~call_id:"c"
       ~admission:Admission_parallel ~started_at:5 ~now:6;
     (match tool_snapshot_at timings ~call_id:"c" ~identity ~cutoff:6 with
      | Some segments -> List.length segments = 1
      | None -> false));
    ("root trace validator",
     root_trace_validate root_adoption_r16_phases = Ok ()
     && (match root_trace_validate [ "tunnel_admit"; "cloud_wire_encode" ] with
         | Error _ -> true
         | Ok () -> false));
    ("goldens totals", goldens_totals_cloud_wire = (70, 18961, 0));
    ("goldens registry valid", goldens_registry_r16_valid);
    ("statsig constant present in analytics_otel",
     (* presence/shape only; the value lives in code, never here *)
     Analytics_otel.otel_statsig_api_key_header = "statsig-api-key"
     && List.length Analytics_otel.otel_statsig_headers = 1
     && fst (List.hd Analytics_otel.otel_statsig_headers) = "statsig-api-key") ]

let precision_r16_report () =
  List.filter_map
    (fun (name, ok) -> if ok then None else Some name)
    precision_r16_checks

let cloud_wire_stack () =
  ( Live_interpreter.precision_report (),
    Cloud_oauth.precision_r13_report (),
    Analytics_otel.precision_r14_report,
    Statsig_boundary.precision_r15_report (),
    precision_r16_report () )
