(* Precision corners, round 20: sidebar_file.rs
   (+ linux.rs / windows.rs / macOS perform plans) and
   sidebar_image.rs paint geometry.
   Transcription only (hard rule).  ococ reuse
   (header-named, no dune dep): mini/mini_live,
   tui_notty paint/OSC/image lifecycle, tui_input,
   tui_dialog picker, permission.ml hybrid popup,
   tui_util width/grapheme.  ococ has no desktop
   portal/LaunchServices/ShellExecute file handoff
   and no sidebar image document; new-written codex
   surface.  Estimate: 0 lines moved.  Registered
   approximations: PathUri as string, metadata
   injected, image decode/thumbnail injected (image
   crate), platform calls as plans. *)

(* SAFE_WORKSPACE_EXTENSIONS (terminal_hyperlinks.rs,
   copied 1:1). *)
let safe_workspace_extensions =
  [ "rs"; "go"; "c"; "cc"; "cpp"; "h"; "hpp"; "java";
    "kt"; "swift"; "toml"; "json"; "yaml"; "yml"; "md";
    "txt"; "css" ]

type viewer = Default | Preview | Sidebar_only
(* Sidebar_only is Windows-only upstream. *)

type action = Open | Open_default | Open_browser | Reveal

(* Path extension: final component after last '.'; a
   leading-dot file has no extension (Rust Path). *)
let path_extension path =
  let base =
    match String.rindex_opt path '/' with
    | Some i ->
        String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  match String.rindex_opt base '.' with
  | Some 0 -> None
  | Some i ->
      Some
        (String.sub base (i + 1)
           (String.length base - i - 1))
  | None -> None

let path_file_stem path =
  let base =
    match String.rindex_opt path '/' with
    | Some i ->
        String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  match String.rindex_opt base '.' with
  | Some 0 -> base
  | Some i -> String.sub base 0 i
  | None -> base

let path_file_name path =
  match String.rindex_opt path '/' with
  | Some i ->
      String.sub path (i + 1) (String.length path - i - 1)
  | None -> path

(* default_action: transcript-click destination.
   Unlisted files (source/Markdown/tabular) stay in
   the sidebar (None). *)
let default_action path image_preview =
  match path_extension path with
  | None -> None
  | Some ext -> (
      match String.lowercase_ascii ext with
      | "html" | "htm" -> Some Open_browser
      | "png" | "jpg" | "jpeg" | "webp" ->
          if image_preview then None else Some Open_default
      | "svg" | "gif" | "heic" | "heif" | "tif" | "tiff"
      | "bmp" | "avif" | "pdf" | "doc" | "docx" | "odt"
      | "rtf" | "xls" | "xlsx" | "ods" | "ppt" | "pptx"
      | "odp" | "mp4" | "mov" | "webm" | "mkv" | "m4v"
      | "avi" | "mp3" | "wav" | "m4a" | "ogg" | "flac"
      | "aac" ->
          Some Open_default
      | "zip" | "tar" | "gz" | "tgz" | "7z" | "rar" | "exe"
      | "app" | "dmg" | "pkg" | "msi" | "msix" | "command" ->
          Some Reveal
      | "xz" -> (
          match path_extension (path_file_stem path) with
          | Some inner
            when String.lowercase_ascii inner = "tar" ->
              Some Reveal
          | _ -> None)
      | _ -> None)

(* transcript_action: source locations (PreviewTarget
   <> Unknown) always navigate in the reader. *)
type preview_target = Unknown | Known_target

let transcript_action target path image_preview =
  if target <> Unknown then None
  else default_action path image_preview

(* LocalFile identity: unix (dev, ino, ctime,
   ctime_nsec); windows (volume serial, file index,
   last_write_time, file_size). *)
type local_file = {
  identity : int64 * int64 * int64 * int64;
  viewer : viewer option;
}

(* matches(): a preview-restricted file is never
   upgraded; viewer=None on self forces current None
   before equality. *)
let local_file_matches self current =
  let current =
    if self.viewer = None then { current with viewer = None }
    else current
  in
  self = current

type platform = Linux | Macos | Windows | Other_platform

(* actions(): 'o' open label by viewer/platform, then
   'f' reveal label by platform. *)
