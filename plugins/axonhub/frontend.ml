(* axonhub frontend renderer: the dashboard. Tabs mirror
   looplj/axonhub's dashboard/analytics: Overview KPI, by Model,
   by Channel (provider), Daily series, Requests list with
   detail. Keys: tab/shift+tab switch tab, wheel scrolls,
   ctrl+t toggles the modal dashboard keyboard (1-8 tabs, j/k
   or arrows scroll/select, enter opens request detail, esc
   back, r refresh), /opencode back. Plain keys are never
   claimed outside modal, so the composer stays live underneath:
   ordinary input still goes to the model on the same session,
   /axonhub-* answers as a notice. *)
open Plugin_sdk

let muted = "138;138;138"
let base = "230;230;230"
let accent = "120;200;255"
let err = "240;100;100"

type tab = Overview | Models | Channels | Daily | Requests | Performance | Analytics | Errors

let tab = ref Overview
let scroll = ref 0
let selected = ref 0
let detail_open = ref false
let modal = ref false
let cached : (float * (Axonhub_common.record list, string) result) option ref =
  ref None

let records () =
  let now = Unix.gettimeofday () in
  match !cached with
  | Some (at, result) when now -. at < 2. -> result
  | _ ->
      let result = Axonhub_common.load () in
      cached := Some (now, result);
      result

let refresh () = cached := None

let tab_name = function
  | Overview -> "Overview"
  | Models -> "Models"
  | Channels -> "Channels"
  | Daily -> "Daily"
  | Requests -> "Requests"
  | Performance -> "Performance"
  | Analytics -> "Analytics"
  | Errors -> "Errors"

let tabs =
  [ Overview; Models; Channels; Daily; Requests; Performance; Analytics;
    Errors ]

let dashboard_lines () =
  match records () with
  | Error message -> [ "axonhub: " ^ message ]
  | Ok records -> (
      if !detail_open then
        match List.nth_opt records !selected with
        | Some record -> Axonhub_common.detail_lines record
        | None -> [ "axonhub: no such request" ]
      else
        match !tab with
        | Overview ->
            Axonhub_common.overview_lines "all" records
            @ [ "" ]
            @ Axonhub_common.group_lines ~title:"top models" ~key:(fun r ->
                  if r.Axonhub_common.provider = "" then r.model
                  else r.provider ^ "/" ^ r.model)
                "all" records
        | Models ->
            Axonhub_common.group_lines ~title:"by model" ~key:(fun r ->
                if r.Axonhub_common.provider = "" then r.model
                else r.provider ^ "/" ^ r.model)
              "all" records
        | Channels ->
            Axonhub_common.group_lines ~title:"by channel (provider)"
              ~key:(fun r -> r.Axonhub_common.provider)
              "all" records
            @ [ "" ]
            @ Axonhub_common.group_lines ~title:"by api key (credential)"
                ~key:(fun r ->
                  Axonhub_common.mask_credential r.Axonhub_common.credential)
                "all" records
        | Daily -> Axonhub_common.daily_lines "all" records
        | Requests -> Axonhub_common.requests_lines ~limit:200 records
        | Performance ->
            Axonhub_common.fastest_lines ~title:"models" ~key:(fun r ->
                if r.Axonhub_common.provider = "" then r.model
                else r.provider ^ "/" ^ r.model)
              "all" records
            @ [ "" ]
            @ Axonhub_common.fastest_lines ~title:"channels"
                ~key:(fun r -> r.Axonhub_common.provider)
                "all" records
            @ [ "" ] @ Axonhub_common.performance_lines records
        | Analytics ->
            Axonhub_common.analytics_lines ~dimension:"model" "all" records
            @ [ "" ]
            @ Axonhub_common.analytics_lines ~dimension:"channel" "all"
                records
        | Errors ->
            Axonhub_common.errors_lines "all" records
            @ [ "" ] @ Axonhub_common.success_lines "all" records)

let entry_lines ~width (kind, text) =
  let text = String.trim text in
  if text = "" then []
  else
    let fg = if kind = "error" then err else if kind = "user" then base else muted in
    let body = if kind = "user" then "› " ^ text else text in
    String.split_on_char '\n' body
    |> List.concat_map (fun line ->
           if line = "" then [ "" ]
           else
             fe_wrap width line
             |> List.map (fun l -> fe_pad width (fe_style ~fg l)))

