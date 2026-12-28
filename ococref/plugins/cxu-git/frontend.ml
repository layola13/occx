(* cxu-git frontend renderer: the Git panel. Tabs mirror
   cxu's GitReviewPanel: Changes (STAGED CHANGES / CHANGES,
   branch chip with ahead/behind, Stage all / Unstage all /
   Fetch / Pull / Push, commit message + Amend), History,
   Branches, Stash; diff pane under Changes/History.
   Keys: tab/shift+tab switch tab, wheel scrolls, ctrl+t
   toggles the modal panel keyboard (1-4 tabs, j/k select,
   enter diff/show/checkout/apply, a stage, u unstage,
   A stage-all, U unstage-all, f fetch, p pull, P push,
   s stash-push, o stash-pop, r refresh, esc back,
   d discard/delete-branch/drop-stash with the panel's
   confirm step as a second d press),
   /opencode back. Plain keys are never claimed outside
   modal, so the composer stays live underneath; commit
   message / new branch / stash message go through
   /cxu-git-commit, /cxu-git-branch-create,
   /cxu-git-stash-push slash commands. *)
open Plugin_sdk
module G = Cxu_git_common

let muted = "138;138;138"
let base = "230;230;230"
let accent = "120;200;255"
let err = "240;100;100"
let added = "120;220;140"
let removed = "240;120;120"

type tab = Changes | History | Branches | Stash

let tabs = [ Changes; History; Branches; Stash ]

let tab_name = function
  | Changes -> "Changes"
  | History -> "History"
  | Branches -> "Branches"
  | Stash -> "Stash"

let tab = ref Changes
let selected = ref 0
let scroll = ref 0
let modal = ref false
let detail : string list option ref = ref None
let notice_text = ref ""

(* cxu window.confirm equivalent for the destructive panel
   actions (discard / delete branch / drop stash): first d
   arms it and shows the panel's confirm text, second d on
   the same row runs it; any other key disarms. *)
let pending_confirm : string option ref = ref None

(* selection rows per tab: (label, action payload) *)
type row = { label : string; section : string; key : string }

let rows () : row list =
  let dir = G.cwd () in
  match !tab with
  | Changes ->
      let status = G.read_status dir in
      let staged =
        List.filter (fun e -> e.G.staged) status.G.entries
      in
      let changed =
        List.filter (fun e -> e.G.unstaged) status.G.entries
      in
      List.map
        (fun e ->
          {
            label = G.entry_line "staged" e;
            section = "staged";
            key = e.G.path;
          })
        staged
      @ List.map
          (fun e ->
            {
              label = G.entry_line "changes" e;
              section = "changes";
              key = e.G.path;
            })
          changed
  | History -> (
      match G.read_history dir 80 with
      | Ok commits ->
          List.map2
            (fun commit label ->
              { label; section = "commit"; key = commit.G.sha })
            commits (G.history_lines commits)
      | Error message ->
          [ { label = message; section = "error"; key = "" } ])
  | Branches -> (
      match G.read_branches dir with
      | Ok (_, branches) ->
          List.map
            (fun branch ->
              {
                label =
                  Printf.sprintf "%s%s%s  %s"
                    (if branch.G.current then "● " else "  ")
                    branch.G.name
                    (if branch.G.remote then " (remote)" else "")
                    branch.G.short_sha;
                section =
                  (if branch.G.remote then "remote" else "branch");
                key = branch.G.name;
              })
            branches
      | Error message ->
          [ { label = message; section = "error"; key = "" } ])
  | Stash -> (
      match G.read_stash dir with
      | Ok entries ->
          List.map
            (fun entry ->
              {
                label =
                  Printf.sprintf "%s: %s  (%s)" entry.G.ref_
                    (if entry.G.subject = "" then "(no message)"
                     else entry.G.subject)
                    (G.format_time entry.G.timestamp);
                section = "stash";
                key = string_of_int entry.G.index;
              })
            entries
      | Error message ->
          [ { label = message; section = "error"; key = "" } ])

let header_lines () =
  let status = G.read_status (G.cwd ()) in
  if not status.G.is_repository then
    [ "The selected workspace is not a Git repository." ]
  else
    [
      Printf.sprintf "Git · %s%s" (G.branch_label status)
        (if status.G.upstream <> "" then
           "  (" ^ status.G.upstream ^ ")"
         else "");
    ]

