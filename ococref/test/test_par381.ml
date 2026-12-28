(* par381: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: tui feature-plugins/system/diff-viewer.tsx,
   routes/session/form.tsx, mini permission.shared.ts +
   footer.command.tsx, cli-rs mini footers/{permission,panel}.rs,
   component/session-frame.tsx).
   Sidebar sections/footer/toggle rescanned: already match
   (session-route only, home no-op; par349-377, f137a36b).

   Gaps fixed:
   - mini: permission reject message and panel query trimmed
     with ASCII-only String.trim; the original trims Unicode
     whitespace (Rust str::trim in cli-rs mini, JS trim in TS),
     so a U+3000-only panel query searched instead of keeping
     the grouped full list, and a reject message edged with
     U+3000/U+00A0 kept its edges (or survived as a message
     when it was only U+3000/U+0085).
   - diff: base-branch current marker stripped refs/heads/ and
     then refs/remotes/ in sequence (and never to empty); the
     original replace(/^refs\/(heads|remotes)\//, "") strips one
     prefix, so a local branch named "refs/remotes/main" is
     current as itself, not as "main".
   - form: empty-multiselect omission looked the key up in the
     configured fields; form.tsx answer() looks in the ACTIVE
     fields, so an inactive when-hidden twin must not decide. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par381: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  go 0

(* --- mini permission reject trim (footers/permission.rs) --- *)

let () =
  let request =
    Permission.make_request ~id:"per_1" ~session_id:"ses_a" ~action:"edit"
      ~resources:[ "src/main.ml" ] ~save:[ "*" ] ()
  in
  let perm = Mini_service.permission_create request in
  let reject message =
    Mini_service.permission_reject { perm with message }
    |> Option.map (fun reply -> reply.Mini_service.message)
  in
  check "reject trims ideographic space + nbsp"
    (reject "\u{3000}no thanks\u{00a0}" = Some (Some "no thanks"));
  check "reject whitespace-only message omitted"
    (reject "\u{3000}\u{0085}\u{2003}" = Some None);
  (* Rust trim excludes U+FEFF (JS trim would strip it); the
     repo's mini form commit already follows Rust trim *)
  check "reject keeps feff edge"
    (reject "\u{feff}no" = Some (Some "\u{feff}no"))

(* --- mini panel query trim (footers/panel.rs) --- *)

let () =
  let entries =
    [
      Mini_service.panel_entry ~display:"Switch model" ~value:"model"
        ~action:"" ();
      Mini_service.panel_entry ~display:"Exit" ~value:"exit" ~action:"" ();
    ]
  in
  check "panel ideographic-space query keeps all"
    (Mini_service.match_panel "\u{3000}" entries = entries);
  check "panel query trimmed before fuzzy"
    (List.exists
       (fun entry -> entry.Mini_service.item.display = "Switch model")
       (Mini_service.match_panel "\u{3000}model\u{00a0}" entries));
  let lines, _, _ =
    Mini_service.panel_lines ~width:60 ~height:24 ~mono:false
      ~title:"Select model" ~count_visible:true ~query:"\u{3000}"
      ~count:1 ~total:2 ~placeholder:"Search" ~hint:None ~grouped:true
      ~empty:"none" ~selected:0 ~offset:0 ~limit:10 ~rows:10 entries
  in
  let text = String.concat "\n" (List.map snd lines) in
  check "panel count is total for blank query"
    (contains text "Select model 2" && not (contains text "1/2"))

(* --- diff base short (diff-viewer.tsx DiffBaseDialog) --- *)

let () =
  let short = Tui_feature.diff_base_short in
  check "short heads" (short "refs/heads/main" = "main");
  check "short remotes" (short "refs/remotes/origin/main" = "origin/main");
  check "short strips one prefix only"
    (short "refs/heads/refs/remotes/main" = "refs/remotes/main");
  check "short bare prefix empties" (short "refs/heads/" = "");
  check "short plain name" (short "main" = "main");
  check "short other refs untouched"
    (short "refs/tags/v1" = "refs/tags/v1")

(* --- form empty multiselect vs inactive twin (form.tsx) --- *)

let () =
  let gate =
    Form_present.make_field ~key:"gate" ~title:"gate"
      ~default:(Json.Bool false) "boolean"
  in
  let twin ~required ~hidden =
    Form_present.make_field ~key:"twin" ~title:"twin" ~required
      ~options:[ ("a", "A", None) ]
      ~when_:
        (if hidden then
           [
             {
               Form_present.when_key = "gate";
               when_op = "eq";
               when_value = Json.Bool true;
             };
           ]
         else [])
      "multiselect"
  in
  (* inactive required twin first, active optional twin second:
     the [] is omitted *)
  let view =
    Form_present.create_view ~title:"Q"
      ~fields:[ gate; twin ~required:true ~hidden:true; twin ~required:false ~hidden:false ]
  in
  let view = Form_present.set_answer view "twin" (Json.Array []) in
  check "inactive required twin does not keep []"
    (Form_present.answer_of view "twin" = None);
  (* inactive optional twin first, active required twin second:
     the [] is kept (and then fails required validation) *)
  let view =
    Form_present.create_view ~title:"Q"
      ~fields:[ gate; twin ~required:false ~hidden:true; twin ~required:true ~hidden:false ]
  in
  let view = Form_present.set_answer view "twin" (Json.Array []) in
  check "inactive optional twin does not drop []"
    (Form_present.answer_of view "twin" = Some (Json.Array []))

(* --- sidebar visibility regression (session-frame.tsx) --- *)

let () =
  let shown = Tui_sidebar.sidebar_shown in
  let base = Tui_sidebar.create_sidebar () in
  let opened = Tui_sidebar.create_sidebar ~open_:true () in
  check "sidebar child keeps sidebar (sidebar.rs wanted)"
    (shown ~is_child:true ~config_hide:false ~wide:true opened);
  check "sidebar explicit open shows narrow"
    (shown ~is_child:false ~config_hide:true ~wide:false opened);
  check "sidebar auto wide shows"
    (shown ~is_child:false ~config_hide:false ~wide:true base);
  check "sidebar auto narrow hides"
    (not (shown ~is_child:false ~config_hide:false ~wide:false base));
  check "sidebar hide config hides wide"
    (not (shown ~is_child:false ~config_hide:true ~wide:true base))
