(* par443: dialogs/palette/connect/model/agent rescan vs
   opencode v2.6.6 (read as text only: cli-rs dialogs/{agent,
   variant,theme_list,status,skill,mcp,stash,palette,model,
   free_models,integration/{mod,form},settings,usage}.rs,
   local.rs, ui/src/{select,palette,form,fuzzy}.rs; tui
   component/dialog-{agent,variant,theme-list,status,model,
   model-free}.tsx, command-palette.tsx, model-preference.ts,
   context/local.tsx).

   Gap fixed:
   - model variant selection ignored the configured fallbacks.
     context/local.tsx preferredSelection (cli-rs local.rs
     preferred): the saved per-model variant wins (an explicit
     stored "default" included -- that is why it is stored),
     else the current agent's configured variant when the
     agent's model is the picked one, else the config model
     variant on the same condition; normalized, then kept only
     when the model really has that variant. ococ read only the
     saved preference, so picking (or cycling to) the agent's /
     config's own model dropped its configured variant and the
     model dialog popped the variant picker instead. Agent
     configured models + the config model are now plumbed
     registry/config -> Tui_wiring.data -> Tui_app state and
     used by model choose, model cycle/favorite cycle, and the
     opening selection. Reselecting the current model still
     keeps its current variant; a search-picked variant still
     wins outright.

   Rescanned, already matching: agent/variant/theme/status/
   skill/mcp/stash dialog titles, placeholders, ordering and
   status wording; palette Suggested set/order, 0.7 threshold,
   session-id lookup and settings rows; model dialog
   favorites/recent/free grouping, slash search, variant
   search, collapsed older versions, facts/detail; free-models
   ordering; model-preference persistence; connect/integration
   list/manage/method/key/oauth/command/external flows and the
   integration form; settings 38 rows; DialogSelect grouping,
   wrap and fuzzy keys; usage level/scope/dollars/reset. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par443: " ^ name)

let model provider_id model_id : Model_preference.model =
  { provider_id; model_id }

let pref variant : Model_preference.t =
  { Model_preference.empty with variant }

let ref_ provider_id model_id variant =
  Some (Model_ref.make ~provider_id ~model_id ?variant ())

let () =
  let m = model "anthropic" "claude-x" in
  let agent = ref_ "anthropic" "claude-x" (Some "high") in
  let config = ref_ "anthropic" "claude-x" (Some "low") in
  let preferred = Model_preference.preferred_variant in
  (* no saved preference: agent configured variant wins *)
  check "agent fallback"
    (preferred (pref []) ~agent_model:agent ~config_model:config m
    = Some "high");
  (* agent model is a different model: config variant *)
  check "config fallback"
    (preferred (pref [])
       ~agent_model:(ref_ "openai" "gpt-x" (Some "high"))
       ~config_model:config m
    = Some "low");
  (* agent matches but carries no variant: config consulted *)
  check "agent without variant falls through"
    (preferred (pref [])
       ~agent_model:(ref_ "anthropic" "claude-x" None)
       ~config_model:config m
    = Some "low");
  (* neither matches: no variant *)
  check "no fallback"
    (preferred (pref []) ~agent_model:None
       ~config_model:(ref_ "openai" "gpt-x" (Some "low"))
       m
    = None);
  (* saved variant beats both configured fallbacks *)
  check "saved wins"
    (preferred
       (pref [ ("anthropic/claude-x", "medium") ])
       ~agent_model:agent ~config_model:config m
    = Some "medium");
  (* stored explicit "default" blocks the fallbacks *)
  check "saved default blocks fallback"
    (preferred
       (pref [ ("anthropic/claude-x", "default") ])
       ~agent_model:agent ~config_model:config m
    = None);
  (* configured "default" normalizes to none, no second fallback *)
  check "agent default normalizes"
    (preferred (pref [])
       ~agent_model:(ref_ "anthropic" "claude-x" (Some "default"))
       ~config_model:config m
    = None);
  (* resolve_variant keeps its saved-only meaning *)
  check "resolve saved only"
    (Model_preference.resolve_variant
       (pref [ ("anthropic/claude-x", "medium") ])
       m
    = Some "medium");
  check "resolve none"
    (Model_preference.resolve_variant (pref []) m = None);
  (* state level: current agent's configured model supplies the
     variant, filtered to the model's real variants *)
  let home = Filename.temp_file "par443" "" in
  Sys.remove home;
  Unix.mkdir home 0o755;
  Unix.putenv "HOME" home;
  Unix.putenv "XDG_STATE_HOME" (Filename.concat home "state");
  Unix.putenv "XDG_CONFIG_HOME" (Filename.concat home "config");
  Unix.putenv "XDG_DATA_HOME" (Filename.concat home "data");
  let session = Session.create "ses_par443" in
  let tui =
    Tui.create ~agent:"build" ~model:"other" ~provider:"openai"
      ~directory:"/tmp" ~color_enabled:false session
  in
  let state =
    Tui_app.create
      ~agents:[ ("build", None) ]
      ~agent_models:[ ("build", agent) ]
      ?config_model:config tui
  in
  check "state agent fallback"
    (Tui_app.preferred_variant state ~provider_id:"anthropic"
       ~model_id:"claude-x" ~variants:[ "low"; "high" ]
    = Some "high");
  check "state variant filtered to real list"
    (Tui_app.preferred_variant state ~provider_id:"anthropic"
       ~model_id:"claude-x" ~variants:[ "low" ]
    = None);
  (* a saved explicit default on disk blocks the agent fallback *)
  Model_preference.save_variant m (Some "default");
  check "state saved default blocks"
    (Tui_app.preferred_variant state ~provider_id:"anthropic"
       ~model_id:"claude-x" ~variants:[ "low"; "high" ]
    = None);
  print_endline "par443 ok"
