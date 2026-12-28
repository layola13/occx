(* par398: composer/home parity vs opencode v2.6.6
   (util/locale.ts truncate/truncateMiddle, prompt/mention.ts
   expandPromptInputPastedText + realignPromptMentions,
   component/prompt/index.tsx getClipboardText + prompt/part.ts
   expandTrackedPastedText; read as text only).

   - Locale.truncate/truncateMiddle count UTF-16 code units:
     an astral character counts 2, a combining mark its own
     unit, so autocomplete rows / the editor file label / the
     stash preview truncate where grapheme/codepoint counting
     kept the text whole
   - external editor: mention ranges shift by the pasted
     expansion before realigning, so deleting one of two
     same-text mentions keeps the part that sat at the
     surviving occurrence in the edited text
   - composer selection copy expands only pasted chips fully
     inside the selection, at their tracked offsets: a label
     typed by hand copies as written, and ctrl+insert expands
     like ctrl+c *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par398: " ^ name)

let repeat n s = String.concat "" (List.init n (fun _ -> s))

let () =
  (* --- Locale.truncateMiddle: UTF-16 units --- *)
  let emoji = "\u{1f600}" in
  (* 30 emoji = 60 units > 35: keepStart 17 units (8 emoji, the
     split pair drops), keepEnd 17 units (8 emoji) *)
  check "truncate_middle emoji"
    (Tui_util.truncate_middle (repeat 30 emoji) 35
     = repeat 8 emoji ^ "\u{2026}" ^ repeat 8 emoji);
  (* combining marks count their own unit: "e\u{301}" x20 = 40
     units > 35, keep 17 units = 8 pairs + a bare e *)
  let e_acute = "e\u{301}" in
  check "truncate_middle combining"
    (Tui_util.truncate_middle (repeat 20 e_acute) 35
     = repeat 8 e_acute ^ "e" ^ "\u{2026}" ^ "\u{301}" ^ repeat 8 e_acute);
  check "truncate_middle fits by units"
    (Tui_util.truncate_middle (repeat 17 emoji) 35 = repeat 17 emoji);
  check "truncate_middle ascii unchanged"
    (Tui_util.truncate_middle "abcdefghijklmnopqrstuvwxyz" 11
     = "abcde\u{2026}vwxyz");
  check "truncate_middle zero" (Tui_util.truncate_middle "abc" 0 = "");

  (* --- Locale.truncate: UTF-16 units (stash preview) --- *)
  check "truncate_locale emoji"
    (Tui_screens.truncate_locale 50 (repeat 30 emoji)
     = repeat 24 emoji ^ "\u{2026}");
  check "stash preview emoji"
    (Tui_screens.stash_preview (repeat 30 emoji ^ "\nsecond")
     = repeat 24 emoji ^ "\u{2026}");
  check "truncate_locale fits by units"
    (Tui_screens.truncate_locale 50 (repeat 25 emoji) = repeat 25 emoji);
  check "truncate_locale ascii unchanged"
    (Tui_screens.truncate_locale 5 "abcdefgh" = "abcd\u{2026}");
  check "truncate_locale one" (Tui_screens.truncate_locale 1 "abc" = "\u{2026}");

  (* --- editor realign: old ranges shift by pasted expansion --- *)
  let label = "[Pasted ~3 lines]" in
  let expanded = repeat 100 "x" in
  let text = label ^ " @src/a.ts @src/a.ts" in
  let first = String.length label + 1 in
  let second = first + String.length "@src/a.ts " in
  let mention start path : Tui_input.mention =
    {
      kind = Tui_input.File;
      name = "src/a.ts";
      start;
      stop = start + String.length "@src/a.ts";
      text = "@src/a.ts";
      path = Some path;
    }
  in
  let state =
    {
      (Tui_input.of_text text) with
      Tui_input.pasted =
        [ { Tui_input.text = expanded; label; start = 0; stop = String.length label } ];
      mentions = [ mention first "/ref/src/a.ts"; mention second "/proj/src/a.ts" ];
    }
  in
  (* the editor text keeps only the first occurrence, at its
     expanded position; the reference-root part must survive *)
  let edited = expanded ^ " @src/a.ts" in
  let state = Tui_input.apply_editor_result state (Some edited) in
  check "editor keeps nearest shifted mention"
    (match state.Tui_input.mentions with
     | [ m ] -> m.Tui_input.path = Some "/ref/src/a.ts"
     | _ -> false);
  check "editor mention at surviving occurrence"
    (match state.Tui_input.mentions with
     | [ m ] -> m.Tui_input.start = String.length expanded + 1
     | _ -> false);

  (* --- composer selection copy: tracked expansion only --- *)
  let chip_text = "line1\nline2\nline3" in
  let typed = label ^ " and " ^ label ^ " " in
  let chip_start = String.length label + String.length " and " in
  let input =
    {
      (Tui_input.of_text typed) with
      Tui_input.pasted =
        [
          {
            Tui_input.text = chip_text;
            label;
            start = chip_start;
            stop = chip_start + String.length label;
          };
        ];
      anchor = Some 0;
      cursor = String.length typed;
    }
  in
  check "hand-typed label copies as written"
    (Tui_input.selected_text_expanded input
     = label ^ " and " ^ chip_text ^ " ");
  (* a selection covering only part of the chip copies as written *)
  let partial =
    { input with Tui_input.anchor = Some chip_start; cursor = chip_start + 3 }
  in
  check "partial chip copies as written"
    (Tui_input.selected_text_expanded partial = String.sub label 0 3);

  (* ctrl+c and ctrl+insert both expand the tracked chip *)
  let session = Session.create_new ~title:"par398" () in
  let tui =
    Tui.create ~model:"m" ~provider:"test" ~directory:"/tmp/proj"
      ~color_enabled:false session
  in
  let state = Tui_app.create ~width:100 ~height:30 tui in
  let state = { state with Tui_app.input } in
  let _, action =
    Tui_app.step_term_event ~now:1000. state (`Key (`ASCII 'c', [ `Ctrl ]))
  in
  check "ctrl+c tracked copy"
    (action = Tui_app.Copy_selection (label ^ " and " ^ chip_text ^ " "));
  let _, action =
    Tui_app.step_term_event ~now:1000. state (`Key (`Insert, [ `Ctrl ]))
  in
  check "ctrl+insert tracked copy"
    (action = Tui_app.Copy_selection (label ^ " and " ^ chip_text ^ " "))
