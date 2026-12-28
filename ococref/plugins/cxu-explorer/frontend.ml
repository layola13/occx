(* cxu-explorer frontend renderer: tree (top, cxu 42%) + editor
   (below), search line with Hidden toggle, editor tabs with dirty
   dot, Saved/Unsaved + lines + language status. ctrl+e claims the
   keyboard (modal); outside modal the composer stays live and
   ordinary input still goes to the model on the same session.
   /opencode switches back. *)
open Plugin_sdk
module E = Explorer_common

let muted = "138;138;138"
let base = "230;230;230"
let accent = "120;200;255"
let err = "240;100;100"
let ok_color = "120;220;140"

type tab = {
  mutable rel : string;
  mutable lines : string list;
  mutable saved : string;
  mutable cursor_row : int;
  mutable cursor_col : int;
  mutable scroll : int;
}

type focus = Tree | Editor

type input_mode =
  | Normal
  | Search_input
  | Create_file_input of string (* parent rel *)
  | Create_folder_input of string
  | Rename_input of string (* rel *)
  | Delete_confirm of string
  | Discard_confirm

let modal = ref false
let hidden = ref false
let query = ref ""
let expanded : (string, unit) Hashtbl.t = Hashtbl.create 64
let selected = ref 0
let tree_scroll = ref 0
let tabs : tab list ref = ref []
let active_tab = ref 0
let focus = ref Tree
let mode = ref Normal
let draft = ref ""
let code_view = ref false
let copied : string option ref = ref None
let notice = ref ""

let content_of tab = String.concat "\n" tab.lines
let dirty tab = content_of tab <> tab.saved
let active () = List.nth_opt !tabs !active_tab

let find_index predicate list =
  let rec go index = function
    | [] -> None
    | head :: rest -> if predicate head then Some index else go (index + 1) rest
  in
  go 0 list

let open_file rel =
  match find_index (fun tab -> tab.rel = rel) !tabs with
  | Some index ->
      active_tab := index;
      focus := Editor
  | None -> (
      match E.read_file rel with
      | Error message -> notice := message
      | Ok content ->
          let tab =
            {
              rel;
              lines = String.split_on_char '\n' content;
              saved = content;
              cursor_row = 0;
              cursor_col = 0;
              scroll = 0;
            }
          in
          tabs := !tabs @ [ tab ];
          active_tab := List.length !tabs - 1;
          focus := Editor;
          notice :=
            if content = "" then
              "File is empty or failed to load — try Refresh Explorer and \
               reopen the file."
            else "")

type row = { entry : E.entry; depth : int }

let rows () =
  if String.trim !query <> "" then
    match E.search ~hidden:!hidden !query with
    | Ok results -> List.map (fun entry -> { entry; depth = 0 }) results
    | Error _ -> []
  else
    let acc = ref [] in
    let rec walk depth rel =
      match E.list_dir ~hidden:!hidden rel with
      | Error _ -> ()
      | Ok entries ->
          List.iter
            (fun entry ->
              acc := { entry; depth } :: !acc;
              if entry.E.is_dir && Hashtbl.mem expanded entry.E.rel then
                walk (depth + 1) entry.E.rel)
            entries
    in
    acc :=
      [ { entry = { E.name = E.base_name ""; rel = ""; is_dir = true };
          depth = 0 } ];
    walk 1 "";
    List.rev !acc

let selected_row () = List.nth_opt (rows ()) !selected

let clamp_selected () =
  let count = List.length (rows ()) in
  selected := max 0 (min (max 0 (count - 1)) !selected)

let save_active () =
  match active () with
  | None -> ()
  | Some tab ->
      if dirty tab then
        match E.write_file tab.rel (content_of tab) with
        | Ok () ->
            tab.saved <- content_of tab;
            notice := "Saved " ^ tab.rel
        | Error message -> notice := message

let close_tab index =
  tabs := List.filteri (fun i _ -> i <> index) !tabs;
  active_tab := max 0 (min !active_tab (List.length !tabs - 1));
  if !tabs = [] then focus := Tree

