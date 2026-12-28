(* Passive footer hints, agents navigation, composer
   mouse/copy, vim register payloads, vim-search bridge
   and the sparkle starfield.
   Upstream: bottom_pane/chat_composer/passive_hints.rs
   (6 residual), agents_navigation.rs (3), mouse.rs (6),
   vim_register.rs (6), vim_search.rs (2),
   sparkle_field.rs (2) at 52baeae.
   ococ overlap: lib/tui_dialog hints, mini footer;
   collapse order and payload rules are codex. *)

type rect = { x : int; y : int; width : int; height : int }

(* Declaration order is reading order within each side. *)
type hint_kind =
  | Agents | Shortcuts | Action | Interrupt | Side | SideNav
  | AgentName | Shell | Vim | Plan | Goal | Ide | Context
  | Warning

let kind_order = function
  | Agents -> 0 | Shortcuts -> 1 | Action -> 2 | Interrupt -> 3
  | Side -> 4 | SideNav -> 5 | AgentName -> 6 | Shell -> 7
  | Vim -> 8 | Plan -> 9 | Goal -> 10 | Ide -> 11 | Context -> 12
  | Warning -> 13

let is_input_mode = function Shell | Vim | Plan -> true | _ -> false

let kind_left = function
  | Agents | Shortcuts | Action | Interrupt | Side | SideNav -> true
  | _ -> false

let kind_row two_rows kind =
  if
    two_rows && not (is_input_mode kind)
    && not (List.mem kind [ Agents; Shortcuts; SideNav ])
  then 1
  else 0

let joined_width first second =
  first + second + if first > 0 && second > 0 then 3 else 0

type hint_label = {
  kind : hint_kind;
  forms : (int * string) list; (* width, text; widest first *)
  mutable selected : int option;
}

let label_width label =
  match label.selected with
  | Some i -> (
      match List.nth_opt label.forms i with
      | Some (cells, _) -> cells
      | None -> 0)
  | None -> 0

type hints = {
  mutable labels : hint_label list;
  mutable has_persistent_timer : bool;
}

let hints_default () = { labels = []; has_persistent_timer = false }

let hints_add hints kind forms =
  let forms =
    List.filter_map
      (fun text ->
        let cells = String.length text in
        if cells > 0 then Some (cells, text) else None)
      forms
  in
  if forms <> [] then
    hints.labels <-
      hints.labels @ [ { kind; forms; selected = Some 0 } ]

type hint_row = { left : int; right : int }

let row_width row =
  row.left + row.right + if row.left > 0 && row.right > 0 then 1 else 0

