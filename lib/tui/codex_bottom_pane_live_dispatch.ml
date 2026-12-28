(* Bottom-pane picker/popup live dispatch adapters
   (occx closing round D: wiring debt).
   The pinned state clusters below were previously only
   exercised by their *_checks modules (pin-only, live 0):
   - Codex_list_selection_surface (via
     Codex_list_picker_selection_state): scroll wrap/clamp/
     ensure-visible + selection checkbox prefixes;
   - Codex_selection_popup_common_surface:
     compute_item_window_start paint window;
   - Codex_popup_catalog_surface: skill popup hint line;
   - Codex_list_picker_selection_state: standard hint.
   This module is the single live caller surface: the
   interactive session picker/surface key dispatch, the
   composer popup state machine and the popup/theme paint
   paths call these adapters, which delegate the decision
   to the pinned cluster.  Adapters preserve the previous
   live formulas exactly, including out-of-invariant and
   sentinel (-1 = no implicit selection) inputs; guards
   below only cover inputs the pinned function defines
   differently, and are labelled as such.
   Still pin-only (registered wiring debt, not faked):
   view-stack/render-dispatch pane state (live session
   keeps picker/surface records, no bottom_pane record),
   model popup catalog/request state (no live catalog
   state to drive it), composer_popup_render (different
   composer record), multi-select picker, overlay menu/
   mention popup, chatwidget popups/settings, bottom
   pane popup preview/status, picker/popup/backtrack/
   pets.  See codex_bottom_pane_live_dispatch_checks
   wiring_debt_registry. *)

module Scroll = Codex_list_selection_surface
module Window = Codex_selection_popup_common_surface

let max_popup_rows = Scroll.max_popup_rows
let standard_picker_hint = Codex_list_picker_selection_state.standard_hint
let skill_popup_hint = Codex_popup_catalog_surface.skill_popup_hint_line

(* Wrap-around picker navigation (session picker Down/Up
   and j/k, theme surface, resume surface): previously
   (selected +/- 1) mod count with count=0 -> 0.  The
   pinned scroll_move_*_wrap is the same transition for
   in-range selection; out-of-range selection keeps the
   previous modular result. *)
let picker_move_wrap ~count ~selected ~delta =
  if count <= 0 then 0
  else if selected < 0 || selected >= count then
    ((selected + delta) mod count + count) mod count
  else
    let state =
      { Scroll.selected_idx = Some selected; scroll_top = 0 }
    in
    (if delta >= 0 then Scroll.scroll_move_down_wrap
     else Scroll.scroll_move_up_wrap)
      state count;
    Option.value state.Scroll.selected_idx ~default:0

(* Clamped single-step navigation (keymap surface/menu,
   warnings surface, composer popup): previously
   min (selected+1) (max 0 (count-1)) / max 0 (selected-1).
   Delegates to the pinned clamped page step of size 1;
   out-of-range upward keeps the previous result. *)
let picker_move_clamped ~count ~selected ~delta =
  if count <= 0 then
    if delta >= 0 then min (selected + 1) 0
    else max 0 (selected - 1)
  else if delta < 0 && selected >= count then
    max 0 (selected + delta)
  else
    let state =
      { Scroll.selected_idx = Some selected; scroll_top = 0 }
    in
    (if delta >= 0 then Scroll.scroll_page_down_clamped
     else Scroll.scroll_page_up_clamped)
      state count 1;
    Option.value state.Scroll.selected_idx ~default:0

(* Preserve/clamp selection when popup entries are
   recomputed under the same trigger: -1 sentinel stays,
   otherwise clamp into the new entry range. *)
let popup_preserve_selected ~count ~selected =
  if selected < 0 then -1
  else
    let state =
      { Scroll.selected_idx = Some selected; scroll_top = 0 }
    in
    Scroll.scroll_clamp_selection state count;
    Option.value state.Scroll.selected_idx ~default:0

(* Composer popup move: -1 sentinel (shutdown commands
   require explicit navigation) enters at the near end;
   otherwise clamped.  Empty entry list keeps the
   previous result. *)
let popup_move_selected ~count ~selected ~delta =
  if selected < 0 then if delta > 0 then 0 else count - 1
  else if count <= 0 then 0
  else if selected + delta < 0 then 0
  else
    (* composer clamps after the step, unlike keymap
       upward navigation: delegate that clamp *)
    popup_preserve_selected ~count ~selected:(selected + delta)


(* Visible-window start following selection (composer
   popup, theme surface): pinned ensure-visible.  The
   -1 sentinel keeps the previous window formula. *)
let window_start_for ~count ~selected ~start ~rows =
  if selected < 0 then if selected < start then 0 else start
  else if count <= 0 then
    if selected < start then selected
    else if selected >= start + rows then selected - rows + 1
    else start
  else
    let state =
      { Scroll.selected_idx = Some selected; scroll_top = start }
    in
    Scroll.scroll_ensure_visible state count rows;
    state.Scroll.scroll_top

(* Paint window start: pinned compute_item_window_start
   over the actual row list, clamped to the live paint
   bounds (never scroll past the last full window). *)
let paint_window_start rows ~start ~max_rows =
  let count = List.length rows in
  if count <= max_rows then 0
  else
    let computed =
      Window.compute_item_window_start rows
        { Window.scroll_top = start; selected_idx = None }
        max_rows
    in
    max 0 (min computed (count - max_rows))

(* Toggle picker row flip (experimental/skills space):
   checkbox prefixes are the pinned selection prefixes;
   non-toggle labels are not flipped. *)
let toggle_label label =
  let on = Scroll.selection_checkbox_on_prefix in
  let off = Scroll.selection_toggle_off_prefix in
  let has prefix =
    String.length label > String.length prefix
    && String.sub label 0 (String.length prefix) = prefix
  in
  if has off then
    Some (on ^ String.sub label 4 (String.length label - 4))
  else if has on then
    Some (off ^ String.sub label 4 (String.length label - 4))
  else None