(* selected row marker (cxu action.selected row): clamp the
   selection to the row count so j/k can never run off the
   end, and mark the selected label. *)
let marked_labels rows =
  let count = List.length rows in
  if count = 0 then selected := 0
  else selected := max 0 (min (count - 1) !selected);
  List.mapi
    (fun i row ->
      (if i = !selected then "› " else "  ") ^ row.label)
    rows

let body_lines () =
  match !detail with
  | Some lines -> lines
  | None -> (
      let rows = rows () in
      match !tab with
      | Changes ->
          let status = G.read_status (G.cwd ()) in
          let staged_count =
            List.length
              (List.filter (fun e -> e.G.staged) status.G.entries)
          in
          let changed_count = List.length rows - staged_count in
          let labels = marked_labels rows in
          let staged_labels, changed_labels =
            let rec split count acc = function
              | [] -> (List.rev acc, [])
              | rest when count = 0 -> (List.rev acc, rest)
              | head :: tail -> split (count - 1) (head :: acc) tail
            in
            split staged_count [] labels
          in
          [ Printf.sprintf "STAGED CHANGES (%d)" staged_count ]
          @ staged_labels
          @ [ Printf.sprintf "CHANGES (%d)" changed_count ]
          @ changed_labels
          @ (if rows = [] then [ "No working tree changes." ]
             else [])
          @ [
              "";
              "Stage all · Unstage all · Fetch · Pull · Push";
              "Commit: /cxu-git-commit <message> [--amend]";
            ]
      | History ->
          if rows = [] then [ "No commits found." ]
          else marked_labels rows
      | Branches ->
          [ "New branch: /cxu-git-branch-create <name> · d delete" ]
          @ (if rows = []
             then
               [
                 "No branches found. The workspace may not be a \
                  Git repository.";
               ]
             else marked_labels rows)
      | Stash ->
          [ "Stash: s push · enter apply · o pop · d drop" ]
          @ (if rows = [] then [ "No stash entries." ]
             else marked_labels rows))

let entry_lines ~width (kind, text) =
  let text = String.trim text in
  if text = "" then []
  else
    let fg =
      if kind = "error" then err
      else if kind = "user" then base
      else muted
    in
    let body = if kind = "user" then "› " ^ text else text in
    String.split_on_char '\n' body
    |> List.concat_map (fun line ->
           if line = "" then [ "" ]
           else
             fe_wrap width line
             |> List.map (fun l -> fe_pad width (fe_style ~fg l)))

let diff_fg line =
  if String.length line > 0 && line.[0] = '+' then added
  else if String.length line > 0 && line.[0] = '-' then removed
  else base

