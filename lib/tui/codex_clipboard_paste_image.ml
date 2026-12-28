(* Clipboard paste bodies, round 15: text reader,
   image job, per-platform image readers, HTML.

   Upstream: codex-rs/tui at 52baeae,
   src/clipboard_paste.rs (PastedImages staging,
   PasteImageError, read_clipboard_images,
   clipboard_images, read_clipboard_bitmap error
   mapping, WSL fallback candidate order),
   src/clipboard_paste/text.rs (reader construction,
   WSL Windows reader thread + length framing,
   native_result, validate),
   src/clipboard_paste/image_job.rs (ImageWorker /
   ImageJob), macos.rs (pasteboard item order),
   windows.rs (CF_DIBV5 header repair),
   wsl_image.rs (bounded PNG read), and
   src/clipboard_html.rs (Markdown -> portable HTML
   event filter).  Round 14 transcribed paste path /
   search normalization and format inference; this
   module transcribes the execution bodies behind
   them as pure decisions over injected results.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): ococ tui_input paste folding and
   mini/mini_live frame scheduling are wiring
   targets; ococ has no clipboard image staging,
   pasteboard/DIB readers, or HTML clipboard flavor.
   Reused in code: Codex_clipboard_backend platform
   and timing vocabulary.  Estimate: 0 lines moved. *)

module CB = Codex_clipboard_backend

(* ---- limits ---- *)

let max_user_input_text_chars = 1 lsl 20
(* codex_protocol::user_input::MAX_USER_INPUT_TEXT_CHARS *)
let max_pasted_image_bytes = 1024 * 1024 * 1024 (* 1 GiB *)
let image_job_timeout_ms = 5_000
let windows_reader_frame_cap_bytes =
  max_user_input_text_chars * 4
(* UTF-8 worst case per char; checked on the u32
   length header before allocating the body *)

(* ---- text reader (text.rs) ---- *)

(* reader() is constructed on the clipboard worker,
   never the UI thread.  On Linux+WSL+non-SSH it
   spawns the "wsl-clipboard-reader" thread eagerly
   at construction (warm-up forces the LazyCell);
   the request channel is sync_channel bound 1, so
   at most one Windows reader can be starting or
   running, including on retries.  Every read first
   re-checks SSH: clipboard text is unavailable over
   SSH even if the reader was built locally.  WSL
   never falls back to a separate Linux clipboard. *)
type text_reader_kind =
  | Wsl_windows_reader
  | Native_arboard
  | Android_empty

let text_reader_kind ~platform ~probably_wsl ~ssh_at_build =
  match platform with
  | CB.Android -> Android_empty
  | CB.Linux when probably_wsl && not ssh_at_build ->
      Wsl_windows_reader
  | _ -> Native_arboard

let ssh_text_error = "clipboard text is unavailable over SSH"
let wsl_reader_thread_name = "wsl-clipboard-reader"
let wsl_reader_channel_bound = 1

type text_read_gate =
  | Gate_ssh_error
  | Gate_wsl_channel
  | Gate_native
  | Gate_android_validate_empty

let text_read_gate ~kind ~ssh_now =
  if ssh_now then Gate_ssh_error
  else
    match kind with
    | Wsl_windows_reader -> Gate_wsl_channel
    | Native_arboard -> Gate_native
    | Android_empty -> Gate_android_validate_empty

(* WSL channel send is try_send: a busy or dead
   reader is an immediate error, never a queue.
   The wait is recv_timeout(remaining budget); both
   channel failure modes collapse to the timeout
   wording on the receiving side. *)
let wsl_reader_busy_error =
  "Windows clipboard reader is busy or unavailable"
let clipboard_read_timed_out = "clipboard read timed out"

(* Windows reader thread loop: requests whose
   deadline already passed are skipped silently (no
   response is sent -- the requester has timed out);
   the PowerShell child is (re)started lazily when
   absent; any read error drops the child so a
   partial response is never mistaken for the next
   paste; runtime construction failure is sticky
   ("could not start clipboard reader") while child
   start failure is per-request unavailable. *)
type wsl_reader_step =
  | Skip_expired_request
  | Restart_child
  | Read_via_child
  | Drop_child_after_error
  | Runtime_unavailable
  | Child_unavailable

