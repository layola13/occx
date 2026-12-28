(* par539: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (source read as text only, never compiled or run:
   cli-rs dialogs/{palette,model,free_models,variant,agent,
   skill,usage}.rs, dialogs/integration/{mod,form}.rs,
   ui/{palette,select,fuzzy,form}.rs, cli commands/auth.rs
   login_choices/resolve_integration/resolve_method/
   choose_credential, local model_pref.rs).

   Gaps fixed in Auth_login (the connect surface): the CLI
   login picker sorted its choices with plain string compare
   where auth.rs login_choices sorts by locale_compare on the
   name, then the id, so "apple" now precedes "Banana" as in
   the original; and integration/method/credential resolution
   folded names and labels with ASCII lowercase where auth.rs
   reads Rust str::to_lowercase, so a non-ASCII name or label
   ("Äpfel", a word-final sigma, dotted capital I) now matches
   its lowercase spelling and only that spelling.

   The other edges probed are pinned below: the variant
   dialog keeps duplicate variants and drops every "default"
   entry behind its own Default row. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par539: " ^ name)

let cred id label =
  Auth_models.Credential_connection
    { id; label; method_name = "key"; status = None; identity = None }

let integration ?(connections = []) id name methods : Auth_login.integration =
  {
    id;
    name;
    metadata_source = None;
    experimental_status = None;
    methods;
    connections;
  }

let key_method = Auth_login.Key_method { label = None; form = None }

(* --- auth.rs login_choices: locale_compare name, then id --- *)

let () =
  let choices =
    Auth_login.login_choices
      [
        integration "zebra" "Zebra" [ key_method ];
        integration "banana" "Banana" [ key_method ];
        integration "apple" "apple" [ key_method ];
      ]
  in
  check "login choices fold case in the primary order"
    (List.map (fun choice -> choice.Auth_login.value) choices
    = [ "apple"; "banana"; "zebra" ]);
  (* same name: the id tie also reads locale order, where the
     underscore symbol precedes the hyphen *)
  let tied =
    Auth_login.login_choices
      [
        integration "b-1" "Same" [ key_method ];
        integration "B_2" "Same" [ key_method ];
      ]
  in
  check "login choices id tie reads locale symbols"
    (List.map (fun choice -> choice.Auth_login.value) tied
    = [ "B_2"; "b-1" ])

(* --- auth.rs resolve_integration: Rust to_lowercase --- *)

let () =
  let apfel = integration "apfel" "\xc3\x84pfel" [ key_method ] in
  check "resolve integration non-ascii name"
    (match Auth_login.resolve_integration [ apfel ] "\xc3\xa4pfel" with
     | Ok found -> found.id = "apfel"
     | Error _ -> false);
  (* word-final sigma: the name lowers to a final sigma, so
     only that spelling resolves *)
  let odos =
    integration "odos" "\xce\x9f\xce\x94\xce\x9f\xce\xa3" [ key_method ]
  in
  check "resolve integration final sigma"
    (match
       Auth_login.resolve_integration [ odos ]
         "\xce\xbf\xce\xb4\xce\xbf\xcf\x82"
     with
     | Ok found -> found.id = "odos"
     | Error _ -> false);
  check "resolve integration medial sigma does not resolve"
    (match
       Auth_login.resolve_integration [ odos ]
         "\xce\xbf\xce\xb4\xce\xbf\xcf\x83"
     with
     | Ok _ -> false
     | Error _ -> true);
  (* dotted capital I lowers to i plus a combining dot, not
     to a plain i *)
  let istanbul =
    integration "ist" "\xc4\xb0stanbul" [ key_method ]
  in
  check "resolve integration dotted capital i"
    (match
       Auth_login.resolve_integration [ istanbul ] "i\xcc\x87stanbul"
     with
     | Ok found -> found.id = "ist"
     | Error _ -> false);
  check "resolve integration plain i does not resolve dotted"
    (match Auth_login.resolve_integration [ istanbul ] "istanbul" with
     | Ok _ -> false
     | Error _ -> true)

(* --- auth.rs resolve_method / choose_credential labels --- *)

let () =
  let methods =
    [
      Auth_login.OAuth_method
        { id = "oauth"; label = "\xc3\x9cber Login"; form = None };
      Auth_login.Key_method
        { label = Some "\xc3\x84nderung"; form = None };
    ]
  in
  check "resolve method non-ascii label"
    (match Auth_login.resolve_method methods "\xc3\xbcber login" with
     | Ok method_ -> Auth_login.method_id method_ = "oauth"
     | Error _ -> false);
  check "resolve key method non-ascii label"
    (match Auth_login.resolve_method methods "\xc3\xa4nderung" with
     | Ok method_ -> Auth_login.method_id method_ = "key"
     | Error _ -> false);
  let account =
    integration
      ~connections:[ cred "cred_1" "\xc3\x84pfel" ]
      "apfel" "Apfel" [ key_method ]
  in
  check "choose credential non-ascii label"
    (Auth_login.choose_credential account "log out"
       (Some "\xc3\xa4pfel")
    = Ok "cred_1");
  (* two labels that fold together stay ambiguous *)
  let twins =
    integration
      ~connections:
        [ cred "cred_1" "\xc3\x84pfel"; cred "cred_2" "\xc3\xa4pfel" ]
      "apfel" "Apfel" [ key_method ]
  in
  check "choose credential folded labels ambiguous"
    (match
       Auth_login.choose_credential twins "log out" (Some "\xc3\x84PFEL")
     with
     | Error message ->
         message
         = "Credential label \"\xc3\x84PFEL\" is ambiguous. Use an ID: \
            cred_1, cred_2"
     | Ok _ -> false)

(* --- dialogs/variant.rs: duplicates stay, defaults drop --- *)

let () =
  let dialog =
    Tui_dialogs.variant_dialog ~current:"high"
      [ "default"; "low"; "low"; "default"; "high" ]
  in
  let values =
    List.map
      (fun (item : Tui_dialog.item) -> item.value)
      (Tui_dialog.visible_options dialog)
  in
  check "variant dialog rows" (values = [ "default"; "low"; "low"; "high" ]);
  check "variant dialog current row"
    (match Tui_dialog.selected_option dialog with
     | Some item -> item.value = "high"
     | None -> false)
