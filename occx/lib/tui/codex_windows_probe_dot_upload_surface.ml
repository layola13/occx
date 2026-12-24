(* Windows terminal color probe + Dot image upload/preview.
   Upstream: terminal_capabilities/terminal_probe/windows.rs
   (14 residual declarations) and dot/upload.rs (14) non-test
   bodies at 52baeae.  Win32 syscalls, HTTP and image decoding
   are host hooks; record preservation, bounds, URL policy,
   retry and upload guards/wording follow upstream.  Signed
   storage URLs never carry credentials (separate pool).
   ococ overlap: none direct; registered only. *)

(* ---- terminal_probe/windows.rs ---- *)

let max_windows_probe_records = 64 * 1024
let windows_probe_read_records = 64
let osc_color_query = "\x1b]10;?\x1b\\\x1b]11;?\x1b\\"
let console_window_class = "ConsoleWindowClass"

type input_record = {
  is_key_event : bool;
  key_down : bool;
  unicode_char : int;
  tag : int;
}

(* release_may_be_queued: peek failure keeps guard active. *)
let release_may_be_queued ~peek =
  match peek () with
  | Error _ -> true
  | Ok (count, record) ->
      count = 1 && record.is_key_event && not record.key_down

type wait_result = Wait_signaled | Wait_timeout | Wait_error of string

let wait_for_input ~remaining_ms ~wait =
  if remaining_ms <= 0 then Ok false
  else
    let timeout_ms = max 1 remaining_ms in
    match wait timeout_ms with
    | Wait_signaled -> Ok true
    | Wait_timeout -> Ok false
    | Wait_error e -> Error e

let pending_records ~count =
  match count () with Ok n -> Ok n | Error e -> Error e

(* BufferedConsoleInput *)
type buffered_console_input = {
  records : input_record list;
  bytes : string;
  byte_record_indices : int list;
}

let buffered_empty = { records = []; bytes = ""; byte_record_indices = [] }

let buffered_push buf record =
  let index = List.length buf.records in
  let buf = { buf with records = buf.records @ [ record ] } in
  if not record.is_key_event || not record.key_down then buf
  else if record.unicode_char > 0 && record.unicode_char < 128 then
    { buf with
      bytes = buf.bytes ^ String.make 1 (Char.chr record.unicode_char);
      byte_record_indices = buf.byte_record_indices @ [ index ] }
  else buf

(* preserved_records: omit records inside color-response ranges. *)
let preserved_records buf ~response_ranges =
  let omitted = Array.make (List.length buf.records) false in
  List.iter
    (fun (start, stop) ->
      for byte_index = start to stop - 1 do
        match List.nth_opt buf.byte_record_indices byte_index with
        | Some record_index -> omitted.(record_index) <- true
        | None -> ()
      done)
    (response_ranges buf.bytes);
  List.filteri (fun i _ -> not omitted.(i)) buf.records

(* ConsoleInputReplay *)
type console_input_replay = {
  input : buffered_console_input;
  replayed_records : int;
}

let replay_new = { input = buffered_empty; replayed_records = 0 }

let read_available replay ~pending ~read_records =
  match pending () with
  | Error e -> Error e
  | Ok 0 -> Ok (replay, 0)
  | Ok pending ->
      let max_records =
        min windows_probe_read_records
          (min pending
             (max 0 (max_windows_probe_records
                     - List.length replay.input.records)))
      in
      if max_records = 0 then Ok (replay, 0)
      else
        (match read_records max_records with
         | Error e -> Error e
         | Ok records ->
             let input =
               List.fold_left buffered_push replay.input records
             in
             Ok ({ replay with input }, List.length records))

(* read_until loop step. *)
let read_until_step replay ~colors_of_bytes ~wait_ready =
  match colors_of_bytes replay.input.bytes with
  | Some colors -> `Colors colors
  | None ->
      if List.length replay.input.records >= max_windows_probe_records
         || not wait_ready then `No_colors
      else `Read_more

(* replay(): first drain queued later records (bounded), then
   write preserved in order; WriteZero is an error; clears. *)
let replay_plan replay ~pending_count =
  if replay.input.records = [] then `Nothing
  else
    let drain_budget =
      if replay.replayed_records = 0 then
        min pending_count
          (max 0 (max_windows_probe_records
                  - List.length replay.input.records))
      else 0
    in
    `Drain_then_write drain_budget

let replay_write_step ~written ~remaining =
  if written = 0 && remaining > 0 then Error "WriteZero"
  else Ok written

let replay_cleared _replay = replay_new

(* peek_osc_default_colors loop guard. *)
let peek_step ~pending ~inspected =
  if pending > max_windows_probe_records then `Break
  else if pending = 0 || pending = inspected then `Sleep_min_5ms
  else `Peek pending