let local_file_actions platform file =
  let open_label =
    match file.viewer with
    | None | Some Sidebar_only -> None
    | Some (Default | Preview) when platform = Linux ->
        Some "open with…"
    | Some Default when platform = Windows ->
        Some "open in Notepad"
    | Some Default -> Some "open"
    | Some Preview -> Some "open in Preview"
  in
  let reveal =
    match platform with
    | Windows -> "show in Explorer"
    | Linux -> "show in folder"
    | _ -> "show in Finder"
  in
  (match open_label with
   | Some label -> [ ('o', label, Open) ]
   | None -> [])
  @ [ ('f', reveal, Reveal) ]

(* from_cap_metadata (non-Windows): file, or macOS .app
   bundle dir; viewer by extension table, then safe
   extensions, then sidebar image <= 50MiB -> Preview;
   executable bit or control chars in name clear the
   viewer. *)
type metadata = {
  is_file : bool;
  is_dir : bool;
  len : int64;
  mode : int;
  dev : int64;
  ino : int64;
  ctime : int64;
  ctime_nsec : int64;
}

let has_control s =
  let rec go i =
    i < String.length s
    && (Char.code s.[i] < 0x20 || Char.code s.[i] = 0x7f
       || go (i + 1))
  in
  go 0

let supports_image_path path =
  (* sidebar_image::supports_path, below. *)
  match String.rindex_opt path '.' with
  | None -> false
  | Some i ->
      let ext =
        String.lowercase_ascii
          (String.sub path (i + 1)
             (String.length path - i - 1))
      in
      List.mem ext
        [ "png"; "jpg"; "jpeg"; "gif"; "webp" ]

let from_metadata platform path meta =
  let bundle =
    platform = Macos && meta.is_dir
    && (match path_extension path with
        | Some ext -> String.lowercase_ascii ext = "app"
        | None -> false)
  in
  if (not meta.is_file) && not bundle then None
  else
    let name = path_file_name path in
    if name = "" then None
    else
      let ext =
        match path_extension path with
        | Some ext -> String.lowercase_ascii ext
        | None -> ""
      in
      let viewer =
        match ext with
        | "webm" | "mp4" | "m4v" | "mov" | "mkv" | "mp3"
        | "m4a" | "wav" | "pdf" | "csv" | "markdown"
        | "docx" | "xlsx" | "pptx" ->
            Some Default
        | _ when List.mem ext safe_workspace_extensions ->
            Some Default
        | _
          when supports_image_path name
               && meta.len <= Int64.shift_left 50L 20 ->
            Some Preview
        | _ -> None
      in
      let viewer =
        if meta.mode land 0o111 <> 0 then None else viewer
      in
      let viewer =
        if has_control name then None else viewer
      in
      Some
        { identity =
            (meta.dev, meta.ino, meta.ctime, meta.ctime_nsec);
          viewer }

(* inspect_transcript (unix): default_action must
   still equal the requested action; executable files
   are never launched except Reveal. *)
let inspect_transcript_ok path action mode =
  default_action path false = Some action
  && (action = Reveal || mode land 0o111 = 0)

(* for_preview: Preview viewer survives only when the
   document actually decoded as an image. *)
type document_content =
  | Doc_text
  | Doc_image
  | Doc_directory of (int64 * int64) * (bool * string) list
  | Doc_error

let for_preview file result =
  if file.viewer = Some Preview && result <> Doc_image then
    { file with viewer = None }
  else file

(* ---- macOS perform plan ---- *)

let macos_viewers =
  [ "/System/Applications/Preview.app";
    "/System/Applications/TextEdit.app";
    "/System/Applications/QuickTime Player.app";
    "/System/Applications/Music.app";
    "/Applications/VLC.app";
    "/Applications/IINA.app";
    "/Applications/Visual Studio Code.app";
    "/Applications/Xcode.app";
    "/Applications/Pages.app";
    "/Applications/Numbers.app";
    "/Applications/Keynote.app";
    "/Applications/Microsoft Word.app";
    "/Applications/Microsoft Excel.app";
    "/Applications/Microsoft PowerPoint.app" ]

let installed_viewer app =
  let starts prefix =
    String.length app >= String.length prefix
    && String.sub app 0 (String.length prefix) = prefix
  in
  starts "/Applications" || starts "/System/Applications"
  || starts
       "/System/Volumes/Preboot/Cryptexes/App/System/Applications"