let render json =
  let directory = fe_string "directory" json in
  if directory <> "" then G.cwd_override := Some directory;
  let width = max 20 (fe_int "width" json) in
  let height = max 10 (fe_int "height" json) in
  let settled =
    List.concat_map (entry_lines ~width) (fe_entries "settled" json)
  in
  let names =
    List.mapi
      (fun i name ->
        let label = Printf.sprintf "%d %s" (i + 1) (tab_name name) in
        if name = !tab && !detail = None then "[" ^ label ^ "]"
        else " " ^ label ^ " ")
      tabs
    |> String.concat " "
  in
  let header =
    List.map
      (fun line ->
        fe_pad width (fe_style ~fg:accent ~bold:true line))
      (header_lines ())
    @ [ fe_pad width (fe_style ~fg:base names) ]
  in
  let body = body_lines () in
  let budget = max 3 (height - 8) in
  let max_scroll = max 0 (List.length body - budget) in
  scroll := max 0 (min max_scroll !scroll);
  let visible =
    body
    |> List.filteri (fun i _ -> i >= !scroll && i < !scroll + budget)
    |> List.map (fun line ->
           fe_pad width
             (fe_style ~fg:(diff_fg line) (fe_truncate width line)))
  in
  let live = header @ visible in
  let input = fe_string "input" json in
  let cursor = fe_int "cursor" json in
  let input_line, cursor_col =
    if input = "" then
      ( fe_pad width
          ("> "
          ^ fe_style ~fg:muted
              "Ask anything, /cxu-git-commit …, /opencode back…"),
        2 )
    else
      ( fe_pad width ("> " ^ fe_truncate (width - 2) input),
        2 + min cursor (width - 3) )
  in
  let notice =
    let from_host = fe_string "notice" json in
    if from_host <> "" then from_host else !notice_text
  in
  let model =
    let provider = fe_string "provider" json in
    let model = fe_string "model" json in
    if provider = "" then model else provider ^ "/" ^ model
  in
  let hint =
    if !modal then
      if !detail <> None then "esc back · ctrl+t release keys"
      else
        match !tab with
        | Changes ->
            "1-4 tabs · j/k select · enter diff · a stage · u \
             unstage · d discard · A/U all · f fetch · p pull · \
             P push · r refresh"
        | History -> "1-4 tabs · j/k select · enter show · r refresh"
        | Branches ->
            "1-4 tabs · j/k select · enter checkout · d delete \
             · r refresh"
        | Stash ->
            "1-4 tabs · j/k select · enter apply · o pop · s push \
             · d drop · r refresh"
    else "tab switch tab · ctrl+t panel keys · /opencode exit"
  in
  let footer =
    (if notice = "" then []
     else
       String.split_on_char '\n' notice
       |> List.filteri (fun i _ -> i < 6)
       |> List.map (fun line ->
              fe_pad width
                (fe_style ~fg:muted (fe_truncate width line))))
    @ [
        input_line;
        fe_pad width
          (fe_style ~fg:muted
             (fe_truncate width (model ^ " · " ^ hint)));
      ]
  in
  {
    settled;
    live;
    footer;
    cursor_row = List.length footer - 2;
    cursor_col;
  }

let switch_tab next =
  pending_confirm := None;
  tab := next;
  selected := 0;
  scroll := 0;
  detail := None

let index_of value list =
  let rec go index = function
    | [] -> None
    | head :: _ when head = value -> Some index
    | _ :: rest -> go (index + 1) rest
  in
  go 0 list

let cycle_tab delta =
  let index = index_of !tab tabs |> Option.value ~default:0 in
  let count = List.length tabs in
  switch_tab (List.nth tabs (((index + delta) mod count + count) mod count))

let run name input =
  match G.exec name input with
  | Ok lines -> notice_text := String.concat "\n" lines
  | Error message -> notice_text := message

let selected_row () = List.nth_opt (rows ()) !selected