let render json =
  let width = max 20 (fe_int "width" json) in
  let height = max 10 (fe_int "height" json) in
  let settled =
    fe_entries "settled" json
    |> List.concat_map (fun (kind, text) ->
           let text = String.trim text in
           if text = "" then []
           else
             let fg = if kind = "error" then err else base in
             String.split_on_char '\n' text
             |> List.concat_map (fun line ->
                    fe_wrap width line
                    |> List.map (fun l -> fe_pad width (fe_style ~fg l))))
  in
  clamp_selected ();
  let all_rows = rows () in
  let header =
    [
      fe_pad width
        (fe_style ~fg:accent ~bold:true
           (fe_truncate width
              ("Explorer · " ^ E.root ()
              ^ if !code_view then " · code view" else "")));
      fe_pad width
        (fe_style ~fg:base
           (fe_truncate width
              (Printf.sprintf "Search loaded files: %s%s   [%s] Hidden"
                 !query
                 (if !mode = Search_input then "▏" else "")
                 (if !hidden then "x" else " "))));
    ]
  in
  let budget = max 6 (height - 9) in
  let tree_budget =
    if !code_view then 0 else max 3 (budget * 42 / 100)
  in
  let editor_budget = max 3 (budget - tree_budget) in
  let tree_lines =
    if !code_view then []
    else begin
      if !selected < !tree_scroll then tree_scroll := !selected;
      if !selected >= !tree_scroll + tree_budget then
        tree_scroll := !selected - tree_budget + 1;
      let visible =
        all_rows
        |> List.filteri (fun i _ ->
               i >= !tree_scroll && i < !tree_scroll + tree_budget)
      in
      let lines =
        if all_rows = [] then
          [
            fe_pad width
              (fe_style ~fg:muted
                 (if String.trim !query <> "" then
                    "No matching loaded files."
                  else "This folder is empty."));
          ]
        else
          List.mapi
            (fun i row ->
              let index = !tree_scroll + i in
              let entry = row.entry in
              let chevron =
                if entry.E.is_dir then
                  if entry.E.rel = "" || Hashtbl.mem expanded entry.E.rel
                  then "▾ "
                  else "▸ "
                else "  "
              in
              let label =
                if String.trim !query <> "" && entry.E.rel <> "" then
                  entry.E.rel
                else entry.E.name
              in
              let open_mark =
                match active () with
                | Some tab when tab.rel = entry.E.rel -> " ●"
                | _ -> ""
              in
              let text =
                String.make (row.depth * 2) ' ' ^ chevron ^ label
                ^ (if entry.E.is_dir && entry.E.rel <> "" then "/" else "")
                ^ open_mark
              in
              let fg =
                if index = !selected && !focus = Tree then accent
                else if entry.E.is_dir then base
                else muted
              in
              fe_pad width
                (fe_style ~fg ~bold:(index = !selected)
                   (fe_truncate width
                      ((if index = !selected then "> " else "  ") ^ text))))
            visible
      in
      lines
      @ List.init
          (max 0 (tree_budget - List.length lines))
          (fun _ -> fe_pad width "")
    end
  in
  let tab_line =
    if List.length !tabs <= 1 then []
    else
      [
        fe_pad width
          (fe_style ~fg:base
             (fe_truncate width
                (!tabs
                |> List.mapi (fun i tab ->
                       let label =
                         (if dirty tab then "● " else "")
                         ^ E.base_name tab.rel
                       in
                       if i = !active_tab then "[" ^ label ^ "]"
                       else " " ^ label ^ " ")
                |> String.concat " ")));
      ]
  in
  let editor_header, editor_lines, status_line =
    match active () with
    | None ->
        ( [
            fe_pad width (fe_style ~fg:base ~bold:true "Select a file");
          ],
          [
            fe_pad width
              (fe_style ~fg:muted
                 "Open a file from the tree to preview or edit it.");
          ],
          fe_pad width (fe_style ~fg:muted "—") )
    | Some tab ->
        let is_dirty = dirty tab in
        let header =
          [
            fe_pad width
              (fe_style ~fg:base ~bold:true (fe_truncate width tab.rel));
            fe_pad width
              (fe_style ~fg:muted
                 (Printf.sprintf "%s · %d lines"
                    (if is_dirty then "Unsaved changes" else "Saved")
                    (List.length tab.lines)));
          ]
        in
        if tab.cursor_row < tab.scroll then tab.scroll <- tab.cursor_row;
        if tab.cursor_row >= tab.scroll + editor_budget then
          tab.scroll <- tab.cursor_row - editor_budget + 1;
        let lines =
          tab.lines
          |> List.filteri (fun i _ ->
                 i >= tab.scroll && i < tab.scroll + editor_budget)
          |> List.mapi (fun i line ->
                 let number = tab.scroll + i + 1 in
                 let cursor_mark =
                   if !focus = Editor && tab.scroll + i = tab.cursor_row
                   then "▏"
                   else " "
                 in
                 fe_pad width
                   (fe_style ~fg:base
                      (fe_truncate width
                         (Printf.sprintf "%4d%s %s" number cursor_mark line))))
        in
        let status =
          fe_pad width
            (fe_style
               ~fg:(if is_dirty then err else ok_color)
               (Printf.sprintf "%d lines · %s · %s"
                  (List.length tab.lines) (E.language_of_path tab.rel)
                  (if is_dirty then "● Unsaved" else "✓ Saved")))
        in
        (header, lines, status)
  in
  let prompt_line =
    match !mode with
    | Normal -> []
    | Search_input ->
        [ fe_pad width (fe_style ~fg:accent ("Search: " ^ !draft ^ "▏")) ]
    | Create_file_input parent ->
        [
          fe_pad width
            (fe_style ~fg:accent
               (Printf.sprintf "New file name in %s: %s▏"
                  (if parent = "" then E.base_name "" else parent)
                  !draft));
        ]
    | Create_folder_input parent ->
        [
          fe_pad width
            (fe_style ~fg:accent
               (Printf.sprintf "New folder name in %s: %s▏"
                  (if parent = "" then E.base_name "" else parent)
                  !draft));
        ]
    | Rename_input rel ->
        [
          fe_pad width
            (fe_style ~fg:accent
               (Printf.sprintf "Rename %s: %s▏" rel !draft));
        ]
    | Delete_confirm rel ->
        [
          fe_pad width
            (fe_style ~fg:err
               (Printf.sprintf "Delete %s? This cannot be undone. [y/n]" rel));
        ]
    | Discard_confirm ->
        [
          fe_pad width
            (fe_style ~fg:err
               "Close without saving? Unsaved changes will be lost. [y/n]");
        ]
  in
  let live =
    header @ tree_lines @ tab_line @ editor_header @ editor_lines
    @ prompt_line @ [ status_line ]
  in
  let input = fe_string "input" json in
  let cursor = fe_int "cursor" json in
  let input_line, cursor_col =
    if input = "" then
      ( fe_pad width
          ("> "
          ^ fe_style ~fg:muted
              "Ask anything, /cxu-explorer-tree, /opencode back…"),
        2 )
    else
      ( fe_pad width ("> " ^ fe_truncate (width - 2) input),
        2 + min cursor (width - 3) )
  in
  let host_notice = fe_string "notice" json in
  let hint =
    if not !modal then "ctrl+e explorer keys · /opencode exit"
    else if !mode <> Normal then "enter confirm · esc cancel"
    else if !focus = Editor then
      "type to edit · ctrl+s save · esc tree · ctrl+e release"
    else
      "j/k move · enter open · / search · . hidden · n/N new · F2 rename \
       · D delete · y/p copy/paste · c code view · ctrl+e release"
  in
  let footer =
    (if host_notice = "" && !notice = "" then []
     else
       [ if host_notice <> "" then host_notice else !notice ]
       |> List.concat_map (String.split_on_char '\n')
       |> List.filteri (fun i _ -> i < 4)
       |> List.map (fun line ->
              fe_pad width (fe_style ~fg:muted (fe_truncate width line))))
    @ [
        input_line;
        fe_pad width (fe_style ~fg:muted (fe_truncate width hint));
      ]
  in
  {
    settled;
    live;
    footer;
    cursor_row = List.length footer - 2;
    cursor_col;
  }

