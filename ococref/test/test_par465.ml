(* par465: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: feature-plugins/sidebar/{context,limit,
   mcp,todo,footer}.tsx + routes/session/sidebar.tsx,
   feature-plugins/system/diff-viewer{,-file-tree,-file-menu,
   -image}.tsx + util/{diff,form,session,usage-limits,todo}.ts,
   component/patch-diff.tsx, routes/session/form.tsx +
   cli-rs ui/form.rs, mini/{form.shared,footer.width,splash,
   variant.shared,verbosity,session.shared,prompt.shared}.ts +
   cli-rs mini prompt/{history,parts,api}.rs rescanned).

   Gap fixed (mini prompt history):
   - promptSame (prompt.shared.ts) / RunPrompt::same
     (prompt/parts.rs) compare text plus the whole normalized
     part list; History::new drops only adjacent repeats of
     that. ococ's prompt_history_of_session keyed dedup on
     text + file uris only, so two adjacent prompts with the
     same text and uri but a different filename/mime/mention,
     or a different agent/skill part, collapsed into one
     history entry. The key is now the from_message-normalized
     parts: file uri from source.uri (type "uri") else uri
     else data:{mime};base64,{data}, with mime/name/
     description/mention; agents by name, skills by id, each
     with their mention (start/end/text, unsigned ints only).

   Still open: the history ring stores text only, so a
   recalled file/agent/skill part does not restore its chip;
   push_history on submit likewise compares text only. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par465: " ^ name)

let history messages =
  let session = Session.create "ses_par465" in
  List.iter (fun message -> ignore (Session.add_message session message)) messages;
  Mini.prompt_history_of_session session

let file fields = Message.Object fields
let str value = Message.String value

let mention start stop text =
  Message.Object
    [ ("start", Message.Int start); ("end", Message.Int stop); ("text", str text) ]

let () =
  (* identical adjacent prompts still collapse *)
  check "plain dupe"
    (history [ Message.user "hi"; Message.user "hi" ] = [ "hi" ]);
  let shot name =
    file [ ("uri", str "data:image/png;base64,AAAA"); ("name", str name) ]
  in
  check "same file dupe"
    (history
       [
         Message.user ~files:[ shot "a.png" ] "look";
         Message.user ~files:[ shot "a.png" ] "look";
       ]
     = [ "look" ]);
  (* same text + uri, different filename: distinct entries *)
  check "filename differs"
    (history
       [
         Message.user ~files:[ shot "a.png" ] "look";
         Message.user ~files:[ shot "b.png" ] "look";
       ]
     = [ "look"; "look" ]);
  (* same text + uri, different mime *)
  let typed mime =
    file [ ("uri", str "file:///tmp/x"); ("mime", str mime) ]
  in
  check "mime differs"
    (history
       [
         Message.user ~files:[ typed "image/png" ] "look";
         Message.user ~files:[ typed "image/jpeg" ] "look";
       ]
     = [ "look"; "look" ]);
  (* mention rides along; a malformed mention reads as none *)
  let mentioned m =
    file [ ("uri", str "file:///tmp/x"); ("mention", m) ]
  in
  check "mention differs"
    (history
       [
         Message.user ~files:[ mentioned (mention 0 9 "[Image 1]") ] "look";
         Message.user ~files:[ mentioned (mention 0 9 "[Image 2]") ] "look";
       ]
     = [ "look"; "look" ]);
  check "malformed mention is none"
    (history
       [
         Message.user ~files:[ mentioned (mention (-1) 9 "[Image 1]") ] "look";
         Message.user ~files:[ file [ ("uri", str "file:///tmp/x") ] ] "look";
       ]
     = [ "look" ]);
  (* uri derivation: source.uri wins over uri; mime+data build
     the data: uri, so the two spellings of one file dedupe *)
  let sourced =
    file
      [
        ("uri", str "file:///other");
        ( "source",
          Message.Object [ ("type", str "uri"); ("uri", str "file:///tmp/x") ] );
      ]
  in
  check "source uri wins"
    (history
       [
         Message.user ~files:[ sourced ] "look";
         Message.user ~files:[ file [ ("uri", str "file:///tmp/x") ] ] "look";
       ]
     = [ "look" ]);
  let inline =
    file [ ("mime", str "image/png"); ("data", str "AAAA") ]
  in
  check "data uri built"
    (history
       [
         Message.user ~files:[ inline ] "look";
         Message.user
           ~files:
             [
               file
                 [
                   ("uri", str "data:image/png;base64,AAAA");
                   ("mime", str "image/png");
                 ];
             ]
           "look";
       ]
     = [ "look" ]);
  (* agent / skill parts are part of the identity *)
  let agent name =
    Message.Object [ ("name", str name); ("mention", mention 0 5 "@plan") ]
  in
  check "agent differs"
    (history
       [
         Message.user ~agents:[ agent "plan" ] "@plan go";
         Message.user ~agents:[ agent "build" ] "@plan go";
       ]
     = [ "@plan go"; "@plan go" ]);
  check "agent dupe"
    (history
       [
         Message.user ~agents:[ agent "plan" ] "@plan go";
         Message.user ~agents:[ agent "plan" ] "@plan go";
       ]
     = [ "@plan go" ]);
  let skill id = Message.Object [ ("id", str id) ] in
  check "skill differs"
    (history
       [
         Message.user ~skills:[ skill "review" ] "go";
         Message.user ~skills:[ skill "test" ] "go";
       ]
     = [ "go"; "go" ]);
  (* non-adjacent repeats and the content filter stand *)
  check "non-adjacent kept"
    (history [ Message.user "hi"; Message.user "yo"; Message.user "hi" ]
     = [ "hi"; "yo"; "hi" ]);
  check "blank without file dropped, file-only kept"
    (history
       [
         Message.user "  ";
         Message.user ~files:[ shot "a.png" ] "";
         Message.user ~agents:[ agent "plan" ] " ";
       ]
     = [ "" ]);
  print_endline "par465 ok"