let on_key key _json =
  match key with
  | "ctrl+t" ->
      modal := not !modal;
      if !modal then "modal" else "unmodal"
  | "tab" when not !modal ->
      cycle_tab 1;
      "repaint"
  | "shift+tab" when not !modal ->
      cycle_tab (-1);
      "repaint"
  | "wheel-down" ->
      incr scroll;
      "repaint"
  | "wheel-up" ->
      scroll := max 0 (!scroll - 1);
      "repaint"
  | _ when not !modal -> "repaint"
  | _ ->
      (match key with
       | "1" -> switch_tab Changes
       | "2" -> switch_tab History
       | "3" -> switch_tab Branches
       | "4" -> switch_tab Stash
       | "tab" -> cycle_tab 1
       | "j" | "down" ->
           if !detail <> None then incr scroll
           else begin
             selected := !selected + 1;
             if !selected - !scroll > 12 then incr scroll
           end
       | "k" | "up" ->
           if !detail <> None then
             scroll := max 0 (!scroll - 1)
           else begin
             selected := max 0 (!selected - 1);
             if !selected < !scroll then scroll := !selected
           end
       | "esc" -> detail := None
       | "r" -> notice_text := ""
       | "enter" -> (
           match selected_row () with
           | None -> ()
           | Some row -> (
               match !tab with
               | Changes ->
                   detail :=
                     Some
                       (match
                          G.read_diff (G.cwd ()) (Some row.key)
                            (row.section = "staged")
                        with
                        | Ok patch ->
                            G.patch_lines patch
                              "No textual diff for this file."
                        | Error message -> [ message ]);
                   scroll := 0
               | History ->
                   detail :=
                     Some
                       (match G.read_show (G.cwd ()) row.key with
                        | Ok patch ->
                            G.patch_lines patch
                              "No commit diff available."
                        | Error message -> [ message ]);
                   scroll := 0
               | Branches ->
                   if row.section = "branch" then
                     run "cxu-git-checkout" row.key
               | Stash -> run "cxu-git-stash-apply" row.key))
       | "a" when !tab = Changes -> (
           match selected_row () with
           | Some row -> run "cxu-git-stage" row.key
           | None -> ())
       | "u" when !tab = Changes -> (
           match selected_row () with
           | Some row -> run "cxu-git-unstage" row.key
           | None -> ())
       | "A" when !tab = Changes -> run "cxu-git-stage-all" ""
       | "U" when !tab = Changes -> run "cxu-git-unstage-all" ""
       | "f" when !tab = Changes -> run "cxu-git-fetch" ""
       | "p" when !tab = Changes -> run "cxu-git-pull" ""
       | "P" when !tab = Changes -> run "cxu-git-push" ""
       | "s" when !tab = Stash -> run "cxu-git-stash-push" ""
       | "o" when !tab = Stash -> (
           match selected_row () with
           | Some row -> run "cxu-git-stash-pop" row.key
           | None -> ())
       | "d" -> (
           (* panel destructive actions, confirm text verbatim:
              discard (Changes section only), delete branch
              (not current/remote), drop stash *)
           match selected_row () with
           | None -> ()
           | Some row ->
               let action =
                 match !tab with
                 | Changes when row.section = "changes" ->
                     Some
                       ( "discard:" ^ row.key,
                         Printf.sprintf
                           "Discard changes in %s? This cannot be \
                            undone."
                           row.key,
                         fun () ->
                           run "cxu-git-discard" (row.key ^ " confirm") )
                 | Branches
                   when row.section = "branch"
                        && not
                             (String.length row.label >= 3
                             && String.sub row.label 0 3 = "●") ->
                     Some
                       ( "branch-delete:" ^ row.key,
                         Printf.sprintf "Delete branch %s?" row.key,
                         fun () ->
                           run "cxu-git-branch-delete"
                             (row.key ^ " confirm") )
                 | Stash ->
                     Some
                       ( "stash-drop:" ^ row.key,
                         Printf.sprintf
                           "Drop stash@{%s}? This cannot be undone."
                           row.key,
                         fun () ->
                           run "cxu-git-stash-drop"
                             (row.key ^ " confirm") )
                 | _ -> None
               in
               (match action with
                | None -> pending_confirm := None
                | Some (id, confirm_text, execute) ->
                    if !pending_confirm = Some id then begin
                      pending_confirm := None;
                      execute ()
                    end
                    else begin
                      pending_confirm := Some id;
                      notice_text :=
                        confirm_text ^ " Press d again to confirm."
                    end))
       | _ -> pending_confirm := None);
      "repaint"

let notice text =
  Json.Object
    [
      ( "action",
        Json.Object
          [ ("kind", Json.String "notice"); ("text", Json.String text) ] );
    ]

let on_command json =
  let text = String.trim (fe_string "text" json) in
  let starts prefix =
    String.length text >= String.length prefix
    && String.sub text 0 (String.length prefix) = prefix
  in
  if text = "/opencode" then
    Json.Object
      [
        ( "action",
          Json.Object
            [
              ("kind", Json.String "mode");
              ("mode", Json.String "opencode");
            ] );
      ]
  else if starts "/cxu-git" then begin
    let rest =
      String.trim (String.sub text 8 (String.length text - 8))
    in
    let name, arg =
      match String.index_opt rest ' ' with
      | Some i ->
          ( String.sub rest 0 i,
            String.sub rest (i + 1) (String.length rest - i - 1) )
      | None -> (rest, "")
    in
    (match name with
     | "" | "-changes" | "-status" -> switch_tab Changes
     | "-history" -> switch_tab History
     | "-branches" -> switch_tab Branches
     | "-stash" -> switch_tab Stash
     | _ -> ());
    let command = "cxu-git" ^ name in
    notice
      (match G.exec command arg with
       | Ok lines -> String.concat "\n" lines
       | Error message -> message)
  end
  else
    Json.Object
      [ ("action", Json.Object [ ("kind", Json.String "prompt") ]) ]

let () =
  serve_frontend ~name:"cxu-git" ~exit_slashes:[ "opencode" ]
    ~keys:[ "ctrl+t"; "tab"; "shift+tab"; "wheel-up"; "wheel-down" ]
    ~render ~on_key ~on_command ()