let is_enter key = key = "enter" || key = "return"
let is_esc key = key = "esc" || key = "escape"

let parent_for_create () =
  match selected_row () with
  | Some row when row.entry.E.is_dir -> row.entry.E.rel
  | Some row -> E.parent_rel row.entry.E.rel
  | None -> ""

let commit_input () =
  let value = String.trim !draft in
  (match !mode with
   | Search_input ->
       query := value;
       selected := 0;
       tree_scroll := 0
   | Create_file_input parent ->
       if value <> "" then
         (match E.create_file parent value with
          | Ok rel ->
              Hashtbl.replace expanded parent ();
              notice := "created file " ^ rel;
              query := "";
              open_file rel
          | Error message -> notice := message)
   | Create_folder_input parent ->
       if value <> "" then
         (match E.create_folder parent value with
          | Ok rel ->
              Hashtbl.replace expanded parent ();
              Hashtbl.replace expanded rel ();
              notice := "created folder " ^ rel;
              query := ""
          | Error message -> notice := message)
   | Rename_input rel ->
       if value <> "" && value <> E.base_name rel then
         (match E.rename_path rel value with
          | Ok destination ->
              List.iter
                (fun tab ->
                  if tab.rel = rel then tab.rel <- destination
                  else if
                    String.length tab.rel > String.length rel
                    && String.sub tab.rel 0 (String.length rel + 1)
                       = rel ^ "/"
                  then
                    tab.rel <-
                      destination
                      ^ String.sub tab.rel (String.length rel)
                          (String.length tab.rel - String.length rel))
                !tabs;
              notice := "renamed to " ^ destination
          | Error message -> notice := message)
   | Normal | Delete_confirm _ | Discard_confirm -> ());
  mode := Normal;
  draft := ""

