(* par529: sidebar/diff/mini/form/question/permission rescan vs
   opencode v2.6.6 (source read as text only, never compiled or
   run: core/src/tool/plugin/question.ts + schema/src/question.ts,
   tui util/{permission,diff,form,usage-limits,session}.ts,
   feature-plugins/sidebar/{context,limit,mcp,todo,footer}.tsx,
   feature-plugins/system/diff-viewer-file-tree-utils.ts,
   mini/{form,permission,session,catalog,variant}.shared.ts +
   footer.width.ts + mono.ts + turn-summary.ts, cli-rs
   dialogs/usage.rs format_dollars + mini footers/form.rs).

   Gap fixed: the question tool description still carried the
   v2.6.4 wording ("genuinely need a decision or clarification",
   with the extra "Only ask when..." usage note).  v2.6.5 and
   v2.6.6 reverted question.ts to the shorter text, so both
   copies that reach the model -- Tool_task.Question.description
   and the Tool_wire override -- now match v2.6.6 verbatim.

   Pinned, already matching: permissionRun fallthrough (a
   confirm/cancel option in the permission stage replies once,
   any non-cancel option in the always stage replies always),
   question toModelContent Unanswered/join and toField
   multiple/custom, formatDollars cli-rs rounding (exact tie
   0.125 -> $0.12, -0 -> $0, infinity -> $inf), diff
   movePatchFileIndex unknown current -> first index. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par529: " ^ name)

(* --- question description: v2.6.6 verbatim, both copies --- *)

let expected_description =
  "Use this tool when you need to ask the user questions during \
   execution. This allows you to:\n\
   1. Gather user preferences or requirements\n\
   2. Clarify ambiguous instructions\n\
   3. Get decisions on implementation choices as you work\n\
   4. Offer choices to the user about what direction to take.\n\n\
   Usage notes:\n\
   - A \"Type your own answer\" option is added automatically; \
   don't include a separate option for free form answers\n\
   - Set `multiple: true` to allow selecting more than one option\n\
   - If you recommend a specific option, make that the first \
   option in the list and add \"(Recommended)\" at the end of the \
   label"

let () =
  check "question description module"
    (Tool_task.Question.description = expected_description);
  let _, wire_description, _ =
    List.find (fun (name, _, _) -> name = "question") Tool_wire.overrides
  in
  check "question description wire"
    (wire_description = expected_description)

(* --- question toModelContent / toField --- *)

let () =
  let prompt question multiple =
    {
      Tool_task.Question.question;
      header = "H";
      options =
        [ { Tool_task.Question.label = "Yes"; description = "do it" } ];
      multiple;
    }
  in
  check "toModelContent join and unanswered"
    (Tool_task.Question.to_model_content
       [ prompt "Continue?" None; prompt "Which?" (Some true) ]
       [ [ "Yes" ]; [] ]
     = "User has answered your questions: \"Continue?\"=\"Yes\", \
        \"Which?\"=\"Unanswered\". You can now continue with the \
        user's answers in mind.");
  check "toModelContent missing answer row"
    (Tool_task.Question.to_model_content [ prompt "Q?" None ] []
     = "User has answered your questions: \"Q?\"=\"Unanswered\". \
        You can now continue with the user's answers in mind.");
  let single = Tool_task.Question.to_field (prompt "Q?" None) 0 in
  check "toField single"
    (single.key = "q0" && single.type_ = "string" && single.custom
    && single.title = "H" && single.description = "Q?"
    && single.options = [ ("Yes", "Yes", "do it") ]);
  let multi = Tool_task.Question.to_field (prompt "Q?" (Some true)) 2 in
  check "toField multiple"
    (multi.key = "q2" && multi.type_ = "multiselect");
  let explicit_false =
    Tool_task.Question.to_field (prompt "Q?" (Some false)) 1
  in
  check "toField multiple false is string"
    (explicit_false.type_ = "string")

(* --- permissionRun fallthrough (permission.shared.ts) --- *)

let () =
  let request =
    Permission.make_request ~id:"per_1" ~session_id:"ses_a"
      ~action:"edit" ~resources:[ "src/main.ml" ] ~save:[ "*" ] ()
  in
  let perm = Mini_service.permission_create request in
  let decision reply =
    match reply with
    | Some (reply : Mini_service.permission_reply) -> Some reply.decision
    | None -> None
  in
  (* stage permission: only always/reject are special, every
     other option (confirm/cancel included) replies once *)
  check "run confirm in permission stage replies once"
    (decision (snd (Mini_service.permission_run perm Mini_service.Confirm))
     = Some Permission.Once);
  check "run cancel in permission stage replies once"
    (decision (snd (Mini_service.permission_run perm Mini_service.Cancel))
     = Some Permission.Once);
  let always_stage, reply =
    Mini_service.permission_run perm Mini_service.Always_option
  in
  check "run always moves to confirm stage"
    (reply = None && always_stage.stage = Mini_service.Always
    && always_stage.selected = Mini_service.Confirm);
  (* stage always: only cancel is special, every other option
     (once/reject included) replies always *)
  check "run once in always stage replies always"
    (decision
       (snd (Mini_service.permission_run always_stage Mini_service.Once))
     = Some Permission.Always);
  check "run reject in always stage replies always"
    (decision
       (snd
          (Mini_service.permission_run always_stage
             Mini_service.Reject_option))
     = Some Permission.Always);
  let back, reply =
    Mini_service.permission_run always_stage Mini_service.Cancel
  in
  check "run cancel in always stage goes back"
    (reply = None && back.stage = Mini_service.Permission
    && back.selected = Mini_service.Always_option);
  (* submitting swallows every run *)
  let submitting = { perm with Mini_service.submitting = true } in
  check "run while submitting is inert"
    (snd (Mini_service.permission_run submitting Mini_service.Once)
     = None)

(* --- formatDollars (cli-rs dialogs/usage.rs) --- *)

let () =
  let dollars = Tui_util.format_dollars in
  check "dollars exact tie rounds to even" (dollars 0.125 = "$0.12");
  check "dollars negative zero" (dollars (-0.) = "$0");
  check "dollars infinity" (dollars Float.infinity = "$inf");
  check "dollars negative infinity"
    (dollars Float.neg_infinity = "-$inf");
  check "dollars nan" (dollars Float.nan = "$NaN");
  check "dollars sliver" (dollars 0.001 = "<$0.01");
  check "dollars negative sliver is not a sliver"
    (dollars (-0.001) = "-$0.00");
  check "dollars whole grouped" (dollars 1234567. = "$1,234,567")

(* --- diff movePatchFileIndex --- *)

let () =
  let move = Tui_feature.move_patch_file_index in
  check "move empty" (move [] (Some 1) 1 = None);
  check "move no current" (move [ 3; 5; 7 ] None 1 = Some 3);
  check "move unknown current" (move [ 3; 5; 7 ] (Some 4) (-1) = Some 3);
  check "move clamps at end" (move [ 3; 5; 7 ] (Some 7) 5 = Some 7);
  check "move clamps at start" (move [ 3; 5; 7 ] (Some 3) (-5) = Some 3);
  check "move steps" (move [ 3; 5; 7 ] (Some 3) 2 = Some 7)

let () = print_endline "test_par529 ok"