let query_osc_default_colors_plan ~framed_paste_enabled =
  if framed_paste_enabled then `Peek else `Replay_read

(* default_colors: OSC first; native palette only for
   ConsoleWindowClass. *)
let default_colors_plan ~output_ok ~osc_colors ~window_class =
  if not output_ok then `None
  else
    match osc_colors with
    | Some colors -> `Osc colors
    | None ->
        if window_class <> Some console_window_class then `None
        else `Console_palette

let decode_color_ref color_ref =
  ( color_ref land 0xff,
    (color_ref lsr 8) land 0xff,
    (color_ref lsr 16) land 0xff )

let decode_console_default_colors attributes color_table =
  let fg_index = attributes land 0x0f in
  let bg_index = (attributes lsr 4) land 0x0f in
  ( decode_color_ref color_table.(fg_index),
    decode_color_ref color_table.(bg_index) )

let query_console_default_colors ~get_info =
  match get_info () with
  | Error e -> Error e
  | Ok (attributes, color_table) ->
      Ok (Some (decode_console_default_colors attributes color_table))

let std_handle ~get =
  match get () with
  | `Null | `Invalid -> Error "last_os_error"
  | `Ok handle -> Ok handle

(* write_all loop step. *)
let write_all_step ~written ~remaining =
  if written = 0 && remaining > 0 then Error "WriteZero"
  else Ok (remaining - written)

(* ---- dot/upload.rs ---- *)

let max_image_bytes = 20 * 1024 * 1024
let max_images = 10
let preview_decoder_permits = 2
let preview_thumbnail_max = (384, 96)
let metadata_limit_bytes = 64 * 1024
let preview_timeout_secs = 20
let upload_timeout_secs = 180

type preview = { pixels_id : int; size : int * int; name : string option }

let preview_eq a b = a.pixels_id = b.pixels_id && a.name = b.name

(* ReceivedFile *)
type received_file = Received_image of preview | Received_label of string

(* RetryDeadline: shared watch cell of optional retry-after ms. *)
type retry_deadline = int option ref

(* decode_upload: try-acquire permit, else None (no queueing). *)
let decode_upload ~permit_available ~spawn bytes name =
  if not permit_available then None
  else Some (spawn bytes (Some name))

let decode_preview_plan ~guess_format_ok ~decode_ok =
  guess_format_ok && decode_ok

(* UploadedImage / UploadResponse *)
type uploaded_image = { id : string; digest : string }
type upload_response = { response_id : string }

type download = Download_content of string | Download_storage of string

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && s.[!i] = ' ' do incr i done;
  while !j >= !i && s.[!j] = ' ' do decr j done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let is_image_type mime =
  let head =
    match String.index_opt mime ';' with
    | Some i -> String.sub mime 0 i
    | None -> mime
  in
  match String.index_opt (trim head) '/' with
  | None -> None
  | Some i ->
      let head = trim head in
      let kind = String.sub head 0 i in
      let subtype =
        String.sub head (i + 1) (String.length head - i - 1)
      in
      let valid_part part =
        String.length part <= 127
        && String.length part > 0
        && (let c = part.[0] in
            (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
            || (c >= '0' && c <= '9'))
        && String.for_all
             (fun c ->
               (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
               || (c >= '0' && c <= '9')
               || String.contains "!#$&^_.+-" c)
             part
      in
      if valid_part kind && valid_part subtype then
        Some (String.lowercase_ascii kind = "image")
      else None

let valid_id id =
  id <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9') || c = '-' || c = '_')
       id

let ends_with s suffix =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(* download_location policy over host-parsed URL parts. *)
type parsed_url = {
  scheme : string;
  host : string option;
  port : int option;
  username : string;
  has_password : bool;
  path : string;
  query : string option;
  origin : string;
}

let download_location ~base ~link ~joined =
  if starts_with link "//" || String.contains link '\\' then None
  else
    match joined with
    | None -> None
    | Some url ->
        if url.username <> "" || url.has_password then None
        else begin
          let first_party =
            url.scheme = "https" && url.port = None
            && (match url.host with
                | Some ("chatgpt.com" | "chatgpt-staging.com") -> true
                | Some host -> ends_with host ".chatgpt-staging.com"
                | None -> false)
          in
          if url.origin = base.origin || first_party then begin
            let base_prefix =
              let p = base.path in
              if ends_with p "/" then
                String.sub p 0 (String.length p - 1)
              else p
            in
            let candidates =
              [ base_prefix; "/backend-api"; "/__codex-api"; "" ]
            in
            let found =
              List.find_map
                (fun prefix ->
                  if starts_with url.path prefix then
                    let path =
                      String.sub url.path (String.length prefix)
                        (String.length url.path - String.length prefix)
                    in
                    let ok =
                      List.mem path
                        [ "/estuary/content"; "/estuary/content/";
                          "/estuary/decryption_proxy" ]
                      || (starts_with path "/estuary/public_content/enc/"
                          && valid_id
                               (String.sub path
                                  (String.length
                                     "/estuary/public_content/enc/")
                                  (String.length path
                                   - String.length
                                       "/estuary/public_content/enc/")))
                    in
                    if ok then Some (prefix, path) else None
                  else None)
                candidates
            in
            match found with
            | None -> None
            | Some (prefix, path) ->
                Some
                  (Download_content
                     (base.origin ^ prefix ^ path
                      ^ (match url.query with
                         | Some q -> "?" ^ q
                         | None -> "")))
          end else if url.scheme = "https" && url.port = None
                      && (match url.host with
                          | Some host ->
                              ends_with host ".oaiusercontent.com"
                              || ends_with host ".blob.core.windows.net"
                          | None -> false)
          then
            Some
              (Download_storage
                 (url.origin ^ url.path
                  ^ (match url.query with Some q -> "?" ^ q | None -> "")))
          else None
        end

(* preview_bytes retry policy: 2 attempts, Retry-After budget
   vs 20s timeout, 1s plain retry delay, server/408/429 retry,
   other non-success or oversize -> None, chunk overflow -> None,
   chunk error -> next attempt. *)
type preview_attempt_outcome =
  | Attempt_bytes of string
  | Attempt_none
  | Attempt_retry

let preview_status_action status =
  if status >= 500 && status < 600 || status = 408 || status = 429 then
    `Retry_with_retry_after
  else if status >= 200 && status < 300 then `Read_body
  else `None

