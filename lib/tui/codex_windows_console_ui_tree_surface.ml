(* Windows console input session + UI-tree element surface.
   Upstream: tui/windows_console.rs (20 residual declarations)
   and ui_tree.rs (18) non-test bodies at 52baeae.  Console
   syscalls and stdout reporting are host hooks/effect lists;
   session state transitions, mode bit math, handoff timing
   guards and element/props shapes follow upstream.
   ococ overlap: tui_notty terminal shape registered only. *)

(* ---- tui/windows_console.rs ---- *)

let enable_virtual_terminal_input = 0x0200

type virtual_terminal_input = Vt_enabled | Vt_disabled

let input_record_mode mode = mode land lnot enable_virtual_terminal_input

let restored_input_mode mode original =
  match original with
  | Vt_enabled -> mode lor enable_virtual_terminal_input
  | Vt_disabled -> input_record_mode mode

let vt_input mode =
  if mode land enable_virtual_terminal_input <> 0 then Vt_enabled
  else Vt_disabled

type win32_input_mode = Win32_enabled | Win32_disabled

type reader = Reader_inactive | Reader_resuming | Reader_records
            | Reader_framed

type reporting =
  | Reporting_unchanged
  | Reporting_restore of win32_input_mode
  | Reporting_suspended of win32_input_mode

(* InputSession *)
type input_session = {
  reader : reader;
  original_vt : virtual_terminal_input option;
  reporting : reporting;
}

let input_session_new =
  { reader = Reader_inactive; original_vt = None;
    reporting = Reporting_unchanged }

(* INPUT_SESSION: process-global mutex cell (poison-recovering). *)
let input_session_cell = ref input_session_new
let input_session () = !input_session_cell
let input_session_store s = input_session_cell := s

type console_effect =
  | Set_reporting of win32_input_mode
  | Set_console_mode of int
  | Probe_framed_paste
  | Log_debug of string

let reporting_bytes = function
  | Win32_enabled -> "\x1b[?9001h"
  | Win32_disabled -> "\x1b[?9001l"

(* set_reporting: write bytes then flush; hook returns result. *)
let set_reporting ~write mode =
  match write (reporting_bytes mode) with
  | Ok () -> Ok [ Set_reporting mode ]
  | Error e -> Error e

(* current_input_mode host result: handle validity + mode. *)
type console_handle = Handle_invalid | Handle_null | Handle_ok of int

let current_input_mode ~get_handle ~get_mode =
  match get_handle () with
  | Handle_invalid -> Error "last_os_error"
  | Handle_null -> Error "NotConnected"
  | Handle_ok handle ->
      (match get_mode handle with
       | Ok mode -> Ok (handle, mode)
       | Error e -> Error e)

let set_mode_if_changed ~set_mode _handle mode requested =
  if requested <> mode then set_mode requested else Ok ()

let session_begin session mode ~write =
  let original_vt =
    match session.original_vt with
    | Some _ as kept -> kept
    | None -> Option.map vt_input mode
  in
  let session = { session with original_vt } in
  if (session.reader = Reader_inactive || session.reader = Reader_resuming)
     && session.reporting <> Reporting_unchanged then
    match set_reporting ~write Win32_enabled with
    | Error e -> Error ({ session with reader = Reader_resuming }, e)
    | Ok effects -> Ok ({ session with reader = Reader_records }, effects)
  else Ok ({ session with reader = Reader_records }, [])

(* set_input_record_mode: records result and reporting result,
   records.and(reporting). *)
let set_input_record_mode session console ~write ~set_mode =
  let records =
    match console with
    | None -> Ok []
    | Some (_handle, mode) ->
        (match set_mode_if_changed ~set_mode _handle mode
                 (input_record_mode mode) with
         | Ok () -> Ok [ Set_console_mode (input_record_mode mode) ]
         | Error e -> Error e)
  in
  let mode = Option.map snd console in
  match session_begin session mode ~write with
  | Error (session, e) -> (session, Error e)
  | Ok (session, effects) ->
      (match records with
       | Error e -> (session, Error e)
       | Ok rec_effects -> (session, Ok (rec_effects @ effects)))

