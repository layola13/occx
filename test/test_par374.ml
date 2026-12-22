(* par374: composer/home rescan vs upstream v2.6.6 (text only).

   Gaps fixed:
   - context/local.tsx parsed() (415-431): with no model
     selection the metadata row reads "No provider selected" /
     "Connect a provider" (variant.current() undefined, so no
     variant segment); ococ showed only the agent.
   - context/local.tsx parsed() (424-430): a selection the
     catalog does not carry reads "<modelID> (unavailable)",
     provider display name when known else the provider id;
     ococ showed the raw ids.
   - component/prompt/index.tsx promptDisplay/highlight
     (1727-1783): with no agent resolved agentColor is
     undefined, so the prompt border (and spinner) stays
     border.base; ococ painted the categorical agent color.
   - component/prompt/autocomplete.tsx empty row (1041-1051):
     under new designs the empty message is Locale.truncate
     (util/locale.ts:31-34, ellipsis inside the budget);
     ococ cut it with no ellipsis. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par374: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let () =
  let session = Session.create_new ~title:"par374" () in
  (* ---- no selection: No provider selected / Connect a provider ---- *)
  let tui =
    Tui.create ~agent:"build" ~variant:"high"
      ~limit_label:("$0.50 left", true) ~color_enabled:false session
  in
  check "no selection metadata line"
    (Tui.metadata_line tui
    = "Build \u{00b7} No provider selected Connect a provider");
  check "no selection layout text"
    (Tui.metadata_visible ~width:100 ~terminal_width:80 tui
    = "Build \u{00b7} No provider selected Connect a provider");
  (* narrow terminal drops agent and provider, model label stays *)
  check "no selection narrow"
    (Tui.metadata_visible ~width:100 ~terminal_width:40 tui
    = "No provider selected");
  (* shedding: provider goes before the model label truncates *)
  let shed =
    Tui.metadata_visible ~width:30 ~terminal_width:80
      { tui with Tui.auto = true }
  in
  check "no selection shed keeps model label"
    (contains shed "No provider selected"
    && not (contains shed "Connect a provider"));
  (* no agent resolved: row blank even with no selection *)
  let no_agent = { tui with Tui.agent = "" } in
  check "no agent blanks row"
    (Tui.metadata_visible ~width:100 ~terminal_width:80 no_agent = ""
    && Tui.metadata_line no_agent = "");
  (* shell mode unaffected *)
  check "shell metadata"
    (Tui.metadata_line { tui with Tui.mode = Tui.Shell } = "Shell");

  (* ---- unavailable selection labels (wiring create_state) ---- *)
  let entry : Tui_dialog.model_entry =
    {
      provider_id = "acme";
      provider_name = "Acme AI";
      model_id = "acme-1";
      name = "Acme One";
      favorite = false;
      free = false;
      detail_text = None;
      recent_rank = None;
      favorite_rank = None;
      family = None;
      variants = [];
      facts_text = "";
      deprecated = false;
    }
  in
  let data = { Tui_wiring.empty_data with models = [ entry ] } in
  let state =
    Tui_wiring.create_state ~width:100 ~height:30 ~directory:"."
      ~provider:"acme" ~model:"acme-9" ~data session
  in
  check "unavailable model label, known provider name"
    (Tui.metadata_line (Tui_app.tui state)
    = "Build \u{00b7} acme-9 (unavailable) Acme AI");
  let state =
    Tui_wiring.create_state ~width:100 ~height:30 ~directory:"."
      ~provider:"ghost" ~model:"g-1" ~data session
  in
  check "unavailable model label, unknown provider id"
    (Tui.metadata_line (Tui_app.tui state)
    = "Build \u{00b7} g-1 (unavailable) ghost");
  let state =
    Tui_wiring.create_state ~width:100 ~height:30 ~directory:"."
      ~provider:"acme" ~model:"acme-1" ~data session
  in
  check "catalog model label unchanged"
    (Tui.metadata_line (Tui_app.tui state)
    = "Build \u{00b7} Acme One Acme AI");
  let state =
    Tui_wiring.create_state ~width:100 ~height:30 ~directory:"." ~data
      session
  in
  check "no selection through wiring"
    (Tui.metadata_line (Tui_app.tui state)
    = "Build \u{00b7} No provider selected Connect a provider");

  (* ---- border stays border.base until an agent resolves ---- *)
  let colored agent =
    Tui.create ~agent ~model:"m0" ~provider:"p0" ~color_enabled:true
      session
  in
  let unresolved = Tui.prompt_lines ~width:60 (colored "") in
  let muted = Tui.prompt_lines ~width:60 ~muted:true (colored "build") in
  let resolved = Tui.prompt_lines ~width:60 (colored "build") in
  (* first row is the blank padding row: border glyph + bg only,
     so it isolates the border color (muted = border.base) *)
  check "unresolved agent border is border.base"
    (List.hd unresolved = List.hd muted);
  check "resolved agent border is the agent color"
    (List.hd resolved <> List.hd muted);
  (* same through the app prompt renderer *)
  let app_state agent =
    Tui_app.create ~width:80 ~height:30 (colored agent)
  in
  let app_unresolved =
    Tui_app.prompt_lines ~width:60 ~height:30 (app_state "")
  in
  let app_resolved =
    Tui_app.prompt_lines ~width:60 ~height:30 (app_state "build")
  in
  check "app unresolved border differs from agent color"
    (app_unresolved <> app_resolved);
  check "app unresolved metadata row blank"
    (List.for_all
       (fun line -> not (contains line "m0"))
       app_unresolved);

  (* ---- autocomplete empty message ellipsis ---- *)
  let _, state =
    let tui =
      Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
        ~directory:"/tmp/proj" ~color_enabled:false session
    in
    (session, Tui_app.create ~width:60 ~height:40 tui)
  in
  let input =
    {
      (Tui_input.of_text "@zzz") with
      autocomplete =
        Some
          {
            Tui_input.mode = Tui_input.Reference;
            index = 0;
            query = "zzz";
            options = [];
            selected = 0;
            failed = true;
            confirming = None;
          };
    }
  in
  let state = { state with input } in
  (match Tui_app.autocomplete_lines ~width:30 state with
   | [ row ] ->
       check "empty row width" (Tui.text_width row = 30);
       (* Locale.truncate(message, 26): 25 chars + ellipsis *)
       check "empty message ellipsis inside budget"
         (contains row "Could not search files. K\u{2026} \u{2503}")
   | _ -> check "one empty row" false);
  (* a message that fits is untouched *)
  (match Tui_app.autocomplete_lines ~width:80 state with
   | [ row ] ->
       check "empty message fits whole"
         (contains row
            "Could not search files. Keep typing to try again.")
   | _ -> check "one empty row wide" false);
  print_endline "par374 ok"
