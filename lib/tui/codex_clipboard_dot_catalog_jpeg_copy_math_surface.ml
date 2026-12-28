(* Clipboard image paste, dot live activity/catalog,
   scaled JPEG preview decode, markdown copy selection
   and structured math layout.  Upstream:
   clipboard_paste.rs (5 residual declarations),
   dot/live.rs (5), dot/transport/catalog.rs (5),
   image_decode/jpeg.rs (5), markdown_copy.rs (5) and
   markdown_render/math/render/structured.rs (5) non-test
   bodies at 52baeae.  Host clipboard/socket effects are
   explicit plans; constants and guard order follow
   upstream.  ococ overlap: tui_message/mini shapes
   registered only; no replacement. *)

(* Upstream declarations transcribed:
   MAX_PASTED_IMAGE_BYTES, register_clipboard,
   EncodedImageFormat, WSL_IMAGE_SCRIPT,
   convert_windows_path_to_wsl, TOPIC, from_thread,
   AddedMessage, from_payload, listen_socket,
   can_read_automations, personal_room, primary_entry,
   CatalogPage, latest_message_time, decode_scaled,
   Decoder, Plane, read_scan, get_pixel, SourceBlock,
   push_prose, MarkdownImage, block_selection,
   literal_selection, AnnotationPosition, annotated,
   compact_argument, display_operator, structured_command *)

(* ---- clipboard_paste.rs ---- *)

let max_pasted_image_bytes = 1024 * 1024 * 1024

(* Unsent copies are held for the TUI session, including
   drafts restored by path; clipboard files register
   under the fixed source name image.png, keyed by temp
   path with the source file name retained. *)
let register_clipboard_plan files =
  List.map (fun file -> (file, "image.png")) files

type encoded_image_format =
  | Format_png
  | Format_jpeg
  | Format_other

let encoded_image_format_label = function
  | Format_png -> "PNG"
  | Format_jpeg -> "JPEG"
  | Format_other -> "IMG"

(* Recognize the first image before checking model
   support so text pastes still fall back. *)
let paste_recognition_order =
  [ "recognize_first_image"; "check_model_support";
    "text_fallback" ]

(* The WSL script returns bytes so no Windows temp files
   are needed, even for a rejected paste; it is embedded
   from assets/wsl_clipboard_image.ps1 on Linux (and
   Windows tests). *)
let wsl_image_script_path = "../assets/wsl_clipboard_image.ps1"

(* WSL can read the Windows clipboard even when arboard
   cannot; fallback only for probably-WSL plus
   unavailable/no-image/read-failed errors. *)
let wsl_clipboard_fallback_plan ~probably_wsl ~error_kind =
  probably_wsl
  && List.mem error_kind
       [ "ClipboardUnavailable"; "NoImage"; "ImageReadFailed" ]

(* Windows paths convert through /bin/wslpath with
   /proc/self/mountinfo as the mount source. *)
let convert_windows_path_to_wsl_plan input =
  (input, "/bin/wslpath", "/proc/self/mountinfo")

(* ---- dot/live.rs ---- *)

let dot_live_topic = "calpico-chatgpt-messaging"

(* Activity needs an attached stream and a boolean
   is_active; working wins, then failed, then a
   case-insensitive "needs input", else idle. *)
let activity_from_thread ~stream_state ~is_active
    ~turn_status ~activity_status =
  if stream_state <> "attached" then None
  else
    match is_active with
    | None -> None
    | Some true -> Some "Working"
    | Some false ->
        if turn_status = "failed" then Some "Failed"
        else if
          String.lowercase_ascii activity_status = "needs input"
        then Some "Waiting"
        else Some "Idle"

type added_message = {
  adm_hide_indicator : bool;
  adm_id : string;
  adm_created_at : string;
  adm_account_user_id : string option;
  adm_body : string option;
}

(* History tolerates missing content on other roles; a
   partial add still needs a read.  The body attaches
   only with non-empty id, content text present, a
   parseable message and an updated_at. *)
let added_message_from_payload ~id ~has_content_text
    ~message_parses ~has_updated_at ~hide_indicator =
  ( hide_indicator,
    id <> "" && has_content_text && message_parses
    && has_updated_at )

(* listen_socket connects foreground presence, subscribes
   messaging (with offset when known) and the room
   activity topic, ids 1/2/3. *)
let listen_socket_commands ~room ~messaging_offset =
  [ (1, "connect", "presence:foreground");
    (2, "subscribe", dot_live_topic);
    (3, "subscribe", "calpico-room-live:" ^ room) ]
  @ (match messaging_offset with
     | Some offset -> [ (2, "offset", offset) ]
     | None -> [])

