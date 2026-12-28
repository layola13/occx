(* par300 question/form/permission rescan vs v2.6.6:
   - form ext_field/when/constraint plumbing (schema form.ts,
     core form.ts validateAnswer, tui util/form.ts + form.tsx):
     when cascade hides fields from tabs/count/reply, ext_field
     open/copy/acknowledge flow, constraint validation wording,
     placeholder memo, typed defaults
   - auth/connect validators: UTF-16 length, JS number bounds
   - mcp elicitation field JSON: placeholder, option
     descriptions, JS-number minimum
   - sidebar scrollbox scrollbar geometry/drag mapping
   - permission edit-diff scrollbox window/thumb/metrics *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par300: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  go 0

let step view key = Form_present.step_view view key

let chars view text =
  List.fold_left
    (fun view c -> fst (step view (Form_present.Char_key (String.make 1 c))))
    view
    (List.init (String.length text) (String.get text))

let () =
  (* --- when cascade --- *)
  let deployment =
    Form_present.make_field ~key:"deploymentType" ~title:"Deployment"
      ~required:true
      ~options:
        [ ("github.com", "GitHub.com", None); ("enterprise", "Enterprise", None) ]
      "string"
  in
  let domain =
    Form_present.make_field ~key:"enterpriseDomain" ~title:"Domain"
      ~required:true
      ~when_:
        [
          {
            Form_present.when_key = "deploymentType";
            when_op = "eq";
            when_value = Json.String "enterprise";
          };
        ]
      "string"
  in
  let view =
    Form_present.create_view ~title:"Copilot" ~fields:[ deployment; domain ]
  in
  check "when hidden initially"
    (List.length (Form_present.active_fields view) = 1);
  check "when hidden not required"
    (Form_present.validate view = Some "Answer required");
  (* pick github.com: domain stays hidden, the lone active
     field is single and replies directly *)
  let _view, outcome = step view Form_present.Enter_key in
  check "reply excludes inactive"
    (outcome
     = Some
         (Form_present.Answered
            [ ("deploymentType", Json.String "github.com") ]));
  (* pick enterprise: domain appears *)
  let view =
    Form_present.create_view ~title:"Copilot" ~fields:[ deployment; domain ]
  in
  let view, _ = step view Form_present.Down_key in
  let view, _ = step view Form_present.Enter_key in
  check "when shown after pick"
    (List.length (Form_present.active_fields view) = 2
    && view.tab = 1
    && (Form_present.current_field view
        |> Option.map (fun (f : Form_present.field) -> f.key)
        = Some "enterpriseDomain"));
  check "answered count active only" (Form_present.answered_count view = 1);
  (* neq + unanswered reference is false for both ops *)
  let other =
    Form_present.make_field ~key:"other" ~title:"Other"
      ~when_:
        [
          {
            Form_present.when_key = "deploymentType";
            when_op = "neq";
            when_value = Json.String "enterprise";
          };
        ]
      "string"
  in
  let view =
    Form_present.create_view ~title:"T" ~fields:[ deployment; other ]
  in
  check "neq unanswered hides"
    (List.length (Form_present.active_fields view) = 1);
  let view, _ = step view Form_present.Enter_key in
  check "neq answered shows"
    (List.length (Form_present.active_fields view) = 2);

  (* --- ext_field flow --- *)
  let ext_field =
    Form_present.make_field ~key:"elicitation" ~title:"Authorize"
      ~description:"Open the link" ~url:"https://example.com/auth"
      "external"
  in
  let view = Form_present.create_view ~title:"MCP" ~fields:[ ext_field ] in
  check "ext_field not single" (not (Form_present.single view));
  check "ext_field label title" (Form_present.field_label ext_field = "Authorize");
  check "ext_field label url fallback"
    (Form_present.field_label
       (Form_present.make_field ~key:"e" ~url:"https://x" "external")
     = "https://x");
  check "action open link" (Form_present.action_label view = "open link");
  check "review ack required"
    (Form_present.display_value view ext_field
     = "(acknowledgement required)");
  check "submit blocked unacknowledged"
    (Form_present.validate view
     = Some "External action must be acknowledged: Authorize");
  (* digits / letters other than c are inert *)
  let view', outcome = step view (Form_present.Char_key "1") in
  check "ext_field digit inert" (outcome = None && view'.effect = None);
  (* c copies *)
  let view', _ = step view (Form_present.Char_key "c") in
  check "copy effect"
    (view'.effect = Some (`Copy_external "https://example.com/auth"));
  let view = Form_present.external_copied view' "elicitation" in
  check "action I finished" (Form_present.action_label view = "I finished");
  (* enter acknowledges and advances to review *)
  let view, outcome = step view Form_present.Enter_key in
  check "ack advances" (outcome = None && Form_present.confirm view);
  check "answered count ext_field" (Form_present.answered_count view = 1);
  let _view, outcome = step view Form_present.Enter_key in
  check "ext_field reply true"
    (outcome
     = Some (Form_present.Answered [ ("elicitation", Json.Bool true) ]));
  (* enter before ready opens instead of acknowledging *)
  let view = Form_present.create_view ~title:"MCP" ~fields:[ ext_field ] in
  let view, _ = step view Form_present.Enter_key in
  check "open effect"
    (view.effect = Some (`Open_external "https://example.com/auth")
    && Form_present.answer_of view "elicitation" = None);
  let view = Form_present.external_failed view in
  check "open failure error"
    (view.error
     = "Could not open the browser. Copy the URL and continue manually."
    && view.effect = None);

  (* --- constraints (util/form.ts wording) --- *)
  let validate field value =
    let view =
      Form_present.create_view ~title:"T" ~fields:[ field ]
    in
    let view =
      { view with Form_present.answers = [ (field.key, value) ] }
    in
    Form_present.validate_field view field
  in
  let email =
    Form_present.make_field ~key:"email" ~format:"email" ~min_length:3
      "string"
  in
  check "minLength" (validate email (Json.String "ab") = Some "Must be at least 3 characters");
  (* one emoji is UTF-16 length 2 *)
  check "minLength utf16"
    (validate email (Json.String "\240\159\152\128")
     = Some "Must be at least 3 characters");
  check "email format"
    (validate email (Json.String "not-an-email")
     = Some "Expected an email address");
  check "email ok" (validate email (Json.String "a@b.co") = None);
  let uri = Form_present.make_field ~key:"u" ~format:"uri" "string" in
  check "uri format"
    (validate uri (Json.String "nope") = Some "Expected a URL");
  let date = Form_present.make_field ~key:"d" ~format:"date" "string" in
  check "date format"
    (validate date (Json.String "2026-02-30")
     = Some "Expected a date (YYYY-MM-DD)");
  let pattern =
    Form_present.make_field ~key:"p" ~pattern:"^[a-z]+$" "string"
  in
  check "pattern mismatch"
    (validate pattern (Json.String "ABC")
     = Some "Must match pattern: ^[a-z]+$");
  let number =
    Form_present.make_field ~key:"n" ~minimum:0.00001 ~maximum:1234567.
      "number"
  in
  check "minimum js number"
    (validate number (Json.Number "0") = Some "Must be at least 0.00001");
  check "maximum js number"
    (validate number (Json.Number "99999999")
     = Some "Must be at most 1234567");
  let multi =
    Form_present.make_field ~key:"m" ~min_items:2 ~max_items:2
      ~options:[ ("a", "A", None); ("b", "B", None); ("c", "C", None) ]
      "multiselect"
  in
  check "minItems"
    (validate multi (Json.Array [ Json.String "a" ])
     = Some "Select at least 2");
  check "maxItems"
    (validate multi
       (Json.Array [ Json.String "a"; Json.String "b"; Json.String "c" ])
     = Some "Select at most 2");
  (* commit blocks on constraint, tab stays *)
  let view = Form_present.create_view ~title:"T" ~fields:[ email ] in
  let view = chars view "ab" in
  let view, outcome = step view Form_present.Tab_key in
  check "commit constraint blocks"
    (outcome = None && view.error = "Must be at least 3 characters");
  (* placeholder memo *)
  check "placeholder email"
    (Form_present.placeholder email = "name@example.com");
  check "placeholder range"
    (Form_present.placeholder number = "0.00001-1234567");
  check "placeholder custom"
    (Form_present.placeholder
       (Form_present.make_field ~key:"x" ~placeholder:"e.g. hi" "string")
     = "e.g. hi");
  (* typed defaults: multiselect array + boolean *)
  let view =
    Form_present.create_view ~title:"T"
      ~fields:
        [
          Form_present.make_field ~key:"m"
            ~default:(Json.Array [ Json.String "a" ])
            ~options:[ ("a", "A", None) ] "multiselect";
          Form_present.make_field ~key:"b" ~default:(Json.Bool true)
            "boolean";
        ]
  in
  check "typed defaults"
    (Form_present.answer_of view "m"
     = Some (Json.Array [ Json.String "a" ])
    && Form_present.answer_of view "b" = Some (Json.Bool true)
    && Form_present.answered_count view = 2);

  (* --- auth/connect validators --- *)
  let auth_field =
    Auth_login.form_field ~key:"k" ~min_length:3 ~minimum:0.00001 "string"
  in
  check "auth utf16"
    (Auth_login.validate_value auth_field
       (Some (Json.String "\240\159\152\128"))
     = Some "Must be at least 3 characters");
  check "connect utf16"
    (Connect.form_validate_value auth_field
       (Some (Json.String "\240\159\152\128"))
     = Some "Must be at least 3 characters");
  let auth_number =
    Auth_login.form_field ~key:"n" ~minimum:0.00001 "number"
  in
  check "auth js number"
    (Auth_login.validate_value auth_number (Some (Json.Number "0"))
     = Some "Must be at least 0.00001");
  check "connect js number"
    (Connect.form_validate_value auth_number (Some (Json.Number "0"))
     = Some "Must be at least 0.00001");

  (* --- mcp elicitation field JSON --- *)
  let json =
    Mcp_wiring.form_field_json
      (Auth_login.form_field ~key:"k" ~placeholder:"hint"
         ~minimum:1.
         ~options:[ ("a", "A") ]
         ~option_descriptions:[ ("a", "first") ]
         "string")
  in
  let text = Json.to_string json in
  check "mcp json placeholder" (contains text "\"placeholder\":\"hint\"");
  check "mcp json option description"
    (contains text "\"description\":\"first\"");
  check "mcp json minimum js" (contains text "\"minimum\":1");

  (* --- sidebar scrollbar geometry --- *)
  let todos =
    List.init 40 (fun i ->
        {
          Tui_sidebar.content = "todo " ^ string_of_int i;
          status = Tui_sidebar.Pending;
        })
  in
  let sidebar =
    Tui_sidebar.create_sidebar ~title:"T" ~tokens:1 ~todos
      ~color_enabled:false ()
  in
  (match Tui_sidebar.scrollbar_geometry ~width:42 ~height:20 sidebar with
   | None -> failwith "par300: sidebar geometry missing"
   | Some (head, body_height, total, offset, thumb_y, thumb_h) ->
       check "sidebar geometry overflow" (total > body_height);
       check "sidebar thumb at top" (offset = 0 && thumb_y = 0 && thumb_h >= 1);
       check "sidebar head" (head >= 2);
       let scrolled =
         Tui_sidebar.scroll_sidebar_to ~total ~body_height
           ~offset:(total - body_height) sidebar
       in
       (match
          Tui_sidebar.scrollbar_geometry ~width:42 ~height:20 scrolled
        with
        | Some (_, _, _, offset, thumb_y, thumb_h) ->
            check "sidebar thumb at bottom"
              (offset = total - body_height
              && thumb_y + thumb_h = body_height)
        | None -> failwith "par300: sidebar geometry scrolled missing"));

  (* --- permission edit-diff scrollbox --- *)
  let diff =
    String.concat "\n"
      ("@@ -1,30 +1,30 @@"
       :: List.init 30 (fun i -> "+line " ^ string_of_int i))
  in
  let request =
    Permission.make_request ~session_id:"ses_1" ~action:"edit"
      ~resources:[ "file.txt" ]
      ~tool_input:
        (Message.Object [ ("path", Message.String "file.txt") ])
      ~metadata:[ ("diff", diff) ] ()
  in
  let session = Session.create "ses_1" in
  let tui = Tui.create ~color_enabled:false session in
  let live = Tui_live.request_permission (Tui_live.create tui) request in
  let metrics = ref (0, 0, 0, 0) in
  let lines =
    Tui_live.permission_lines ~color:false ~height:24 ~width:80
      ~scroll_metrics:metrics live
  in
  let header_len, room, total, offset = !metrics in
  check "perm metrics overflow" (total > room && room > 0 && offset = 0);
  check "perm box capped" (List.length lines <= 15);
  check "perm first diff line"
    (contains (String.concat "\n" lines) "line 0");
  check "perm thumb rendered"
    (contains (String.concat "\n" lines) "\226\150\136");
  let live = Tui_live.permission_scroll_by live 10 in
  let lines =
    Tui_live.permission_lines ~color:false ~height:24 ~width:80
      ~scroll_metrics:metrics live
  in
  let _, _, _, offset = !metrics in
  ignore header_len;
  check "perm scrolled" (offset = 10);
  check "perm window moved"
    (contains (String.concat "\n" lines) "line 10"
    && not (contains (String.concat "\n" lines) "line 0\n"));
  print_endline "par300 ok"