let preview_retry_delay_ms ~attempt ~advised_remaining_ms =
  match advised_remaining_ms with
  | Some remaining ->
      if remaining > preview_timeout_secs * 1000 then `Give_up
      else `Sleep remaining
  | None -> if attempt > 0 then `Sleep 1000 else `No_sleep

(* download_preview plan. *)
let download_preview_plan ~room ~file ~metadata_id ~mime_type ~name
    ~preview_decoded =
  if not (valid_id room) || not (valid_id file) then None
  else if metadata_id <> file then None
  else if is_image_type mime_type = Some true && preview_decoded then
    Some `Image
  else
    match name with Some _ -> Some `Label | None -> None

let metadata_url base room file =
  Printf.sprintf "%s/messaging/rooms/%s/files/%s" base room file

(* upload_image guards and multipart body. *)
let upload_filename_check name =
  let chars = ref 0 and control = ref false in
  String.iter
    (fun c ->
      incr chars;
      if Char.code c < 0x20 || Char.code c = 0x7f then control := true)
    name;
  if !chars <= 128 && not !control then Ok ()
  else Error "Unsupported filename"

let upload_mime ~guessed ~bytes =
  match guessed with
  | Some ("image/png" | "image/jpeg" | "image/webp" | "image/gif" as m) ->
      Ok m
  | _ ->
      if String.length bytes >= 12
         && String.sub bytes 4 4 = "ftyp" then
        match String.sub bytes 8 4 with
        | "heic" | "heix" | "hevc" | "hevx" -> Ok "image/heic"
        | "mif1" | "msf1" -> Ok "image/heif"
        | _ -> Error "Unsupported image format"
      else Error "Unsupported image format"

let multipart_body ~boundary ~name ~mime ~bytes =
  let escaped =
    name
    |> String.split_on_char '\\' |> String.concat "\\\\"
    |> String.split_on_char '"' |> String.concat "\\\""
  in
  Printf.sprintf
    "--%s\r\nContent-Disposition: form-data; name=\"file\"; \
     filename=\"%s\"\r\nContent-Type: %s\r\n\r\n"
    boundary escaped mime
  ^ bytes
  ^ Printf.sprintf "\r\n--%s--\r\n" boundary

(* Completed-prefix reuse: same digest at index -> skip; changed
   digest -> new publication, truncate to index. *)
let upload_reuse_decision completed index digest =
  match List.nth_opt completed index with
  | Some previous when previous.digest = digest -> `Skip
  | Some _ -> `New_publication_truncate index
  | None -> `Upload