(* ---- dot/transport/catalog.rs ---- *)

let personal_room ~messaging_room_id ~shared =
  if shared then None else messaging_room_id

(* Shared rooms need the orbit-manage permission.
   Personal rooms must match, be personal-scoped, not
   created by someone else, have no service account, and
   carry a non-empty active root thread. *)
let can_read_automations ~shared ~permissions ~room
    ~personal_room_id ~scope ~created_by_me
    ~service_account ~active_root_thread_id =
  if shared then List.mem "chatgpt.orbit.manage" permissions
  else
    personal_room_id = Some room
    && (scope = None || scope = Some "personal")
    && created_by_me <> Some false
    && service_account = None
    && (match active_root_thread_id with
        | Some id -> id <> ""
        | None -> false)

let primary_entry_path base = base ^ "/tbo/primary"

type catalog_page = {
  cp_items : string list;
  cp_cursor : string option;
}

(* Catalog pages at limit 25 without room previews; a
   repeated cursor errors.  Deleting entries drop,
   primary is flagged or best-effort from the primary
   endpoint for older servers (failure must not hide a
   loaded directory), moved to front, ids deduplicated. *)
let catalog_page_request base cursor =
  ( base ^ "/tbo",
    [ ("limit", "25"); ("include_room_preview", "false") ]
    @ (match cursor with
       | Some c -> [ ("cursor", c) ]
       | None -> []) )

let catalog_next_cursor ~seen = function
  | None -> `Done
  | Some cursor when List.mem cursor seen ->
      `Error "Dot catalog repeated a cursor"
  | Some cursor -> `Fetch cursor

let catalog_primary_fallback ~all_flags_absent
    ~primary_status =
  all_flags_absent && primary_status <> Some "deleting"

(* Latest message time needs a UUID room, one-item page,
   undeleted messages only, max created timestamp. *)
let latest_message_time ~room_is_uuid messages =
  if not room_is_uuid then None
  else
    List.fold_left
      (fun acc (deleted, created) ->
        if deleted then acc
        else
          match acc with
          | None -> Some created
          | Some best -> Some (max best created))
      None messages

(* ---- image_decode/jpeg.rs ---- *)

type jpeg_plane = {
  jp_id : int;
  jp_h : int;
  jp_v : int;
  jp_divisor_slot : int;
  jp_divisor : int;
  jp_low_bit : int option;
  jp_stride : int;
  jp_dc : int array;
}

type jpeg_decoder = {
  jd_divisors : int array;
  jd_restart_interval : int;
  jd_size : int * int;
  jd_preview : int * int;
  jd_progressive : bool;
  jd_direct_rgb : bool;
  jd_max_h : int;
  jd_max_v : int;
  jd_planes : jpeg_plane list;
}

(* decode_scaled returns None to retain the original
   allocation error when a preview is unavailable: SOI
   ff d8 required, EOI d9 ends, segment lengths subtract
   their own 2 bytes, SOF c0..c2 reads the frame only
   before planes exist. *)
let decode_scaled_plan ~soi_ok ~tag ~planes_empty =
  if not soi_ok then `Unavailable
  else if tag = 0xd9 then `End
  else if tag >= 0xc0 && tag <= 0xc2 && planes_empty then
    `Read_frame
  else `Skip_segment

(* Progressive single-component AC scans (start 1..63)
   skip to the next real marker, ignoring stuffing and
   restarts; other scans must start at 0, progressive DC
   ends at 0 with low approximation <= 13. *)
let read_scan_plan ~progressive ~count ~start ~end_
    ~approximation =
  if progressive && count = 1 && start > 0 && start <= end_
     && end_ <= 63
  then `Skip_ac_to_marker
  else
    let high = approximation lsr 4 in
    let low = approximation land 15 in
    if start <> 0 || (progressive && (end_ <> 0 || low > 13))
    then `Unavailable
    else `Decode_dc (high, low)

let jpeg_marker_is_real second =
  second <> 0 && not (second >= 0xd0 && second <= 0xd7)
  && second <> 0xff

(* get_pixel samples DC scaled by divisor, rounded
   ((dc+4)>>3)+128 clamped; one plane is grayscale,
   three planes are direct RGB or JFIF full-range
   YCbCr conversion. *)
let jpeg_sample ~dc ~divisor =
  let value = ((dc * divisor + 4) asr 3) + 128 in
  max 0 (min 255 value)

