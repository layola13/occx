(* par411: dialogs/palette/connect/model rescan vs opencode
   v2.6.6. Three gaps, all in the dialog layer:

   - util/path.rs Flavor::basename: the native flavour on
     Windows splits on backslashes and drops a drive prefix.
     The palette session label (dialogs/session_list.rs
     session_label) and the open/session screens read directory
     basenames through it, so a Windows directory labelled its
     row with the whole path instead of its last segment.
   - ui/dialog-select.tsx clampDetail: the wrapped line is
     trimEnd and the rest trimStart in full JS whitespace
     (tab, NBSP, FEFF, the Unicode spaces), not only the ASCII
     space the split point looks for; and the fallback split
     fit.length || 1 keeps a first character wider than the
     row whole instead of cutting it at one byte.
   - dialogs/model.rs variant_search: a search word matches a
     variant id eq_ignore_ascii_case (ASCII folds, the rest
     exact) and the picked name is the word's full Unicode
     lowercase, looked back up eq_ignore_ascii_case -- so
     "astra hİgh" still lists the model whose variant is
     "HİGH" but Enter names no variant, İ having lowercased
     past the id. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par411: " ^ name)

let entry id name ?(variants = []) () : Tui_dialog.model_entry =
  {
    provider_id = "openai";
    provider_name = "OpenAI";
    model_id = id;
    name;
    favorite = false;
    free = false;
    detail_text = None;
    recent_rank = None;
    favorite_rank = None;
    family = None;
    variants;
    facts_text = "";
    deprecated = false;
  }

let () =
  (* --- Flavor::basename (util/path.rs) --- *)
  let win = Tui_dialog.basename_of_path ~windows:true in
  let posix = Tui_dialog.basename_of_path ~windows:false in
  check "windows basename backslashes" (win "C:\\work\\app" = "app");
  check "windows basename trailing separator"
    (win "C:\\work\\app\\" = "app");
  check "windows basename drive only" (win "C:" = "" && win "C:\\" = "");
  check "windows basename drive relative" (win "C:foo" = "foo");
  check "windows basename unc" (win "\\\\server\\share\\dir" = "dir");
  check "windows basename mixed separators" (win "a/b\\c" = "c");
  check "basename root and empty"
    (win "/" = "" && win "" = "" && posix "/" = "" && posix "" = "");
  check "posix basename" (posix "/a/b//" = "b" && posix "a" = "a");
  check "posix basename keeps backslashes"
    (posix "C:\\work\\app" = "C:\\work\\app");
  check "screens basename is the native flavour"
    (Tui_screens.basename "/a/b/" = "b");

  (* --- clampDetail (ui/dialog-select.tsx) --- *)
  let clamp = Tui_dialog.clamp_detail in
  check "clamp short text stands" (clamp "hello" 10 2 = "hello");
  check "clamp word wrap and ellipsis"
    (clamp "hello world again" 10 2 = "hello\nworld aga\xe2\x80\xa6");
  check "clamp wide char wider than the row stays whole"
    (clamp "\xe4\xbd\xa0\xe5\xa5\xbd\xe4\xb8\x96\xe7\x95\x8c" 1 3
     = "\xe4\xbd\xa0\n\xe5\xa5\xbd\n\xe2\x80\xa6");
  check "clamp trims NBSP at the split"
    (clamp "abcde\xc2\xa0 fghij klmno" 6 2
     = "abcde\nfghij\xe2\x80\xa6");
  check "clamp trims tab at the split"
    (clamp "abcde\t fghij klmno" 6 2 = "abcde\nfghij\xe2\x80\xa6");
  check "clamp trims FEFF at the split"
    (clamp "abcde\xef\xbb\xbf fghij klmno" 6 2
     = "abcde\nfghij\xe2\x80\xa6");

  (* --- variant_search (dialogs/model.rs) --- *)
  let models =
    [
      entry "astra" "Astra"
        ~variants:[ "H\xc4\xb0GH"; "low" ] ();
      entry "borealis" "Borealis" ~variants:[ "High" ] ();
    ]
  in
  let search filter =
    let dialog =
      { (Tui_dialog.model_dialog ~connected:true models) with
        Tui_dialog.filter
      }
    in
    Tui_dialog.visible_options dialog
  in
  (match search "astra h\xc4\xb0gh" with
   | [ item ] ->
       check "dotted capital I lists but names no variant"
         (item.value = "openai/astra" && item.picked_variant = None)
   | _ -> check "dotted capital I lists but names no variant" false);
  (match search "borealis HIGH" with
   | [ item ] ->
       check "ascii variant word picks the spelled id"
         (item.picked_variant = Some "High")
   | _ -> check "ascii variant word picks the spelled id" false);
  (match search "astra low" with
   | [ item ] ->
       check "plain variant word still picks"
         (item.picked_variant = Some "low")
   | _ -> check "plain variant word still picks" false)
