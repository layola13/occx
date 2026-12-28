(* par235: dialogs/palette 查漏 (upstream 2.6.6).
   Original: ui/dialog-select.tsx (filter effect: nonempty filter
   selects first row, clearing reselects current unless
   focusCurrent=false; empty/noMatch views gated on renderFilter),
   component/dialog-model.tsx (search needle trimmed, fuzzysort
   keys title/category with Free group category,
   sortModelOptions(grouped=false) free-first then
   prioritizeFavorites), component/dialog-variant.tsx
   (renderFilter={!newDesigns()}, default "Search" placeholder),
   component/dialog-session-list.tsx (focusCurrent={false}),
   component/dialog-integration.tsx (manage accounts
   focusCurrent={false}). *)

open Ocaml_opencode_lib

let failures = ref 0

let check name condition =
  if condition then Printf.printf "ok %s\n%!" name
  else begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let check_eq name expected actual =
  if expected = actual then Printf.printf "ok %s\n%!" name
  else begin
    incr failures;
    Printf.printf "FAIL %s: expected %S got %S\n%!" name expected actual
  end

let values dialog =
  Tui_dialog.visible_options dialog
  |> List.map (fun (item : Tui_dialog.item) -> item.value)

let selected_value dialog =
  match Tui_dialog.selected_option dialog with
  | Some item -> item.value
  | None -> "<none>"

let step dialog key = fst (Tui_dialog.step dialog key)

(* --- filter clear reselects current (agent/model/theme shape) --- *)
let () =
  let dialog =
    Tui_dialog.agent_dialog ~current:"plan"
      [ ("build", None); ("plan", None); ("explore", None) ]
  in
  check_eq "agent initial current" "plan" (selected_value dialog);
  let dialog = step dialog (Tui_dialog.Char "e") in
  check_eq "filter selects first" "explore" (selected_value dialog);
  let dialog = step dialog Tui_dialog.Backspace in
  check_eq "clear filter reselects current" "plan" (selected_value dialog);
  check "clear filter centers current" (not dialog.navigated);
  (* backspace on empty filter keeps the moved selection *)
  let dialog = step dialog Tui_dialog.Down in
  check_eq "moved down" "explore" (selected_value dialog);
  let dialog = step dialog Tui_dialog.Backspace in
  check_eq "empty backspace keeps selection" "explore"
    (selected_value dialog);
  (* ctrl+c clears the filter (and reselects current), not close *)
  let dialog = step dialog (Tui_dialog.Char "b") in
  let dialog, action = Tui_dialog.step dialog Tui_dialog.Ctrl_c in
  check "ctrl+c with filter continues" (action = Tui_dialog.Continue);
  check_eq "ctrl+c clear reselects current" "plan" (selected_value dialog)

(* --- focusCurrent=false: clearing keeps selection (sessions) --- *)
let () =
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Sessions ~title:"Sessions"
      ~title_placeholder:"Search sessions" ~current:"s2"
      ~focus_current:false
      (List.map
         (fun value -> Tui_dialog.make_item ~value ~title:value ())
         [ "s1"; "s2"; "s3" ])
  in
  check_eq "focus_current false starts at first" "s1"
    (selected_value dialog);
  let dialog = step dialog (Tui_dialog.Char "s3") in
  check_eq "session filter first" "s3" (selected_value dialog);
  let dialog = step dialog Tui_dialog.Backspace in
  let dialog = step dialog Tui_dialog.Backspace in
  check_eq "session clear keeps selection" "s3" (selected_value dialog)

(* --- empty/noMatch gated on renderFilter --- *)
let () =
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"Select variant"
      ~title_placeholder:"Search" ~render_filter:false
      ~empty_view:"No items available" []
  in
  let dialog = { dialog with Tui_dialog.filter = "x" } in
  check_eq "no filter rendered shows empty view" "No items available"
    (Tui_dialog.empty_message dialog);
  let dialog = { dialog with Tui_dialog.render_filter = true } in
  check_eq "filter with no hits shows no-match" "No results found"
    (Tui_dialog.empty_message dialog)

(* --- variant dialog follows new-designs --- *)
let () =
  let dialog =
    Tui_dialogs.variant_dialog ~current:"high" [ "default"; "low"; "high" ]
  in
  check "variant new-designs hides filter" (not dialog.render_filter);
  check_eq "variant placeholder" "Search" dialog.title_placeholder;
  check_eq "variant current" "high" (selected_value dialog);
  (* par276: dialogs/variant.rs render_filter = false always *)
  let dialog =
    Tui_dialogs.variant_dialog ~current:"high" ~new_designs:false
      [ "default"; "low"; "high" ]
  in
  check "variant legacy hides filter" (not dialog.render_filter);
  let dialog = step dialog (Tui_dialog.Char "lo") in
  check_eq "variant typing inert" "high" (selected_value dialog)

(* --- model search: trim, Free category, free-first, favorites --- *)
let model provider_id provider_name model_id name favorite free :
    Tui_dialog.model_entry =
  {
    provider_id;
    provider_name;
    model_id;
    name;
    favorite;
    free;
    detail_text = None;
    recent_rank = None;
    favorite_rank = None; family = None; variants = []; facts_text = ""; deprecated = false;
  }

let () =
  let models =
    [
      model "anthropic" "Anthropic" "claude-x" "Claude X" false false;
      model "opencode" "OpenCode" "ember-free" "Ember" false true;
      model "openai" "OpenAI" "gpt-x" "GPT X" true false;
    ]
  in
  let dialog =
    Tui_dialog.model_dialog ~current:"anthropic/claude-x" models
  in
  (* whitespace-only needle is the unfiltered list, sections intact *)
  let dialog = { dialog with Tui_dialog.filter = "  " } in
  (* par276: the favorite also stays in its provider group *)
  check "model blank needle unfiltered"
    (List.length (values dialog) = 4);
  (* trimmed needle matches *)
  let dialog = { dialog with Tui_dialog.filter = "  claude " } in
  check_eq "model needle trimmed" "anthropic/claude-x"
    (String.concat "," (values dialog));
  (* "free" matches the Free group category, not the provider name *)
  let dialog = { dialog with Tui_dialog.filter = "free" } in
  check_eq "model free category search" "opencode/ember-free"
    (String.concat "," (values dialog));
  (* search re-sort: favorites first, then free, then fuzzy order *)
  let models =
    [
      model "anthropic" "Anthropic" "a" "Alpha" false false;
      model "opencode" "OpenCode" "b" "Alpine" false true;
      model "openai" "OpenAI" "c" "Alpaca" true false;
    ]
  in
  let dialog = Tui_dialog.model_dialog models in
  let dialog = { dialog with Tui_dialog.filter = "alp" } in
  check_eq "model search favorite>tier/list" "openai/c,opencode/b,anthropic/a"
    (String.concat "," (values dialog))

let () =
  if !failures > 0 then begin
    Printf.printf "%d failures\n%!" !failures;
    exit 1
  end
  else Printf.printf "all ok\n%!"