let wsl_reader_plan ~expired ~runtime_ok ~child_present
    ~read_ok =
  if expired then [ Skip_expired_request ]
  else if not runtime_ok then [ Runtime_unavailable ]
  else
    (if child_present then [] else [ Restart_child ])
    @ [ Read_via_child ]
    @ if read_ok then [] else [ Drop_child_after_error ]

(* Length framing: the reader writes one "\n" to
   trigger Get-Clipboard -Raw, then reads a u32 LE
   byte length and exactly that many UTF-8 bytes.
   Length framing preserves every newline and
   whitespace, including empty text; neither prompt
   nor clipboard contents are evaluated as
   PowerShell.  Oversize is rejected from the
   header alone, before reading the body. *)
type framed_read =
  | Framed_ok of string
  | Framed_oversize
  | Framed_not_utf8
  | Framed_io_error of string
  | Framed_timed_out

let framed_header_verdict size =
  if size > windows_reader_frame_cap_bytes then Framed_oversize
  else Framed_ok ""

let oversize_text_error =
  "clipboard text exceeds the message size limit"
let not_utf8_error = "clipboard text is not UTF-8"

(* native_result: ContentNotAvailable is empty text
   (a clipboard holding only an image pastes as
   nothing, not an error); every other arboard error
   collapses to one generic wording -- the backend
   error detail is deliberately not surfaced. *)
type arboard_text_result =
  | Text_ok of string
  | Text_content_not_available
  | Text_other_error

let char_count s =
  (* chars().count(): Unicode scalar count, not bytes *)
  let n = ref 0 in
  String.iter
    (fun c -> if Char.code c land 0xC0 <> 0x80 then incr n)
    s;
  !n

(* validate: deadline first, then char cap.  An
   expired read reports timeout even if the text
   was also oversize. *)
let validate_text ~now ~deadline text =
  if now >= deadline then Error clipboard_read_timed_out
  else if char_count text > max_user_input_text_chars then
    Error oversize_text_error
  else Ok text

let native_result ~now ~deadline = function
  | Text_ok text -> validate_text ~now ~deadline text
  | Text_content_not_available ->
      validate_text ~now ~deadline ""
  | Text_other_error -> Error "clipboard text is unavailable"

(* ---- PasteImageError ---- *)

type paste_image_error =
  | Clipboard_unavailable of string
  | No_image of string
  | Image_read_failed of string
  | Encode_failed of string
  | Io_error of string
  | Timed_out
  | Cancelled (* Linux only upstream *)

let paste_image_error_message = function
  | Clipboard_unavailable m -> "clipboard unavailable: " ^ m
  | No_image m -> "no image on clipboard: " ^ m
  | Image_read_failed m -> "could not read image: " ^ m
  | Encode_failed m -> "could not encode image: " ^ m
  | Io_error m -> "io error: " ^ m
  | Timed_out -> "clipboard image read timed out"
  | Cancelled -> "clipboard image paste cancelled"

(* allows_text_fallback: only NoImage and
   ImageReadFailed let a text paste proceed; an
   unavailable clipboard, encode/io failure, timeout
   or cancellation is reported, not masked. *)
let allows_text_fallback = function
  | No_image _ | Image_read_failed _ -> true
  | Clipboard_unavailable _ | Encode_failed _ | Io_error _
  | Timed_out | Cancelled -> false

type encoded_image_format = Png | Jpeg | Other

let encoded_format_label = function
  | Png -> "PNG" | Jpeg -> "JPEG" | Other -> "IMG"

(* ---- PastedImages staging ---- *)

(* stage: tempfile prefix "codex-clipboard-", suffix
   from the source extension (lossy, dot-prefixed,
   empty when none); the cleanup guard is handed to
   own() BEFORE the possibly long write, so a
   cancelled job drops it immediately; the copy is
   capped at MAX+1 read so exactly-1GiB succeeds and
   1GiB+1 fails with the limit wording.  register
   publishes only the original basename; the staged
   path stays private.  keep() removes from the map
   and disables cleanup; clear() drops every guard. *)
let staged_temp_prefix = "codex-clipboard-"
let staged_suffix extension =
  match extension with
  | Some ext -> "." ^ ext
  | None -> ""

