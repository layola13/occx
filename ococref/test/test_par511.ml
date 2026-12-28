(* par511: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (source read as text only: cli-rs dialogs/{palette,
   model,free_models,agent,variant,rename,worktree_name,stash,
   usage,settings}.rs, dialogs/integration/{mod,form}.rs,
   ui/{palette,fuzzy,form}.rs, local.rs cycle/cycle_favorite/
   move_agent/toggle_favorite, local/model_pref.rs; tui
   context/local.tsx toggleFavorite, model-preference.ts).

   Gap fixed: toggleFavorite decided "already a favorite" by
   the joined key "<providerID>/<modelID>", so with "a/b"+"c"
   favorited, toggling its key twin "a"+"b/c" read as
   unfavoriting and left no favorite at all. local.rs
   toggle_favorite (like local.tsx) checks the provider/model
   pair for existence, while favorite_models still removes by
   key, so the twin toggle turns on and replaces the twin.

   Pinned, already matching: recent_models dedupes by key
   (the twin drops), favorite_models removal is by key, and
   an exact-pair toggle still turns off. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par511: " ^ name)

let model provider_id model_id : Model_preference.model =
  { provider_id; model_id }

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

let with_path f =
  let path = Filename.temp_file "par511" ".json" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with _ -> ())
    (fun () -> f path)

(* --- toggleFavorite: existence by pair, removal by key --- *)

let () =
  with_path (fun path ->
      write_file path
        {|{"recent":[],"favorite":[{"providerID":"a/b","modelID":"c"}],"variant":{}}|};
      let enabled =
        Model_preference.toggle_favorite ~path (model "a" "b/c")
      in
      check "key twin toggles on, replacing the twin"
        (enabled
        && read_file path
           = {|{"recent":[],"favorite":[{"providerID":"a","modelID":"b/c"}],"variant":{}}|});
      let enabled =
        Model_preference.toggle_favorite ~path (model "a" "b/c")
      in
      check "exact pair toggles off"
        ((not enabled)
        && read_file path
           = {|{"recent":[],"favorite":[],"variant":{}}|});
      let enabled =
        Model_preference.toggle_favorite ~path (model "a/b" "c")
      in
      check "twin toggles back on from empty"
        (enabled
        && read_file path
           = {|{"recent":[],"favorite":[{"providerID":"a/b","modelID":"c"}],"variant":{}}|}))

(* --- the key-based list builders stay key-based --- *)

let () =
  check "recent_models dedupes the key twin"
    (Model_preference.recent_models (model "a" "b/c")
       [ model "a/b" "c"; model "p" "x" ]
     = [ model "a" "b/c"; model "p" "x" ]);
  check "favorite_models removes the key twin when disabling"
    (Model_preference.favorite_models (model "a" "b/c")
       [ model "a/b" "c"; model "p" "x" ] false
     = [ model "p" "x" ]);
  check "favorite_models prepends ahead of the rest when enabling"
    (Model_preference.favorite_models (model "a" "b/c")
       [ model "p" "x" ] true
     = [ model "a" "b/c"; model "p" "x" ])

let () = print_endline "test_par511 ok"
