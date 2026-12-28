(* par478: composer/home scan vs opencode v2.6.6
   (cli-rs prompt/paste.rs clipboard_text, read as text only).

   Paste labels expand on copy only while the composer itself
   is focused: a selection copied from a dialog, panel, find
   bar, or a focused right pane goes to the clipboard
   verbatim, even when the selected text contains a paste
   label. With the composer focused, labels still expand in
   the order the pastes sit in the composer. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par478: " ^ name)

let () =
  let root = Filename.get_temp_dir_name () in
  let session =
    Session.create_new ~projectID:"par478"
      ~location:{ Session.directory = root; workspaceID = None }
      ()
  in
  let tui =
    Tui.create ~agent:"build" ~model:"some-model" ~provider:"opencode"
      ~directory:root ~color_enabled:false session
  in
  let state = Tui_app.create ~width:80 ~height:24 tui in
  let state =
    {
      state with
      Tui_app.input =
        {
          state.Tui_app.input with
          Tui_input.text = "[Pasted ~3 lines] and [Pasted ~3 lines]";
          pasted =
            [
              {
                Tui_input.text = "SECOND";
                label = "[Pasted ~3 lines]";
                start = 22;
                stop = 40;
              };
              {
                Tui_input.text = "FIRST";
                label = "[Pasted ~3 lines]";
                start = 0;
                stop = 18;
              };
            ];
        };
    }
  in
  let copied = "[Pasted ~3 lines] and [Pasted ~3 lines]!" in
  check "focused composer expands labels in composer order"
    (Tui_app.clipboard_text state copied = "FIRST and SECOND!");
  check "dialog copy stays verbatim"
    (Tui_app.clipboard_text (Tui_app.open_dialog state Tui_app.Models)
       copied
     = copied);
  check "panel copy stays verbatim"
    (Tui_app.clipboard_text (Tui_app.open_panel state Tui_app.Help) copied
     = copied);
  check "find copy stays verbatim"
    (Tui_app.clipboard_text { state with Tui_app.find_open = true } copied
     = copied);
  check "focused right pane copy stays verbatim"
    (Tui_app.clipboard_text
       {
         state with
         Tui_app.terminal_active = true;
         terminal_focused = true;
       }
       copied
     = copied);
  check "unfocused terminal pane keeps composer expansion"
    (Tui_app.clipboard_text
       {
         state with
         Tui_app.terminal_active = true;
         terminal_focused = false;
       }
       copied
     = "FIRST and SECOND!")