let prepare_for_probe session mode ~write =
  let ready =
    match session.reader with
    | Reader_framed -> None (* early return false *)
    | Reader_inactive -> Some false
    | Reader_resuming | Reader_records -> Some true
  in
  match ready with
  | None -> (session, false, [])
  | Some ready ->
      (match session_begin session mode ~write with
       | Error (session, _) ->
           ({ session with reader = Reader_records }, false, [])
       | Ok (session, effects) ->
           let ok =
             ready
             && (match mode with
                 | Some m -> m land enable_virtual_terminal_input = 0
                 | None -> false)
           in
           (session, ok, effects))

let session_enable session reported ~write ~enable_vt =
  if session.reader <> Reader_records then Ok (session, [])
  else
    let original =
      match session.original_vt with
      | Some Vt_enabled -> Some reported
      | Some Vt_disabled -> Some Win32_disabled
      | None -> None
    in
    match original with
    | None -> Ok (session, [])
    | Some original ->
        let session =
          if session.reporting = Reporting_unchanged then
            { session with reporting = Reporting_restore original }
          else session
        in
        let result =
          match set_reporting ~write Win32_enabled with
          | Error e -> Error e
          | Ok _ -> enable_vt ()
        in
        (match result with
         | Ok () ->
             let reporting =
               match session.reporting with
               | Reporting_suspended saved -> Reporting_restore saved
               | other -> other
             in
             Ok ({ session with reader = Reader_framed; reporting },
                 [ Set_reporting Win32_enabled ])
         | Error e ->
             let session =
               match session.reporting with
               | Reporting_restore saved ->
                   (match set_reporting ~write saved with
                    | Ok _ when saved = Win32_disabled ->
                        { session with reporting = Reporting_unchanged }
                    | _ -> session)
               | _ -> session
             in
             Error (session, e))

(* enable_framed_paste / negotiate_framed_paste plans. *)
let enable_framed_paste session reported console ~write ~set_mode =
  match console with
  | None -> Ok (session, [])
  | Some (handle, mode) ->
      session_enable session reported ~write ~enable_vt:(fun () ->
          set_mode_if_changed ~set_mode handle mode
            (mode lor enable_virtual_terminal_input))