let editor_key tab key =
  let lines = Array.of_list tab.lines in
  let row = max 0 (min tab.cursor_row (Array.length lines - 1)) in
  let line = lines.(row) in
  let col = max 0 (min tab.cursor_col (String.length line)) in
  let set_lines new_lines =
    tab.lines <- new_lines;
    tab.cursor_row <- max 0 (min tab.cursor_row (List.length new_lines - 1))
  in
  if is_esc key then begin
    if dirty tab then mode := Discard_confirm else focus := Tree
  end
  else if key = "ctrl+s" then save_active ()
  else if is_enter key then begin
    let before = String.sub line 0 col in
    let after = String.sub line col (String.length line - col) in
    set_lines
      (Array.to_list lines
      |> List.mapi (fun i l -> if i = row then [ before; after ] else [ l ])
      |> List.concat);
    tab.cursor_row <- row + 1;
    tab.cursor_col <- 0
  end
  else if key = "backspace" then begin
    if col > 0 then begin
      lines.(row) <-
        String.sub line 0 (col - 1)
        ^ String.sub line col (String.length line - col);
      tab.lines <- Array.to_list lines;
      tab.cursor_col <- col - 1
    end
    else if row > 0 then begin
      let previous = lines.(row - 1) in
      tab.cursor_col <- String.length previous;
      lines.(row - 1) <- previous ^ line;
      tab.lines <-
        Array.to_list lines |> List.filteri (fun i _ -> i <> row);
      tab.cursor_row <- row - 1
    end
  end
  else if key = "delete" then begin
    if col < String.length line then begin
      lines.(row) <-
        String.sub line 0 col
        ^ String.sub line (col + 1) (String.length line - col - 1);
      tab.lines <- Array.to_list lines
    end
    else if row + 1 < Array.length lines then begin
      lines.(row) <- line ^ lines.(row + 1);
      tab.lines <-
        Array.to_list lines |> List.filteri (fun i _ -> i <> row + 1)
    end
  end
  else if key = "up" then tab.cursor_row <- max 0 (row - 1)
  else if key = "down" then
    tab.cursor_row <- min (Array.length lines - 1) (row + 1)
  else if key = "left" then tab.cursor_col <- max 0 (col - 1)
  else if key = "right" then
    tab.cursor_col <- min (String.length line) (col + 1)
  else if key = "home" then tab.cursor_col <- 0
  else if key = "end" then tab.cursor_col <- String.length line
  else if key = "pageup" then tab.cursor_row <- max 0 (row - 10)
  else if key = "pagedown" then
    tab.cursor_row <- min (Array.length lines - 1) (row + 10)
  else if key = "tab" then begin
    lines.(row) <-
      String.sub line 0 col ^ "  "
      ^ String.sub line col (String.length line - col);
    tab.lines <- Array.to_list lines;
    tab.cursor_col <- col + 2
  end
  else if String.length key >= 1 && not (String.contains key '+') then begin
    let text = if key = "space" then " " else key in
    lines.(row) <-
      String.sub line 0 col ^ text
      ^ String.sub line col (String.length line - col);
    tab.lines <- Array.to_list lines;
    tab.cursor_col <- col + String.length text
  end

