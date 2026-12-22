(* par435: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (cli-rs dialogs/model.rs, dialogs/agent.rs, local.rs,
   ui/select.rs, read as text only).

   Gaps fixed:
   - Model identity is a struct (Row.value: Model,
     current: Option<Model>), not the joined "provider/model"
     string. par431 carried the pair through search keys and
     the favorites/recent snapshots; the current row still read
     the joined value, so "a/b"+"c" and "a"+"b/c" shared focus,
     the current marker, the collapsed kept-row, the favorite
     footer title and the filter-clear reselection, and
     choosing/favoriting/recording-recent for the slash-provider
     twin split at the first slash into the other model. Focus,
     marker, kept, title, reselection, choose, ctrl+f and the
     recent rank now read the provider/model pair.
   - local.rs agent()/move_agent: primary() includes hidden
     agents, so a selected hidden primary stays current outside
     the listed agents and cycles from index -1 (forward: first
     listed, reverse: last); only an unknown/subagent selection
     falls back to the first listed agent (forward: second).
     The replica cycled every outside-list selection from the
     fallback, and the agent dialog marked no row for an
     unknown selection instead of the first listed agent
     (dialogs/agent.rs current is local.agent()). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par435: " ^ name)

let session = Session.create_new ~title:"t" ()

let tui =
  Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp"
    ~color_enabled:false session

let model ?(favorite = false) ?favorite_rank ?recent_rank ?family
    provider_id provider_name model_id name : Tui_dialog.model_entry =
  {
    provider_id;
    provider_name;
    model_id;
    name;
    favorite;
    free = false;
    detail_text = None;
    recent_rank;
    favorite_rank;
    family;
    variants = [];
    facts_text = "";
    deprecated = false;
  }

(* the twins: one joined value "a/b/c", two models *)
let slash = model "a/b" "AB" "c" "Slash Model"
let plain = model "a" "A" "b/c" "Plain Model"
let twins = [ slash; plain ]

let selected_identity dialog =
  match Tui_dialog.selected_option dialog with
  | Some item -> item.Tui_dialog.model_identity
  | None -> None

let visible_identities dialog =
  List.filter_map
    (fun (item : Tui_dialog.item) -> item.model_identity)
    (Tui_dialog.visible_options dialog)

(* --- current focus / favorite title read the pair --- *)

let () =
  let dialog =
    Tui_dialog.model_dialog ~current_identity:("a/b", "c") twins
  in
  check "focus lands on the slash-provider twin"
    (selected_identity dialog = Some ("a/b", "c"));
  let dialog =
    Tui_dialog.model_dialog ~current_identity:("a", "b/c") twins
  in
  check "focus lands on the plain twin"
    (selected_identity dialog = Some ("a", "b/c"));
  (* the favorite title reads the focused row: the favorite twin
     does not make the current twin read "unfavorite" *)
  let models = [ { slash with favorite = true; favorite_rank = Some 0 }; plain ] in
  let dialog =
    Tui_dialog.model_dialog ~current_identity:("a", "b/c") models
  in
  check "favorite title follows the current twin"
    (List.exists
       (fun (name, _) -> name = "favorite")
       dialog.Tui_dialog.footer_actions);
  let dialog =
    Tui_dialog.model_dialog ~current_identity:("a/b", "c") models
  in
  check "unfavorite title on the favorite twin"
    (List.exists
       (fun (name, _) -> name = "unfavorite")
       dialog.Tui_dialog.footer_actions);
  (* clearing a filter reselects the current twin, not the
     first row sharing its joined value *)
  let dialog =
    Tui_dialog.model_dialog ~current_identity:("a/b", "c") twins
  in
  let dialog = Tui_dialog.with_filter dialog "Model" in
  let dialog = Tui_dialog.with_filter dialog "" in
  check "filter clear reselects the current twin"
    (selected_identity dialog = Some ("a/b", "c"))

(* --- collapsed kept-row reads the pair --- *)

let () =
  let newest =
    model ~family:"fam" "a/b" "AB" "m2" "Model 2"
  in
  let older = model ~family:"fam" "a/b" "AB" "c" "Model 1" in
  let models = [ newest; older; plain ] in
  (* current is the plain twin: the older slash model is not
     kept by the shared joined value and collapses *)
  let dialog =
    Tui_dialog.model_dialog ~current_identity:("a", "b/c") models
  in
  check "twin current does not keep the older version"
    (not (List.mem ("a/b", "c") (visible_identities dialog)));
  (* current is the older slash model itself: kept *)
  let dialog =
    Tui_dialog.model_dialog ~current_identity:("a/b", "c") models
  in
  check "current older version stays visible"
    (List.mem ("a/b", "c") (visible_identities dialog))

(* --- choose / favorite / recent read the pair --- *)

let enter = `Key (`ASCII 'M', [ `Ctrl ])

let () =
  let state = Tui_app.create ~width:80 ~height:40 ~models:twins tui in
  let state = Tui_app.open_dialog state Tui_app.Models in
  (* move to the slash-provider row and choose it *)
  let state =
    match state.Tui_app.dialog with
    | Some (kind, dialog) ->
        let rec find index = function
          | [] -> index
          | (item : Tui_dialog.item) :: rest ->
              if item.model_identity = Some ("a/b", "c") then index
              else find (index + 1) rest
        in
        let selected =
          find 0 (Tui_dialog.visible_options dialog)
        in
        {
          state with
          Tui_app.dialog =
            Some (kind, { dialog with Tui_dialog.selected });
        }
    | None -> failwith "par435: model dialog did not open"
  in
  let state, _action = Tui_app.step_term_event state enter in
  check "choose selects the slash provider"
    ((Tui_app.tui state).Tui.provider = "a/b"
    && (Tui_app.tui state).Tui.model = "c");
  (* the ctrl+f command carries the pair, legacy spelling parses *)
  check "favorite command round-trips the pair"
    (Tui_app.parse_model_favorite_command
       (Tui_app.model_favorite_command ("a/b", "c"))
     = Some ("a/b", "c"));
  check "favorite command legacy spelling"
    (Tui_app.parse_model_favorite_command "model.favorite:a/b/c"
     = Some ("a", "b/c"));
  (* recent rank / favorite marker land on one twin only *)
  let state = Tui_app.create ~width:80 ~height:40 ~models:twins tui in
  let state = Tui_app.with_recent_model_identity state ("a/b", "c") in
  let ranks =
    List.map
      (fun (m : Tui_dialog.model_entry) ->
        ((m.provider_id, m.model_id), m.recent_rank))
      state.Tui_app.models
  in
  check "recent rank on the chosen twin only"
    (List.assoc ("a/b", "c") ranks = Some 0
    && List.assoc ("a", "b/c") ranks = None);
  let state =
    Tui_app.model_favorite_toggled_identity state ("a/b", "c") true
  in
  let favorites =
    List.map
      (fun (m : Tui_dialog.model_entry) ->
        ((m.provider_id, m.model_id), m.favorite))
      state.Tui_app.models
  in
  check "favorite flag on the chosen twin only"
    (List.assoc ("a/b", "c") favorites
    && not (List.assoc ("a", "b/c") favorites))

(* --- hidden primary agent: current, cycle, dialog --- *)

let agent_state agent =
  let tui =
    Tui.create ~agent ~model:"m" ~provider:"p" ~directory:"/tmp"
      ~color_enabled:false session
  in
  Tui_app.create ~width:80 ~height:40
    ~agents:[ ("build", None); ("plan", None) ]
    ~primary_agents:[ "build"; "plan"; "hidden" ]
    tui

let () =
  (* hidden primary: forward from index -1 lands on the first
     listed, reverse on the last *)
  let state, _ =
    Tui_app.dispatch_command (agent_state "hidden") "agent.cycle"
  in
  check "hidden primary cycles forward to first listed"
    ((Tui_app.tui state).Tui.agent = "build");
  let state, _ =
    Tui_app.dispatch_command (agent_state "hidden")
      "agent.cycle.reverse"
  in
  check "hidden primary cycles reverse to last listed"
    ((Tui_app.tui state).Tui.agent = "plan");
  (* unknown / subagent selection: agent() falls back to the
     first listed, so forward lands on the second *)
  let state, _ =
    Tui_app.dispatch_command (agent_state "ghost") "agent.cycle"
  in
  check "unknown agent cycles forward to second listed"
    ((Tui_app.tui state).Tui.agent = "plan");
  let state, _ =
    Tui_app.dispatch_command (agent_state "explore") "agent.cycle"
  in
  check "subagent cycles forward to second listed"
    ((Tui_app.tui state).Tui.agent = "plan");
  let state, _ =
    Tui_app.dispatch_command (agent_state "ghost")
      "agent.cycle.reverse"
  in
  check "unknown agent cycles reverse to last listed"
    ((Tui_app.tui state).Tui.agent = "plan");
  (* listed current still wraps both ways *)
  let state, _ =
    Tui_app.dispatch_command (agent_state "plan") "agent.cycle"
  in
  check "listed agent wraps forward"
    ((Tui_app.tui state).Tui.agent = "build");
  (* agent dialog current is local.agent() *)
  let state = Tui_app.open_dialog (agent_state "ghost") Tui_app.Agents in
  (match state.Tui_app.dialog with
   | Some (_, dialog) ->
       check "agent dialog marks fallback first listed"
         (dialog.Tui_dialog.current = Some "build")
   | None -> failwith "par435: agent dialog did not open");
  let state =
    Tui_app.open_dialog (agent_state "hidden") Tui_app.Agents
  in
  match state.Tui_app.dialog with
  | Some (_, dialog) ->
      check "agent dialog current is the hidden primary"
        (dialog.Tui_dialog.current = Some "hidden"
        && dialog.Tui_dialog.selected = 0)
  | None -> failwith "par435: agent dialog did not open"

let () = print_endline "par435 ok"
