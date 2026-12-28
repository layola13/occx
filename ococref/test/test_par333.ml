(* par333: sidebar/tabs/diff/permission/question/form rescan vs
   opencode v2.6.6 (routes/session/{sidebar,permission,form}.tsx,
   feature-plugins/sidebar/*, context/session-tabs-model.ts,
   feature-plugins/system/diff-viewer*,
   util/{diff,form,permission}.ts, mini/{form,permission}.shared.ts;
   read as text only).

   Sidebar sections, tab model/layout, diff file tree/reviewed
   and permission presentation already match. Gaps fixed are in
   the mini form footer, which re-exports util/form.ts
   formValidateValue but only implemented its string/required
   core:
   - number/integer minimum/maximum, finite check before the
     integer check, boolean/multiselect type errors, multiselect
     minItems/maxItems and available-options, string
     pattern/format (email/uri/date/date-time) and UTF-16 length
     were all missing (the field record did not even carry
     format/minimum/maximum/minItems/maxItems).
   - formInitialValues excludes external fields: an external
     default must not pre-acknowledge the field.
   - formCommitInput on a multiselect replaces the previous
     custom entry (formSetMultiselectCustom); the port toggled
     it, so re-committing the same custom text removed it and
     committing empty text kept it.
   - formToggleMultiselect removes the first occurrence only;
     the port removed every duplicate. *)

open Ocaml_opencode_lib
module S = Mini_service

let check name cond = if not cond then failwith ("par333: " ^ name)

let opt (value : string) : S.form_option =
  { value; label = value; description = None }

(* --- formValidateValue full constraint set --- *)
let () =
  let v field value = S.form_validate_value field value in
  let num =
    S.form_field ~key:"n" ~minimum:2.5 ~maximum:10. S.F_number
  in
  check "number below minimum"
    (v num (Some (S.Num 2.)) = Some "Must be at least 2.5");
  check "number above maximum"
    (v num (Some (S.Num 11.)) = Some "Must be at most 10");
  check "number in range" (v num (Some (S.Num 2.5)) = None);
  check "number nan is not a number"
    (v num (Some (S.Num Float.nan)) = Some "Expected a number");
  check "number infinity is not a number"
    (v num (Some (S.Num Float.infinity)) = Some "Expected a number");
  check "number wrong type"
    (v num (Some (S.Str "3")) = Some "Expected a number");
  let int = S.form_field ~key:"i" S.F_integer in
  check "integer nan is not a number, not an integer error"
    (v int (Some (S.Num Float.nan)) = Some "Expected a number");
  check "integer fraction"
    (v int (Some (S.Num 1.5)) = Some "Expected an integer");
  let bool = S.form_field ~key:"b" S.F_boolean in
  check "boolean wrong type"
    (v bool (Some (S.Str "yes")) = Some "Expected yes or no");
  check "boolean ok" (v bool (Some (S.Bool false)) = None);
  let multi =
    S.form_field ~key:"m" ~min_items:2 ~max_items:3
      ~options:[ opt "a"; opt "b"; opt "c"; opt "d" ]
      S.F_multiselect
  in
  check "multiselect too few"
    (v multi (Some (S.Str_list [ "a" ])) = Some "Select at least 2");
  check "multiselect too many"
    (v multi (Some (S.Str_list [ "a"; "b"; "c"; "d" ]))
     = Some "Select at most 3");
  check "multiselect unavailable option"
    (v multi (Some (S.Str_list [ "a"; "z" ]))
     = Some "Select only available options");
  check "multiselect custom allows unavailable"
    (v { multi with custom = true } (Some (S.Str_list [ "a"; "z" ]))
     = None);
  check "multiselect wrong type"
    (v multi (Some (S.Str "a")) = Some "Expected selections");
  let email = S.form_field ~key:"e" ~format:"email" S.F_string in
  check "email format"
    (v email (Some (S.Str "nope")) = Some "Expected an email address");
  check "email ok" (v email (Some (S.Str "a@b.co")) = None);
  let uri = S.form_field ~key:"u" ~format:"uri" S.F_string in
  check "uri format"
    (v uri (Some (S.Str "not a url")) = Some "Expected a URL");
  let date = S.form_field ~key:"d" ~format:"date" S.F_string in
  check "date format rejects rollover"
    (v date (Some (S.Str "2026-02-30"))
     = Some "Expected a date (YYYY-MM-DD)");
  let dt = S.form_field ~key:"t" ~format:"date-time" S.F_string in
  check "date-time format"
    (v dt (Some (S.Str "soon")) = Some "Expected a date and time");
  let pat = S.form_field ~key:"p" ~pattern:"^[a-z]+$" S.F_string in
  check "pattern mismatch"
    (v pat (Some (S.Str "ABC")) = Some "Must match pattern: ^[a-z]+$");
  check "pattern ok" (v pat (Some (S.Str "abc")) = None);
  (* JS string length is UTF-16 units: one astral char is 2 *)
  let len = S.form_field ~key:"l" ~min_length:3 S.F_string in
  check "minLength counts UTF-16 units"
    (v len (Some (S.Str "\u{1F600}"))
     = Some "Must be at least 3 characters");
  check "minLength astral pair passes"
    (v len (Some (S.Str "\u{1F600}x")) = None);
  (* an empty options array is truthy upstream *)
  let empty_opts = S.form_field ~key:"s" ~options:[] S.F_string in
  check "empty options rejects every answer"
    (v empty_opts (Some (S.Str "a"))
     = Some "Select an available option")

(* --- formInitialValues: external default does not acknowledge --- *)
let () =
  let form =
    {
      S.id = "frm_ext";
      session_id = "ses_a";
      fields =
        [
          S.form_field ~key:"ext" ~url:"https://example.com"
            ~default:(S.Bool true) S.F_external;
          S.form_field ~key:"name" ~default:(S.Str "lion") S.F_string;
        ];
    }
  in
  let state = S.form_create form in
  check "external default not in answers"
    (List.assoc_opt "ext" state.answers = None);
  check "answer default kept"
    (List.assoc_opt "name" state.answers = Some (S.Str "lion"));
  check "external still needs acknowledgement"
    (S.form_validate form state
     = Some "Acknowledge https://example.com")

(* --- formToggleMultiselect / formSetMultiselectCustom --- *)
let () =
  check "toggle removes first duplicate only"
    (S.toggle_multiselect (Some (S.Str_list [ "a"; "a"; "b" ])) "a"
     = [ "a"; "b" ]);
  check "toggle appends when absent"
    (S.toggle_multiselect (Some (S.Str_list [ "a" ])) "b" = [ "a"; "b" ]);
  check "set custom replaces previous"
    (S.set_multiselect_custom
       (Some (S.Str_list [ "a"; "old" ]))
       (Some "old") "new"
     = [ "a"; "new" ]);
  check "set custom empty removes previous"
    (S.set_multiselect_custom
       (Some (S.Str_list [ "a"; "old" ]))
       (Some "old") ""
     = [ "a" ]);
  check "set custom never duplicates an existing pick"
    (S.set_multiselect_custom
       (Some (S.Str_list [ "a"; "old" ]))
       (Some "old") "a"
     = [ "a" ]);
  check "set custom removes first previous duplicate only"
    (S.set_multiselect_custom
       (Some (S.Str_list [ "old"; "old" ]))
       (Some "old") "new"
     = [ "old"; "new" ])

(* --- formCommitInput multiselect custom flow --- *)
let () =
  let form =
    {
      S.id = "frm_multi";
      session_id = "ses_a";
      fields =
        [
          S.form_field ~key:"m" ~custom:true
            ~options:[ opt "a"; opt "b" ] S.F_multiselect;
        ];
    }
  in
  let state = S.form_create form in
  let state = { state with answers = [ ("m", S.Str_list [ "a" ]) ] } in
  let state = S.form_commit_input state form "custom1" in
  check "commit custom appends"
    (List.assoc_opt "m" state.answers
     = Some (S.Str_list [ "a"; "custom1" ]));
  let state = S.form_commit_input state form "custom2" in
  check "recommit replaces previous custom, not toggles"
    (List.assoc_opt "m" state.answers
     = Some (S.Str_list [ "a"; "custom2" ]));
  let state = S.form_commit_input state form "custom2" in
  check "recommitting same custom keeps it"
    (List.assoc_opt "m" state.answers
     = Some (S.Str_list [ "a"; "custom2" ]));
  let state = S.form_commit_input state form "" in
  check "committing empty removes custom entry"
    (List.assoc_opt "m" state.answers = Some (S.Str_list [ "a" ]));
  (* commit is gated by the full validate: minItems blocks *)
  let form2 =
    {
      form with
      fields =
        [
          S.form_field ~key:"m" ~custom:true ~min_items:2
            ~options:[ opt "a"; opt "b" ] S.F_multiselect;
        ];
    }
  in
  let state = S.form_create form2 in
  let state = S.form_commit_input state form2 "only" in
  check "commit below minItems errors"
    (state.error = "Select at least 2" && not state.submitting)