let tree_key key =
  clamp_selected ();
  if key = "j" || key = "down" then
    selected := min (List.length (rows ()) - 1) (!selected + 1)
  else if key = "k" || key = "up" then selected := max 0 (!selected - 1)
  else if key = "pageup" then selected := max 0 (!selected - 10)
  else if key = "pagedown" then
    selected := min (List.length (rows ()) - 1) (!selected + 10)
  else if is_enter key || key = "l" || key = "right" then
    (match selected_row () with
     | Some row when row.entry.E.is_dir ->
         if String.trim !query <> "" then begin
           query := "";
           Hashtbl.replace expanded row.entry.E.rel ()
         end
         else if Hashtbl.mem expanded row.entry.E.rel then
           Hashtbl.remove expanded row.entry.E.rel
         else Hashtbl.replace expanded row.entry.E.rel ()
     | Some row -> open_file row.entry.E.rel
     | None -> ())
  else if key = "h" || key = "left" then
    (match selected_row () with
     | Some row when row.entry.E.is_dir && Hashtbl.mem expanded row.entry.E.rel ->
         Hashtbl.remove expanded row.entry.E.rel
     | _ -> ())
  else if key = "/" then begin
    mode := Search_input;
    draft := !query
  end
  else if key = "." then hidden := not !hidden
  else if key = "n" then begin
    mode := Create_file_input (parent_for_create ());
    draft := ""
  end
  else if key = "N" then begin
    mode := Create_folder_input (parent_for_create ());
    draft := ""
  end
  else if key = "f2" then
    (match selected_row () with
     | Some row when row.entry.E.rel <> "" ->
         mode := Rename_input row.entry.E.rel;
         draft := row.entry.E.name
     | _ -> ())
  else if key = "D" || key = "delete" then
    (match selected_row () with
     | Some row when row.entry.E.rel <> "" ->
         mode := Delete_confirm row.entry.E.rel
     | _ -> ())
  else if key = "y" then
    (match selected_row () with
     | Some row when row.entry.E.rel <> "" ->
         copied := Some row.entry.E.rel;
         notice := "copied " ^ row.entry.E.rel ^ " (p to paste)"
     | _ -> ())
  else if key = "p" then
    (match !copied with
     | Some source -> (
         let destination = parent_for_create () in
         match E.copy_into source destination with
         | Ok copied_to ->
             copied := None;
             notice := "pasted to " ^ copied_to
         | Error message -> notice := message)
     | None -> notice := "nothing copied")
  else if key = "m" then
    (match selected_row () with
     | Some row when row.entry.E.rel <> "" -> (
         (* move selected into the directory above the selection's
            parent is ambiguous; m moves into root-level target named
            by search query if set, else reports usage *)
         if String.trim !query <> "" then
           match E.resolve_rel !query with
           | Ok destination -> (
               match E.move_into row.entry.E.rel destination with
               | Ok moved ->
                   notice := "moved to " ^ moved;
                   query := ""
               | Error message -> notice := message)
           | Error message -> notice := message
         else
           notice :=
             "move: set search to the destination dir, then m (or \
              /cxu-explorer-move <path> <dest-dir>)")
     | _ -> ())
  else if key = "r" then notice := "refreshed"
  else if key = "c" then code_view := not !code_view
  else if key = "tab" then
    if !tabs <> [] then begin
      active_tab := (!active_tab + 1) mod List.length !tabs;
      focus := Editor
    end
  else if key = "x" then
    (match active () with
     | Some tab when dirty tab -> mode := Discard_confirm
     | Some _ -> close_tab !active_tab
     | None -> ())
  else if is_esc key && String.trim !query <> "" then begin
    query := "";
    selected := 0
  end