let stage_size_verdict bytes_copied =
  if bytes_copied > max_pasted_image_bytes then
    Error "image exceeds the 1 GiB input limit"
  else Ok ()

(* stage_images: PNG-encode one at a time, deduct
   from a shared 1GiB remaining budget with checked
   subtraction (the batch total, not per-image);
   own() per path before its write; the caller
   discards the whole batch on any error. *)
let stage_batch_budget sizes =
  let rec go remaining = function
    | [] -> Ok ()
    | size :: rest ->
        if size > remaining then
          Error "pasted images exceed the 1 GiB input limit"
        else go (remaining - size) rest
  in
  go max_pasted_image_bytes sizes

(* ---- read_clipboard_images / clipboard_images ---- *)

(* File list first (unwrap_or_default: a file-list
   error is an empty list, not a failure), each file
   gated by keep_reading via take_while; non-files
   and undecodable files are skipped silently.  The
   bitmap is read only if NO file decodes -- a
   clipboard bitmap may be a preview of the copied
   files.  The first image is recognized before
   model support is checked so text pastes still
   fall back.  Android: constant unavailable. *)
type image_source_plan =
  | Files_then_bitmap_if_none
  | Android_unsupported

let image_source_plan ~platform =
  match platform with
  | CB.Android -> Android_unsupported
  | _ -> Files_then_bitmap_if_none

let android_image_error =
  "clipboard image paste is unsupported on Android"

let bitmap_needed ~decoded_files = decoded_files = 0

(* read_clipboard_bitmap error mapping, exact:
   macOS pasteboard reader first (Some wins), then
   Windows DIB repair (Some result wins, including
   its errors), then arboard get_image.  Linux
   Unknown/ConversionFailure (xclip answering PNG
   with a text type, malformed PNG beside text) is
   ImageReadFailed; Windows/Linux other errors
   except ContentNotAvailable are
   ClipboardUnavailable; everything else -- notably
   macOS ContentNotAvailable -- is NoImage. *)
type arboard_image_error =
  | Img_unknown
  | Img_conversion_failure
  | Img_content_not_available
  | Img_other of string

let bitmap_error ~platform err =
  let detail =
    match err with
    | Img_other m -> m
    | Img_unknown -> "unknown"
    | Img_conversion_failure -> "conversion failure"
    | Img_content_not_available -> "content not available"
  in
  if
    platform = CB.Linux
    && (err = Img_unknown || err = Img_conversion_failure)
  then Image_read_failed detail
  else if
    (platform = CB.Windows || platform = CB.Linux)
    && err <> Img_content_not_available
  then Clipboard_unavailable detail
  else No_image detail

(* RGBA buffer whose length does not match w*h*4 is
   EncodeFailed "invalid RGBA buffer", not NoImage. *)
let rgba_verdict ~width ~height ~bytes =
  if bytes = width * height * 4 then Ok ()
  else Error (Encode_failed "invalid RGBA buffer")

(* ---- macOS pasteboard order (macos.rs) ---- *)

(* Items in pasteboard order; per item, PNG is
   preferred even when not first advertised (decode
   failure falls through to the type walk, not to
   the next item); JPEG and TIFF respect owner
   order, and meeting TIFF before a decodable JPEG
   returns None for the WHOLE pasteboard -- arboard
   reads the first TIFF, so the fallback must not
   be pre-empted by a later item's PNG either.
   Wait: the TIFF return exits first_image entirely,
   so item order dominates across items. *)
type pasteboard_type = Public_png | Public_jpeg | Public_tiff
  | Other_type of string

type macos_verdict =
  | Macos_decoded of [ `Png | `Jpeg ]
  | Macos_defer_to_arboard (* TIFF met, or nothing found *)

let macos_first_image items =
  let rec walk_items = function
    | [] -> Macos_defer_to_arboard
    | (types, png_decodes, jpeg_decodes) :: rest ->
        if List.mem Public_png types && png_decodes then
          Macos_decoded `Png
        else
          let rec walk_types = function
            | [] -> walk_items rest
            | Public_tiff :: _ -> Macos_defer_to_arboard
            | Public_jpeg :: tl ->
                if jpeg_decodes then Macos_decoded `Jpeg
                else walk_types tl
            | _ :: tl -> walk_types tl
          in
          walk_types types
  in
  walk_items items

