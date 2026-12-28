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
   Depth pass: local file search core (walk + ignore
   rules + fuzzy rank). Remaining: async search daemon
   wiring, connector/plugin mention sources —
   file_search.rs, app/connector_mentions.rs. *)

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
  (* @/$ mention trigger inside the current token wins over
     the slash popup (oracle frame: "/ @" opens Mentions;
     "/model @x" likewise). The trigger char must not be
     preceded by a word char (email-like text). *)
  let rec back i =
    if i <= 0 then 0
    else
      match before.[i - 1] with
      | ' ' | '\n' | '\t' -> i
      | _ -> back (i - 1)
  in
  let token_start = back (String.length before) in
  let mention =
    let rec scan i =
      if i < token_start then None
      else
        match before.[i] with
        | ('@' | '$') as c
          when i = token_start
               || not
                    ((before.[i - 1] >= 'a' && before.[i - 1] <= 'z')
                     || (before.[i - 1] >= 'A' && before.[i - 1] <= 'Z')
                     || (before.[i - 1] >= '0' && before.[i - 1] <= '9')
                     || before.[i - 1] = '_') ->
            Some
              { kind =
                  (if c = '@' then File_popup else Skill_popup);
                query =
                  String.sub before (i + 1)
                    (String.length before - i - 1);
                start = i }
        | _ -> scan (i - 1)
    in
    scan (String.length before - 1)
  in
  match mention with
  | Some _ as m -> m
  | None ->
      if String.length before > 0 && before.[0] = '/' then
        let query = String.sub before 1 (String.length before - 1) in
        if String.contains query ' ' || String.contains query '\n'
        then None
        else Some { kind = Slash_popup; query; start = 0 }
      else None

let is_shell_mode text =
  String.length text > 0 && text.[0] = '!'

(* Slash popup entries: built-in commands filtered/ranked by
   query (fuzzy), presentation order preserved on ties. *)
let slash_entries ?debug query =
  (* upstream match_command_name: exact, else prefix, else
     no match (no fuzzy); enum order within each class, so
     "/mo" shows only /model (oracle frame) *)
  let q = String.lowercase_ascii query in
  let rank (c : Codex_slash.command) =
    let name = String.lowercase_ascii c.command in
    if name = q then Some 0
    else if
      String.length name >= String.length q
      && String.sub name 0 (String.length q) = q
    then Some 1
    else None
  in
  Codex_slash.built_in ?debug ()
  |> List.filter (fun (c : Codex_slash.command) ->
         (* alias commands quit/btw hidden in the empty
            filter, shown for a prefix (command_popup.rs
            ALIAS_COMMANDS) *)
         q <> "" || not (List.mem c.command [ "quit"; "btw" ]))
  |> List.mapi (fun i c -> (i, c))
  |> List.filter_map (fun (i, c) ->
         match rank c with Some r -> Some (r, i, c) | None -> None)
  |> List.sort (fun (a, i, _) (b, j, _) ->
         if a <> b then compare a b else compare i j)
  |> List.map (fun (_, _, c) -> c)

(* Oracle no-matches popup: shown when the query has no
   visible prefix match but is a subsequence of a catalog
   command ("/x", "/upd", "/update") and is not itself an
   exact catalog command ("/usage" closes the popup);
   "/xy" shows nothing. PTY tui8 slash probes. *)
let slash_no_matches query =
  let q = String.lowercase_ascii query in
  let subsequence needle hay =
    let rec go i j =
      if i >= String.length needle then true
      else if j >= String.length hay then false
      else if needle.[i] = hay.[j] then go (i + 1) (j + 1)
      else go i (j + 1)
    in
    go 0 0
  in
  let commands = Codex_slash.built_in () in
  (not
     (List.exists
        (fun (c : Codex_slash.command) -> c.command = q)
        commands))
  && List.exists
       (fun (c : Codex_slash.command) ->
         subsequence q c.command)
       commands

let slash_picker_items ?debug query =
  slash_entries ?debug query
  |> List.map (fun (c : Codex_slash.command) ->
         Codex_picker.item ~description:c.description
           ("/" ^ c.command))

(* File popup entries from a candidate path list (search
   itself is collect_files/search_files below). *)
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

(* --- local file search (codex-file-search surface):
   recursive walk with ignore rules (.git, target,
   node_modules, hidden dirs), fuzzy-ranked, capped.
   Async daemon wiring stays with the app layer; this is
   the synchronous core it calls. --- *)
let ignored_dirs =
  [ ".git"; "target"; "node_modules"; "_build"; ".hg"; ".svn";
    "__pycache__"; ".venv" ]

let collect_files ?(max_files = 5000) root =
  let acc = ref [] in
  let count = ref 0 in
  let rec walk dir rel depth =
    if depth <= 12 && !count < max_files then
      match Sys.readdir dir with
      | exception _ -> ()
      | names ->
          Array.sort compare names;
          Array.iter
            (fun name ->
              if !count < max_files then
                let path = Filename.concat dir name in
                let rel = if rel = "" then name else rel ^ "/" ^ name in
                match (try Sys.is_directory path with _ -> false) with
                | true ->
                    if
                      (not (List.mem name ignored_dirs))
                      && not (String.length name > 0 && name.[0] = '.')
                    then walk path rel (depth + 1)
                | false ->
                    incr count;
                    acc := rel :: !acc)
            names
  in
  walk root "" 0;
  List.rev !acc

let search_files ?max_files ~root query =
  collect_files ?max_files root |> file_entries query
  |> fun ranked ->
  let rec take n = function
    | [] -> []
    | _ when n <= 0 -> []
    | x :: rest -> x :: take (n - 1) rest
  in
  take 50 ranked
