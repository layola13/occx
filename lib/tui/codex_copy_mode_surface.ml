(* Transcript copy-mode navigation (fix round eight):
   /copy selects the whole last response, Up/Down/j/k
   walk code-block / blockquote / user-message targets,
   g/G jump to the ends, Enter copies the target, Esc
   closes. Upstream: transcript_view/copy_mode.rs +
   footer.rs (label "Copy {label}", hint line) and
   markdown_copy block ancestry at 52baeae; oracle PTY
   frames tui8 copynav/copyquote. ococ copy-style reuse:
   tui_input selection shape (codex_selection_surface). *)

type target_kind =
  | Whole_response
  | User_message
  | Code_block of int (* ordinal among code/quote blocks *)
  | Blockquote of int

type target = {
  label : string;
  payload : string;
  cell_index : int;
  kind : target_kind;
}

type state = {
  targets : target list; (* oldest first, whole last *)
  index : int;
  scroll : int;
}

let footer_hint =
  "  \xe2\x86\x91/\xe2\x86\x93/j/k select \xc2\xb7 g/G ends \
   \xc2\xb7 enter copy \xc2\xb7 esc close"

let footer_lines state =
  match List.nth_opt state.targets state.index with
  | Some target -> [ "  Copy " ^ target.label; footer_hint ]
  | None -> [ "  Copy whole response"; footer_hint ]

let current state = List.nth_opt state.targets state.index

(* Code/quote copy targets of one markdown source, in
   source order (copy_block_ranges + extract_copy_targets
   payloads: code content verbatim, quote content with
   the "> " container stripped). *)
let block_targets ~cell_index text =
  let _, targets =
    List.fold_left
      (fun (ordinal, acc) block ->
        match block with
        | Codex_markdown.Code_block (_, body) ->
            let payload =
              match body with
              | [] -> ""
              | _ -> String.concat "\n" body ^ "\n"
            in
            ( ordinal + 1,
              { label = "code block";
                payload;
                cell_index;
                kind = Code_block ordinal }
              :: acc )
        | Codex_markdown.Blockquote lines ->
            let payload =
              match lines with
              | [] -> ""
              | _ -> String.concat "\n" lines ^ "\n"
            in
            if Codex_markdown_table_render.trim_whitespace payload
               = ""
            then (ordinal + 1, acc)
            else
              ( ordinal + 1,
                { label = "blockquote";
                  payload;
                  cell_index;
                  kind = Blockquote ordinal }
                :: acc )
        | _ -> (ordinal, acc))
      (0, []) (Codex_markdown.parse_blocks text)
  in
  List.rev targets

let targets_of_cells cells =
  let per_cell =
    cells
    |> List.mapi (fun i cell -> (i, cell))
    |> List.concat_map (fun (i, cell) ->
           match cell with
           | Codex_history_cell.User { message; _ } ->
               if Codex_markdown_table_render.trim_whitespace message
               = ""
            then []
               else
                 { label = "user message";
                   payload = message;
                   cell_index = i;
                   kind = User_message }
                 :: block_targets ~cell_index:i message
           | Codex_history_cell.Agent_message { text }
           | Codex_history_cell.Proposed_plan { text } ->
               block_targets ~cell_index:i text
           | _ -> [])
  in
  let whole =
    cells
    |> List.mapi (fun i cell -> (i, cell))
    |> List.fold_left
         (fun acc (i, cell) ->
           match cell with
           | Codex_history_cell.Agent_message { text }
           | Codex_history_cell.Proposed_plan { text } ->
               if Codex_markdown_table_render.trim_whitespace text = ""
               then acc
               else
                 Some
                   { label = "whole response";
                     payload = text;
                     cell_index = i;
                     kind = Whole_response }
           | _ -> acc)
         None
  in
  match whole with
  | Some whole -> per_cell @ [ whole ]
  | None -> per_cell