let jpeg_get_pixel ~direct_rgb color =
  match color with
  | [ gray ] -> (gray, gray, gray)
  | [ r; g; b ] when direct_rgb -> (r, g, b)
  | [ luma; cb; cr ] ->
      let luma = float_of_int luma in
      let cb = float_of_int cb -. 128.0 in
      let cr = float_of_int cr -. 128.0 in
      let clamp value =
        max 0 (min 255 (int_of_float (Float.round value)))
      in
      ( clamp (luma +. 1.402 *. cr),
        clamp (luma -. 0.344136 *. cb -. 0.714136 *. cr),
        clamp (luma +. 1.772 *. cb) )
  | _ -> (0, 0, 0)

(* ---- markdown_copy.rs ---- *)

type source_block = {
  sb_range : int * int;
  sb_content : string;
}

(* Quote content strips leading spaces then one '>' and
   one following space per line, keeping other lines. *)
let quote_content_line line =
  let rec strip_spaces s =
    if String.starts_with ~prefix:" " s then
      strip_spaces (String.sub s 1 (String.length s - 1))
    else s
  in
  let stripped = strip_spaces line in
  if String.starts_with ~prefix:">" stripped then
    let rest = String.sub stripped 1 (String.length stripped - 1) in
    if String.starts_with ~prefix:" " rest then
      String.sub rest 1 (String.length rest - 1)
    else rest
  else line

(* push_prose: block/markdown output pushes the rendered
   markdown fragment; plain text pushes plain verbatim. *)
let push_prose ~output ~plain ~markdown =
  match output with
  | "Blocks" | "Markdown" -> markdown ()
  | _ -> plain

type markdown_image = {
  mi_path : string;
  mi_label : int * int;
}

(* block_selection renders Blocks with the outer prefix
   and no rectangle; literal_selection is PlainText with
   the caller's rectangle rows. *)
let block_selection_plan ~outer_prefix =
  ("", None, "Blocks", outer_prefix)

let literal_selection_plan ~plain ~rectangle_rows =
  (plain, rectangle_rows, "PlainText", 0)

(* ---- math/render/structured.rs ---- *)

type annotation_position =
  | Annotate_above
  | Annotate_below

(* Annotated layouts center both parts at shared width;
   row/column caps reject.  Above shifts the baseline by
   the annotation height. *)
let annotated_plan ~max_rows ~max_columns ~base_width
    ~base_rows ~base_baseline ~annotation_width
    ~annotation_rows position =
  let width = max base_width annotation_width in
  if base_rows + annotation_rows > max_rows
     || width > max_columns
  then None
  else
    let baseline =
      match position with
      | Annotate_above -> base_baseline + annotation_rows
      | Annotate_below -> base_baseline
    in
    Some
      ( width, baseline,
        (width - base_width) / 2,
        (width - annotation_width) / 2 )

(* Single-line child layouts retain compact limits without
   flattening nested fractions: stack_annotations is
   cleared for the argument and restored after. *)
let compact_argument_plan ~stack_annotations =
  (false, stack_annotations)

(* display_operator collects at most one lower and one
   upper limit in either order; duplicates reject.  The
   shared width is fixed before centering either limit. *)
let display_operator_limits tokens =
  let rec loop lower upper = function
    | [] -> Some (lower, upper)
    | "_" :: rest ->
        if lower <> None then None
        else loop (Some "lower") upper rest
    | "^" :: rest ->
        if upper <> None then None
        else loop lower (Some "upper") rest
    | _ :: _ -> Some (lower, upper)
  in
  loop None None tokens

(* structured_command dispatch: begin is a grid; boxed is
   display-only with a unicode border; under/overset
   stack or parenthesize; underbrace is display+stacked
   with a centered tip; substack caps rows. *)
let structured_command_plan ~name ~mode ~stack_annotations =
  match name with
  | "begin" -> `Grid
  | "boxed" -> if mode = "Inline" then `Reject else `Boxed
  | "underset" | "overset" ->
      if stack_annotations then `Stack_annotation
      else `Parenthesized_marker
  | "underbrace" ->
      if mode <> "Display" || not stack_annotations then
        `Reject
      else `Underbrace
  | "substack" -> `Substack
  | _ -> `Unknown

let boxed_border width =
  "\xe2\x94\x8c"
  ^ String.concat ""
      (List.init (width + 2) (fun _ -> "\xe2\x94\x80"))
  ^ "\xe2\x94\x90"

let underbrace_marker width =
  match width with
  | 1 -> "\xe2\x94\xac"
  | 2 -> "\xe2\x94\x94\xe2\x94\x98"
  | _ ->
      "\xe2\x94\x94"
      ^ String.concat ""
          (List.init ((width - 3) / 2) (fun _ -> "\xe2\x94\x80"))
      ^ "\xe2\x94\xac"
      ^ String.concat ""
          (List.init ((width - 2) / 2) (fun _ -> "\xe2\x94\x80"))
      ^ "\xe2\x94\x98"
