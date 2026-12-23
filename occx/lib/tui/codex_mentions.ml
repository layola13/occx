(* Composer popups: slash command, @ file mention, $ skill
   mention, ! shell mode detection.
   Upstream: codex-rs/tui/src/bottom_pane/command_popup.rs,
   file_search_popup.rs, skill_popup.rs, mentions_v2/,
   slash_commands.rs, chat_composer.rs popup triggers,
   mention_codec.rs, file_search.rs.
   ococ reuse: lib/tui_slash.ml + lib/completions.ml are the
   opencode completion surface (names/semantics differ);
   fuzzy ranking reuses Codex_picker.fuzzy_score. New here
   because codex trigger rules (slash only at col 0, @/$
   after whitespace) differ from opencode.
   STUB: async file search (codex-file-search crate),
   connector/plugin mention sources — file_search.rs,
   app/connector_mentions.rs. *)

type popup_kind = Slash_popup | File_popup | Skill_popup

type trigger = {
  kind : popup_kind;
  query : string; (* text after trigger char, up to cursor *)
  start : int; (* byte offset of trigger char *)
}

(* Trigger rules: '/' only as first char of the whole input
   (command popup); '@'/'$' at start or after whitespace,
   query has no whitespace. Cursor is a byte offset. *)
let detect ~text ~cursor =
  let cursor = max 0 (min cursor (String.length text)) in
  let before = String.sub text 0 cursor in
  if String.length before > 0 && before.[0] = '/' then
    let query = String.sub before 1 (String.length before - 1) in
    if String.contains query ' ' || String.contains query '\n' then None
    else Some { kind = Slash_popup; query; start = 0 }
  else
    (* scan back to last whitespace *)
    let rec back i =
      if i <= 0 then 0
      else
        match before.[i - 1] with
        | ' ' | '\n' | '\t' -> i
        | _ -> back (i - 1)
    in
    let start = back (String.length before) in
    if start < String.length before then
      match before.[start] with
      | '@' ->
          Some
            { kind = File_popup;
              query =
                String.sub before (start + 1)
                  (String.length before - start - 1);
              start }
      | '$' ->
          Some
            { kind = Skill_popup;
              query =
                String.sub before (start + 1)
                  (String.length before - start - 1);
              start }
      | _ -> None
    else None

let is_shell_mode text =
  String.length text > 0 && text.[0] = '!'

(* Slash popup entries: built-in commands filtered/ranked by
   query (fuzzy), presentation order preserved on ties. *)
let slash_entries ?debug query =
  Codex_slash.built_in ?debug ()
  |> List.filter_map (fun (c : Codex_slash.command) ->
         match Codex_picker.fuzzy_score query c.command with
         | Some s -> Some (s, c)
         | None -> None)
  |> List.sort (fun (a, _) (b, _) -> compare b a)
  |> List.map snd

let slash_picker_items ?debug query =
  slash_entries ?debug query
  |> List.map (fun (c : Codex_slash.command) ->
         Codex_picker.item ~description:c.description
           ("/" ^ c.command))

(* File popup entries from a candidate path list (search
   itself is the file-search crate, STUB above). *)
let file_entries query paths =
  paths
  |> List.filter_map (fun p ->
         match Codex_picker.fuzzy_score query p with
         | Some s -> Some (s, p)
         | None -> None)
  |> List.sort (fun (a, _) (b, _) -> compare b a)
  |> List.map snd

(* Accepting a popup entry replaces [start, cursor) with the
   completion plus a trailing space (file/skill mentions);
   slash completion leaves "/name " ready for args when the
   command supports inline args, else "/name". *)
let apply_completion ~text ~cursor trigger completion =
  let before = String.sub text 0 trigger.start in
  let after =
    String.sub text cursor (String.length text - cursor)
  in
  let inserted =
    match trigger.kind with
    | Slash_popup -> "/" ^ completion ^ " "
    | File_popup -> "@" ^ completion ^ " "
    | Skill_popup -> "$" ^ completion ^ " "
  in
  (before ^ inserted ^ after, trigger.start + String.length inserted)

(* mention_codec: file mentions encode as [@path] in the
   submitted text upstream when path needs quoting. *)
let encode_file_mention path =
  if String.contains path ' ' then "[@" ^ path ^ "]" else "@" ^ path
