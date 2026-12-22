(* par425: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: cli-rs tui plugins/sidebar_context.rs +
   sidebar_limit.rs, plugins/diffs/view.rs image_body,
   routes/session/form.rs answer/update_custom, ui/form.rs
   email, mini footers/form.rs unsupported). Sidebar toggle
   stays session-route only (home no-op, untouched).

   Gaps fixed:
   - sidebar Context: sidebar_context.rs sanitizes a non-finite
     family cost to 0 and view() shows spent/subagents only for
     finite positive amounts; ococ showed "$∞ spent" and kept
     the section alive on infinite cost alone.
   - context percent: usage() yields no percent when the ratio
     overflows to infinity; ococ wrapped it through int_of_float.
   - diff image card: view.rs image_body's slot column is
     height+2 rows in every preview state; a loading/failed
     line collapsed the card until the preview landed.
   - form answer(): an empty multiselect answer drops when ANY
     visible same-key field is an optional multiselect, not
     only when the first same-key field is one.
   - form update_custom: re-reporting the stored custom text is
     a no-op for the answer (it does not resurrect a toggled-off
     custom value), while the editor buffer still syncs.
   - form email: ui/form.rs uses Rust char::is_whitespace, so
     NEL (U+0085) rejects and FEFF passes, the reverse of JS \s.
   - mini unsupported: an unknown field without a type string
     reads "This form uses an unknown field." *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par425: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let join = String.concat "\n"

(* --- sidebar Context finite guards (sidebar_context.rs) --- *)

let () =
  let section sidebar =
    join (Tui_sidebar.context_section ~color:false ~width:42 sidebar)
  in
  let infinite =
    Tui_sidebar.create_sidebar ~cost:Float.infinity
      ~subagent_cost:Float.infinity ~color_enabled:false ()
  in
  check "infinite cost alone hides section" (section infinite = "");
  let nan =
    Tui_sidebar.create_sidebar ~cost:Float.nan ~color_enabled:false ()
  in
  check "NaN cost alone hides section" (section nan = "");
  let with_tokens =
    Tui_sidebar.create_sidebar ~tokens:1200 ~percent:10
      ~cost:Float.infinity ~subagent_cost:2.5 ~color_enabled:false ()
  in
  let rows = section with_tokens in
  check "tokens show beside infinite cost" (contains rows "1,200 tokens");
  check "infinite cost has no spent row" (not (contains rows "spent"));
  check "subagents nested under spent row"
    (not (contains rows "subagents"));
  let finite =
    Tui_sidebar.create_sidebar ~cost:3.5 ~subagent_cost:Float.infinity
      ~color_enabled:false ()
  in
  let rows = section finite in
  check "finite cost spent row" (contains rows "$3.50 spent");
  check "infinite subagent row hidden" (not (contains rows "subagents"));
  let both =
    Tui_sidebar.create_sidebar ~cost:3.5 ~subagent_cost:1.25
      ~color_enabled:false ()
  in
  check "finite subagent row" (contains (section both) "$1.25 subagents")

(* --- context percent ratio (sidebar_context.rs usage) --- *)

let () =
  check "percent rounds"
    (Context_usage.percent_of ~raw_tokens:125. ~limit:1000 = Some 13);
  check "percent zero limit"
    (Context_usage.percent_of ~raw_tokens:125. ~limit:0 = None);
  check "percent negative limit"
    (Context_usage.percent_of ~raw_tokens:125. ~limit:(-5) = None);
  check "percent overflowing ratio is none"
    (Context_usage.percent_of ~raw_tokens:Float.max_float ~limit:1 = None);
  check "percent huge finite ratio saturates"
    (Context_usage.percent_of ~raw_tokens:1e30 ~limit:1 = Some max_int);
  check "percent negative raw"
    (Context_usage.percent_of ~raw_tokens:(-50.) ~limit:1000 = Some (-5))

(* --- diff image slot height (diffs/view.rs image_body) --- *)

