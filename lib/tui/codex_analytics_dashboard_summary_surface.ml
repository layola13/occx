(* Analytics dashboard cards, summary panel, task descendant
   discovery and token-history filtering.
   Upstream: analytics/{dashboard,summary_panel,tasks,
   tokens}.rs non-test bodies at 52baeae; shared vocabulary
   and line helpers live in
   codex_analytics_dashboard_plot_surface.  Host effects are
   explicit inputs and ordered results; guard order, wording
   and constants follow upstream.
   ococ overlap: mini scrollback shapes registered only; no
   replacement. *)

(* Upstream declarations transcribed: dashboard_lines,
   summary_lines, count_value, descendants, filtered_history *)

open Codex_analytics_dashboard_plot_surface

(* ---- analytics/dashboard.rs ---- *)

type dashboard_card = {
  dc_section : section;
  dc_range_days : int; (* 7 or 30 *)
  dc_model_label : string option; (* business Usage only *)
  dc_group_label : string;
  dc_content : string list; (* section body at inner size *)
  dc_tab_label : string;
}

type dashboard_input = {
  db_width : int;
  db_height : int;
  db_focused : section;
  db_cards : dashboard_card list; (* visible sections, in order *)
  db_wrap : string list -> int -> string list;
}

(* dashboard_lines: two card columns at width >= 104, card
   height clamped 16..24 from the height budget; each card
   is a rounded border titled " {n} {tab} " with ▸ on the
   focused card, a range/model line except for Chats/Plan/
   Summary, a "By {group}" line for Usage/Credits/Activity/
   Plan, then the section body wrapped, truncated to the
   inner height with a "… z to maximize" last line, padded
   blank.  Card rows join side by side with a blank line
   between rows; the selection range covers the focused
   card's row. *)
let dashboard_lines input =
  let count = if input.db_width >= 104 then 2 else 1 in
  let card_width =
    if count = 2 then (input.db_width - 4) / 2 else input.db_width
  in
  let visible = input.db_cards in
  let rows =
    max 1 ((List.length visible + count - 1) / count)
  in
  let card_height =
    clamp 16 24 (sat_sub input.db_height 2 / rows)
  in
  let inner_width = max 1 (sat_sub card_width 4) in
  let inner_height = card_height - 4 in
  let lines = ref [] in
  let selected = ref (0, 0) in
  let rec chunks = function
    | [] -> []
    | a :: b :: rest when count = 2 -> [ a; b ] :: chunks rest
    | a :: rest -> [ a ] :: chunks rest
  in
  List.iteri
    (fun row chunk ->
      let cards =
        List.mapi
          (fun column card ->
            let focused = input.db_focused = card.dc_section in
            let content = ref [] in
            if
              not
                (card.dc_section = Chats || card.dc_section = Plan
                 || card.dc_section = Summary)
            then
              content :=
                [ Printf.sprintf "%dd%s" card.dc_range_days
                    (match card.dc_model_label with
                     | Some model -> " · " ^ model
                     | None -> "") ];
            if
              card.dc_section = Usage || card.dc_section = Credits
              || card.dc_section = Activity
              || card.dc_section = Plan
            then
              content :=
                !content
                @ [ "By "
                    ^ String.lowercase_ascii card.dc_group_label ];
            content := !content @ card.dc_content;
            let content = input.db_wrap !content inner_width in
            let content =
              if List.length content > inner_height then
                List.mapi
                  (fun i line ->
                    if i = inner_height - 1 then
                      "… z to maximize"
                    else line)
                  (List.filteri
                     (fun i _ -> i < inner_height)
                     content)
              else
                content
                @ List.init
                    (inner_height - List.length content)
                    (fun _ -> "")
            in
            let label =
              Printf.sprintf " %d %s " (row * count + column + 1)
                card.dc_tab_label
            in
            let title =
              truncate_ellipsis
                (" " ^ (if focused then "▸" else " ") ^ label)
                (sat_sub card_width 3)
            in
            let top =
              "╭─" ^ title
              ^ repeat_string "─"
                  (sat_sub card_width (line_width title + 3))
              ^ "╮"
            in
            let blank = columns "│" "│" card_width in
            let body =
              List.map
                (fun line ->
                  let line = truncate_ellipsis line inner_width in
                  let padding =
                    sat_sub card_width (line_width line + 3)
                  in
                  "│ " ^ line ^ repeat_string " " padding ^ "│")
                content
            in
            let bottom =
              "╰" ^ repeat_string "─" (sat_sub card_width 2) ^ "╯"
            in
            List.map
              (fun line -> truncate_ellipsis line card_width)
              ((top :: blank :: body) @ [ blank; bottom ]))
          chunk
      in
      if List.exists (fun c -> c.dc_section = input.db_focused) chunk
      then
        selected :=
          (List.length !lines, List.length !lines + card_height);
      lines :=
        !lines
        @ (match cards with
           | [ left; right ] -> join_columns left right card_width
           | [ only ] -> only
           | _ -> []);
      if (row + 1) * count < List.length visible then
        lines := !lines @ [ "" ])
    (chunks visible);
  (!lines, !selected)

(* Business Chats card body inside dashboard_lines: header,
   blank, up to 5 chats with lifetime credits (— when the
   estimate is missing), the local-chats note and the
   some-estimates note; empty and not-ready variants. *)
let dashboard_chats_content ~inner_width ~message ~rows =
  match rows with
  | None ->
      (match message with Some m -> [ m ] | None -> [])
  | Some rows ->
      let head = [ "30d active · lifetime credits"; "" ] in
      if rows = [] then head @ [ "No recent local chats." ]
      else
        let shown =
          List.filteri (fun i _ -> i < 5) rows
          |> List.map (fun (title, amount) ->
                 let amount =
                   Option.value amount ~default:"—"
                 in
                 columns
                   (truncate_ellipsis title
                      (sat_sub inner_width
                         (String.length amount + 1)))
                   amount inner_width)
        in
        head @ shown
        @ [ ""; "Local chats · excludes subagents" ]
        @ (if List.exists (fun (_, a) -> a = None) rows then
             [ "Some estimates unavailable" ]
           else [])

(* ---- analytics/summary_panel.rs ---- *)

(* count_value: thousands-separated, — when absent. *)
let count_value = function
  | None -> "—"
  | Some value ->
      let digits = string_of_int value in
      let len = String.length digits in
      let buf = Buffer.create (len + len / 3) in
      String.iteri
        (fun index ch ->
          if index > 0 && (len - index) mod 3 = 0 then
            Buffer.add_char buf ',';
          Buffer.add_char buf ch)
        digits;
      Buffer.contents buf

type summary_input = {
  sm_width : int;
  sm_zoomed : bool;
  sm_message : string option; (* profile not ready *)
  sm_ready : bool;
  sm_display_name : string option;
  sm_username : string option;
  sm_plan_label : string option;
  sm_fields : (string * string option) list;
    (* Lifetime/Peak tokens, Longest chat, streaks *)
  sm_activity_lines : string list option;
  sm_metrics : (string * string) list;
    (* Fast Mode, Most used reasoning, skills, chats *)
  sm_top_invocations : (string * string) list option;
    (* prefixed name, run count; already filtered, at most 5 *)
  sm_stats_as_of : string option;
  sm_stats_error : bool;
  sm_wrap : string list -> int -> string list;
}

let center_line line width =
  repeat_string " " (sat_sub width (line_width line) / 2) ^ line

(* summary_lines: not-ready shows the profile message or
   "Profile statistics unavailable.".  Identity name and
   @username (extra @s stripped) and the plan label centre
   when non-blank.  Unzoomed, the five fields are label/value
   columns and that is all.  Zoomed, fields chunk 5/3/2/1
   across by width, then Token activity (chart or
   unavailable), Activity insights and Most used plugins and
   skills side by side at width >= 76, then metadata notes;
   everything wraps at min(width, 110) and centres with left
   padding. *)
let summary_lines input =
  let width = max 1 input.sm_width in
  let inner_width = min width 110 in
  if not input.sm_ready then
    [ Option.value input.sm_message
        ~default:"Profile statistics unavailable." ]
  else
    let lines = ref [] in
    let push l = lines := !lines @ [ l ] in
    (* Rust str::trim (Unicode White_Space), not OCaml
       String.trim (ASCII only): summary_panel.rs filters
       and renders identity.display_name / username after
       .trim(). *)
    let non_blank = function
      | Some s
        when Codex_markdown_table_render.trim_whitespace s
             <> "" ->
          Some
            (Codex_markdown_table_render.trim_whitespace s)
      | _ -> None
    in
    (match non_blank input.sm_display_name with
     | Some name ->
         push
           (center_line
              (truncate_ellipsis name inner_width)
              inner_width)
     | None -> ());
    (match non_blank input.sm_username with
     | Some username ->
         let rec strip s =
           if String.length s > 0 && s.[0] = '@' then
             strip (String.sub s 1 (String.length s - 1))
           else s
         in
         push
           (center_line
              (truncate_ellipsis ("@" ^ strip username)
                 inner_width)
              inner_width)
     | None -> ());
    (match input.sm_plan_label with
     | Some plan -> push (center_line plan inner_width)
     | None -> ());
    push "";
    if not input.sm_zoomed then begin
      List.iter
        (fun (label, value) ->
          push
            (columns label
               (Option.value value ~default:"—")
               inner_width))
        input.sm_fields;
      !lines
    end
    else begin
      let count =
        if inner_width >= 90 then 5
        else if inner_width >= 54 then 3
        else if inner_width >= 36 then 2
        else 1
      in
      let rec chunkify = function
        | [] -> []
        | fields ->
            let rec take n acc = function
              | [] -> (List.rev acc, [])
              | rest when n = 0 -> (List.rev acc, rest)
              | x :: xs -> take (n - 1) (x :: acc) xs
            in
            let chunk, rest = take count [] fields in
            chunk :: chunkify rest
      in
      List.iter
        (fun chunk ->
          let cell_width = inner_width / List.length chunk in
          let render pick =
            String.concat ""
              (List.mapi
                 (fun index field ->
                   let cell =
                     center_line
                       (truncate_ellipsis (pick field) cell_width)
                       cell_width
                   in
                   if index + 1 < List.length chunk then
                     cell
                     ^ repeat_string " "
                         (sat_sub cell_width (line_width cell))
                   else cell)
                 chunk)
          in
          push
            (render (fun (_, v) ->
                 Option.value v ~default:"—"));
          push (render (fun (label, _) -> label));
          push "")
        (chunkify input.sm_fields);
      push "Token activity";
      push "Last 12 months";
      push "";
      (match input.sm_activity_lines with
       | Some chart -> lines := !lines @ chart
       | None -> push "Token activity history unavailable");
      push "";
      let two_columns = inner_width >= 76 in
      let column_width =
        if two_columns then (inner_width - 4) / 2 else inner_width
      in
      let insights =
        ("Activity insights" :: "" ::
         List.concat_map
           (fun (label, value) ->
             input.sm_wrap
               [ columns label value column_width ]
               column_width)
           input.sm_metrics)
      in
      let plugins =
        ("Most used plugins and skills" :: "" ::
         (match input.sm_top_invocations with
          | None -> [ "Plugin and skill usage unavailable." ]
          | Some [] -> [ "No reported plugins or skills." ]
          | Some invocations ->
              List.concat_map
                (fun (name, value) ->
                  input.sm_wrap
                    [ columns
                        (truncate_ellipsis name
                           (sat_sub column_width
                              (String.length value + 1)))
                        value column_width ]
                    column_width)
                invocations))
      in
      if two_columns then
        lines := !lines @ join_columns insights plugins column_width
      else lines := !lines @ insights @ [ "" ] @ plugins;
      (match input.sm_stats_as_of with
       | Some date ->
           push "";
           push (Printf.sprintf "Statistics as of %s" date)
       | None -> ());
      if input.sm_stats_error then begin
        if input.sm_stats_as_of = None then push "";
        push "Some profile statistics are unavailable."
      end;
      let padding =
        repeat_string " " (sat_sub width inner_width / 2)
      in
      List.map
        (fun line -> padding ^ line)
        (input.sm_wrap !lines inner_width)
    end

(* ---- analytics/tasks.rs ---- *)

type descendant_page = {
  dp_threads : (string * string option) list; (* id, parent *)
  dp_next_cursor : string option;
}

type task_usage_thread = {
  tut_thread_id : string;
  tut_created_at : string option; (* RFC3339 when positive *)
  tut_descendant_ids : string list;
}

(* descendants: page both unarchived and archived ancestor
   listings (limit 100, other list_params fields, current
   account not required).  A thread without a parent (or the
   root itself) means discovery is unsupported; 1000 ids hit
   the reporting limit; a repeated cursor errors.  Every
   returned chain must reach the root without cycling --
   older servers may ignore the ancestor filter.  Ids sort. *)
let descendants ~root_id ~root_created_at ~pages =
  let ids = Hashtbl.create 64 in
  let parents = Hashtbl.create 64 in
  let rec run_archived = function
    | [] -> Ok ()
    | archived_pages :: rest ->
        let seen = Hashtbl.create 16 in
        let rec page_loop = function
          | [] -> Ok ()
          | page :: more ->
              let rec add = function
                | [] -> Ok ()
                | (id, parent) :: threads ->
                    (match parent with
                     | Some parent when id <> root_id ->
                         Hashtbl.replace parents id parent;
                         Hashtbl.replace ids id ();
                         add threads
                     | _ ->
                         Error
                           "Task descendant discovery is unsupported.")
              in
              (match add page.dp_threads with
               | Error _ as e -> e
               | Ok () ->
                   if Hashtbl.length ids >= 1000 then
                     Error "Task exceeds the reporting limit."
                   else
                     (match page.dp_next_cursor with
                      | Some next ->
                          if Hashtbl.mem seen next then
                            Error "Task listing repeated a cursor."
                          else begin
                            Hashtbl.add seen next ();
                            page_loop more
                          end
                      | None -> Ok ()))
        in
        (match page_loop archived_pages with
         | Error _ as e -> e
         | Ok () -> run_archived rest)
  in
  match run_archived pages with
  | Error _ as e -> e
  | Ok () ->
      let verify id =
        let chain = Hashtbl.create 16 in
        let rec walk current =
          if current = root_id then Ok ()
          else if Hashtbl.mem chain current then
            Error "Task descendant cycle."
          else begin
            Hashtbl.add chain current ();
            match Hashtbl.find_opt parents current with
            | Some parent -> walk parent
            | None ->
                Error "Task descendant discovery is incomplete."
          end
        in
        walk id
      in
      let all_ids =
        Hashtbl.fold (fun id () acc -> id :: acc) ids []
      in
      (match
         List.fold_left
           (fun acc id ->
             match acc with
             | Error _ -> acc
             | Ok () -> verify id)
           (Ok ()) all_ids
       with
       | Error _ as e -> e
       | Ok () ->
           Ok
             { tut_thread_id = root_id;
               tut_created_at = root_created_at;
               tut_descendant_ids = List.sort compare all_ids })

(* The ThreadListParams descendants sends per page: ancestor
   filter set, archived as given, cursor threaded, limit 100,
   current_account_only false, rest from list_params. *)
let descendants_list_params ~root_id ~archived ~cursor =
  { list_params with
    tlp_current_account_only = false;
    tlp_ancestor_thread_id = Some root_id;
    tlp_archived = Some archived;
    tlp_cursor = cursor;
    tlp_limit = Some 100 }

(* ---- analytics/tokens.rs ---- *)

type token_group = {
  tg_model : string; (* "Other" / dimension / "Unknown" resolved *)
  tg_counts : float option list;
    (* uncached input, cached input, output *)
  tg_total : float option;
}

type token_record = {
  tr_date : string;
  tr_groups : token_group list option;
}

type grouping = Group_by_model | Group_by_component

(* filtered_history: records outside [start, end] are
   skipped; an unparseable date errors "Invalid token report
   date." and a record with neither groups nor models
   "Token breakdown is not available in this report.".  The
   model filter drops other models.  Model grouping prefers
   a reported total when it is non-zero or components are
   missing; missing components otherwise error "Token counts
   were not reported."; every count must be a finite,
   non-negative integer or "Invalid token count.".  Days and
   keys sort (BTreeMap); totals sum the values; the unit is
   Tokens and freshness carries through as a timestamp. *)
let filtered_history ~records ~grouping ~start_date ~end_date
    ~model_filter ~updated_at =
  let days = Hashtbl.create 32 in
  let valid_date s =
    String.length s = 10 && s.[4] = '-' && s.[7] = '-'
  in
  let add_value date key amount =
    let values =
      match Hashtbl.find_opt days date with
      | Some v -> v
      | None ->
          let v = Hashtbl.create 8 in
          Hashtbl.add days date v;
          v
    in
    let current =
      Option.value (Hashtbl.find_opt values key) ~default:0.0
    in
    Hashtbl.replace values key (current +. amount)
  in
  let invalid_count count =
    (not (Float.is_finite count)) || count < 0.0
    || not (Float.is_integer count)
  in
  let rec process_records = function
    | [] -> Ok ()
    | record :: rest ->
        if not (valid_date record.tr_date) then
          Error "Invalid token report date."
        else if record.tr_date < start_date
                || record.tr_date > end_date
        then process_records rest
        else
          (match record.tr_groups with
           | None ->
               Error
                 "Token breakdown is not available in this report."
           | Some groups ->
               let rec process_groups = function
                 | [] -> process_records rest
                 | group :: more ->
                     if
                       match model_filter with
                       | Some selected -> selected <> group.tg_model
                       | None -> false
                     then process_groups more
                     else
                       let missing_components =
                         List.for_all
                           (fun c -> c = None)
                           group.tg_counts
                       in
                       (match group.tg_total with
                        | Some total
                          when grouping = Group_by_model
                               && (total <> 0.0
                                   || missing_components) ->
                            if invalid_count total then
                              Error "Invalid token count."
                            else begin
                              add_value record.tr_date
                                group.tg_model total;
                              process_groups more
                            end
                        | _ ->
                            if missing_components then
                              Error "Token counts were not reported."
                            else
                              let labels =
                                [ "Uncached input"; "Cached input";
                                  "Output" ]
                              in
                              let rec add_counts labels counts =
                                match labels, counts with
                                | [], _ | _, [] ->
                                    process_groups more
                                | label :: ls, count :: cs ->
                                    let count =
                                      Option.value count
                                        ~default:0.0
                                    in
                                    if invalid_count count then
                                      Error "Invalid token count."
                                    else begin
                                      add_value record.tr_date
                                        (if grouping
                                            = Group_by_model
                                         then group.tg_model
                                         else label)
                                        count;
                                      add_counts ls cs
                                    end
                              in
                              add_counts labels group.tg_counts)
               in
               process_groups groups)
  in
  match process_records records with
  | Error _ as e -> e
  | Ok () ->
      let dates =
        Hashtbl.fold (fun d _ acc -> d :: acc) days []
        |> List.sort compare
      in
      Ok
        { ah_unit = Unit_tokens;
          ah_updated_at = updated_at;
          ah_data =
            List.map
              (fun date ->
                let values_tbl = Hashtbl.find days date in
                let values =
                  Hashtbl.fold
                    (fun key value acc ->
                      { dv_key = key; dv_label = key;
                        dv_value = value }
                      :: acc)
                    values_tbl []
                  |> List.sort (fun a b ->
                         compare a.dv_key b.dv_key)
                in
                { ad_date = date;
                  ad_total =
                    List.fold_left
                      (fun acc v -> acc +. v.dv_value)
                      0.0 values;
                  ad_values = values })
              dates }
