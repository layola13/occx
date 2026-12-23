(* par475: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (read as text only: tui component/{command-palette,
   dialog-model,dialog-model-free,dialog-integration,
   dialog-variant,dialog-agent,dialog-theme-list,
   dialog-session-list,dialog-open,dialog-mcp,dialog-skill,
   dialog-stash,dialog-workspaces,dialog-config,
   model-options}.tsx, ui/{dialog-select.tsx,
   select-controller.ts,dialog.tsx}, model-preference.ts,
   util/connected-provider.ts; cli-rs dialogs/{palette,model,
   free_models,agent,variant,theme_list,skill,stash,mcp,
   settings,worktrees,session_list,open}.rs,
   dialogs/integration/{mod,form}.rs, ui/{select,dialog,
   palette}.rs).

   No provable semantic difference found in this pass: the
   areas above were rechecked item by item against the Rust
   dialogs (the replica's reference where TS and Rust differ,
   e.g. POPULAR_PROVIDERS order, worktree byte-length sort,
   select End on an empty list) and matched. Zero library
   changes; the probes below pin edge semantics verified
   during the rescan so a later line does not regress them:
   integration link_rows separator/width edges, OAUTH_CODE
   tail cap, variant list duplicates, settings change() with
   an unknown stored value and a non-number range value,
   palette session-row label/search_footer, free-models
   favorites-at-open ordering in list and search, and model
   variant_search picking the named variant. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par475: " ^ name)

let repeat text count = String.concat "" (List.init count (fun _ -> text))

(* --- dialogs/integration/mod.rs link_text/link_rows --- *)

let () =
  (* width = min(60, terminal - 2) - 2 * DIALOG_INSET *)
  check "link exact fit one row"
    (Connect.link_rows ~terminal_width:90 (repeat "a" 54)
    = [ repeat "a" 54 ]);
  (* the first row ends after the last URL separator in reach;
     the second row is select::truncate (width - 1 + ellipsis) *)
  check "link breaks at separator"
    (Connect.link_rows ~terminal_width:90
       ("https://example.com/" ^ repeat "a" 60)
    = [ "https://example.com/"; repeat "a" 53 ^ "\u{2026}" ]);
  (* a separator whose cut would fill the row exactly is not
     used (cut + 1 < width), so the row hard-wraps *)
  check "link separator at row end not used"
    (Connect.link_rows ~terminal_width:90
       (repeat "a" 53 ^ "/" ^ repeat "b" 10)
    = [ repeat "a" 53 ^ "/"; repeat "b" 10 ]);
  (* saturating width: a terminal too narrow for the insets
     still yields the empty first row plus the ellipsis row,
     and an empty URL stays a single empty row *)
  check "link zero width"
    (Connect.link_rows ~terminal_width:8 "https://example.com"
    = [ ""; "\u{2026}" ]);
  check "link zero width empty url"
    (Connect.link_rows ~terminal_width:8 "" = [ "" ])

(* --- dialogs/integration/mod.rs oauth_code (OAUTH_CODE) --- *)

let () =
  check "oauth code four tail"
    (Connect.oauth_code "enter ABCD-EFGH now" = Some "ABCD-EFGH");
  (* the tail takes at most five code characters *)
  check "oauth code tail capped at five"
    (Connect.oauth_code "ABCD-EFGHIJ" = Some "ABCD-EFGHI");
  check "oauth code lowercase no match"
    (Connect.oauth_code "abcd-efgh" = None);
  check "oauth code short tail no match"
    (Connect.oauth_code "ABCD-EFG" = None);
  check "oauth code later start wins"
    (Connect.oauth_code "nope WXYZ-12345 end" = Some "WXYZ-12345")

(* --- dialog-variant.tsx / dialogs/variant.rs --- *)

let () =
  let dialog =
    Tui_dialogs.variant_dialog ~current:"high"
      [ "default"; "high"; "high"; "low" ]
  in
  let values =
    List.map
      (fun (item : Tui_dialog.item) -> item.value)
      (Tui_dialog.visible_options dialog)
  in
  (* Default first, the stored "default" filtered out, and
     duplicate variant ids keep both rows *)
  check "variant rows" (values = [ "default"; "high"; "high"; "low" ]);
  check "variant default value"
    (Tui_dialogs.variant_value "default" = None
    && Tui_dialogs.variant_value "high" = Some "high")

(* --- dialogs/settings.rs change() --- *)

let setting_of path =
  List.find
    (fun (setting : Tui_dialogs.setting) -> setting.path = path)
    Tui_dialogs.settings

let () =
  let color_mode = setting_of [ "theme"; "mode" ] in
  (* position() misses an unknown stored value, so at = -1:
     Right lands on the first choice, Left on the second
     ((-1 - 1 + len) rem_euclid len) *)
  check "setting unknown right"
    (Tui_dialogs.setting_change (Some (Tui_dialogs.SString "bogus"))
       color_mode 1
    = Some (Tui_dialogs.SString "system"));
  check "setting unknown left"
    (Tui_dialogs.setting_change (Some (Tui_dialogs.SString "bogus"))
       color_mode (-1)
    = Some (Tui_dialogs.SString "dark"));
  check "setting wrap right"
    (Tui_dialogs.setting_change (Some (Tui_dialogs.SString "light"))
       color_mode 1
    = Some (Tui_dialogs.SString "system"));
  check "setting wrap left"
    (Tui_dialogs.setting_change (Some (Tui_dialogs.SString "system"))
       color_mode (-1)
    = Some (Tui_dialogs.SString "light"));
  let scroll_speed = setting_of [ "scroll"; "speed" ] in
  (* a non-number stored value reads as NaN; f64::max/min drop
     the NaN, so the step lands on the range minimum *)
  check "setting range non-number lands on min"
    (Tui_dialogs.setting_change (Some (Tui_dialogs.SString "fast"))
       scroll_speed 1
    = Some (Tui_dialogs.SNumber 0.25));
  check "setting range clamped unchanged is None"
    (Tui_dialogs.setting_change (Some (Tui_dialogs.SNumber 10.0))
       scroll_speed 1
    = None
    && Tui_dialogs.setting_change (Some (Tui_dialogs.SNumber 0.25))
         scroll_speed (-1)
       = None)

(* --- dialogs/palette.rs session_option label/search_footer --- *)

let palette_session_row ~archived ~directory ~projects id =
  let session =
    Tui_dialog.make_session_entry ~id ~title:"My session" ~directory
      ~project_id:"p1" ~archived ()
  in
  let dialog =
    Tui_dialog.command_palette ~sessions:[ session ] ~projects
      ~filter:id ()
  in
  List.find
    (fun (item : Tui_dialog.item) -> item.value = "session:" ^ id)
    dialog.Tui_dialog.options

let () =
  let id = "ses_475palette00000000000001" in
  (* directory is the project canonical: the label is the
     project name alone, no "name · basename" *)
  let row =
    palette_session_row ~archived:true ~directory:"/home/u/other"
      ~projects:[ ("p1", Some "Other", Some "/home/u/other") ] id
  in
  check "palette archived label"
    (row.search_footer = Some "Archived session \u{00b7} Other");
  check "palette session search text is trimmed filter"
    (row.search_text = id);
  (* canonical "/" has no project name: the label falls back
     to the directory basename *)
  let row =
    palette_session_row ~archived:false ~directory:"/home/u/other"
      ~projects:[ ("p1", Some "Root", Some "/") ] id
  in
  check "palette root canonical label"
    (row.search_footer = Some "Session \u{00b7} other")

(* --- dialogs/free_models.rs options ordering --- *)

let model ?(variants = []) ?(favorite = false) provider_id model_id name :
    Tui_dialog.model_entry =
  {
    provider_id;
    provider_name = provider_id;
    model_id;
    name;
    favorite;
    free = true;
    detail_text = None;
    recent_rank = None;
    favorite_rank = None;
    family = None;
    variants;
    facts_text = "";
    deprecated = false;
  }

let values dialog =
  List.map
    (fun (item : Tui_dialog.item) -> item.value)
    (Tui_dialog.visible_options dialog)

let () =
  let models =
    [
      model "opencode" "alpha-one" "Alpha One";
      model "opencode" "alpha-two" "Alpha Two";
      model "opencode" "beta" "Beta";
    ]
  in
  (* unfiltered: favorites at open first, then recent-at-open
     order, then server order *)
  let dialog =
    Tui_dialog.model_dialog ~connected:false
      ~favorites_at_open:[ ("opencode", "beta") ]
      ~recent_at_open:[ ("opencode", "alpha-two"); ("opencode", "alpha-one") ]
      models
  in
  check "free list favorites then recent"
    (values dialog
    = [ "opencode/beta"; "opencode/alpha-two"; "opencode/alpha-one" ]);
  (* search: favorites at open rank ahead of fuzzy score, so
     the favorited second server row leads the matches *)
  let dialog =
    Tui_dialog.model_dialog ~connected:false
      ~favorites_at_open:[ ("opencode", "alpha-two") ]
      ~recent_at_open:[] models
  in
  let dialog = { dialog with Tui_dialog.filter = "alpha" } in
  check "free search favorite first"
    (values dialog = [ "opencode/alpha-two"; "opencode/alpha-one" ])

(* --- dialogs/model.rs variant_search --- *)

let () =
  let models =
    [
      {
        (model ~variants:[ "low"; "high" ] "prov" "alpha" "Alpha")
        with
        free = false;
      };
    ]
  in
  let dialog = Tui_dialog.model_dialog ~connected:true models in
  let dialog = { dialog with Tui_dialog.filter = "alpha high" } in
  match Tui_dialog.visible_options dialog with
  | [ item ] ->
      check "variant search picks named variant"
        (item.value = "prov/alpha"
        && item.picked_variant = Some "high")
  | _ -> check "variant search one row" false

let () = print_endline "par475 ok"
