(* par469: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: cli-rs tui routes/session/form.rs
   SessionForms/title_row, plugins/diffs/{keys,file_menu,
   sources,load,viewer,view}.rs, plugins/sidebar_{mcp,todo,
   limit}.rs, mini footers/{permission,form,scroll}.rs,
   mini prompt/{menu,queue,parts,status}.rs rescanned).

   Gap fixed (session form waiting count): form.rs
   SessionForms sums the pending forms over the viewed
   session's subtree owners into context.waiting, and
   title_row reads "1 of N" at the title's right end while
   waiting > 1. ococ's form title row showed only the title
   (and origin), so a second queued ask from a child session
   was invisible. Form_present now registers each blocking
   present() by owner session; form_lines counts the pending
   owners inside the viewed subtree (global forms never
   count, as the original sums subtree owners only). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par469: " ^ name)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let () =
  check "label hidden at zero" (Form_present.waiting_label 0 = None);
  check "label hidden at one" (Form_present.waiting_label 1 = None);
  check "label at two" (Form_present.waiting_label 2 = Some "1 of 2");
  check "label at twelve" (Form_present.waiting_label 12 = Some "1 of 12")

let () =
  let owners = [ "ses_root"; "ses_child" ] in
  check "empty registry" (Form_present.waiting_count ~owners = 0);
  let a = Form_present.register_pending "ses_child" in
  check "one pending" (Form_present.waiting_count ~owners = 1);
  let b = Form_present.register_pending "ses_child" in
  let other = Form_present.register_pending "ses_elsewhere" in
  let global = Form_present.register_pending "" in
  check "subtree only, global excluded"
    (Form_present.waiting_count ~owners = 2);
  check "other subtree sees its own"
    (Form_present.waiting_count ~owners:[ "ses_elsewhere" ] = 1);
  Form_present.unregister_pending a;
  check "unregister drops one" (Form_present.waiting_count ~owners = 1);
  Form_present.unregister_pending b;
  Form_present.unregister_pending other;
  Form_present.unregister_pending global;
  check "registry drained" (Form_present.waiting_count ~owners = 0)

(* present() registers for the duration of the blocking
   presenter and unregisters on return and on raise *)
let () =
  let seen = ref (-1) in
  Form_present.presenter :=
    Some
      (fun ~session_id:_ ~title:_ ~message:_ ~fields:_ ~timeout_ms:_ ->
        seen := Form_present.waiting_count ~owners:[ "ses_root" ];
        Some Form_present.Cancelled);
  let outcome =
    Form_present.present ~session_id:(Some "ses_root") ~title:"Ask"
      ~message:None ~fields:[] ~timeout_ms:None
  in
  check "present outcome" (outcome = Some Form_present.Cancelled);
  check "pending while presenting" (!seen = 1);
  check "unregistered after present"
    (Form_present.waiting_count ~owners:[ "ses_root" ] = 0);
  Form_present.presenter :=
    Some
      (fun ~session_id:_ ~title:_ ~message:_ ~fields:_ ~timeout_ms:_ ->
        failwith "boom");
  (try
     ignore
       (Form_present.present ~session_id:(Some "ses_root") ~title:"Ask"
          ~message:None ~fields:[] ~timeout_ms:None);
     check "presenter raise propagates" false
   with Failure _ -> ());
  check "unregistered after raise"
    (Form_present.waiting_count ~owners:[ "ses_root" ] = 0);
  Form_present.presenter := None;
  check "no presenter, no pending"
    (Form_present.present ~session_id:(Some "ses_root") ~title:"Ask"
       ~message:None ~fields:[] ~timeout_ms:None
     = None
    && Form_present.waiting_count ~owners:[ "ses_root" ] = 0)

(* the title row carries the label only while a second form
   waits in the viewed subtree *)
let () =
  let session = Session.create_new ~title:"Root" () in
  Session.add_user session "hi";
  let tui = Tui.create ~color_enabled:false session in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  let view =
    Form_present.create_view ~title:"Ask"
      ~fields:
        [
          Form_present.make_field ~key:"q" ~title:"Q"
            ~options:[ ("a", "A", None); ("b", "B", None) ]
            "string";
        ]
  in
  let title_line () =
    match Tui_app.form_lines ~color:false ~height:36 ~width:60 state view with
    | _ :: title :: _ -> title
    | _ -> ""
  in
  check "no label alone" (not (contains (title_line ()) "1 of"));
  let a = Form_present.register_pending (Session.id session) in
  check "no label for the shown form alone"
    (not (contains (title_line ()) "1 of"));
  let b = Form_present.register_pending (Session.id session) in
  let line = title_line () in
  check "label with a second waiting" (contains line "1 of 2");
  check "title still shown" (contains line "Ask");
  Form_present.unregister_pending a;
  Form_present.unregister_pending b;
  let other = Form_present.register_pending "ses_elsewhere" in
  let other2 = Form_present.register_pending "ses_elsewhere" in
  check "no label for another subtree"
    (not (contains (title_line ()) "1 of"));
  Form_present.unregister_pending other;
  Form_present.unregister_pending other2
