(* par447: dialogs/palette/connect rescan vs opencode v2.6.6
   (read as text only: cli-rs dialogs/{update,open,stash,queued,
   pending_steer,rename,working_directory,message,fork,timeline,
   highlights,experiments,file_changes,palette}.rs, ui/src/
   select.rs truncate, features/update_notification.rs open();
   tui component/dialog-stash.tsx for contrast).

   Gaps fixed:
   - update dialog button focus on a state change under the open
     dialog (dialogs/update.rs draw): every redraw builds a fresh
     button row starting on its last button. Opening while the
     check runs shows Skip alone; the check landing as available
     must refocus Update, and installing ending installed must
     refocus Restart. ococ kept the index from open time, so
     Enter after the check hit Skip (and a failure landing left
     the index past the lone Skip, Enter dead). State changes in
     refresh_data and the install flow now refocus the last
     button; an unchanged state keeps the reader's step.
   - open dialog session footer label (dialogs/open.rs):
     select::truncate(&label, 30) counts characters. ococ used
     Locale.truncate UTF-16 units, cutting an astral label at
     half the character budget.
   - stash preview (dialogs/stash.rs preview): Rust trim
     (U+0085 NEL goes, U+FEFF stays) and select::truncate
     counting characters toward 50, not the TS dialog's JS trim
     and UTF-16 Locale.truncate.

   Rescanned, already matching: queued/pending-steer titles,
   actions and footers; rename trim/empty refusal; working-
   directory copy/reveal/workspaces rows; message actions;
   fork/timeline newest-first, flattened titles and time
   footer; highlights max height and scroll keys; experiments
   search-text descriptions, on/off footer and env lock;
   file-changes counts and name width; palette session-id
   lookup, search footer and searching label. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par447: " ^ name)

let repeat n s = String.concat "" (List.init n (fun _ -> s))

let () =
  (* --- update dialog: fresh button row starts on the last --- *)
  let initial = Tui_screens.update_active_initial in
  check "checking starts on lone Skip" (initial Tui_screens.Update_checking = 0);
  check "available starts on Update"
    (initial Tui_screens.Update_available = 1);
  check "installed starts on Restart"
    (initial Tui_screens.Update_installed = 1);
  check "installing has no button"
    (initial (Tui_screens.Update_installing "2.7.0") = 0);
  check "failed starts on lone Skip"
    (initial (Tui_screens.Update_failed "boom") = 0);
  let on_change = Tui_screens.update_active_on_change in
  (* opened while checking (Skip alone, active 0), check lands *)
  let active =
    on_change ~old_state:Tui_screens.Update_checking
      ~new_state:(Tui_screens.Update_available_version "2.7.0") 0
  in
  check "check landing refocuses Update" (active = 1);
  check "Enter after check installs"
    (Tui_screens.update_confirm
       (Tui_screens.Update_available_version "2.7.0") active
     = Tui_screens.Update_install);
  (* reader stepped to Skip; a refresh with the same state keeps it *)
  check "unchanged state keeps step"
    (on_change
       ~old_state:(Tui_screens.Update_available_version "2.7.0")
       ~new_state:(Tui_screens.Update_available_version "2.7.0") 0
     = 0);
  (* install ends: Restart is the last button *)
  check "installed refocuses Restart"
    (on_change
       ~old_state:(Tui_screens.Update_installing "2.7.0")
       ~new_state:(Tui_screens.Update_installed_version "2.7.0") 0
     = 1);
  (* failure landing: lone Skip, index back in range *)
  let active =
    on_change
      ~old_state:(Tui_screens.Update_available_version "2.7.0")
      ~new_state:(Tui_screens.Update_failed "boom") 1
  in
  check "failed refocuses Skip" (active = 0);
  check "Enter after failure skips"
    (Tui_screens.update_confirm (Tui_screens.Update_failed "boom") active
     = Tui_screens.Update_skip);

  (* --- stash preview: Rust trim, character truncate --- *)
  let emoji = "\240\159\152\128" (* U+1F600 *)
  in
  check "stash preview astral counts once"
    (Tui_screens.stash_preview (repeat 30 emoji) = repeat 30 emoji);
  check "stash preview truncates 50 characters"
    (Tui_screens.stash_preview (repeat 51 emoji)
     = repeat 49 emoji ^ "\226\128\166");
  check "stash preview NEL trimmed"
    (Tui_screens.stash_preview "\194\133hello\194\133" = "hello");
  check "stash preview FEFF kept"
    (Tui_screens.stash_preview "\239\187\191hello"
     = "\239\187\191hello");
  check "stash preview first line only"
    (Tui_screens.stash_preview "  hello  \nworld" = "hello");

  (* --- open dialog footer: character truncate at 30 --- *)
  let session label : Tui_screens.open_session =
    {
      session_id = "ses1";
      title = "t";
      directory = "/home/u/proj";
      project_name = Some label;
      project_canonical = Some "/home/u/proj";
      updated_ms = 0.;
      attention = false;
      running = false;
      in_tab = false;
      parent_id = None;
      archived = false;
    }
  in
  let footer_of label =
    let dialog =
      Tui_screens.open_dialog ~color_enabled:false ~now_ms:0.
        ~home:"/home/u" ~current_directory:"/home/u/proj"
        ~current_session_id:None ~filter:"" ~matched_id:None
        [ session label ] []
    in
    dialog.Tui_dialog.options
    |> List.find_opt (fun (item : Tui_dialog.item) ->
           item.value = "session:ses1")
    |> Option.map (fun (item : Tui_dialog.item) -> item.footer)
  in
  check "open footer astral label untruncated at 20 chars"
    (match footer_of (repeat 20 emoji) with
     | Some (Some footer) ->
         String.length footer
         >= String.length (repeat 20 emoji)
         && String.sub footer 0 (String.length (repeat 20 emoji))
            = repeat 20 emoji
     | _ -> false);
  check "open footer truncates 31 chars to 29 plus ellipsis"
    (match footer_of (repeat 31 emoji) with
     | Some (Some footer) ->
         let prefix = repeat 29 emoji ^ "\226\128\166" in
         String.sub footer 0 (String.length prefix) = prefix
     | _ -> false);
  print_endline "par447 ok"
