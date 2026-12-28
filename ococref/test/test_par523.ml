(* par523: dialogs/connect/model/palette rescan vs opencode
   v2.6.6 (source read as text only, never compiled or run:
   cli-rs dialogs/{palette,model,free_models,agent,variant,
   theme_list,skill,mcp,status,stash,error_details,export,
   pair,worktree_name}.rs, dialogs/integration/{mod,form}.rs,
   ui/{palette,select}.rs).

   Gap fixed: dialogs/error_details.rs details()/view() read
   context, diagnostic_ref and source as Options, so a
   present-but-empty value still contributes its line (blank
   context line, bare "Reference: ", empty muted source
   line, and the investigate prompt's log-entry paragraph
   with the empty reference). The replica followed the TS
   util/error-details.ts falsy reading and omitted them,
   while its own pixel renderer already kept the empty
   reference/source lines. The Rust dialogs are the
   replica's reference where TS and Rust differ (par499),
   as with the empty-identity connect semantics.

   The remaining probes pin edge semantics verified on this
   pass that earlier lines did not pin. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par523: " ^ name)

(* --- dialogs/error_details.rs: empty Some values stand --- *)
let () =
  let details : Tui_screens.error_details =
    {
      error_title = "MCP server: x";
      source = Some "";
      error = "boom";
      context = Some "";
      diagnostic_ref = Some "";
    }
  in
  check "error details text keeps empty context/ref"
    (Tui_screens.error_details_text details
     = "MCP server: x\n\nError: boom\nReference: ");
  check "error details prompt keeps empty ref paragraph"
    (String.split_on_char '\n' (Tui_screens.error_details_prompt details)
     |> List.exists (fun line ->
            String.starts_with
              ~prefix:"Find the server log entry matching reference  and"
              line));
  let panel =
    Tui_screens.error_panel ~copied:false ~width:120 ~offset:0 details
  in
  check "error panel keeps empty source/reference lines"
    (panel.Tui_dialogs.lines = [ ""; "boom"; "Reference: " ]);
  check "error panel empty lines muted"
    (panel.Tui_dialogs.muted_lines = [ 0; 2 ]);
  let bare : Tui_screens.error_details =
    {
      error_title = "T";
      source = None;
      error = "boom";
      context = None;
      diagnostic_ref = None;
    }
  in
  check "error details text without optionals"
    (Tui_screens.error_details_text bare = "T\nError: boom");
  let panel =
    Tui_screens.error_panel ~copied:false ~width:120 ~offset:0 bare
  in
  check "error panel without optionals"
    (panel.Tui_dialogs.lines = [ "boom" ]
    && panel.Tui_dialogs.muted_lines = [])

(* --- dialogs/variant.rs: Default first, a literal "default"
   variant does not repeat, current falls back to Default --- *)
let () =
  let dialog =
    Tui_dialogs.variant_dialog [ "high"; "default"; "low"; "default" ]
  in
  check "variant rows"
    (List.map
       (fun (item : Tui_dialog.item) -> (item.value, item.title))
       dialog.Tui_dialog.options
     = [
         ("default", "Default"); ("high", "high"); ("low", "low");
       ]);
  check "variant current default" (dialog.Tui_dialog.current = Some "default");
  check "variant render filter off" (not dialog.Tui_dialog.render_filter);
  let dialog =
    Tui_dialogs.variant_dialog ~current:"gone" [ "high" ]
  in
  check "variant unknown current selects first"
    (dialog.Tui_dialog.selected = 0)

(* --- dialogs/agent.rs: an empty description is still a
   description (Some ""), only None leaves the row bare --- *)
let () =
  let dialog =
    Tui_dialog.agent_dialog [ ("a", Some ""); ("b", None) ]
  in
  check "agent empty description kept"
    (List.map
       (fun (item : Tui_dialog.item) -> item.description)
       dialog.Tui_dialog.options
     = [ Some ""; None ])

(* --- dialogs/mcp.rs: an unknown status reads Disabled and
   toggles as connect; pending wins the label --- *)
let () =
  let server status : Tui_dialogs.mcp_server =
    { name = "s"; status; error = None; integration_id = None }
  in
  check "mcp unknown status label"
    (Tui_dialogs.mcp_status_label ~loading:false (server "weird")
     = "Disabled \u{25cb}");
  check "mcp unknown toggle title"
    (Tui_dialogs.mcp_toggle_title (Some (server "weird")) = "connect");
  check "mcp loading label wins over connected"
    (Tui_dialogs.mcp_status_label ~loading:true (server "connected")
     = "Connecting \u{2026}")

(* --- dialogs/stash.rs relative_time: a NaN or infinite age
   falls through every comparison to the datetime text --- *)
let () =
  let datetime _ = "DATE" in
  check "stash nan timestamp"
    (Tui_screens.stash_relative_time ~now_ms:1_000_000. ~datetime
       Float.nan
     = "DATE");
  check "stash infinite age"
    (Tui_screens.stash_relative_time ~now_ms:1_000_000. ~datetime
       Float.neg_infinity
     = "DATE");
  check "stash future timestamp just now"
    (Tui_screens.stash_relative_time ~now_ms:1_000_000. ~datetime
       2_000_000.
     = "just now")

(* --- dialogs/worktree_name.rs slugify: Unicode lowercase
   first (Kelvin sign reads k, dotted capital I keeps its
   i), then ASCII alnum or a single dash --- *)
let () =
  check "slugify kelvin" (Worktree.slugify "\u{212a}ELVIN" = "kelvin");
  check "slugify dotted capital i" (Worktree.slugify "\u{130}" = "i");
  check "slugify unicode" (Worktree.slugify "\u{dc}n\u{ef}code 42" = "n-code-42")

(* --- dialogs/skill.rs: titles pad to the widest name in
   characters (an astral name counts once), descriptions
   collapse Rust whitespace (NEL yes, FEFF no) --- *)
let () =
  let skill id name description : Tui_dialogs.skill =
    { id; skill_name = name; description }
  in
  let dialog =
    Tui_dialogs.skill_dialog
      (Tui_dialogs.Loaded
         [
           skill "a" "\u{1f600}x" (Some "one\u{85}two\u{feff}three");
           skill "b" "abcd" (Some "  \u{85} ");
         ])
  in
  check "skill astral pad by characters"
    (List.map
       (fun (item : Tui_dialog.item) -> item.title)
       dialog.Tui_dialog.options
     = [ "\u{1f600}x  "; "abcd" ]);
  check "skill description collapse"
    (List.map
       (fun (item : Tui_dialog.item) -> item.description)
       dialog.Tui_dialog.options
     = [ Some "one two\u{feff}three"; None ])

(* --- ui/palette.rs: settings rows join only while
   filtering; the empty filter shows Suggested duplicates
   then the commands, no settings --- *)
let () =
  let settings : Tui_dialog.palette_setting list =
    [
      {
        setting_id = "theme.name";
        setting_title = "Theme";
        setting_category = "Appearance";
        setting_keywords = [];
      };
    ]
  in
  let values dialog =
    List.map
      (fun (item : Tui_dialog.item) -> item.value)
      (Tui_dialog.visible_options dialog)
  in
  let empty = Tui_dialog.command_palette ~settings () in
  check "palette empty filter hides settings"
    (not (List.mem "setting:theme.name" (values empty)));
  check "palette empty filter suggested duplicate"
    (List.mem "suggested:model.list" (values empty));
  let filtering =
    Tui_dialog.command_palette ~settings ~filter:"theme" ()
  in
  check "palette filtering shows settings"
    (List.mem "setting:theme.name" (values filtering))