let render json =
  let width = max 20 (fe_int "width" json) in
  let height = max 10 (fe_int "height" json) in
  let settled =
    List.concat_map (entry_lines ~width) (fe_entries "settled" json)
  in
  let header =
    let names =
      List.mapi
        (fun i name ->
          let label = Printf.sprintf "%d %s" (i + 1) (tab_name name) in
          if name = !tab && not !detail_open then "[" ^ label ^ "]"
          else " " ^ label ^ " ")
        tabs
      |> String.concat " "
    in
    [
      fe_pad width
        (fe_style ~fg:accent ~bold:true "axonhub · request statistics");
      fe_pad width (fe_style ~fg:base names);
    ]
  in
  let body = dashboard_lines () in
  let budget = max 3 (height - 8) in
  let max_scroll = max 0 (List.length body - budget) in
  scroll := max 0 (min max_scroll !scroll);
  let visible =
    body
    |> List.filteri (fun i _ -> i >= !scroll && i < !scroll + budget)
    |> List.mapi (fun i line ->
           let index = !scroll + i in
           let fg =
             if !tab = Requests && not !detail_open && index - 1 = !selected
             then accent
             else base
           in
           fe_pad width (fe_style ~fg (fe_truncate width line)))
  in
  let live = header @ visible in
  let input = fe_string "input" json in
  let cursor = fe_int "cursor" json in
  let input_line, cursor_col =
    if input = "" then
      ( fe_pad width
          ("> "
          ^ fe_style ~fg:muted
              "Ask anything, /axonhub-stats, /opencode back…"),
        2 )
    else
      ( fe_pad width ("> " ^ fe_truncate (width - 2) input),
        2 + min cursor (width - 3) )
  in
  let notice = fe_string "notice" json in
  let model =
    let provider = fe_string "provider" json in
    let model = fe_string "model" json in
    if provider = "" then model else provider ^ "/" ^ model
  in
  let hint =
    if !modal then
      if !detail_open then "esc back · ctrl+t release keys · /opencode exit"
      else if !tab = Requests then
        "1-8 tabs · j/k select · enter detail · r refresh · ctrl+t release"
      else "1-8 tabs · j/k scroll · r refresh · ctrl+t release keys"
    else "tab switch tab · ctrl+t dashboard keys · /opencode exit"
  in
  let footer =
    (if notice = "" then []
     else
       String.split_on_char '\n' notice
       |> List.filteri (fun i _ -> i < 6)
       |> List.map (fun line ->
              fe_pad width (fe_style ~fg:muted (fe_truncate width line))))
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
  tab := next;
  scroll := 0;
  detail_open := false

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
       | "1" -> switch_tab Overview
       | "2" -> switch_tab Models
       | "3" -> switch_tab Channels
       | "4" -> switch_tab Daily
       | "5" -> switch_tab Requests
       | "6" -> switch_tab Performance
       | "7" -> switch_tab Analytics
       | "8" -> switch_tab Errors
       | "tab" -> cycle_tab 1
       | "j" | "down" ->
           if !tab = Requests && not !detail_open then begin
             selected := !selected + 1;
             if !selected - !scroll > 12 then incr scroll
           end
           else incr scroll
       | "k" | "up" ->
           if !tab = Requests && not !detail_open then begin
             selected := max 0 (!selected - 1);
             if !selected < !scroll then scroll := !selected
           end
           else scroll := max 0 (!scroll - 1)
       | "enter" when !tab = Requests -> detail_open := true
       | "esc" -> detail_open := false
       | "r" -> refresh ()
       | _ -> ());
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
  else if starts "/axonhub" then begin
    let rest =
      String.trim (String.sub text 8 (String.length text - 8))
    in
    let name, arg =
      match String.index_opt rest ' ' with
      | Some i ->
          ( String.sub rest 0 i,
            Some
              (String.sub rest (i + 1) (String.length rest - i - 1)) )
      | None -> (rest, None)
    in
    (match name with
     | "" | "-stats" -> switch_tab Overview
     | "-models" -> switch_tab Models
     | "-channels" | "-keys" -> switch_tab Channels
     | "-daily" -> switch_tab Daily
     | "-requests" -> switch_tab Requests
     | "-fastest" | "-performance" | "-hourly" -> switch_tab Performance
     | "-analytics" | "-sessions" | "-projects" -> switch_tab Analytics
     | "-errors" | "-success" -> switch_tab Errors
     | "-detail" -> (
         match records () with
         | Ok records -> (
             match
               Axonhub_common.find_detail (Option.value arg ~default:"")
                 records
             with
             | Some record ->
                 selected :=
                   index_of record records |> Option.value ~default:0;
                 tab := Requests;
                 detail_open := true
             | None -> ())
         | Error _ -> ())
     | "-export" -> (
         match records () with
         | Ok records ->
             let format =
               if arg = Some "json" then "json" else "csv"
             in
             let path = Axonhub_common.write_export format records in
             ignore path
         | Error _ -> ())
     | _ -> ());
    refresh ();
    notice
      (match records () with
       | Error message -> "axonhub: " ^ message
       | Ok records ->
           if name = "-help" then Axonhub_common.help_text
           else if name = "-export" then "axonhub: exported (see config dir)"
           else
             String.concat "\n"
               (Axonhub_common.overview_lines "all" records))
  end
  else
    Json.Object
      [ ("action", Json.Object [ ("kind", Json.String "prompt") ]) ]

let () =
  serve_frontend ~name:"axonhub" ~exit_slashes:[ "opencode" ]
    ~keys:[ "ctrl+t"; "tab"; "shift+tab"; "wheel-up"; "wheel-down" ]
    ~render ~on_key ~on_command ()