let on_key key _json =
  if key = "ctrl+e" then begin
    modal := not !modal;
    if !modal then "modal" else "unmodal"
  end
  else if key = "wheel-down" then begin
    if !focus = Tree then
      selected := min (List.length (rows ()) - 1) (!selected + 1)
    else
      Option.iter
        (fun tab -> tab.scroll <- tab.scroll + 1)
        (active ());
    "repaint"
  end
  else if key = "wheel-up" then begin
    if !focus = Tree then selected := max 0 (!selected - 1)
    else
      Option.iter
        (fun tab -> tab.scroll <- max 0 (tab.scroll - 1))
        (active ());
    "repaint"
  end
  else if not !modal then "repaint"
  else begin
    (match !mode with
     | Delete_confirm rel ->
         if key = "y" then begin
           (match E.delete_path rel with
            | Ok () ->
                tabs :=
                  List.filter
                    (fun tab ->
                      tab.rel <> rel
                      && not
                           (String.length tab.rel > String.length rel
                           && String.sub tab.rel 0 (String.length rel + 1)
                              = rel ^ "/"))
                    !tabs;
                if !tabs = [] then focus := Tree;
                notice := "deleted " ^ rel
            | Error message -> notice := message);
           mode := Normal
         end
         else mode := Normal
     | Discard_confirm ->
         if key = "y" then begin
           close_tab !active_tab;
           mode := Normal
         end
         else begin
           mode := Normal;
           focus := Editor
         end
     | Search_input | Create_file_input _ | Create_folder_input _
     | Rename_input _ ->
         if is_enter key then commit_input ()
         else if is_esc key then begin
           mode := Normal;
           draft := ""
         end
         else if key = "backspace" then
           draft :=
             if !draft = "" then ""
             else String.sub !draft 0 (String.length !draft - 1)
         else if String.length key >= 1 && not (String.contains key '+')
         then draft := !draft ^ if key = "space" then " " else key
     | Normal -> (
         match !focus with
         | Editor -> (
             match active () with
             | Some tab -> editor_key tab key
             | None -> focus := Tree)
         | Tree -> tree_key key));
    "repaint"
  end

let notice_json text =
  Json.Object
    [
      ( "action",
        Json.Object
          [ ("kind", Json.String "notice"); ("text", Json.String text) ] );
    ]

let on_command json =
  let text = String.trim (fe_string "text" json) in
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
  else if
    String.length text >= 13 && String.sub text 0 13 = "/cxu-explorer"
  then
    let rest = String.trim (String.sub text 1 (String.length text - 1)) in
    let name, arg =
      match String.index_opt rest ' ' with
      | Some i ->
          ( String.sub rest 0 i,
            String.sub rest (i + 1) (String.length rest - i - 1) )
      | None -> (rest, "")
    in
    begin
      if name = "cxu-explorer-open" && String.trim arg <> "" then
        match E.resolve_rel (String.trim arg) with
        | Ok rel -> open_file rel
        | Error message -> notice := message
    end;
    notice_json
      (match E.exec name arg with
       | Ok lines -> String.concat "\n" lines
       | Error message -> message)
  else
    Json.Object
      [ ("action", Json.Object [ ("kind", Json.String "prompt") ]) ]

let () =
  serve_frontend ~name:"cxu-explorer" ~exit_slashes:[ "opencode" ]
    ~keys:[ "ctrl+e"; "wheel-up"; "wheel-down" ]
    ~render ~on_key ~on_command ()
