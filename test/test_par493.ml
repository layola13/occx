(* par493: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only: TS routes/session/form.tsx +
   feature-plugins/sidebar/*.tsx + system/diff-viewer*.tsx +
   mini/form.shared.ts, and the cli-rs twins
   routes/session/form.rs, plugins/sidebar_*.rs,
   plugins/diffs/*.rs, mini/footers/form.rs).

   Divergence fixed: the session form's review scroll offset
   grew without bound. form.tsx review is a scrollbox and
   form.rs scroll_review is ScrollBox::scroll_by, both of
   which clamp at the content end, so down past the last row
   then up moves at once. ococ stored the raw offset (step_view
   down/j and the mouse wheel both incremented freely) and
   only clamped at paint, so the overshoot was remembered and
   the first up presses after it did nothing. The stored
   offset now clamps to actual content rows minus the box
   (the char-count estimate capped at review_max_height, as
   the paint sizes it); a CJK answer's actual rows exceed its
   estimate and stay scrollable to their tail.

   Checked and already matching, not moved: mini
   formUnsupported order (unknown type before conditional,
   footers/form.rs; the TS form.shared.ts checks when first --
   mini follows the Rust surface, pinned in par337), session
   form initial selected from the merged answers
   (form.rs answers.get; form.tsx reads the first field's own
   default), sidebar todo/mcp fold gates and remaining/active
   suffixes, context/limit sections, diff tree chain/compare/
   move, heading counts, source detail, help groups. *)

open Ocaml_opencode_lib
module F = Form_present

let check name cond = if not cond then failwith ("par493: " ^ name)

let field key value =
  F.make_field ~key ~default:(Json.String value) "string"

let review_view fields =
  let view = F.create_view ~title:"T" ~fields in
  F.focus_tab view (List.length fields)

let clamp view =
  F.clamp_review_scroll ~app_width:80 ~width:80 ~height:24 view

let () =
  (* ten one-row answers: estimate 10, box min(10, 24-14)=10,
     nothing to scroll *)
  let fields =
    List.init 10 (fun i -> field ("k" ^ string_of_int i) "x")
  in
  let view = review_view fields in
  check "review tab" (F.confirm view);
  check "row count" (F.review_row_count ~width:80 view = 10);
  check "estimate" (F.review_lines ~app_width:80 view = 10);
  check "overshoot clamps to zero"
    ((clamp { view with review_scroll = 5 }).review_scroll = 0);
  check "negative clamps to zero"
    ((clamp { view with review_scroll = -3 }).review_scroll = 0);
  (* shorter terminal: box caps at max(3, 17-14)=3, so seven
     rows of scroll remain *)
  let clamp17 view =
    F.clamp_review_scroll ~app_width:80 ~width:80 ~height:17 view
  in
  check "overshoot clamps to content end"
    ((clamp17 { view with review_scroll = 99 }).review_scroll = 7);
  check "in-range scroll kept"
    ((clamp17 { view with review_scroll = 5 }).review_scroll = 5);
  (* down past the end, then up, moves at once (the wiring
     clamps after every step_view) *)
  let view = { view with review_scroll = 7 } in
  let view, _ = F.step_view view F.Down_key in
  let view = clamp17 view in
  check "down at end stays" (view.review_scroll = 7);
  let view, _ = F.step_view view F.Up_key in
  check "up after overshoot moves" (view.review_scroll = 6)

let () =
  (* a CJK answer: 40 wide chars estimate one row at app
     width 80 (43 chars over 68 available) but paint three
     rows in a 43-wide column (room 40: "k: " + 18, then 20,
     then 2), and the tail rows stay reachable *)
  let value = String.concat "" (List.init 40 (fun _ -> "\u{4e2d}")) in
  let view = review_view [ field "k" value ] in
  check "cjk estimate" (F.review_lines ~app_width:80 view = 1);
  check "cjk actual rows" (F.review_row_count ~width:43 view = 3);
  check "cjk tail reachable"
    ((F.clamp_review_scroll ~app_width:80 ~width:43 ~height:24
        { view with review_scroll = 99 })
       .review_scroll
     = 2)

let () =
  (* a newline in the value flushes its row; a trailing one
     adds no extra row (the paint's wrap_segments) *)
  let view = review_view [ field "k" "a\nb" ] in
  check "newline rows" (F.review_row_count ~width:80 view = 2);
  check "newline scrollable"
    ((clamp { view with review_scroll = 9 }).review_scroll = 1);
  let view = review_view [ field "k" "a\n" ] in
  check "trailing newline rows" (F.review_row_count ~width:80 view = 1);
  check "trailing newline no scroll"
    ((clamp { view with review_scroll = 9 }).review_scroll = 0)