(* ---- Windows CF_DIBV5 repair (windows.rs) ---- *)

let bmp_header_bytes = 14
let v5_header_bytes = 124

(* Gate: clipboard opened with 5 attempts; if the
   registered "PNG" format is available, or CF_DIBV5
   is not, defer to arboard (None).  decode_bitmap
   only handles 32-bit BI_BITFIELDS (compression 3)
   V5 headers with no color table and no embedded
   profile; anything else defers.  Short pixel data
   is a hard ImageReadFailed (arboard could allocate
   the declared buffer before noticing), as is a
   file size past u32; a decode Limits error is
   hard (retrying via arboard would bypass the
   allocation limit), other decode errors defer. *)
type dib_header = {
  header_size : int;
  bits_per_pixel : int;
  compression : int;
  colors_used : int;
  profile_data : int;
  profile_size : int;
  width : int;
  height_signed : int;
}

let dib_gate h =
  h.header_size = v5_header_bytes
  && h.bits_per_pixel = 32
  && h.compression = 3
  && h.colors_used = 0
  && h.profile_data = 0
  && h.profile_size = 0

(* Pixel offset: BMP header + V5 header, plus 12 mask
   bytes iff there is at least 12 bytes of spare
   padding AND the data starts with the three masks
   (repeated masks preferred: indistinguishable
   layouts resolve to the producer-compatible one).
   Height is unsigned_abs of the signed field
   (top-down bitmaps). *)
let dib_pixel_offset ~spare ~data_starts_with_masks =
  bmp_header_bytes + v5_header_bytes
  + if spare >= 12 && data_starts_with_masks then 12 else 0

let dib_pixels h = h.width * abs h.height_signed * 4

type dib_verdict =
  | Dib_defer
  | Dib_hard_error of string
  | Dib_decode_at_offset of int

let dib_verdict h ~data_len ~data_starts_with_masks
    ~total_len =
  if not (dib_gate h) then Dib_defer
  else
    let pixels = dib_pixels h in
    if data_len < pixels then
      Dib_hard_error "incomplete bitmap pixel data"
    else if total_len > 0xFFFF_FFFF then
      Dib_hard_error "bitmap exceeds the BMP file size limit"
    else
      Dib_decode_at_offset
        (dib_pixel_offset ~spare:(data_len - pixels)
           ~data_starts_with_masks)

(* ---- WSL image fallback ---- *)

(* try_wsl_clipboard_fallback: only on WSL and only
   for ClipboardUnavailable / NoImage /
   ImageReadFailed; the original error is returned
   unchanged when no candidate yields a PNG with
   readable dimensions.  Candidate order: PATH
   powershell.exe, pwsh, powershell, pwsh.exe, then
   installed WindowsPowerShell 5.1 and PowerShell 7
   locations resolved in-child via wslpath/mountpoint
   (skipping a candidate identical to the PATH one).
   Every candidate runs from cwd "/" with
   -NoProfile -Command <script>, sharing the paste
   deadline; a candidate exiting non-zero or with
   non-PNG output continues to the next. *)
let wsl_fallback_eligible ~probably_wsl err =
  probably_wsl
  &&
  match err with
  | Clipboard_unavailable _ | No_image _
  | Image_read_failed _ -> true
  | Encode_failed _ | Io_error _ | Timed_out | Cancelled ->
      false

let wsl_image_candidates =
  [ "powershell.exe"; "pwsh"; "powershell"; "pwsh.exe";
    "Windows/System32/WindowsPowerShell/v1.0/powershell.exe";
    "Program Files/PowerShell/7/pwsh.exe" ]

(* wsl_image::read_command: deadline and cancel are
   checked before spawn; biased select prefers
   cancel, then deadline, then the read; stdout is
   read up to limit, and one extra byte past the
   limit is the limit error (exactly-limit succeeds
   if EOF); non-zero exit is None (try next), not
   an error; any error reaps the helper including
   children that inherited stdout. *)
type wsl_image_read =
  | Wsl_png of int (* byte length *)
  | Wsl_no_output (* non-zero exit: next candidate *)
  | Wsl_limit_error of int
  | Wsl_timed_out
  | Wsl_cancelled

