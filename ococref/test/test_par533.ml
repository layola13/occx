(* par533: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only, never compiled or run:
   tui prompt/display.ts mentionTriggerIndex/slashTriggerIndex,
   mini/footer.prompt.tsx options memo, feature-plugins/sidebar/
   {context,footer,todo,mcp,limit}.tsx, cli-rs ui/{diff,form}.rs,
   mini/{variants,settings,splash}.rs + prompt/{complete,history,
   queue,menu,images}.rs, core/src/session/diff.ts).

   Gap fixed: mini's mention/slash completion triggers
   (Mini_service.mention_query/slash_query) tested whitespace
   ASCII-only (space/tab/LF/CR).  display.ts uses JS \s, so a
   NBSP, ideographic space, FEFF, VT or FF before the @ or /
   opens the menu and one inside the query closes it; NEL
   (U+0085, Rust White_Space but not JS \s) does neither.  The
   main TUI already ports that set (Tui_input.is_whitespace_cp);
   mini now shares it.

   Pinned, already matching: form when-cascade (an unanswered
   referenced field hides for both ops, external always shows,
   unknown kinds never do), diff rows (only later hunks get a
   header row, a "+++ " line inside a hunk is content), mini
   variant resolve/cycle edges, splash entry layout stages
   stopping at the first that does not fit. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par533: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

(* --- mini mention/slash triggers: JS \s --- *)

let nbsp = "\xc2\xa0"
let ideo = "\xe3\x80\x80"
let feff = "\xef\xbb\xbf"
let nel = "\xc2\x85"

let () =
  let mention text =
    Mini_service.mention_query text (String.length text)
  in
  let slash text = Mini_service.slash_query text (String.length text) in
  check "mention after nbsp" (mention ("hi" ^ nbsp ^ "@foo") = Some (4, "foo"));
  check "mention after ideographic"
    (mention ("hi" ^ ideo ^ "@foo") = Some (5, "foo"));
  check "mention after feff" (mention (feff ^ "@foo") = Some (3, "foo"));
  check "mention after vt/ff"
    (mention "hi\x0b@foo" = Some (3, "foo")
     && mention "hi\x0c@foo" = Some (3, "foo"));
  check "mention nbsp in query closes"
    (mention ("@foo" ^ nbsp ^ "bar") = None);
  check "mention feff in query closes" (mention ("@foo" ^ feff) = None);
  check "mention after nel does not open"
    (mention ("hi" ^ nel ^ "@foo") = None);
  check "mention nel in query stays open"
    (mention ("@foo" ^ nel ^ "bar") = Some (0, "foo" ^ nel ^ "bar"));
  check "mention last at decides" (mention "@a @b" = Some (3, "b"));
  check "slash after nbsp" (slash ("hi" ^ nbsp ^ "/mod") = Some (4, "mod"));
  check "slash after ideographic"
    (slash (ideo ^ "/mod") = Some (3, "mod"));
  check "slash nbsp in query closes" (slash ("/mo" ^ nbsp ^ "d") = None);
  check "slash after nel does not open" (slash ("hi" ^ nel ^ "/mod") = None);
  check "slash scan back past path" (slash "a/b /mod" = Some (4, "mod"));
  check "slash inner slash closes" (slash "/a/b" = None);
  check "slash bare" (slash "/" = Some (0, ""))

(* --- form when-cascade / external / unknown --- *)

let () =
  let field key type_ ?default ?(when_ = []) () =
    Form_present.make_field ~key ?default ~when_ type_
  in
  let cond key op value =
    { Form_present.when_key = key; when_op = op; when_value = value }
  in
  let fields =
    [
      field "a" "string" ~default:(Json.String "x") ();
      field "b" "string"
        ~when_:[ cond "a" "eq" (Json.String "x") ]
        ();
      (* b is unanswered: c hides for eq and d hides for neq *)
      field "c" "string"
        ~when_:[ cond "b" "eq" (Json.String "y") ]
        ();
      field "d" "string"
        ~when_:[ cond "b" "neq" (Json.String "y") ]
        ();
      field "e" "external"
        ~when_:[ cond "b" "eq" (Json.String "y") ]
        ();
      field "f" "mystery" ();
      field "g" "string"
        ~when_:[ cond "a" "neq" (Json.String "z") ]
        ();
    ]
  in
  let view = Form_present.create_view ~title:"T" ~fields in
  let keys =
    List.map
      (fun (f : Form_present.field) -> f.key)
      (Form_present.active_fields view)
  in
  check "form active cascade" (keys = [ "a"; "b"; "e"; "g" ])

(* --- diff rows --- *)

let () =
  let patch =
    "--- a/f\n+++ b/f\n@@ -1 +1 @@\n-old\n+++ b/notheader\n\
     @@ -5 +5 @@ func\n ctx\n"
  in
  let lines =
    String.concat "\n"
      (Tui_message.diff_lines ~color:false ~view:Tui_message.Unified
         ~width:40 patch)
  in
  check "diff first hunk header hidden" (not (contains lines "@@ -1"));
  check "diff later hunk header shown" (contains lines "@@ -5 +5 @@ func");
  check "diff +++ inside hunk is content"
    (contains lines "++ b/notheader");
  check "diff file headers hidden" (not (contains lines "--- a/f"))

(* --- mini variant resolve/cycle --- *)

let () =
  let resolve = Mini_service.resolve_variant in
  check "variant session kept with no variants offered"
    (resolve ~input:None ~session:(Some "high") ~saved:None ~variants:[]
     = Some "high");
  check "variant input default clears"
    (resolve ~input:(Some "default") ~session:(Some "high") ~saved:None
       ~variants:[ "high" ]
     = None);
  check "variant stale session falls to saved"
    (resolve ~input:None ~session:(Some "gone") ~saved:(Some "max")
       ~variants:[ "high"; "max" ]
     = Some "max");
  check "variant cycle unknown is none"
    (Mini_service.cycle_variant (Some "gone") [ "high"; "max" ] = None);
  check "variant cycle duplicate takes first position"
    (Mini_service.cycle_variant (Some "high") [ "high"; "high"; "max" ]
     = Some "high");
  check "variant cycle past last is none"
    (Mini_service.cycle_variant (Some "max") [ "high"; "max" ] = None)

(* --- splash entry layout stages --- *)

let () =
  let layout width =
    Mini.entry_splash_layout ~width ~version:"2.6.6"
      ~detail:"/home/user/project" ~mono:false
  in
  check "splash leaf only when version does not fit"
    (layout 20 = ("\xe2\x96\xaa oc mini", " \xc2\xb7 project"));
  check "splash version stage exact fit"
    (layout 26 = ("\xe2\x96\xaa oc mini", " v2.6.6 \xc2\xb7 project"));
  check "splash path suffix stage"
    (layout 30
     = ("\xe2\x96\xaa oc mini", " v2.6.6 \xc2\xb7 \xe2\x80\xa6/project"));
  check "splash mono separators"
    (Mini.entry_splash_layout ~width:30 ~version:"2.6.6"
       ~detail:"/home/user/project" ~mono:true
     = ("[O] oc mini", " v2.6.6 - project"))
