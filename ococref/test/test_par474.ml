(* par474: composer/home scan vs opencode v2.6.6
   (prompt/restore.ts:37, prompt/mention.ts:83-104
   promptMentionsToCells): a sent prompt read back for the
   composer (undo/revert/fork) converts mention ranges that are
   web-composer string indexes (UTF-16 units) into the TUI's
   offsets when the range covers its text as string indexes but
   no occurrence of the text sits at that offset already. ococ's
   composer offsets are byte offsets, so the conversion target
   is the byte offset. A range already in composer offsets
   (slice mismatch), a stale range, and a mentionless part stay
   as written. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par474: " ^ name)

let mention_obj start stop text =
  Message.Object
    [
      ("start", Message.Int start);
      ("end", Message.Int stop);
      ("text", Message.String text);
    ]

let file_obj uri name start stop label =
  Message.Object
    [
      ("mime", Message.String "text/plain");
      ( "source",
        Message.Object
          [ ("type", Message.String "uri"); ("uri", Message.String uri) ] );
      ("name", Message.String name);
      ("mention", mention_obj start stop label);
    ]

let restored message =
  match Prompt_attach.restored_prompt_entry message with
  | Some entry -> entry
  | None -> failwith "par474: restored entry"

let () =
  (* Web index range after CJK: text UTF-16 indexes
     "\u{4f60}\u{597d} @src/a.ml" mention at 3..12; byte
     offsets 7..16. *)
  let entry =
    restored
      (Message.user
         ~files:[ file_obj "file:///proj/src/a.ml" "src/a.ml" 3 12 "@src/a.ml" ]
         "\u{4f60}\u{597d} @src/a.ml")
  in
  check "cjk file mention converted"
    (List.exists
       (fun (m : Tui_input.mention) ->
         m.kind = File && m.start = 7 && m.stop = 16)
       entry.mentions);
  (* Astral prefix: emoji is 2 UTF-16 units, 4 bytes; agent
     mention web range 3..5, byte range 5..7. *)
  let entry =
    restored
      (Message.user
         ~agents:
           [
             Message.Object
               [
                 ("name", Message.String "x");
                 ("mention", mention_obj 3 5 "@x");
               ];
           ]
         "\u{1f600} @x")
  in
  check "astral agent mention converted"
    (List.exists
       (fun (m : Tui_input.mention) ->
         m.kind = Agent && m.start = 5 && m.stop = 7)
       entry.mentions);
  (* Attachment chip label range converts too:
     "\u{4f60}\u{597d} [Image 1]" web 3..12, bytes 7..16. *)
  let entry =
    restored
      (Message.user
         ~files:
           [
             Message.Object
               [
                 ("mime", Message.String "image/png");
                 ( "source",
                   Message.Object [ ("type", Message.String "inline") ] );
                 ("data", Message.String "AAA");
                 ("mention", mention_obj 3 12 "[Image 1]");
               ];
           ]
         "\u{4f60}\u{597d} [Image 1]")
  in
  check "cjk image chip converted"
    (match entry.files with
     | [ chip ] -> chip.label = "[Image 1]" && chip.start = 7 && chip.stop = 16
     | _ -> false);
  (* Already a composer (byte) range: UTF-16 slice(7,16) of the
     12-unit text is "a.ml", not the mention text, so it stays. *)
  let entry =
    restored
      (Message.user
         ~files:[ file_obj "file:///proj/src/a.ml" "src/a.ml" 7 16 "@src/a.ml" ]
         "\u{4f60}\u{597d} @src/a.ml")
  in
  check "byte range kept"
    (List.exists
       (fun (m : Tui_input.mention) -> m.start = 7 && m.stop = 16)
       entry.mentions);
  (* ASCII prefix: web index and byte offset agree; the
     occurrence already sits at the offset, range unchanged. *)
  let entry =
    restored
      (Message.user
         ~files:[ file_obj "file:///proj/src/a.ml" "src/a.ml" 5 14 "@src/a.ml" ]
         "look @src/a.ml")
  in
  check "ascii range kept"
    (List.exists
       (fun (m : Tui_input.mention) -> m.start = 5 && m.stop = 14)
       entry.mentions);
  (* Second of two occurrences after CJK converts to the second
     occurrence, not the first: web range of the second "@x" in
     "\u{4f60} @x @x" is 5..7, byte range 7..9. *)
  let entry =
    restored
      (Message.user
         ~agents:
           [
             Message.Object
               [
                 ("name", Message.String "x");
                 ("mention", mention_obj 5 7 "@x");
               ];
           ]
         "\u{4f60} @x @x")
  in
  check "second occurrence converted"
    (List.exists
       (fun (m : Tui_input.mention) -> m.start = 7 && m.stop = 9)
       entry.mentions);
  (* Stale range covering other text stays as written. *)
  let entry =
    restored
      (Message.user
         ~agents:
           [
             Message.Object
               [
                 ("name", Message.String "x");
                 ("mention", mention_obj 0 2 "@x");
               ];
           ]
         "\u{4f60}\u{597d} @x")
  in
  check "stale range kept"
    (List.exists
       (fun (m : Tui_input.mention) -> m.start = 0 && m.stop = 2)
       entry.mentions);
  (* Mentionless skill stays mentionless. *)
  let entry =
    restored
      (Message.user
         ~skills:[ Message.Object [ ("id", Message.String "deploy") ] ]
         "\u{4f60}\u{597d}")
  in
  check "mentionless kept"
    (List.exists
       (fun (m : Tui_input.mention) ->
         m.kind = Skill && m.text = "" && m.start = 0 && m.stop = 0)
       entry.mentions);
  (* Negative start follows JS slice: slice(-2, 2) of "@x" is
     "@x", and no occurrence sits at offset -2, so the range
     converts to 0..2. *)
  let entry =
    restored
      (Message.user
         ~agents:
           [
             Message.Object
               [
                 ("name", Message.String "x");
                 ("mention", mention_obj (-2) 2 "@x");
               ];
           ]
         "@x")
  in
  check "negative start slice-converted"
    (List.exists
       (fun (m : Tui_input.mention) -> m.start = 0 && m.stop = 2)
       entry.mentions);
  print_endline "par474 ok"
