(* par276: dialogs/palette/pickers/question/permission scan vs
   opencode v2.6.6 (cli-rs tui dialogs/{model,free_models,variant,
   skill,stash,queued,pending_steer,fork,palette}.rs,
   ui/{palette,select,permission}.rs,
   routes/session/{permission,tools/question}.rs).

   Gaps fixed:
   - model picker: POPULAR_PROVIDERS order then localeCompare
     provider name, no free-first inside a provider, Favorites/
     Recent rows stay in their provider group (current marker
     once, on the first copy), Large size; search keys include
     model/provider id, provider/model slash queries, tier ->
     favorites-at-open -> recent -> list order, no duplicated
     Favorites/Recent copies in results. Free models picker
     lists free models only in server order (no preferred ids).
   - variant and pending-steer dialogs render no filter;
     skill dialog is locked while loading/failed (select.rs
     locked: no move/submit/filter).
   - stash preview truncates by characters and trims Unicode
     whitespace; queued footer keys follow the keybinds.
   - palette search footer joins only non-empty group/shortcut.
   - permission wildcard directory: a drive root needs a letter.
   - model detail tokens read "1M", not "1.0M". *)

open Ocaml_opencode_lib

let check name cond =
  if not cond then failwith ("test_par276: " ^ name)

let entry ~provider_id ~provider_name id name ?(favorite = false)
    ?recent_rank ?favorite_rank ?(free = false) () :
    Tui_dialog.model_entry =
  {
    provider_id;
    provider_name;
    model_id = id;
    name;
    favorite;
    free;
    detail_text = None;
    recent_rank;
    favorite_rank; family = None; variants = []; facts_text = ""; deprecated = false;
  }

let rows dialog =
  Tui_dialog.visible_options dialog
  |> List.map (fun (item : Tui_dialog.item) ->
         (Option.value item.category ~default:"", item.value))

let values dialog = List.map snd (rows dialog)

