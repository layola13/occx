(* par483: dialogs/palette/connect/model/plugins rescan vs
   opencode v2.6.6 (read as text only:
   feature-plugins/system/plugins.tsx entries()/label(),
   cli-rs plugins/manager.rs rows(), component/
   dialog-experiments.tsx change(), config/flag.ts flagState(),
   core flag/resolve.ts resolve(), schema config/flag.ts
   localOnly/optInOnly; dialog-integration.tsx and
   plugin/discovery.ts + core plugin/source-directory.ts
   rescanned, no further gap: connect options/orgs already
   localeCompare, credential-id tiebreak follows cli-rs
   sorted_credentials plain cmp, source-directory sorts plain
   </> on target).

   Gaps fixed (last batch's leftovers):
   - Plugins dialog entries sorted bytewise; the original sorts
     each runtime group by label.localeCompare, so "apple"
     precedes "Banana" and digits/punctuation precede letters.
   - flag_source_env reported env for a local-only flag
     (opencode_api) in release channels; resolve.ts returns
     source "default" there whatever OPENCODE_FLAGS says, so
     env must not lock it. In local/dev the env entry (or "all")
     is the source again. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par483: " ^ name)

(* --- plugins dialog: label.localeCompare per runtime group --- *)

let entry ?id ~runtime ~key target : Tui_feature.plugin_entry =
  {
    key;
    runtime;
    internal = false;
    id;
    target;
    status = "active";
    error = None;
    error_ref = None;
    version = None;
    outdated = false;
    updating = false;
    local = false;
    package_target = None;
  }

let labels entries = List.map Tui_feature.plugin_label entries

let () =
  let sorted =
    Tui_feature.sort_plugin_entries
      [
        entry ~runtime:`Tui ~key:"tui:Banana" ~id:"Banana" "Banana";
        entry ~runtime:`Server ~key:"server:aaa" ~id:"aaa" "aaa";
        entry ~runtime:`Tui ~key:"tui:apple" ~id:"apple" "apple";
        entry ~runtime:`Tui ~key:"tui:2fa" ~id:"2fa" "2fa";
        entry ~runtime:`Tui ~key:"tui:_under" ~id:"_under" "_under";
        entry ~runtime:`Server ~key:"server:Zebra" ~id:"Zebra" "Zebra";
        entry ~runtime:`Server ~key:"server:banana" ~id:"banana"
          "banana";
        (* no id: label falls back to target *)
        entry ~runtime:`Tui ~key:"tui:cherry" "cherry";
      ]
  in
  (* localeCompare: punctuation, then digits, then letters
     case-insensitively; byte order would put "2fa" and "Banana"
     before "_under" and "apple". TUI group precedes Server
     even though server "aaa" sorts before every TUI label. *)
  check "plugins localeCompare order per group"
    (labels sorted
    = [ "_under"; "2fa"; "apple"; "Banana"; "cherry"; "aaa";
        "banana"; "Zebra" ]);
  (* equal labels keep input order (JS sort / Rust sort_by are
     stable) *)
  let tied =
    Tui_feature.sort_plugin_entries
      [
        entry ~runtime:`Tui ~key:"tui:first" ~id:"same" "same";
        entry ~runtime:`Tui ~key:"tui:second" ~id:"same" "same";
      ]
  in
  check "plugins equal labels stable"
    (List.map (fun (e : Tui_feature.plugin_entry) -> e.key) tied
    = [ "tui:first"; "tui:second" ])

(* --- flag_source_env: local-only source --- *)

let source ?(channel = "latest") env flag =
  Tui_data.flag_source_env ~getenv:(fun _ -> env) ~channel flag

let () =
  (* resolve.ts:54: localOnly outside local/dev is
     {enabled:false, source:"default"} whatever env says *)
  check "local-only explicit env not source in release"
    (not (source (Some "opencode_api") "opencode_api"));
  check "local-only -flag env not source in release"
    (not (source (Some "-opencode_api") "opencode_api"));
  check "local-only all env not source in release"
    (not (source (Some "all") "opencode_api"));
  check "local-only env not source on preview channel"
    (not
       (source ~channel:"beta" (Some "opencode_api") "opencode_api"));
  (* default channel argument is the release channel *)
  check "local-only env not source by default"
    (not
       (Tui_data.flag_source_env
          ~getenv:(fun _ -> Some "opencode_api")
          "opencode_api"));
  (* in local/dev the env decides again, including locking off *)
  check "local-only explicit env is source in dev"
    (source ~channel:"dev" (Some "opencode_api") "opencode_api");
  check "local-only -flag env is source in local"
    (source ~channel:"local" (Some "-opencode_api") "opencode_api");
  check "local-only all env is source in dev"
    (source ~channel:"dev" (Some "all") "opencode_api");
  check "local-only no env not source in dev"
    (not (source ~channel:"dev" None "opencode_api"));
  (* non-local-only flags unchanged in release *)
  check "rich_media all env is source in release"
    (source (Some "all") "rich_media");
  check "rich_media -flag env is source in release"
    (source (Some "-rich_media") "rich_media");
  check "opt-in-only all env not source"
    (not (source (Some "all") "todo"));
  check "opt-in-only explicit env is source"
    (source (Some "todo") "todo")

(* --- Experiments change(): a local-only flag entry would not
   be env-locked in release, and would be in dev --- *)

let () =
  let experiment : Tui_screens.experiment =
    {
      experiment_id = "opencode_api";
      experiment_title = "OpenCode API";
      experiment_description = "";
      experiment_default = false;
      experiment_flag = Some "opencode_api";
    }
  in
  let change channel =
    Tui_screens.experiment_change ~config:[]
      ~flag_enabled:(fun _ -> false)
      ~flag_source_env:
        (Tui_data.flag_source_env
           ~getenv:(fun _ -> Some "opencode_api")
           ~channel)
      ~saving:false experiment
  in
  check "local-only toggle not env-locked in release"
    (change "latest"
    = Tui_screens.Experiment_toggle ("opencode_api", true));
  check "local-only toggle env-locked in dev"
    (match change "dev" with
     | Tui_screens.Experiment_env_locked _ -> true
     | _ -> false)