(* A second row is requested only when a compact input
   mode and a current action fit separately, not together,
   using each label's narrowest form. *)
let desired_rows hints width =
  let compact_left = ref 0 and compact_right = ref 0 in
  let any_fits = ref false in
  List.iter
    (fun label ->
      match List.rev label.forms with
      | [] -> ()
      | (cells, _) :: _ ->
          if cells <= width then any_fits := true;
          let group =
            if is_input_mode label.kind then Some compact_right
            else if List.mem label.kind [ Action; Side ] then
              Some compact_left
            else None
          in
          match group with
          | None -> ()
          | Some group ->
              let next = joined_width !group cells in
              if next <= width then group := next)
    hints.labels;
  (if !any_fits then 1 else 0)
  + if row_width { left = !compact_left; right = !compact_right } > width
    then 1
    else 0

let placement hints two_rows =
  let rows = Array.make 2 { left = 0; right = 0 } in
  List.iter
    (fun label ->
      let i = kind_row two_rows label.kind in
      let row = rows.(i) in
      rows.(i) <-
        (if kind_left label.kind then
           { row with left = joined_width row.left (label_width label) }
         else
           { row with
             right = joined_width row.right (label_width label) }))
    hints.labels;
  rows

(* Collapse in order, then refill overflowing rows in
   interaction priority order with narrowest forms. *)
let fit_hints hints width two_rows =
  let collapse =
    [ (Shortcuts, None); (Plan, Some 1); (Warning, Some 1);
      (Ide, Some 1); (Action, Some 1); (Warning, Some 2);
      (Agents, None) ]
  in
  List.iter
    (fun (kind, form) ->
      let rows = placement hints two_rows in
      if row_width rows.(kind_row two_rows kind) > width then
        match List.find_opt (fun l -> l.kind = kind) hints.labels with
        | None -> ()
        | Some label -> (
            match form with
            | Some i
              when (match List.nth_opt label.forms i with
                    | None -> true
                    | Some (cells, _) -> cells >= label_width label) ->
                ()
            | _ -> label.selected <- form))
    collapse;
  let rows = placement hints two_rows in
  let overflow = Array.map (fun row -> row_width row > width) rows in
  if not (Array.exists Fun.id overflow) then rows
  else begin
    List.iter
      (fun label ->
        if overflow.(kind_row two_rows label.kind) then
          label.selected <- None)
      hints.labels;
    List.iter
      (fun kind ->
        if overflow.(kind_row two_rows kind) then
          match List.find_opt (fun l -> l.kind = kind) hints.labels with
          | None -> ()
          | Some label ->
              label.selected <- Some (List.length label.forms - 1);
              let rows = placement hints two_rows in
              if row_width rows.(kind_row two_rows kind) > width then
                label.selected <- None)
      [ Action; Side; Shell; Vim; Plan; Interrupt; Goal; Ide;
        Warning; Context; SideNav; AgentName; Agents; Shortcuts ];
    placement hints two_rows
  end

(* Placed labels in reading order with x offsets; the
   warning rect is returned for the notice layout. *)
let render_hints hints area =
  if area.width <= 0 || area.height <= 0 then ([], None)
  else
    let two = area.height > 1 in
    let rows = fit_hints hints area.width two in
    let sorted =
      List.sort
        (fun a b -> compare (kind_order a.kind) (kind_order b.kind))
        hints.labels
    in
    let cursors =
      Array.mapi
        (fun _ row -> [| area.x; area.x + area.width - row.right |])
        rows
    in
    let warning = ref None in
    let placed =
      List.filter_map
        (fun label ->
          match label.selected with
          | None -> None
          | Some i -> (
              match List.nth_opt label.forms i with
              | None -> None
              | Some (cells, text) ->
                  let row = kind_row two label.kind in
                  let side = if kind_left label.kind then 0 else 1 in
                  let x = cursors.(row).(side) in
                  let inset =
                    label.kind = Context
                    && rows.(row).right = cells
                    && row_width rows.(row) < area.width
                  in
                  let rect =
                    { x = x - if inset then 1 else 0;
                      y = area.y + row; width = cells; height = 1 }
                  in
                  if label.kind = Warning then warning := Some rect;
                  cursors.(row).(side) <- x + cells + 3;
                  Some (rect, text)))
        sorted
    in
    (placed, !warning)

let hint_area area =
  (* inset_footer_hint_area then one more cell: keep a
     clear cell at the terminal's right edge. *)
  { x = area.x + 1; y = area.y;
    width = max 0 (area.width - 3); height = area.height }

(* ---- agents_navigation.rs ---- *)

type agents_host = {
  command_center_enabled : bool;
  has_focus : bool;
  input_enabled : bool;
  slash_commands_enabled : bool;
  composer_empty : bool;
  in_paste_burst : bool;
  popup_active : bool;
  vim_operator_pending : bool;
}

let agents_navigation_available host =
  host.command_center_enabled && host.has_focus && host.input_enabled
  && host.slash_commands_enabled && host.composer_empty
  && not host.in_paste_burst && not host.popup_active
  && not host.vim_operator_pending

(* First available binding: plain Left, then vim move-left
   bindings, filtered by the caller's availability check
   (which excludes ctrl-c/d and global single bindings). *)
let agents_navigation_hint_for ~vim_move_left_keys available =
  List.find_opt available ("left" :: vim_move_left_keys)

let agents_navigation_hint host ~vim_move_left_keys ~key_available =
  if not (agents_navigation_available host) then None
  else agents_navigation_hint_for ~vim_move_left_keys key_available

let handle_agents_navigation host ~is_press ~key_available ~send =
  if is_press && agents_navigation_available host && key_available then begin
    send ();
    true
  end
  else false

(* ---- mouse.rs ---- *)

type clipboard_paste_target =
  | Draft of string * (int * int)
  | HistorySearch of string
  | VimSearch of string * (int * int)

type copy_status = Confirmed | Pending of int | Failed of string

type mouse_host = {
  mutable input_enabled : bool;
  mutable blocks_direct_input : bool;
  mutable history_search : string option;
  mutable vim_search : (string * (int * int)) option;
  mutable mouse_selection : (int * int) option;
  mutable draft_text : string;
  mutable edit_target : int * int;
  mutable paste_burst_flush : string option;
  mutable dragging : bool;
  mutable deferred_copy : int option;
  mutable primary_owner : int option;
  mutable cursor_cleared_selection : bool;
}

let clipboard_paste_target host shortcut =
  let allowed =
    host.input_enabled && not host.blocks_direct_input
    && (shortcut <> None
        || (host.history_search = None && host.vim_search = None
            && host.mouse_selection = None))
  in
  if not allowed then None
  else
    Some
      (match host.history_search with
       | Some query -> HistorySearch query
       | None -> (
           match host.vim_search with
           | Some (text, target) -> VimSearch (text, target)
           | None -> Draft (host.draft_text, host.edit_target)))

let flush_burst host ~apply_paste =
  match host.paste_burst_flush with
  | Some text ->
      host.paste_burst_flush <- None;
      apply_paste text
  | None -> ()

(* Explicit copy: copy key or right-click inside the
   textarea; preserves draft and cursor, clears the
   selection after confirmed delivery. *)
let copy_selection host ~copy_requested ~apply_paste copy =
  if
    (not copy_requested) || not host.input_enabled
    || host.history_search <> None || host.vim_search <> None
  then None
  else begin
    flush_burst host ~apply_paste;
    match host.mouse_selection with
    | None -> None
    | Some (s, e) ->
        host.dragging <- false;
        let text = String.sub host.draft_text s (e - s) in
        let result = copy text in
        (match result with
         | Pending id -> host.deferred_copy <- Some id
         | Confirmed -> host.cursor_cleared_selection <- true
         | Failed _ -> ());
        Some (String.length text, result)
  end

let copy_selection_on_release host ~is_left_up ~copies_clipboard copy =
  if not is_left_up then None
  else
    match host.mouse_selection with
    | None -> None
    | Some (s, e) ->
        let text = String.sub host.draft_text s (e - s) in
        let result, owner = copy text in
        host.primary_owner <- owner;
        Some
          ( String.length text,
            if copies_clipboard then Some result else None )

let clear_mouse_selection host =
  host.cursor_cleared_selection <- true;
  host.mouse_selection <- None

let end_mouse_drag host = host.dragging <- false

let prepare_mouse host ~is_down ~apply_paste =
  if
    (not host.input_enabled) || host.blocks_direct_input
    || host.history_search <> None || host.vim_search <> None
  then begin
    end_mouse_drag host;
    false
  end
  else begin
    if is_down then flush_burst host ~apply_paste;
    true
  end

(* ---- vim_register.rs ---- *)

type register_payload =
  | Mention of Codex_composer_draft_attachments.composer_mention_binding
  | Image of string
  | Paste of string

(* A generation is keyed by the identity of its element
   snapshot list; payloads map element id -> payload. *)
type register_generation = int * (int * register_payload) list

type vim_register = { mutable payloads : register_generation list }

type kill_buffer_snapshot = {
  textarea_text : string;
  generation : int;
  payloads : (int * register_payload) list;
}

let take_snapshot (register : vim_register) generation textarea_text =
  let payloads =
    match List.assoc_opt generation register.payloads with
    | Some payloads -> payloads
    | None -> []
  in
  { textarea_text; generation; payloads }

let restore_snapshot (register : vim_register) snapshot =
  register.payloads <-
    (snapshot.generation, snapshot.payloads) :: register.payloads;
  snapshot.textarea_text

(* Sync copied/pasted register events into payloads.
   Copied: resolve each element to mention binding, local
   image path, or pending paste.  Pasted: rebind payloads
   to fresh ids, renumbering image/paste placeholders.
   Returns effects for the composer to apply. *)
type register_effect =
  | Bind_mention of int * Codex_composer_draft_attachments.composer_mention_binding
  | Attach_image of int * string * string (* id, placeholder, path *)
  | Attach_paste of int * string * string

let sync_copied (register : vim_register) generation elements ~mention_bindings
    ~local_images ~pending_pastes =
  let payloads =
    List.filter_map
      (fun (id, text) ->
        let payload =
          match List.assoc_opt id mention_bindings with
          | Some binding -> Some (Mention binding)
          | None -> (
              match
                List.find_opt (fun (ph, _) -> ph = text) local_images
              with
              | Some (_, path) -> Some (Image path)
              | None -> (
                  match
                    List.find_opt (fun (ph, _) -> ph = text)
                      pending_pastes
                  with
                  | Some (_, pasted) -> Some (Paste pasted)
                  | None -> None))
        in
        Option.map (fun p -> (id, p)) payload)
      elements
  in
  register.payloads <- (generation, payloads) :: register.payloads

let sync_pasted (register : vim_register) generation ids ~next_image_placeholder
    ~next_paste_placeholder =
  match List.assoc_opt generation register.payloads with
  | None -> []
  | Some payloads ->
      List.filter_map
        (fun (source, destination) ->
          match List.assoc_opt source payloads with
          | None -> None
          | Some (Mention binding) ->
              Some (Bind_mention (destination, binding))
          | Some (Image path) ->
              Some
                (Attach_image
                   (destination, next_image_placeholder (), path))
          | Some (Paste pasted) ->
              Some
                (Attach_paste
                   ( destination,
                     next_paste_placeholder
                       (String.length pasted),
                     pasted )))
        ids

let retain_live_generations (register : vim_register) live =
  register.payloads <-
    List.filter (fun (generation, _) -> List.mem generation live)
      register.payloads

(* ---- vim_search.rs (composer bridge) ---- *)

let cancel_vim_search ~textarea_cancel ~finish_edit =
  let canceled = textarea_cancel () in
  if canceled then finish_edit ();
  canceled

let vim_search_cursor_pos ~query_open footer ~query_cursor =
  if not query_open then None
  else
    let footer =
      { footer with
        y = footer.y + footer.height - 1;
        height = min 1 footer.height }
    in
    query_cursor (hint_area footer)

(* ---- sparkle_field.rs ---- *)

let dots = [| "⠁"; "⠂"; "⠄"; "⠈"; "⠐"; "⠠"; "⡀"; "⢀" |]

type star_cell = {
  symbol : string;
  styled : bool;
  bg : (int * int * int) option;
}

(* Deterministic starfield: only blank unstyled true-color
   cells outside cursor/protected area; hash, phase and
   brightness follow upstream constants.  Returns
   (x, y, dot, brightness) placements. *)
let render_stars area ~cursor ~protected ~elapsed_s ~visibility cells =
  let placements = ref [] in
  for y = area.y to area.y + area.height - 1 do
    let occupied_until = ref area.x in
    for x = area.x to area.x + area.width - 1 do
      if x >= !occupied_until then begin
        let cell = cells x y in
        if cell.symbol <> " " then
          occupied_until := x + max 1 (String.length cell.symbol)
        else if
          cursor <> Some (x, y)
          && not
               (match protected with
                | Some p ->
                    x >= p.x && x < p.x + p.width && y >= p.y
                    && y < p.y + p.height
                | None -> false)
          && not cell.styled && cell.bg <> None
        then begin
          let hash =
            Int64.add
              (Int64.mul (Int64.of_int (y - area.y)) 65537L)
              (Int64.of_int (x - area.x))
          in
          let mix h =
            let h = Int64.logxor h (Int64.shift_right_logical h 16) in
            Int64.mul h 0x45d9f3bL
          in
          let hash = mix (mix hash) in
          let hash =
            Int64.logxor hash (Int64.shift_right_logical hash 16)
          in
          if Int64.rem hash 5L = 0L then begin
            let phase =
              let p =
                elapsed_s
                /. (4.0 +. Int64.to_float (Int64.rem hash 31L) /. 10.0)
                +. Int64.to_float (Int64.rem hash 997L) /. 997.0
              in
              p -. floor p
            in
            let brightness =
              (sin (phase *. Float.pi) ** 12.0) *. 0.55 *. visibility
            in
            if brightness >= 0.04 then
              placements :=
                ( x, y,
                  dots.(Int64.to_int (Int64.rem (Int64.div hash 161L) 8L)),
                  brightness )
                :: !placements
          end
        end
      end
    done
  done;
  List.rev !placements