let wsl_image_verdict ~bytes_read ~extra_byte ~exit_success
    ~limit =
  if bytes_read = limit && extra_byte then
    Wsl_limit_error limit
  else if exit_success then Wsl_png bytes_read
  else Wsl_no_output

(* ---- image job (image_job.rs) ---- *)

(* One session-owned reader: start refuses while a
   previous job is still running (channel Empty)
   with ClipboardUnavailable "image read is still
   busy" -- an uninterruptible native read cannot
   start a backlog.  The job owns cancellation
   (drop guard) and the staged files; Progress::
   Writing hands each TempPath over before its
   write.  Progress::done converts a late Ok to
   TimedOut.  On Linux the WSL fallback runs inside
   the same job/deadline.  Drop cancels and waits
   at most 250ms for subprocess cleanup. *)
type image_worker_state = Image_idle | Image_running
  | Image_finished_unpolled

let image_start state =
  match state with
  | Image_running ->
      Error
        (Clipboard_unavailable "image read is still busy")
  | Image_idle | Image_finished_unpolled -> Ok ()

let image_progress_done ~now ~deadline result =
  match result with
  | Ok () when now >= deadline -> Error Timed_out
  | _ -> result

(* ImageJob::poll: deadline check first (even a
   queued Done loses to an expired deadline);
   Writing entries accumulate; Done(Ok) returns the
   accumulated files; disconnect is IoError
   "image worker stopped"; Empty is None and
   re-arms the frame at the deadline. *)
type image_poll_event =
  | Poll_writing
  | Poll_done_ok
  | Poll_done_error of paste_image_error
  | Poll_disconnected
  | Poll_empty

let image_poll ~now ~deadline event =
  if now >= deadline then Some (Error Timed_out)
  else
    match event with
    | Poll_writing | Poll_empty -> None
    | Poll_done_ok -> Some (Ok ())
    | Poll_done_error e -> Some (Error e)
    | Poll_disconnected ->
        Some (Error (Io_error "image worker stopped"))

let image_thread_name = "clipboard-image"

(* ---- clipboard HTML (clipboard_html.rs) ---- *)

(* Event filter over pulldown-cmark with
   strikethrough + tables only: raw HTML (block and
   inline) becomes escaped Text; images vanish
   entirely (start and end) leaving alt text as
   ordinary text events, so pasting cannot trigger
   remote requests; link destinations pass the web
   policy -- allowed destinations are reserialized,
   disallowed links lose their tag and gain a
   trailing " (destination)" text at the end event,
   with a stack so nested/image-in-link shapes stay
   balanced.  Fences are unwrapped before parsing.
   The original Markdown stays the plain flavor. *)
type html_event =
  | Html_raw of string
  | Inline_html of string
  | Image_start
  | Image_end
  | Link_start of string (* destination *)
  | Link_end
  | Other_event of string

type html_out_event =
  | Out_text of string
  | Out_link_start of string
  | Out_link_end
  | Out_other of string

let html_filter ~web_destination events =
  let stack = ref [] in
  List.filter_map
    (fun event ->
      match event with
      | Html_raw t | Inline_html t -> Some (Out_text t)
      | Image_start | Image_end -> None
      | Link_start dest -> (
          match web_destination dest with
          | Some allowed ->
              stack := None :: !stack;
              Some (Out_link_start allowed)
          | None ->
              stack := Some dest :: !stack;
              None)
      | Link_end -> (
          match !stack with
          | Some dest :: rest ->
              stack := rest;
              Some (Out_text (" (" ^ dest ^ ")"))
          | None :: rest ->
              stack := rest;
              Some Out_link_end
          | [] -> Some Out_link_end)
      | Other_event t -> Some (Out_other t))
    events

let html_parser_options = [ "ENABLE_STRIKETHROUGH"; "ENABLE_TABLES" ]

(* ---- corners ---- *)

let corner_validate =
  validate_text ~now:10 ~deadline:10 "x"
  = Error clipboard_read_timed_out
  && native_result ~now:0 ~deadline:10
       Text_content_not_available = Ok ""
  && native_result ~now:0 ~deadline:10 Text_other_error
     = Error "clipboard text is unavailable"
  && char_count "héllo" = 5
  && framed_header_verdict windows_reader_frame_cap_bytes
     = Framed_ok ""
  && framed_header_verdict (windows_reader_frame_cap_bytes + 1)
     = Framed_oversize