let () =
  (* terminal 24 -> image_height 6, slot 8 rows, body 11 lines *)
  let lines preview =
    Tui_feature.diff_image_body_lines ~terminal_height:24 preview
  in
  check "loading slot keeps height" (List.length (lines None) = 11);
  check "loading line at slot top"
    (List.nth (lines None) 2 = "Loading image…");
  check "failed slot keeps height"
    (List.length (lines (Some Tui_feature.Diff_preview_failed)) = 11);
  check "undecodable slot keeps height"
    (List.length (lines (Some Tui_feature.Diff_preview_undecodable)) = 11);
  check "ready slot same height"
    (List.length (lines (Some (Tui_feature.Diff_preview_ready (10, 20))))
    = 11);
  check "ready size row last in slot"
    (List.nth (lines (Some (Tui_feature.Diff_preview_ready (10, 20)))) 9
    = "10 x 20  Click to enlarge");
  (* terminal 8 -> image_height clamps to 3, body 8 lines *)
  check "short terminal clamps slot"
    (List.length
       (Tui_feature.diff_image_body_lines ~terminal_height:8 None)
    = 8)

(* --- form answer() optional-multiselect twins --- *)

let () =
  let field ?(required = false) key type_ =
    Form_present.make_field ~key ~required type_
  in
  let view fields =
    Form_present.create_view ~title:"T" ~fields
  in
  let answer view =
    Form_present.answer_of
      (Form_present.set_answer view "k" (Json.Array []))
      "k"
  in
  check "required twin first, optional twin drops"
    (answer
       (view
          [
            field ~required:true "k" "multiselect";
            field "k" "multiselect";
          ])
    = None);
  check "string twin first, optional multi drops"
    (answer (view [ field "k" "string"; field "k" "multiselect" ]) = None);
  check "only required multi keeps []"
    (answer (view [ field ~required:true "k" "multiselect" ])
    = Some (Json.Array []));
  check "only optional multi drops []"
    (answer (view [ field "k" "multiselect" ]) = None);
  check "no multi twin keeps []"
    (answer (view [ field "k" "string" ]) = Some (Json.Array []))

(* --- form update_custom no-op on stored text --- *)

let () =
  let field =
    Form_present.make_field ~key:"m" ~custom:true
      ~options:[ ("a", "A", None) ] "multiselect"
  in
  let view = Form_present.create_view ~title:"T" ~fields:[ field ] in
  let view = Form_present.update_custom view field "mine" in
  check "custom answer stored"
    (Form_present.answer_of view "m" = Some (Json.Array [ Json.String "mine" ]));
  (* toggling the custom row off removes the answer; the stored
     custom text stays, so re-reporting it must not resurrect *)
  let view = Form_present.toggle_multi view field (Json.String "mine") in
  check "toggled off" (Form_present.answer_of view "m" = None);
  let view = { view with Form_present.text = "min" } in
  let view = Form_present.update_custom view field "mine" in
  check "re-report does not resurrect" (Form_present.answer_of view "m" = None);
  check "editor buffer still syncs" (view.Form_present.text = "mine");
  let view = Form_present.update_custom view field "other" in
  check "new custom text answers"
    (Form_present.answer_of view "m"
    = Some (Json.Array [ Json.String "other" ]))

(* --- form email Rust whitespace (ui/form.rs email) --- *)

let () =
  check "plain email" (Auth_login.valid_email "a@example.com");
  check "NEL rejects" (not (Auth_login.valid_email "a\u{0085}@example.com"));
  check "FEFF passes" (Auth_login.valid_email "a\u{feff}@example.com");
  check "NBSP rejects" (not (Auth_login.valid_email "a\u{00a0}@example.com"));
  check "space rejects" (not (Auth_login.valid_email "a b@example.com"));
  check "extra at rejects" (not (Auth_login.valid_email "a@b@example.com"));
  check "leading dot domain passes"
    (Auth_login.valid_email "a@.example.com");
  check "trailing dot after a qualifying dot passes"
    (Auth_login.valid_email "a@example.com.");
  check "only trailing dot rejects"
    (not (Auth_login.valid_email "a@example."));
  check "only leading dot rejects"
    (not (Auth_login.valid_email "a@.com"))

(* --- mini unsupported unknown field (footers/form.rs) --- *)

let () =
  let form field_type =
    {
      Mini_service.id = "f";
      session_id = "s";
      fields =
        [ Mini_service.form_field ~key:"k" field_type ];
    }
  in
  check "unknown without type"
    (Mini_service.form_unsupported (form (Mini_service.F_unknown ""))
    = Some "This form uses an unknown field.");
  check "unknown with type"
    (Mini_service.form_unsupported (form (Mini_service.F_unknown "date"))
    = Some "Field type date is not supported in Mini yet.");
  let view =
    Form_present.create_view ~title:"T"
      ~fields:[ Form_present.make_field ~key:"k" "" ]
  in
  check "production mini unknown without type"
    (Mini_live.mini_form_unsupported view
    = Some "This form uses an unknown field.")
