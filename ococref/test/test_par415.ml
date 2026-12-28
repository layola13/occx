(* par415: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (cli-rs dialogs/session_list.rs, dialogs/model.rs,
   dialogs/stash.rs, util/time.rs, ui/locale.rs, read as text
   only; par411 items avoided).

   Gaps fixed:
   - Session search lowercasing: session_list.rs local_sessions
     reads title/id/query through Rust str::to_lowercase, which
     is context-sensitive for a word-final Greek sigma (ΟΣ ->
     ος). The replica lowered code point by code point, so Σ
     always became medial σ: a final-sigma query missed and a
     medial-sigma query wrongly matched.
   - Narrow hard breaks: a wide glyph wider than the row was
     split at one byte in the panel wrap (dialog status), the
     pixel hard wrap (connect link URLs) and the prompt dialog's
     horizontal scroll, corrupting the UTF-8 instead of landing
     the character whole (the clampDetail fallback par411 fixed
     in the select detail).
   - Year rendering: util/time.rs Year is four digits inside
     0..9999 and signed five outside (+10000, -0005); the stash
     datetime (numeric_date) and the session date category used
     %d / %04d, so year 999 lost its zero and 10000 its sign.
     The stash timestamp also truncates to i64 milliseconds
     first (NaN reads as the epoch, an out-of-range instant
     leaves both halves empty).
   - Model discovery: dialogs/model.rs serves() asks whether a
     provider exists for the integration (by integration_id or
     provider id), not whether it currently lists models. A
     serving provider with zero models kept the integration
     list (empty, "No items available") after the 10s window;
     the replica fell back to every model. The same build-time
     filter drops a non-serving integration entirely, title and
     sections included, where the replica listed every model
     under the integration's name. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par415: " ^ name)

let contains haystack needle =
  let rec go i =
    i + String.length needle <= String.length haystack
    && (String.sub haystack i (String.length needle) = needle || go (i + 1))
  in
  needle = "" || go 0

let ends_with text suffix =
  String.length text >= String.length suffix
  && String.sub text
       (String.length text - String.length suffix)
       (String.length suffix)
     = suffix

(* --- session search final sigma (dialogs/session_list.rs) --- *)

let () =
  let entry title =
    Tui_dialog.make_session_entry ~id:"ses_415" ~title ()
  in
  (* ΟΣ lowercases to ος: the final sigma is ς, not σ *)
  check "final sigma query matches"
    (Tui_dialog.session_matches "\xce\xbf\xcf\x82" (entry "\xce\x9f\xce\xa3"));
  check "medial sigma query misses a final sigma title"
    (not
       (Tui_dialog.session_matches "\xce\xbf\xcf\x83"
          (entry "\xce\x9f\xce\xa3")));
  check "uppercase query lowercases whole"
    (Tui_dialog.session_matches "\xce\x9f\xce\xa3" (entry "\xce\x9f\xce\xa3"));
  (* ΟΣΑ: sigma is medial before alpha *)
  check "medial sigma query matches"
    (Tui_dialog.session_matches "\xce\xbf\xcf\x83\xce\xb1"
       (entry "\xce\x9f\xce\xa3\xce\x91"));
  check "final sigma query misses a medial sigma title"
    (not
       (Tui_dialog.session_matches "\xce\xbf\xcf\x82\xce\xb1"
          (entry "\xce\x9f\xce\xa3\xce\x91")))

(* --- narrow hard breaks keep wide glyphs whole --- *)

let () =
  (* status panel wrap: width 3 with a 2-cell hanging indent
     leaves 1 cell for a 2-cell glyph *)
  let wrapped =
    Tui_dialogs.wrap_panel_segments ~width:3
      [
        Tui_dialogs.segment "\xe2\x80\xa2 ";
        Tui_dialogs.segment
          "\xe4\xbd\xa0\xe5\xa5\xbd\xe4\xb8\x96\xe7\x95\x8c";
      ]
  in
  let texts =
    List.map
      (fun line ->
        String.concat ""
          (List.map
             (fun (s : Tui_dialogs.panel_segment) -> s.seg_text)
             line))
      wrapped
  in
  check "panel wrap keeps wide glyphs whole"
    (texts
    = [
        "\xe2\x80\xa2";
        "  \xe4\xbd\xa0";
        "  \xe5\xa5\xbd";
        "  \xe4\xb8\x96";
        "  \xe7\x95\x8c";
      ]);
  (* connect link hard wrap at width 1 *)
  check "hard wrap keeps wide glyphs whole"
    (Tui_pixel.hard_wrap ~width:1 "\xe4\xbd\xa0\xe5\xa5\xbda"
    = [ "\xe4\xbd\xa0"; "\xe5\xa5\xbd"; "a" ]);
  check "hard wrap mixed widths"
    (Tui_pixel.hard_wrap ~width:2 "a\xe4\xbd\xa0b"
    = [ "a"; "\xe4\xbd\xa0"; "b" ]);
  check "hard wrap ends on a wide glyph without an empty line"
    (Tui_pixel.hard_wrap ~width:1 "\xe4\xbd\xa0\xe5\xa5\xbd"
    = [ "\xe4\xbd\xa0"; "\xe5\xa5\xbd" ]);
  (* prompt dialog horizontal scroll: ten wide glyphs in a
     6-cell input, cursor at the end, shows the last two *)
  let value =
    "\xe4\xb8\x80\xe4\xba\x8c\xe4\xb8\x89\xe5\x9b\x9b\xe4\xba\x94\xe5\x85\xad\
     \xe4\xb8\x83\xe5\x85\xab\xe4\xb9\x9d\xe5\x8d\x81"
  in
  let img =
    Tui_pixel.prompt_image ~theme:Tui_theme.default ~width:14 ~height:12
      ~title:"Rename session" ~placeholder:"Session title" ~value
      ~cursor:(String.length value) ()
  in
  let rendered = Tui_notty.render_to_string ~width:14 ~height:12 img in
  check "prompt scroll drops whole glyphs"
    (contains rendered "\xe4\xb9\x9d\xe5\x8d\x81")

(* --- Year rendering (util/time.rs) --- *)

let () =
  (* mid-June noon UTC: the local date stays in the same year in
     every zone *)
  let ms year =
    match year with
    | 999 -> -30627460800000.
    | 10000 -> 253416686400000.
    | -5 -> -62310772800000.
    | _ -> assert false
  in
  check "stash datetime pads year 999"
    (contains (Tui_dialog.locale_datetime (ms 999)) "/0999");
  check "stash datetime signs year 10000"
    (contains (Tui_dialog.locale_datetime (ms 10000)) "/+10000");
  check "stash datetime signs year -5"
    (contains (Tui_dialog.locale_datetime (ms (-5))) "/-0005");
  check "stash datetime NaN is the epoch"
    (contains (Tui_dialog.locale_datetime Float.nan) "/197");
  check "stash datetime infinity is empty"
    (Tui_dialog.locale_datetime Float.infinity = " \xc2\xb7 ");
  let category updated =
    Tui_dialog.session_date_category ~now_ms:1750000000000L updated
  in
  check "session category pads year 999"
    (ends_with (category (Int64.of_float (ms 999))) " 0999");
  check "session category signs year 10000"
    (ends_with (category (Int64.of_float (ms 10000))) " +10000");
  check "session category out of range falls back to the epoch"
    (category Int64.max_int = category 0L)

(* --- model discovery serves() (dialogs/model.rs) --- *)

let model provider_id model_id name : Tui_dialog.model_entry =
  {
    provider_id;
    provider_name = provider_id;
    model_id;
    name;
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

let session = Session.create_new ~title:"t" ()

let tui =
  Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp" ~color_enabled:false
    session

let dialog_of state =
  match state.Tui_app.dialog with
  | Some (Tui_app.Models, dialog) -> dialog
  | _ -> failwith "par415: expected models dialog"

let values dialog =
  List.map
    (fun (item : Tui_dialog.item) -> item.value)
    (Tui_dialog.visible_options dialog)

let () =
  (* a serving provider with zero models: after the discovery
     window the integration list stands, empty *)
  let models = [ model "other" "o1" "Other One" ] in
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state =
    Tui_app.set_provider_integrations state [ ("litellm-gw", "litellm") ]
  in
  let state =
    {
      state with
      Tui_app.model_integration = Some "litellm";
      model_discover_until = Some 1000.0;
    }
  in
  let state = Tui_app.open_dialog state Tui_app.Models in
  let dialog = dialog_of state in
  check "discovering list is empty and loading"
    (values dialog = [] && dialog.Tui_dialog.empty_spinner);
  let state =
    {
      state with
      Tui_app.dialog =
        Some (Tui_app.Models, { dialog with Tui_dialog.filter = "zzz" });
    }
  in
  let state = Tui_app.tick ~now:2000.0 state in
  check "serving provider keeps the integration"
    (state.Tui_app.model_integration = Some "litellm");
  let dialog = dialog_of state in
  check "expired discovery stops loading"
    (not dialog.Tui_dialog.empty_spinner
    && dialog.Tui_dialog.empty_view = None);
  check "expired discovery keeps the filter and the empty list"
    (dialog.Tui_dialog.filter = "zzz" && values dialog = []);
  (* the provider id itself naming the integration also serves *)
  let state = Tui_app.create ~width:80 ~height:40 ~models tui in
  let state =
    Tui_app.set_provider_integrations state [ ("litellm", "litellm") ]
  in
  let state =
    {
      state with
      Tui_app.model_integration = Some "litellm";
      model_discover_until = Some 1000.0;
    }
  in
  let state = Tui_app.open_dialog state Tui_app.Models in
  let state = Tui_app.tick ~now:2000.0 state in
  check "provider id keeps the integration"
    (state.Tui_app.model_integration = Some "litellm"
    && values (dialog_of state) = []);
  (* no serving provider and no window: the integration drops
     out of the build entirely, title included *)
  let integration =
    Connect.integration ~id:"litellm" ~name:"LiteLLM" ~methods:[]
      ~connections:[] ()
  in
  let models =
    [ model "aaa" "alpha" "Alpha"; model "zzz" "zeta" "Zeta" ]
  in
  let state =
    Tui_app.create ~width:80 ~height:40 ~models
      ~integrations:[ integration ] tui
  in
  let state = { state with Tui_app.model_integration = Some "litellm" } in
  let state = Tui_app.open_dialog state Tui_app.Models in
  let dialog = dialog_of state in
  check "non-serving integration lists every model"
    (List.sort String.compare (values dialog) = [ "aaa/alpha"; "zzz/zeta" ]);
  check "non-serving integration loses its title"
    (dialog.Tui_dialog.title = "Select model")

(* --- wiring carries every available provider --- *)

let () =
  let snapshot id integration_id : Models_catalog.snapshot =
    {
      provider =
        {
          id;
          canonical = None;
          integration_id;
          name = id;
          activation = Enabled;
          package = "";
          settings = None;
          headers = None;
          body = None;
          identity = None;
        };
      models = [];
      environment = [];
    }
  in
  check "provider integrations include zero-model providers"
    (Tui_wiring.provider_integrations_of
       [ snapshot "litellm-gw" (Some "litellm"); snapshot "plain" None ]
    = [ ("litellm-gw", "litellm"); ("plain", "plain") ])
