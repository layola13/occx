(* par517: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only, never compiled or run:
   tui/src/mini/stream-v2.image.ts + prompt/attachment.ts
   deduplicateVisibleImages, mini/variant.shared.ts
   formatModelLabel, mini/footer.width.ts identity,
   mini/footer.view.tsx footerStatus, util/form.ts,
   feature-plugins/system/diff-viewer-file-tree-utils.ts).

   Gaps fixed:
   - mini user image replay deduped on mime+name+mention+payload
     whenever a mention was present; the original identity is
     [mime, name ?? null, description ?? null, mention.text] +
     payload and only applies when mention.text is truthy, so a
     differing description or an empty mention text keeps both
     copies. The mediatype also runs to the first ',' as well as
     ';' ("data:image/gif,.." is gif, not the png fallback).
   - an empty variant is falsy in all three mini renders
     (formatModelLabel "model · provider", statusline identity
     "[variant]", footerStatus "model variant"); Some "" -- which
     resolveVariant passes through from a CLI/saved "" -- printed
     a dangling separator/brackets/trailing space.

   Pinned, already matching: form label/placeholder nullish
   (empty string kept), resolveVariant empty passthrough, diff
   file tree empty-segment/duplicate handling. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par517: " ^ name)

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  go 0

(* --- stream-v2.image.ts userImageCommits dedup identity --- *)

let image_file ?name ?description ?mention uri =
  Message.Object
    ([ ("uri", Message.String uri) ]
    @ (match name with
       | Some name -> [ ("name", Message.String name) ]
       | None -> [])
    @ (match description with
       | Some description -> [ ("description", Message.String description) ]
       | None -> [])
    @
    match mention with
    | Some text ->
        [
          ( "mention",
            Message.Object
              [
                ("start", Message.Int 0);
                ("end", Message.Int (String.length text));
                ("text", Message.String text);
              ] );
        ]
    | None -> [])

let replay_texts id files =
  let session = Session.create id in
  ignore
    (Session.add_message session (Message.user ~files "look"));
  Mini.replay_entries Mini.default_options session
  |> List.map (fun entry -> entry.Mini.text)

let () =
  let uri = "data:image/png;base64,AAAA" in
  let base = image_file ~name:"shot.png" ~mention:"[Image 1]" uri in
  check "identical images dedupe"
    (replay_texts "ses_par517_dup" [ base; base ] = [ "look"; "shot.png" ]);
  check "differing description keeps both"
    (replay_texts "ses_par517_desc"
       [
         image_file ~name:"shot.png" ~description:"one"
           ~mention:"[Image 1]" uri;
         image_file ~name:"shot.png" ~description:"two"
           ~mention:"[Image 1]" uri;
       ]
     = [ "look"; "shot.png"; "shot.png" ]);
  check "description vs absent keeps both"
    (replay_texts "ses_par517_desc2"
       [
         image_file ~name:"shot.png" ~description:"one"
           ~mention:"[Image 1]" uri;
         base;
       ]
     = [ "look"; "shot.png"; "shot.png" ]);
  check "empty mention text never dedupes"
    (replay_texts "ses_par517_empty_mention"
       [
         image_file ~name:"shot.png" ~mention:"" uri;
         image_file ~name:"shot.png" ~mention:"" uri;
       ]
     = [ "look"; "shot.png"; "shot.png" ]);
  check "no mention never dedupes"
    (replay_texts "ses_par517_no_mention"
       [ image_file ~name:"shot.png" uri; image_file ~name:"shot.png" uri ]
     = [ "look"; "shot.png"; "shot.png" ]);
  (* mediatype to the first ',' or ';': a comma-form gif and a
     semicolon-form gif are the same mime and dedupe on payload
     only when the payload also matches -- here payloads differ
     in form, so both stay; a png with the gif payload text is a
     different identity from the gif *)
  check "comma mediatype is gif not png fallback"
    (replay_texts "ses_par517_mime"
       [
         image_file ~name:"a.gif" ~mention:"[Image 1]"
           "data:image/gif,AAAA";
         image_file ~name:"a.gif" ~mention:"[Image 1]"
           "data:image/png,AAAA";
       ]
     = [ "look"; "a.gif"; "a.gif" ]);
  check "same comma-form image dedupes"
    (replay_texts "ses_par517_mime2"
       [
         image_file ~name:"a.gif" ~mention:"[Image 1]"
           "data:image/gif,AAAA";
         image_file ~name:"a.gif" ~mention:"[Image 1]"
           "data:image/gif,AAAA";
       ]
     = [ "look"; "a.gif" ])

(* --- empty variant is falsy in the mini renders --- *)

let () =
  let model_ref =
    Model_ref.make ~provider_id:"openai" ~model_id:"gpt-5" ()
  in
  check "format label empty variant"
    (Mini_service.format_model_label ~providers:[] model_ref (Some "")
     = "gpt-5 \xc2\xb7 openai");
  check "format label named variant"
    (Mini_service.format_model_label ~providers:[] model_ref (Some "high")
     = "gpt-5 \xc2\xb7 openai \xc2\xb7 high");
  check "resolve variant empty passthrough"
    (Mini_service.resolve_variant ~input:(Some "") ~session:None
       ~saved:None ~variants:[] = Some "");
  let policy variant =
    Mini.statusline_text ~mono:false
      (Mini.footer_statusline_policy ~width:80 ~mono:false
         ~model:("Big Pickle", variant) ())
  in
  check "statusline empty variant" (policy (Some "") = "Big Pickle");
  check "statusline named variant"
    (policy (Some "high") = "Big Pickle [high]");
  let session = Session.create "ses_par517_footer" in
  let state = Mini_live.create session in
  let with_variant variant =
    {
      state with
      Mini_live.mini =
        { state.Mini_live.mini with Mini.model = "gpt-5"; variant };
    }
  in
  check "footer status empty variant"
    (not (contains (Mini_live.footer_status (with_variant (Some ""))) "gpt-5 "));
  check "footer status named variant"
    (contains (Mini_live.footer_status (with_variant (Some "high")))
       "gpt-5 high")

(* --- pinned: form nullish label/placeholder --- *)

let () =
  let field =
    Mini_service.form_field ~key:"k" ~title:"" ~placeholder:""
      Mini_service.F_string
  in
  check "form label empty title kept" (Mini_service.form_label field = "");
  check "form placeholder empty kept"
    (Mini_service.form_placeholder (Some field) = "");
  let field = Mini_service.form_field ~key:"k" Mini_service.F_string in
  check "form label key fallback" (Mini_service.form_label field = "k");
  check "form placeholder default"
    (Mini_service.form_placeholder (Some field) = "Type your answer");
  check "form placeholder number"
    (Mini_service.form_placeholder
       (Some (Mini_service.form_field ~key:"n" Mini_service.F_number))
     = "Enter a number")

(* --- pinned: diff file tree segments/duplicates --- *)

let () =
  let file path : Tui_feature.diff_file =
    { file = path; patch = ""; additions = 0; deletions = 0; status = "modified" }
  in
  let names rows =
    List.map (fun row -> row.Tui_feature.row_name) rows
  in
  let tree =
    Tui_feature.build_file_tree
      [ file "/a//b.txt"; file "a/b.txt"; file ""; file "/" ]
  in
  check "tree empty segments and duplicates"
    (names (Tui_feature.flatten_file_tree tree) = [ "a"; "b.txt"; "b.txt" ]);
  check "tree ordered indexes keep duplicates"
    (Tui_feature.ordered_patch_file_indexes
       (Tui_feature.flatten_file_tree tree)
     = [ 0; 1 ])