let corner_bitmap_error =
  bitmap_error ~platform:CB.Linux Img_unknown
  = Image_read_failed "unknown"
  && bitmap_error ~platform:CB.Linux
       Img_content_not_available
     = No_image "content not available"
  && bitmap_error ~platform:CB.Windows (Img_other "x")
     = Clipboard_unavailable "x"
  && bitmap_error ~platform:CB.Macos (Img_other "x")
     = No_image "x"

let corner_macos =
  macos_first_image
    [ ([ Public_tiff; Public_png ], true, false) ]
  = Macos_decoded `Png
(* PNG preferred even after TIFF in the type list *)
  && macos_first_image
       [ ([ Public_tiff; Public_jpeg ], false, true);
         ([ Public_png ], true, false) ]
     = Macos_defer_to_arboard
(* TIFF met first: whole pasteboard defers *)
  && macos_first_image
       [ ([ Public_jpeg; Public_tiff ], false, true) ]
     = Macos_decoded `Jpeg

let corner_dib =
  let h =
    { header_size = 124; bits_per_pixel = 32;
      compression = 3; colors_used = 0; profile_data = 0;
      profile_size = 0; width = 2; height_signed = -2 }
  in
  dib_pixels h = 16
  && dib_verdict h ~data_len:15 ~data_starts_with_masks:false
       ~total_len:200
     = Dib_hard_error "incomplete bitmap pixel data"
  && dib_verdict h ~data_len:28 ~data_starts_with_masks:true
       ~total_len:200
     = Dib_decode_at_offset (14 + 124 + 12)
  && dib_verdict h ~data_len:20 ~data_starts_with_masks:true
       ~total_len:200
     = Dib_decode_at_offset (14 + 124)
(* spare 4 < 12: masks cannot be repeated *)
  && dib_verdict { h with compression = 0 } ~data_len:100
       ~data_starts_with_masks:false ~total_len:200
     = Dib_defer

let corner_html =
  html_filter
    ~web_destination:(fun d ->
      if String.length d > 8 && String.sub d 0 8 = "https://"
      then Some d
      else None)
    [ Link_start "https://example.com"; Other_event "ok";
      Link_end; Link_start "file:///etc/passwd";
      Other_event "bad"; Link_end; Html_raw "<b>";
      Image_start; Other_event "alt"; Image_end ]
  = [ Out_link_start "https://example.com"; Out_other "ok";
      Out_link_end; Out_other "bad";
      Out_text " (file:///etc/passwd)"; Out_text "<b>";
      Out_other "alt" ]

(* ---- deciding goldens (registered, not run) ---- *)

type golden_case = {
  id : string;
  source : string;
  probe : string;
  pinned : string;
  alternative : string;
}

let golden_cases =
  [ { id = "paste-wsl-framed-reader-whitespace";
      source = "WSL oracle";
      probe = "clipboard text with trailing newlines / empty";
      pinned = "length framing preserves bytes exactly";
      alternative = "line-based read trims trailing newline" };
    { id = "paste-macos-tiff-deferral";
      source = "macOS oracle pasteboard";
      probe = "item offering TIFF before JPEG, PNG in item 2";
      pinned = "whole pasteboard defers to arboard TIFF";
      alternative = "later item PNG wins" };
    { id = "paste-windows-dibv5-mask-offset";
      source = "Windows oracle / upstream windows_tests";
      probe = "32-bit BI_BITFIELDS DIBV5 with repeated masks";
      pinned = "offset skips masks only with >=12 spare";
      alternative = "headerless decoder skips masks always" };
    { id = "paste-image-job-busy-no-backlog";
      source = "upstream image_job tests / oracle pty";
      probe = "second image paste during stuck native read";
      pinned = "ClipboardUnavailable still-busy, no queue";
      alternative = "second read queues behind the first" };
    { id = "paste-html-rich-flavor";
      source = "upstream clipboard_html_tests";
      probe = "markdown with raw HTML, image, file link";
      pinned =
        "HTML escaped, image alt only, file link visible \
         as text with destination";
      alternative = "raw HTML or remote image pasted live" } ]

let golden_ids_unique =
  let ids = List.map (fun c -> c.id) golden_cases in
  List.length ids = List.length (List.sort_uniq compare ids)