let () =
  (* --- model list order + duplicated favorites/recents --- *)
  let models =
    [
      entry ~provider_id:"vercel" ~provider_name:"Vercel" "v1" "V One" ();
      entry ~provider_id:"anthropic" ~provider_name:"Anthropic" "a1"
        "A One" ~favorite:true ~favorite_rank:0 ();
      entry ~provider_id:"openai" ~provider_name:"OpenAI" "o1" "O One"
        ~recent_rank:0 ();
      entry ~provider_id:"google" ~provider_name:"Google" "g1" "G One" ();
      entry ~provider_id:"opencode" ~provider_name:"OpenCode" "free-1"
        "Free One" ~free:true ();
      entry ~provider_id:"opencode" ~provider_name:"OpenCode" "paid-1"
        "Paid One" ();
      entry ~provider_id:"zeta" ~provider_name:"Zeta" "z1" "Z One" ();
      entry ~provider_id:"alpha" ~provider_name:"alpha" "al1" "Al One" ();
    ]
  in
  let dialog =
    Tui_dialog.model_dialog ~connected:true ~current:"anthropic/a1" models
  in
  check "model dialog large" (dialog.size = Tui_dialog.Large);
  check "model rows"
    (rows dialog
    = [
        ("Favorites", "anthropic/a1");
        ("Recent", "openai/o1");
        ("OpenCode", "opencode/paid-1");
        ("OpenAI", "openai/o1");
        ("Anthropic", "anthropic/a1");
        ("Google", "google/g1");
        ("Vercel", "vercel/v1");
        ("alpha", "alpha/al1");
        ("Zeta", "zeta/z1");
        ("Free", "opencode/free-1");
      ]);
  (* current marker once: first copy only *)
  let lines =
    Tui_dialog.render_lines ~color:false ~width:120 ~height:40 dialog
    |> String.concat "\n"
  in
  let count needle =
    let rec go index acc =
      if index + String.length needle > String.length lines then acc
      else if String.sub lines index (String.length needle) = needle then
        go (index + String.length needle) (acc + 1)
      else go (index + 1) acc
    in
    go 0 0
  in
  check "current marker once" (count "▪" = 1);
  (* --- model search: id, slash, tier, dedupe --- *)
  let dialog = { dialog with Tui_dialog.filter = "a1" } in
  check "search by model id once" (values dialog = [ "anthropic/a1"; "opencode/paid-1"; "alpha/al1" ]);
  let dialog =
    Tui_dialog.model_dialog ~connected:true models
  in
  let dialog = { dialog with Tui_dialog.filter = "openai/o1" } in
  check "search provider/model" (values dialog = [ "openai/o1" ]);
  let dialog =
    Tui_dialog.model_dialog ~connected:true models
  in
  let dialog = { dialog with Tui_dialog.filter = "opencode/" } in
  check "search provider slash empty model"
    (values dialog = [ "opencode/free-1"; "opencode/paid-1" ]);
  let dialog =
    Tui_dialog.model_dialog ~connected:true models
  in
  let dialog = { dialog with Tui_dialog.filter = "/paid" } in
  check "search empty provider" (values dialog = [ "opencode/paid-1" ]);
  (* tier: provider named beats title match *)
  let models =
    [
      entry ~provider_id:"anthropic" ~provider_name:"Anthropic" "x"
        "Openai Clone" ();
      entry ~provider_id:"openai" ~provider_name:"OpenAI" "y" "Zebra" ();
    ]
  in
  let dialog = Tui_dialog.model_dialog ~connected:true models in
  let dialog = { dialog with Tui_dialog.filter = "openai" } in
  check "search tier provider first"
    (values dialog = [ "openai/y"; "anthropic/x" ]);
  (* --- free models: free only, server order --- *)
  let models =
    [
      entry ~provider_id:"opencode" ~provider_name:"OpenCode"
        "big-pickle" "Big Pickle" ~free:true ();
      entry ~provider_id:"opencode" ~provider_name:"OpenCode" "paid"
        "Paid" ();
      entry ~provider_id:"opencode" ~provider_name:"OpenCode" "aaa-free"
        "Aaa Free" ~free:true ();
    ]
  in
  let dialog = Tui_dialog.model_dialog ~connected:false models in
  check "free dialog free only server order"
    (values dialog = [ "opencode/big-pickle"; "opencode/aaa-free" ]);
  (* --- variant / skill locked --- *)
  let dialog =
    Tui_dialogs.variant_dialog ~new_designs:false [ "low"; "high" ]
  in
  check "variant no filter" (not dialog.render_filter);
  let dialog = Tui_dialogs.skill_dialog Tui_dialogs.Loading in
  check "skill loading locked" dialog.locked;
  let _dialog, action = Tui_dialog.step dialog Tui_dialog.Enter in
  check "locked enter inert" (action = Tui_dialog.Continue);
  let dialog = Tui_dialogs.skill_dialog (Tui_dialogs.Failed "boom") in
  check "skill failed locked" dialog.locked;
  let dialog = Tui_dialogs.skill_dialog (Tui_dialogs.Loaded []) in
  check "skill loaded unlocked" (not dialog.locked);
  (* locked select: no move, no filter *)
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search" ~locked:true
      (List.map
         (fun value -> Tui_dialog.make_item ~value ~title:value ())
         [ "a"; "b" ])
  in
  let dialog, _ = Tui_dialog.step dialog Tui_dialog.Down in
  check "locked no move" (dialog.selected = 0);
  let dialog, _ = Tui_dialog.step dialog (Tui_dialog.Char "b") in
  check "locked no filter" (dialog.filter = "");
  (* --- stash preview: characters, unicode trim --- *)
  let cjk = String.concat "" (List.init 30 (fun _ -> "界")) in
  check "stash preview cjk chars" (Tui_screens.stash_preview cjk = cjk);
  check "stash preview truncates 50 chars"
    (Tui_screens.stash_preview (String.make 60 'a')
    = String.make 49 'a' ^ "…");
  check "stash preview unicode trim"
    (Tui_screens.stash_preview "\xc2\xa0\xe3\x80\x80hello\xc2\xa0"
    = "hello");
  (* --- palette search footer --- *)
  let command =
    Tui_dialog.make_command ~id:"x.y" ~title:"X" ~group:""
      ~shortcut:"ctrl+x" ()
  in
  let dialog = Tui_dialog.command_palette ~commands:[ command ] () in
  (match dialog.options with
   | [ item ] ->
       check "palette search footer no leading separator"
         (item.search_footer = Some "ctrl+x")
   | _ -> check "palette one option" false);
  (* --- permission wildcard directory --- *)
  check "wildcard drive root"
    (Tui_util.wildcard_directory "C:\\*" = "C:\\");
  check "wildcard non-letter drive"
    (Tui_util.wildcard_directory "1:\\*" = "1:");
  check "wildcard root slash" (Tui_util.wildcard_directory "/*" = "/");
  (* --- model detail tokens --- *)
  let model =
    {
      (Models_catalog.empty_model "p" "m") with
      Models_catalog.limit_context = 1_000_000;
      capabilities =
        {
          (Models_catalog.empty_model "p" "m").capabilities with
          input = [ "text"; "pdf" ];
        };
    }
  in
  check "model detail 1M"
    (Tui_wiring.model_detail model = Some "Text, PDF · 1M");
  (* --- permission waiting count --- *)
  let session = Session.create_new ~title:"Root" () in
  let tui = Tui.create ~color_enabled:false session in
  let live =
    Tui_live.request_permission (Tui_live.create tui)
      (Permission.make_request ~session_id:(Session.id session)
         ~action:"shell" ~resources:[ "ls" ]
         ~tool_input:(Message.Object [ ("command", Message.String "ls") ])
         ())
  in
  let lines =
    Tui_live.permission_lines ~color:false ~waiting:3 ~width:80 live
    |> String.concat "\n"
  in
  check "permission 1 of 3"
    (let needle = "1 of 3" in
     let rec go i =
       i + String.length needle <= String.length lines
       && (String.sub lines i (String.length needle) = needle || go (i + 1))
     in
     go 0);
  let lines =
    Tui_live.permission_lines ~color:false ~waiting:1 ~width:80 live
    |> String.concat "\n"
  in
  check "permission no count when alone"
    (not
       (let needle = "1 of" in
        let rec go i =
          i + String.length needle <= String.length lines
          && (String.sub lines i (String.length needle) = needle
              || go (i + 1))
        in
        go 0));
  print_endline "test_par276 ok"
