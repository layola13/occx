(* par369: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (cli auth/form.ts active, cli-rs mini splash.rs title +
   prompt/history.rs step + prompt/mod.rs history(),
   tui plugins/host.rs storage_merge; read as text only).
   The diff tree/sources/view, sidebar sections and the form
   validate/commit paths rescanned: already match
   (par349/par357/par361/par365).

   Gaps fixed:
   - form: the CLI auth form's array `when` includes
     String(condition.value), so a number condition spelled
     1.0 / 1e2 / 1e21 in JSON matches the multiselect answers
     "1" / "100" / "1e+21", not the raw JSON text.
   - mini: Up at the oldest history entry does not apply, so
     an edited recall is kept instead of reset to the entry.
   - mini: the exit splash title collapses Rust whitespace
     (NBSP/NEL/ideographic runs; FEFF is not whitespace) and
     truncates to 50 characters, not 50 display cells.
   - sidebar: the MCP/Todo fold and the getting-started
     dismiss merge their field into the stored object
     (storage_merge), keeping other keys in the file. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par369: " ^ name)

(* --- form array when String(condition.value) (auth/form.ts) --- *)

let () =
  let gated op want =
    Auth_login.form_field ~when_:[ ("mode", op, want) ] ~key:"extra" "string"
  in
  let active op want answer =
    Auth_login.field_active (gated op want) [ ("mode", answer) ]
  in
  let array items = Json.Array (List.map (fun item -> Json.String item) items) in
  check "when 1.0 matches \"1\""
    (active "eq" (Json.Number "1.0") (array [ "1" ]));
  check "when 1e2 matches \"100\""
    (active "eq" (Json.Number "1e2") (array [ "x"; "100" ]));
  check "when 1e21 matches \"1e+21\""
    (active "eq" (Json.Number "1e21") (array [ "1e+21" ]));
  check "when 0.0000001 matches \"1e-7\""
    (active "eq" (Json.Number "0.0000001") (array [ "1e-7" ]));
  check "when raw spelling does not match"
    (not (active "eq" (Json.Number "1.0") (array [ "1.0" ])));
  check "when neq with JS spelling"
    (not (active "neq" (Json.Number "1.0") (array [ "1" ]))
    && active "neq" (Json.Number "1.0") (array [ "2" ]));
  check "when bool stringified"
    (active "eq" (Json.Bool true) (array [ "true" ]));
  check "when string as-is"
    (active "eq" (Json.String "a") (array [ "a" ]));
  check "when scalar strict number"
    (active "eq" (Json.Number "1") (Json.Number "1.0")
    && not (active "eq" (Json.Number "1") (Json.String "1")));
  check "when unanswered inactive"
    (not (Auth_login.field_active (gated "neq" (Json.Number "1")) []));
  check "when external exempt"
    (Auth_login.field_active
       (Auth_login.form_field
          ~when_:[ ("mode", "eq", Json.Number "1") ]
          ~key:"link" "external")
       [])

(* --- mini history Up at the oldest entry (history.rs step) --- *)

let () =
  let base = Mini.create (Session.create "ses_par369_hist") in
  let state =
    {
      base with
      Mini.input = "edited oldest";
      cursor = 0;
      history = [ "oldest"; "newer" ];
      history_index = Some 0;
      history_draft = "draft";
    }
  in
  let state, action = Mini.step state Mini.Up in
  check "up at oldest keeps edit"
    (action = Mini.Continue && state.Mini.input = "edited oldest"
    && state.Mini.history_index = Some 0
    && state.Mini.history_draft = "draft");
  (* one step down then up still walks the ring *)
  let state = { state with Mini.input = "newer"; cursor = 0; history_index = Some 1 } in
  let state, _ = Mini.step state Mini.Up in
  check "up from newer recalls oldest"
    (state.Mini.input = "oldest" && state.Mini.history_index = Some 0);
  let state, _ = Mini.step state Mini.Up in
  check "up at oldest again is a no-op"
    (state.Mini.input = "oldest" && state.Mini.history_index = Some 0)

(* --- mini splash title (splash.rs title) --- *)

let () =
  check "title nbsp collapses" (Mini.splash_title "a\u{a0}\u{a0}b" false = "a b");
  check "title nel collapses" (Mini.splash_title "a\u{85}b" false = "a b");
  check "title ideographic collapses"
    (Mini.splash_title "\u{3000}a\u{3000}b\u{3000}" false = "a b");
  check "title feff is not whitespace"
    (Mini.splash_title "\u{feff}" false = "\u{feff}");
  check "title whitespace only untitled"
    (Mini.splash_title "\u{a0}\u{3000}" false = "Untitled session");
  let wide = String.concat "" (List.init 30 (fun _ -> "\u{4e16}")) in
  check "title wide chars count as chars" (Mini.splash_title wide false = wide);
  check "title wide chars mono" (Mini.splash_title wide true = wide);
  let long = String.make 60 'a' in
  check "title truncates 49 + ellipsis"
    (Mini.splash_title long false = String.make 49 'a' ^ "\u{2026}");
  check "title mono truncates 47 + dots"
    (Mini.splash_title long true = String.make 47 'a' ^ "...");
  let exact = String.make 50 'b' in
  check "title exact 50 kept"
    (Mini.splash_title exact false = exact && Mini.splash_title exact true = exact)

(* --- sidebar storage_merge keeps other keys (host.rs) --- *)

let () =
  let dir = Filename.temp_file "par369" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let write path text =
    let channel = open_out_bin path in
    output_string channel text;
    close_out channel
  in
  let read path =
    let channel = open_in_bin path in
    let text = really_input_string channel (in_channel_length channel) in
    close_in channel;
    text
  in
  let view = Filename.concat dir "plugin.opencode.sidebar.todo.view.json" in
  write view "{\"open\":true,\"pinned\":[1,2]}";
  Tui_sidebar.save_todo_open ~path:view false;
  check "fold merge keeps keys"
    (read view = "{\"pinned\":[1,2],\"open\":false}"
    && not (Tui_sidebar.load_todo_open ~path:view ()));
  Tui_sidebar.save_todo_open ~path:view true;
  check "fold merge again"
    (read view = "{\"pinned\":[1,2],\"open\":true}"
    && Tui_sidebar.load_todo_open ~path:view ());
  let card = Filename.concat dir "getting-started.json" in
  write card "{\"dismissed\":false,\"seen\":3}";
  Tui_sidebar.dismiss_onboarding ~path:card ();
  check "dismiss merge keeps keys"
    (read card = "{\"seen\":3,\"dismissed\":true}"
    && Tui_sidebar.onboarding_dismissed ~path:card ());
  let fresh = Filename.concat dir "fresh.json" in
  Tui_sidebar.save_mcp_open ~path:fresh false;
  check "merge without file" (read fresh = "{\"open\":false}");
  let broken = Filename.concat dir "broken.json" in
  write broken "[1,2]";
  Tui_sidebar.save_mcp_open ~path:broken true;
  check "merge replaces non-object" (read broken = "{\"open\":true}")