let negotiate_framed_paste session mode ~write ~probe ~set_mode console =
  let session, ready, effects = prepare_for_probe session mode ~write in
  if not ready then
    (* ensure_input_mode fallback, errors ignored. *)
    (session, effects @ [ Set_console_mode 0 ], `Ensure_input_mode)
  else
    match probe () with
    | Error e -> (session, effects @ [ Log_debug e ], `Logged)
    | Ok None -> (session, effects, `No_mode)
    | Ok (Some reported) ->
        (match enable_framed_paste session reported console ~write ~set_mode with
         | Ok (session, eff) -> (session, effects @ eff, `Enabled)
         | Error (session, e) ->
             (session, effects @ [ Log_debug e ], `Logged))

let framed_paste_enabled session = session.reader = Reader_framed

let reader_mode session mode =
  match session.reader with
  | Reader_inactive -> (session, mode)
  | Reader_resuming | Reader_records ->
      let session =
        if mode land enable_virtual_terminal_input <> 0
           && session.original_vt = None then
          { session with original_vt = Some Vt_enabled }
        else session
      in
      (session, input_record_mode mode)
  | Reader_framed -> (session, mode lor enable_virtual_terminal_input)

let ensure_input_mode session console ~set_mode =
  match console with
  | None -> Ok (session, [])
  | Some (handle, mode) ->
      let session, requested = reader_mode session mode in
      (match set_mode_if_changed ~set_mode handle mode requested with
       | Ok () -> Ok (session, [ Set_console_mode requested ])
       | Error e -> Error (session, e))

type terminal_handoff = Handoff_keep_screen | Handoff_picker
                      | Handoff_restore

let restore_reporting session handoff ~write =
  let saved =
    match session.reporting with
    | Reporting_restore s | Reporting_suspended s -> Some s
    | Reporting_unchanged -> None
  in
  match saved with
  | None -> Ok (session, [])
  | Some saved ->
      (match handoff with
       | Some Handoff_keep_screen ->
           let session =
             { session with reporting = Reporting_suspended saved }
           in
           (match set_reporting ~write Win32_disabled with
            | Ok eff -> Ok (session, eff)
            | Error e -> Error (session, e))
       | Some (Handoff_picker | Handoff_restore) ->
           (match set_reporting ~write saved with
            | Ok eff ->
                Ok ({ session with reporting = Reporting_suspended saved },
                    eff)
            | Error e ->
                let reporting =
                  if saved = Win32_enabled then Reporting_suspended saved
                  else Reporting_restore saved
                in
                Error ({ session with reporting }, e))
       | None ->
           (match set_reporting ~write saved with
            | Ok eff ->
                Ok ({ session with reporting = Reporting_unchanged }, eff)
            | Error e -> Error (session, e)))

let session_restore session handoff ~mouse_active ~write ~restore_vt =
  let session = { session with reader = Reader_inactive } in
  let vt =
    match session.original_vt with
    | None -> Ok []
    | Some original -> restore_vt original
  in
  match restore_reporting session handoff ~write with
  | Error (session, e) -> Error (session, e)
  | Ok (session, effects) ->
      (match vt with
       | Error e -> Error (session, e)
       | Ok vt_effects ->
           let session =
             if handoff = None && not mouse_active then
               { session with original_vt = None }
             else session
           in
           Ok (session, vt_effects @ effects))

let restore_input_mode session handoff ~mouse_active console ~write
    ~set_mode =
  session_restore session handoff ~mouse_active ~write
    ~restore_vt:(fun original ->
      match console with
      | None -> Error "current_input_mode"
      | Some (handle, mode) ->
          let requested = restored_input_mode mode original in
          (match set_mode_if_changed ~set_mode handle mode requested with
           | Ok () -> Ok [ Set_console_mode requested ]
           | Error e -> Error e))

(* prepare_input_handoff: picker 10ms budget + recheck, editor
   1s budget, KeepScreen discards buffered input after success. *)
let picker_handoff_budget_ms = 10
let editor_handoff_budget_ms = 1000

type handoff_hooks = {
  prepare : int -> (bool, string) result; (* budget ms *)
  poll_zero : unit -> (bool, string) result;
  elapsed_ms : unit -> int;
  discard_buffered : unit -> (unit, string) result;
}

let prepare_input_handoff handoff hooks =
  match handoff with
  | Handoff_picker ->
      (match hooks.prepare picker_handoff_budget_ms with
       | Error e -> Error e
       | Ok false -> Error "WouldBlock"
       | Ok true ->
           (match hooks.poll_zero () with
            | Error e -> Error e
            | Ok true -> Error "WouldBlock"
            | Ok false ->
                (match hooks.prepare 0 with
                 | Error e -> Error e
                 | Ok false -> Error "WouldBlock"
                 | Ok true ->
                     if hooks.elapsed_ms () >= picker_handoff_budget_ms
                     then Error "WouldBlock" else Ok ())))
  | Handoff_keep_screen | Handoff_restore ->
      (match hooks.prepare editor_handoff_budget_ms with
       | Error e -> Error e
       | Ok false ->
           Error
             "TimedOut: terminal input is incomplete; finish the paste \
              before opening the editor"
       | Ok true ->
           if handoff = Handoff_keep_screen then hooks.discard_buffered ()
           else Ok ())

(* ---- ui_tree.rs ---- *)

let ui_extensions_version = 1
let max_safe_integer = (1 lsl 53) - 1
let max_text_bytes = 16 * 1024
let max_json_bytes = 64 * 1024
let max_nodes = 256
let max_depth = 16

type icon_name =
  | Icon_check | Icon_x | Icon_error | Icon_warning | Icon_info
  | Icon_clock | Icon_circle | Icon_empty_circle | Icon_circle_dashed
  | Icon_arrow_up | Icon_arrow_down | Icon_arrow_left | Icon_arrow_right
  | Icon_timer | Icon_branch | Icon_code

let icon_name_token = function
  | Icon_check -> "check" | Icon_x -> "x" | Icon_error -> "error"
  | Icon_warning -> "warning" | Icon_info -> "info" | Icon_clock -> "clock"
  | Icon_circle -> "circle" | Icon_empty_circle -> "empty-circle"
  | Icon_circle_dashed -> "circle-dashed" | Icon_arrow_up -> "arrow-up"
  | Icon_arrow_down -> "arrow-down" | Icon_arrow_left -> "arrow-left"
  | Icon_arrow_right -> "arrow-right" | Icon_timer -> "timer"
  | Icon_branch -> "branch" | Icon_code -> "code"

(* IconProps / IconNode (children always empty) *)
type icon_props = { icon_name : icon_name; inline : bool }
type icon_node = { icon_props : icon_props }

type badge_icon = Badge_icon of icon_node

type badge_children =
  | Badge_label of string
  | Badge_icon_only of badge_icon
  | Badge_leading of badge_icon * string
  | Badge_trailing of string * badge_icon

let badge_children_count = function
  | Badge_label _ | Badge_icon_only _ -> 1
  | Badge_leading _ | Badge_trailing _ -> 2

let badge_children_label = function
  | Badge_label l | Badge_leading (_, l) | Badge_trailing (l, _) -> l
  | Badge_icon_only _ -> ""

type list_marker = Marker_bullet | Marker_number | Marker_none
type list_props = { marker : list_marker }
let list_props_default = { marker = Marker_bullet }

type badge_color =
  | Badge_secondary | Badge_info | Badge_success | Badge_warning
  | Badge_danger
type badge_props = { color : badge_color }
let badge_props_default = { color = Badge_secondary }

(* ColProps: gap is a non-negative JS-safe integer. *)
type col_props = { col_gap : int }

type text_props = {
  color : string option;
  weight : string option;
  italic : bool option;
  underline : bool option;
  preserve_whitespace : bool;
  max_lines : int option;
}

let text_props_default =
  { color = None; weight = None; italic = None; underline = None;
    preserve_whitespace = false; max_lines = None }

(* LinkHref: absolute HTTP(S), no controls, at most 8 KiB, and
   web_destination(value) = value (host hook). *)
type link_href = Link_href of string

let link_href_error =
  "link href must be an absolute HTTP(S) URL of at most 8 KiB without \
   control characters"

let try_from_str ~web_destination value =
  match web_destination value with
  | Some destination when destination = value -> Ok (Link_href value)
  | _ -> Error link_href_error

let try_from_string = try_from_str

type link_props = { href : link_href; title : string option }

type row_wrap = Row_nowrap | Row_wrap
type row_justify = Justify_start | Justify_center | Justify_end
                 | Justify_between

type row_props = {
  gap : int;
  row_gap : int option;
  background : string option;
  wrap : row_wrap;
  justify : row_justify option;
}

let row_props_default =
  { gap = 0; row_gap = None; background = None; wrap = Row_nowrap;
    justify = None }

type directed_box = Directed_row of row_props | Directed_col of col_props
type box_props =
  | Box_directed of directed_box
  | Box_default_column of col_props

type ui_node =
  | Node_text of text_props * ui_node option list
  | Node_link of link_props * ui_node option list
  | Node_row of row_props * ui_node option list
  | Node_list of list_props * ui_node list
  | Node_list_item of ui_node option list
  | Node_spacer
  | Node_icon of icon_node
  | Node_badge of badge_props * badge_children
  | Node_box of box_props * ui_node option list
  | Node_col of col_props * ui_node option list
  | Node_bold of ui_node option list
  | Node_italic of ui_node option list
  | Node_underline of ui_node option list
  | Node_code of ui_node option list
  | Node_string of string

let ui_node_type_token = function
  | Node_text _ -> "text" | Node_link _ -> "link" | Node_row _ -> "row"
  | Node_list _ -> "list" | Node_list_item _ -> "list-item"
  | Node_spacer -> "spacer" | Node_icon _ -> "icon"
  | Node_badge _ -> "badge" | Node_box _ -> "box" | Node_col _ -> "col"
  | Node_bold _ -> "bold" | Node_italic _ -> "italic"
  | Node_underline _ -> "underline" | Node_code _ -> "code"
  | Node_string _ -> "string"

(* UiTree: nullable root. *)
type ui_tree = Ui_tree of ui_node option

let is_default equal value default = equal value default
