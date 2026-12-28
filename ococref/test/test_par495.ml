(* par495: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (read as text only: cli-rs dialogs/{model,
   free_models,palette,integration/mod,integration/form,
   session_list,settings,experiments,skill,stash,mcp,status,
   theme_list,variant,agent,rename}.rs, local.rs
   cycle/move_agent/preferred, local/model_pref.rs; tui
   model-preference.ts, component/dialog-experiments.tsx,
   component/dialog-session-list.tsx).

   Gap fixed: model.json writes skipped the patch()
   sanitization. model-preference.ts update writes
   {...current, ...patch(change)} and patch re-runs
   models()/variants() on the changed field, dropping entries
   with an empty provider/model id and variant entries with
   an empty value; cli-rs model_pref.rs update stages the
   patch through the same sanitizers (its test: saving an
   empty variant leaves variant {}). The replica wrote the
   empty variant ("p/a":"") and empty-id recent/favorite
   entries verbatim, so a later decode dropped them anyway
   but the file (and any other client reading it raw) held
   entries the original never writes, and a previously saved
   variant was not removed by saving "". *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par495: " ^ name)

let read_file path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let write_file path text =
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel text)

let model provider_id model_id : Model_preference.model =
  { provider_id; model_id }

let with_path f =
  let path = Filename.temp_file "par495" ".json" in
  Fun.protect ~finally:(fun () -> try Sys.remove path with _ -> ()) (fun () -> f path)

(* --- saveVariant("") removes the entry, keeps the rest --- *)

let () =
  with_path (fun path ->
      write_file path
        {|{"recent":[],"favorite":[],"variant":{"p/a":"high","p/b":"low"}}|};
      Model_preference.save_variant ~path (model "p" "a") (Some "");
      check "empty variant removes only its entry"
        (read_file path
         = {|{"recent":[],"favorite":[],"variant":{"p/b":"low"}}|});
      Model_preference.save_variant ~path (model "p" "c") (Some "");
      check "empty variant for an unsaved model writes no entry"
        (read_file path
         = {|{"recent":[],"favorite":[],"variant":{"p/b":"low"}}|});
      Model_preference.save_variant ~path (model "p" "b") None;
      check "no variant still stores explicit default"
        (read_file path
         = {|{"recent":[],"favorite":[],"variant":{"p/b":"default"}}|});
      Model_preference.save_variant ~path (model "p" "b") (Some "default");
      check "explicit default also stores default"
        (read_file path
         = {|{"recent":[],"favorite":[],"variant":{"p/b":"default"}}|});
      Model_preference.save_variant ~path (model "" "x") (Some "high");
      check "empty provider still keys as /x (key is non-empty)"
        (read_file path
         = {|{"recent":[],"favorite":[],"variant":{"p/b":"default","/x":"high"}}|}))

(* --- addRecent/setFavorite drop empty-id entries on write --- *)

let () =
  with_path (fun path ->
      write_file path {|{"recent":[],"favorite":[],"variant":{}}|};
      Model_preference.add_recent ~path (model "" "a");
      check "recent drops an empty provider id"
        (read_file path = {|{"recent":[],"favorite":[],"variant":{}}|});
      Model_preference.add_recent ~path (model "p" "");
      check "recent drops an empty model id"
        (read_file path = {|{"recent":[],"favorite":[],"variant":{}}|});
      Model_preference.add_recent ~path (model "p" "a");
      check "recent keeps a named model"
        (read_file path
         = {|{"recent":[{"providerID":"p","modelID":"a"}],"favorite":[],"variant":{}}|});
      Model_preference.set_favorite ~path (model "" "a") true;
      check "favorite drops an empty provider id"
        (read_file path
         = {|{"recent":[{"providerID":"p","modelID":"a"}],"favorite":[],"variant":{}}|});
      let enabled = Model_preference.toggle_favorite ~path (model "p" "") in
      check "toggle of an empty model id writes no favorite"
        (enabled
        && read_file path
           = {|{"recent":[{"providerID":"p","modelID":"a"}],"favorite":[],"variant":{}}|});
      Model_preference.set_favorite ~path (model "p" "a") true;
      check "favorite keeps a named model"
        (read_file path
         = {|{"recent":[{"providerID":"p","modelID":"a"}],"favorite":[{"providerID":"p","modelID":"a"}],"variant":{}}|}))

(* --- the pure list builders stay unsanitized, as in TS --- *)

let () =
  check "recent_models itself keeps the empty-id head"
    (Model_preference.recent_models (model "" "a") [ model "p" "b" ]
     = [ model "" "a"; model "p" "b" ]);
  check "favorite_models itself keeps the empty-id head"
    (Model_preference.favorite_models (model "p" "") [] true
     = [ model "p" "" ])