type macos_plan =
  | Mac_reveal (* /usr/bin/open -R -- <file-reference-url> *)
  | Mac_open_app of string (* open -a <app> -- <url> *)
  | Mac_error of string

(* open_command decision core: identity rechecked on
   both the path and the resolved file-reference URL
   before and after app lookup; canceled ->
   "Request canceled"; Finder alias (or unknown alias
   state) -> "Cannot open an alias" for non-Reveal;
   Preview viewer pins Preview.app; OpenBrowser asks
   LaunchServices for the https handler; Open requires
   the allowlisted viewer; other actions require an
   installed viewer; cwd "/" and no shell/PATH. *)
let macos_plan ~action ~viewer ~identity_ok ~canceled
    ~alias_state ~handler_app =
  if not identity_ok then Mac_error "File changed. Reopen preview."
  else if canceled then Mac_error "Request canceled"
  else
    match action with
    | Reveal -> Mac_reveal
    | Open | Open_browser | Open_default -> (
        match alias_state with
        | `Alias | `Unknown -> Mac_error "Cannot open an alias"
        | `Not_alias -> (
            if action = Open && viewer = Some Preview then
              Mac_open_app "/System/Applications/Preview.app"
            else
              match (action, viewer) with
              | Open, Some Default | Open_browser, _
              | Open_default, _ -> (
                  match handler_app with
                  | None ->
                      Mac_error "No supported app. Use Finder."
                  | Some app ->
                      let ok =
                        if action = Open then
                          List.mem app macos_viewers
                        else installed_viewer app
                      in
                      if ok then Mac_open_app app
                      else
                        Mac_error
                          "No supported app. Use Finder.")
              | _ -> Mac_error "Could not open file"))

let macos_perform_error = function
  | Reveal -> "Could not show in Finder"
  | Open | Open_browser | Open_default -> "Could not open file"

let other_platform_perform_error = "Desktop actions unavailable"

(* ---- linux.rs portal plan ---- *)

let chooser_timeout_s = 120
let portal_unavailable = "Desktop portal unavailable"
let portal_monitoring = "File monitoring unavailable"
let portal_changed = "File changed. Reopen preview."
let portal_name = "org.freedesktop.portal.Desktop"
let portal_object = "/org/freedesktop/portal/desktop"
let portal_open_uri = "org.freedesktop.portal.OpenURI"

(* GuardedFile::open: O_NOFOLLOW|O_NONBLOCK|O_NOCTTY;
   ELOOP/ENOENT/ENOTDIR -> CHANGED, else "Cannot open
   file"; inotify IN_NONBLOCK|IN_CLOEXEC; watches:
   fd path IN_MOVE_SELF|IN_DELETE_SELF|IN_ATTRIB|
   IN_MODIFY, each ancestor IN_MOVE_SELF|
   IN_DELETE_SELF|IN_ONLYDIR|IN_DONT_FOLLOW; recheck
   fd metadata, symlink metadata, resolved link. *)
let guarded_open_error errno_name =
  match errno_name with
  | "ELOOP" | "ENOENT" | "ENOTDIR" -> portal_changed
  | _ -> "Cannot open file"

(* perform: session bus must be Unix transport;
   subscribe NameOwnerChanged before activation;
   OpenURI version >= 3; owner pinned from reply
   sender; method by action (Open needs viewer, sets
   ask=true); guarded open on detached thread holding
   the sole permit; biased select: file change beats
   portal reply; watcher task ends on change / owner
   loss / caller drop (non-Open) / Response / 120s,
   then Request.Close under 1s; Open returns Ok at
   submission, others await outcome. *)
type portal_method = Open_directory | Open_file of bool
(* bool = ask option *)

let portal_method action viewer =
  match action with
  | Reveal -> Ok Open_directory
  | Open_default | Open_browser -> Ok (Open_file false)
  | Open when viewer <> None -> Ok (Open_file true)
  | Open -> Error "Cannot open this file"

let portal_version_ok version = version >= 3

(* portal_outcome: 0 success, 1 deliberate cancel ->
   Ok; else error.  Malformed body -> UNAVAILABLE. *)
let portal_outcome code =
  match code with
  | Some (0 | 1) -> Ok ()
  | Some _ -> Error "Desktop could not open file"
  | None -> Error portal_unavailable

type portal_watch_end =
  | Watch_file_changed
  | Watch_owner_lost
  | Watch_caller_dropped
  | Watch_response
  | Watch_timeout

(* Close is sent except on owner loss and response. *)
let portal_sends_close = function
  | Watch_file_changed | Watch_caller_dropped
  | Watch_timeout ->
      true
  | Watch_owner_lost | Watch_response -> false

let portal_close_timeout_s = 1

(* ---- windows.rs plan ---- *)

(* inspect: dunce-simplified absolute disk path on a
   DRIVE_FIXED (3) drive; each normal component rejects
   ':' ',' '"', trailing space/dot, control chars, and
   reparse points; metadata-only open FILE_SHARE_READ
   + FILE_FLAG_OPEN_REPARSE_POINT; file, not reparse;
   nonzero file index; viewer only <= 8MiB: html/htm
   SidebarOnly, safe extensions Default. *)
let drive_fixed = 3
let windows_viewer_size_cap = Int64.shift_left 8L 20

let windows_component_ok name is_reparse =
  let contains c = String.contains name c in
  name <> ""
  && not (contains ':' || contains ',' || contains '"')
  && not
       (String.ends_with ~suffix:" " name
       || String.ends_with ~suffix:"." name)
  && not (has_control name)
  && not is_reparse

let windows_viewer path len =
  if len > windows_viewer_size_cap then None
  else
    match path_extension path with
    | None -> None
    | Some ext -> (
        match String.lowercase_ascii ext with
        | "html" | "htm" -> Some Sidebar_only
        | ext when List.mem ext safe_workspace_extensions ->
            Some Default
        | _ -> None)

(* pin_text_preview: Default|SidebarOnly only; pin_path
   opens ancestors drive-down (FILE_TRAVERSE,
   FILE_SHARE_READ, OpenExisting, no reparse) then
   re-inspects and requires exact identity. *)
let pin_text_preview_ok viewer =
  viewer = Some Default || viewer = Some Sidebar_only

type windows_plan =
  | Win_reveal (* explorer.exe /select, <path> *)
  | Win_notepad (* System32/notepad.exe <path> *)
  | Win_browser (* registered browser, file URL *)
  | Win_shell_open (* ShellExecuteExW verb open, class .ext *)
  | Win_error of string

(* perform: SHGetFolderPathW CSIDL_WINDOWS into a
   260-unit buffer; Reveal/Open pin by re-inspect +
   cancel check, spawn with cwd = Windows dir,
   WaitForInputIdle 5000ms; OpenBrowser/OpenDefault
   pin ancestors first, cancel -> CHANGED; shell open
   masks CLASSNAME|NOASYNC|FLAG_NO_UI, COM apartment
   threaded + DISABLE_OLE1DDE, balanced uninit. *)
let windows_plan ~action ~viewer =
  match action with
  | Reveal -> Win_reveal
  | Open when viewer = Some Default -> Win_notepad
  | Open -> Win_error "Could not open file"
  | Open_browser -> Win_browser
  | Open_default -> Win_shell_open

let windows_wait_input_idle_ms = 5000
let windows_path_buffer_units = 260

(* ---- sidebar_image.rs ---- *)

let max_preview_edge = 768

(* ImageFormat::from_extension + supported filter:
   PNG/JPEG/GIF/WebP only.  Extension is the text
   after the last '.' in the whole path string
   (rsplit_once), so "a.b/png" has extension "b/png"
   and is unsupported. *)
let image_format_of_extension ext =
  match String.lowercase_ascii ext with
  | "png" -> Some "PNG"
  | "jpg" | "jpeg" -> Some "JPEG"
  | "gif" -> Some "GIF"
  | "webp" -> Some "WEBP"
  | _ -> None

let supports_path path =
  match String.rindex_opt path '.' with
  | None -> false
  | Some i ->
      let ext =
        String.sub path (i + 1) (String.length path - i - 1)
      in
      image_format_of_extension ext <> None

(* decode: guess_format filtered to supported, else
   "Unsupported image format"; label
   "<EXT0> · <w> × <h>" with first extension
   uppercased (jpg -> JPG); raster thumbnailed to
   MAX_PREVIEW_EDGE when either edge exceeds it. *)
let unsupported_image_format = "Unsupported image format"

let image_label format width height =
  let ext0 =
    match format with
    | "JPEG" -> "JPG"
    | other -> other
  in
  Printf.sprintf "%s · %d × %d" ext0 width height

let raster_thumbnail_needed width height =
  width > max_preview_edge || height > max_preview_edge

type image_protocol = Kitty | Kitty_local_file | Sixel

(* terminal_capabilities/images.rs: only Kitty. *)
let protocol_survives_history_insertion = function
  | Kitty -> true
  | Kitty_local_file | Sixel -> false

(* paint geometry: label row dim; available rows =
   height - 1 - (height > 2); tmux virtual placements
   cap rows at 6; empty body -> None; protocol/cell
   size: missing cell size defaults (8,16) except
   Sixel, which paints unavailable; KittyLocalFile
   uploads directly as Kitty (pixels, no temp PNG)
   while survives flag keeps the original protocol's;
   max pixel box Sixel (160,80), Kitty source size;
   scale = min(box/source, 1); pixel size rounded,
   at least 1; columns/rows ceil by cell; fitted
   cache keyed on protocol/survives/cell/columns/
   rows; placement centred, first_row 0, no file. *)
type paint_plan =
  | Paint_empty
  | Paint_unavailable of (int * int * int * int)
  | Paint_image of {
      protocol : image_protocol;
      survives : bool;
      columns : int;
      rows : int;
      pixel_width : int;
      pixel_height : int;
      area : int * int * int * int;
      refit : bool;
    }

let ceil_div a b = (a + b - 1) / b

let paint_plan ~area:(ax, ay, aw, ah) ~protocol ~cell_size
    ~virtual_base ~source:(width, height) ~fitted =
  let available_rows =
    max 0 (ah - 1 - if ah > 2 then 1 else 0)
  in
  let rows =
    if virtual_base then min available_rows 6
    else available_rows
  in
  let body = (ax, ay + 1, aw, rows) in
  if aw = 0 || rows = 0 then Paint_empty
  else
    let resolved =
      match protocol with
      | None -> None
      | Some p -> (
          match cell_size with
          | Some size -> Some (p, size)
          | None ->
              if p <> Sixel then Some (p, (8, 16)) else None)
    in
    match resolved with
    | None -> Paint_unavailable body
    | Some (protocol, (cw, ch)) ->
        let survives =
          protocol_survives_history_insertion protocol
        in
        let protocol =
          match protocol with
          | Kitty_local_file -> Kitty
          | other -> other
        in
        let max_width, max_height =
          match protocol with
          | Sixel -> (160, 80)
          | Kitty | Kitty_local_file -> (width, height)
        in
        let scale =
          min
            (float_of_int (min (aw * cw) max_width)
            /. float_of_int width)
            (float_of_int (min (rows * ch) max_height)
            /. float_of_int height)
          |> min 1.0
        in
        let pixel_width =
          max 1
            (int_of_float
               (Float.round (float_of_int width *. scale)))
        in
        let pixel_height =
          max 1
            (int_of_float
               (Float.round (float_of_int height *. scale)))
        in
        let columns = ceil_div pixel_width cw in
        let rows_out = ceil_div pixel_height ch in
        let refit =
          fitted
          <> Some (protocol, survives, cw, ch, columns, rows_out)
        in
        Paint_image
          { protocol;
            survives;
            columns;
            rows = rows_out;
            pixel_width;
            pixel_height;
            area =
              ( ax + ((aw - columns) / 2),
                ay + 1 + ((rows - rows_out) / 2),
                columns,
                rows_out );
            refit }

let precision20_pins =
  [ ("html browser",
     default_action "a.HTML" false = Some Open_browser);
    ("png preview gate",
     default_action "a.png" true = None
     && default_action "a.png" false = Some Open_default);
    ("tar.xz reveal",
     default_action "a.tar.xz" false = Some Reveal
     && default_action "a.xz" false = None);
    ("source stays", default_action "a.rs" false = None);
    ("portal outcome",
     portal_outcome (Some 1) = Ok ()
     && portal_outcome (Some 2)
        = Error "Desktop could not open file");
    ("image label", image_label "JPEG" 4 3 = "JPG · 4 × 3");
    ("supports path",
     supports_path "a.PNG" && not (supports_path "a.bmp")) ]

let precision_sidebar_file_image_pins_hold = List.for_all snd precision20_pins