(* begin_copy_mode: select the whole response; without
   one, move Up to the latest block/user target. *)
let begin_copy cells =
  match targets_of_cells cells with
  | [] -> None
  | targets ->
      Some
        { targets;
          index = List.length targets - 1;
          scroll = max_int }

let move state delta =
  let n = List.length state.targets in
  { state with
    index = max 0 (min (n - 1) (state.index + delta)) }

let move_home state = { state with index = 0 }
let move_end state =
  { state with index = List.length state.targets - 1 }

(* Rendered row span [first, stop) of the current target
   in transcript coordinates. [cell_spans] comes from
   Codex_render.transcript_styled_lines_with_spans;
   [width] is the full frame width (agent inner width
   is width - 2 for the bullet prefix). *)
let span ~width ~cell_spans state cells =
  match current state with
  | None -> None
  | Some target -> (
      match
        List.find_opt
          (fun (i, _, _) -> i = target.cell_index)
          cell_spans
      with
      | None -> None
      | Some (_, cell_start, cell_stop) -> (
          match target.kind with
          | User_message -> Some (cell_start, cell_stop)
          | Whole_response ->
              (* lead blank unhighlighted, trailing blank
                 included (oracle esc frame) *)
              Some (cell_start + 1, cell_stop)
          | Code_block ordinal | Blockquote ordinal -> (
              match List.nth_opt cells target.cell_index with
              | Some
                  ( Codex_history_cell.Agent_message { text }
                  | Codex_history_cell.Proposed_plan { text }
                  | Codex_history_cell.User
                      { message = text; _ } ) ->
                  let inner = max 10 (width - 2) in
                  let blocks =
                    Codex_markdown.block_spans ~width:inner text
                  in
                  let _, found =
                    List.fold_left
                      (fun (ord, found) (block, start, stop) ->
                        match block with
                        | Codex_markdown.Code_block _
                        | Codex_markdown.Blockquote _ ->
                            if ord = ordinal then
                              (ord + 1, Some (start, stop))
                            else (ord + 1, found)
                        | _ -> (ord, found))
                      (0, None) blocks
                  in
                  (* cell rows: lead blank + bullet-prefixed
                     markdown rows; proposed plan adds its
                     title row *)
                  let base =
                    cell_start + 1
                    +
                    match
                      List.nth_opt cells target.cell_index
                    with
                    | Some (Codex_history_cell.Proposed_plan _)
                      -> 1
                    | _ -> 0
                  in
                  (* reveal height includes the trailing
                     blank row (oracle copy-down frame);
                     highlight trims it in the painter *)
                  Option.map
                    (fun (start, stop) ->
                      (base + start, base + stop + 1))
                    found
              | _ -> None)))

(* reveal_copy_context: keep the target inside a central
   band, scrolling only to the nearest margin; oversized
   targets show their beginning with context above. *)
let reveal ~avail ~total ~first ~stop ~scroll =
  if avail <= 0 then 0
  else
    (* current position clamps to latest; the revealed
       position may pad past it (oracle copy frame has a
       blank row under the worked separator) *)
    let scroll =
      if scroll > total then max 0 (total - avail)
      else max 0 scroll
    in
    let target_height = max 1 (stop - first) in
    let margin =
      min (max 1 (avail / 4))
        (max 0 ((avail - target_height) / 2))
    in
    let bottom_margin =
      min (max 1 (avail / 4))
        (max 0 ((avail - target_height + 1) / 2))
    in
    let inner_top = scroll + margin in
    let inner_bottom = scroll + avail - bottom_margin - 1 in
    let last = stop - 1 in
    if
      target_height < avail && first >= inner_top
      && last <= inner_bottom
    then scroll
    else
      let inset =
        if target_height >= avail then avail / 4
        else if first < inner_top then margin
        else avail - bottom_margin - target_height
      in
      max 0 (min (max 0 (total - 1)) (first - inset))
