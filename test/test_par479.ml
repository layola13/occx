(* par479: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (read as text only: tui component/dialog-experiments.tsx,
   config/flag.ts, config/index.tsx useSessionFindExperiment,
   core flag/resolve.ts, schema config/flag.ts; cli-rs
   dialogs/{experiments,queued,pending_steer,message,fork,
   timeline,status,highlights,file_changes}.rs).

   Gaps fixed:
   - TUI flag resolution (rich_media in the Experiments dialog)
     ignored experimental.all_flags, treated "-all"/"all,-all"
     as env-on, and let a "-flag" anywhere beat a later "flag":
     resolve.ts builds a Map (last entry wins), "all" counts
     only when it resolves true, configured beats all_flags,
     all_flags:false falls through to the channel default, and
     opt-in-only/local-only flags skip the wildcards/default.
   - Toggling rich_media in the Experiments dialog never
     flipped its footer or the next toggle: the stored flag
     resolver closed over the load-time config while only
     experiments_config was updated (pinned here at the
     experiment_change/dialog level; the state wrap lives in
     tui_app's Experiments branch).
   - session-find gated through the flag resolver, so
     OPENCODE_FLAGS=all (or a dev channel) turned /find on;
     useSessionFindExperiment is config === true only. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par479: " ^ name)

let config fields =
  Json.Object [ ("experimental", Json.Object fields) ]

let enabled ?env ?(channel = "latest") cfg flag =
  Tui_data.flag_enabled_of
    ~getenv:(fun _ -> env)
    ~config:cfg ~channel flag

let source_env env flag =
  Tui_data.flag_source_env ~getenv:(fun _ -> env) flag

(* --- flag/resolve.ts env Map: last entry wins --- *)

let () =
  let cfg = config [] in
  check "env later flag beats earlier -flag"
    (enabled ~env:"-rich_media,rich_media" cfg "rich_media");
  check "env later -flag beats earlier flag"
    (not (enabled ~env:"rich_media,-rich_media" cfg "rich_media"));
  check "env -all is not an override"
    (not (enabled ~env:"-all" cfg "rich_media")
    && not (source_env (Some "-all") "rich_media"));
  check "env all,-all falls through to config"
    (enabled ~env:"all,-all"
       (config [ ("rich_media", Json.Bool true) ])
       "rich_media"
    && not (source_env (Some "all,-all") "rich_media"));
  check "env all,-flag locks off"
    (not (enabled ~env:"all,-rich_media" cfg "rich_media")
    && source_env (Some "all,-rich_media") "rich_media");
  check "env -all,flag locks on"
    (enabled ~env:"-all,rich_media" cfg "rich_media"
    && source_env (Some "-all,rich_media") "rich_media");
  (* JS trim + empty items dropped *)
  check "env trim and empties"
    (enabled ~env:" , rich_media ,," cfg "rich_media")

(* --- experimental.all_flags --- *)

let () =
  check "all_flags turns rich_media on in release"
    (enabled (config [ ("all_flags", Json.Bool true) ]) "rich_media");
  check "configured false beats all_flags"
    (not
       (enabled
          (config
             [ ("all_flags", Json.Bool true);
               ("rich_media", Json.Bool false) ])
          "rich_media"));
  check "all_flags false falls through to channel default"
    (enabled ~channel:"dev"
       (config [ ("all_flags", Json.Bool false) ])
       "rich_media"
    && not
         (enabled
            (config [ ("all_flags", Json.Bool false) ])
            "rich_media"));
  check "env beats all_flags"
    (not
       (enabled ~env:"-rich_media"
          (config [ ("all_flags", Json.Bool true) ])
          "rich_media"))

(* --- opt-in-only / local-only --- *)

let () =
  let cfg = config [ ("all_flags", Json.Bool true) ] in
  check "opt-in-only skips all_flags" (not (enabled cfg "todo"));
  check "opt-in-only skips env all"
    (not (enabled ~env:"all" (config []) "todo")
    && not (source_env (Some "all") "todo"));
  check "opt-in-only skips channel default"
    (not (enabled ~channel:"dev" (config []) "todo"));
  check "opt-in-only explicit env on"
    (enabled ~env:"todo" (config []) "todo");
  check "local-only off in release despite env/config"
    (not
       (enabled ~env:"opencode_api"
          (config [ ("opencode_api", Json.Bool true) ])
          "opencode_api"));
  check "local-only on in dev via channel"
    (enabled ~channel:"dev" (config []) "opencode_api")

(* --- Experiments dialog: all_flags footer + toggle direction --- *)

let () =
  let cfg = config [ ("all_flags", Json.Bool true) ] in
  let flag_enabled flag =
    Tui_data.flag_enabled_of ~getenv:(fun _ -> None) ~config:cfg
      ~channel:"latest" flag
  in
  let dialog =
    Tui_screens.experiments_dialog
      ~config:(Tui_data.experiments_config_of cfg)
      ~flag_enabled ()
  in
  let rich =
    List.find
      (fun (item : Tui_dialog.item) -> item.value = "rich_media")
      dialog.Tui_dialog.options
  in
  check "rich_media footer on via all_flags" (rich.footer = Some "on");
  let experiment =
    List.find
      (fun (e : Tui_screens.experiment) ->
        e.experiment_id = "rich_media")
      Tui_screens.experiments
  in
  (* toggling an all_flags-on entry writes explicit false *)
  check "toggle from all_flags writes false"
    (Tui_screens.experiment_change
       ~config:(Tui_data.experiments_config_of cfg)
       ~flag_enabled ~flag_source_env:(fun _ -> false) ~saving:false
       experiment
    = Tui_screens.Experiment_toggle ("rich_media", false));
  (* after the write, the layered resolver flips back *)
  let layered flag =
    if flag = "rich_media" then false else flag_enabled flag
  in
  check "toggle back writes true"
    (Tui_screens.experiment_change
       ~config:[ ("rich_media", false); ("all_flags", true) ]
       ~flag_enabled:layered ~flag_source_env:(fun _ -> false)
       ~saving:false experiment
    = Tui_screens.Experiment_toggle ("rich_media", true))
