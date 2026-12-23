(* par505: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only: core/src/form.ts validateField,
   core/src/tool/plugin/question.ts, tui util/{diff,form,todo}.ts,
   mini/form.shared.ts, feature-plugins/sidebar/*.tsx +
   system/diff-viewer-file-tree-utils.ts, cli-rs
   plugins/sidebar_{context,limit,mcp,todo,footer}.rs,
   ui/{diff,form}.rs, mini/footers/form.rs).

   Divergence fixed: the core form reply validation
   (Session_deep.validate_answer, core/src/form.ts
   validateAnswer -> validateField) checked the email format
   with a space-only whitespace test and the LAST domain dot.
   The original is the JS regex /^[^\s@]+@[^\s@]+\.[^\s@]+$/:
   \s is the JS whitespace set, so a tab, NBSP or FEFF in the
   address rejects (NEL passes -- the reverse of the TUI copy,
   which follows ui/form.rs Rust whitespace, pinned in par425),
   and the domain groups backtrack, so some dot with text on
   both sides suffices ("a@example.com." passes).

   Pinned, already matching: question toModelContent
   (unanswered/missing answers read "Unanswered", answers join
   with ", "). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par505: " ^ name)

(* --- core form email format (core/src/form.ts validateField) --- *)

let email_fields =
  [
    Json.Object
      [
        ("key", Json.String "email");
        ("type", Json.String "string");
        ("format", Json.String "email");
      ];
  ]

let email_answer value =
  Session_deep.validate_answer email_fields
    [ ("email", Json.String value) ]

let expected = Some "Expected email for form field: email"

let () =
  check "plain email" (email_answer "a@example.com" = None);
  check "trailing domain dot passes"
    (email_answer "a@example.com." = None);
  check "leading domain dot passes"
    (email_answer "a@.example.com" = None);
  check "double domain dot passes" (email_answer "a@example..com" = None);
  check "bare trailing dot rejects" (email_answer "a@example." = expected);
  check "bare leading dot rejects" (email_answer "a@.com" = expected);
  check "no domain dot rejects" (email_answer "a@example" = expected);
  check "empty local rejects" (email_answer "@example.com" = expected);
  check "extra at rejects" (email_answer "a@b@example.com" = expected);
  check "space rejects" (email_answer "a b@example.com" = expected);
  check "tab rejects" (email_answer "a\tb@example.com" = expected);
  check "newline rejects" (email_answer "a\nb@example.com" = expected);
  check "NBSP rejects" (email_answer "a\u{00a0}@example.com" = expected);
  check "FEFF rejects" (email_answer "a\u{feff}@example.com" = expected);
  check "ideographic space rejects"
    (email_answer "a@example\u{3000}.com" = expected);
  check "NEL passes" (email_answer "a\u{0085}@example.com" = None)

(* --- question toModelContent (core tool/plugin/question.ts) --- *)

let () =
  let prompt question =
    {
      Tool_task.Question.question;
      header = "H";
      options = [];
      multiple = None;
    }
  in
  check "answered and unanswered"
    (Tool_task.Question.to_model_content
       [ prompt "Which?"; prompt "Why?" ]
       [ [ "a"; "b" ]; [] ]
     = "User has answered your questions: \"Which?\"=\"a, b\", \
        \"Why?\"=\"Unanswered\". You can now continue with the \
        user's answers in mind.");
  check "missing answer reads unanswered"
    (Tool_task.Question.to_model_content [ prompt "Which?" ] []
     = "User has answered your questions: \
        \"Which?\"=\"Unanswered\". You can now continue with the \
        user's answers in mind.")
