(* split-view tui part: /splitview slash command plus tab
   right-click context-menu entries. Each command answers with
   a generic layout request (dispatch_result layout) carrying
   this plugin's layout renderer path; the frontend part owns
   all split rendering, the host is a generic frame client
   and owns session activation. *)

open Plugin_sdk

(* [session] is the right-clicked tab's session id (the host
   passes it as the command input): the cxu base pane. *)
let layout ?session value =
  Split_common.record_action value;
  Some
    (Json.Object
       ([
          ("split", Json.String value);
          ( "frontendRenderer",
            Json.String
              (Filename.concat
                 (Filename.dirname Sys.executable_name)
                 "frontend") );
        ]
       @
       match session with
       | Some id when id <> "" -> [ ("session", Json.String id) ]
       | _ -> []))

let direction_of_input = function
  | None -> "toggle"
  | Some input -> (
      match String.trim (String.lowercase_ascii input) with
      | "" -> "toggle"
      | "right" -> "right"
      | "left" -> "left"
      | "up" -> "up"
      | "down" -> "down"
      | "close" | "separate" -> "close"
      | "close-live" | "close-pane" -> "close-live"
      | "close-other" -> "close-other"
      | "close-left" -> "close-left"
      | "close-right" -> "close-right"
      | "preset-columns" | "columns" | "two-columns" ->
          "preset-columns"
      | "preset-rows" | "rows" | "two-rows" -> "preset-rows"
      | "maximize" -> "maximize"
      | "restore" -> "restore"
      | "reverse" -> "reverse"
      | "pick" -> "pick-right"
      | "pick-left" | "pick left" -> "pick-left"
      | "pick-right" | "pick right" -> "pick-right"
      | "pick-up" | "pick up" -> "pick-up"
      | "pick-down" | "pick down" -> "pick-down"
      | "focus" -> "focus"
      | "resize+" | "grow" -> "resize-grow"
      | "resize-" | "shrink" -> "resize-shrink"
      | "scroll-up" -> "scroll-up"
      | "scroll-down" -> "scroll-down"
      | "scroll-bottom" | "bottom" -> "scroll-bottom"
      | "toggle" -> "toggle"
      | _ -> "right")

let toast_for = function
  | "close" -> "Split closed (opencode)"
  | "close-live" -> "Split: pane closed"
  | "close-other" -> "Split: other pane closed"
  | "close-left" -> "Split: left view closed"
  | "close-right" -> "Split: right view closed"
  | "preset-columns" -> "Split: two columns"
  | "preset-rows" -> "Split: two rows"
  | "maximize" -> "Split: pane maximized (F8 restore)"
  | "restore" -> "Split: pane restored"
  | "reverse" -> "Split: panes reversed"
  | "pick-left" -> "Split left: choose a conversation"
  | "pick-right" -> "Split right: choose a conversation"
  | "pick-up" -> "Split up: choose a conversation"
  | "pick-down" -> "Split down: choose a conversation"
  | "toggle" -> "Split view toggled"
  | "focus" -> "Split: focused other pane"
  | "resize-grow" -> "Split: main pane wider (alt+arrows)"
  | "resize-shrink" -> "Split: main pane narrower (alt+arrows)"
  | "scroll-up" -> "Split: other pane scrolled up"
  | "scroll-down" -> "Split: other pane scrolled down"
  | "scroll-bottom" -> "Split: other pane at bottom"
  | direction -> "Split " ^ direction

let split_command ~key ~title ?slash_name ?context_menu ?(arguments=false) direction =
  {
    (default_tui_command ~key) with
    id = Some key;
    title = Some title;
    description = Some "Split the current session into two panes";
    slash_name;
    slash_arguments = arguments;
    context_menu;
    run =
      (fun input ->
        let value =
          match direction with
          | Some fixed -> fixed
          | None -> direction_of_input input
        in
        Ok [ toast_for value ]);
    run_layout =
      (fun input ->
        let value =
          match direction with
          | Some fixed -> fixed
          | None -> direction_of_input input
        in
        (* fixed-direction commands are the right-click menu:
           their input is the clicked tab's session id *)
        let session =
          match direction with Some _ -> input | None -> None
        in
        layout ?session value);
  }

let () =
  serve_tui
    {
      id = "split-view.tui";
      commands =
        [
          split_command ~key:"split-view.split" ~title:"Split view"
            ~slash_name:"splitview" ~arguments:true None;
          (* /opencode: switch back to the original single-pane
             opencode layout, any time *)
          split_command ~key:"split-view.opencode"
            ~title:"Back to opencode" ~slash_name:"opencode"
            (Some "close");
          (* cxu pane context menu order: Split left/right/up/
             down (each opens Search conversations), Maximize
             pane, Restore pane, Close pane, then the rest *)
          split_command ~key:"split-view.left" ~title:"Split left"
            ~context_menu:"Split left" (Some "pick-left");
          split_command ~key:"split-view.right" ~title:"Split right"
            ~context_menu:"Split right" (Some "pick-right");
          split_command ~key:"split-view.up" ~title:"Split up"
            ~context_menu:"Split up" (Some "pick-up");
          split_command ~key:"split-view.down" ~title:"Split down"
            ~context_menu:"Split down" (Some "pick-down");
          split_command ~key:"split-view.maximize"
            ~title:"Maximize pane" ~context_menu:"Maximize pane"
            (Some "maximize");
          split_command ~key:"split-view.restore"
            ~title:"Restore pane" ~context_menu:"Restore pane"
            (Some "restore");
          split_command ~key:"split-view.close-pane"
            ~title:"Close pane" ~context_menu:"Close pane"
            (Some "close-live");
          (* cxu splitView menu labels verbatim (en pack):
             Separate View, Close Left/Right View, Reverse
             Views, Two columns / Two rows presets. The 3+
             presets (Left 1 - Right 2, grids) need the
             recursive layout tree; see README known gap. *)
          split_command ~key:"split-view.reverse"
            ~title:"Reverse Views" ~context_menu:"Reverse Views"
            (Some "reverse");
          split_command ~key:"split-view.close-left"
            ~title:"Close Left View"
            ~context_menu:"Close Left View" (Some "close-left");
          split_command ~key:"split-view.close-right"
            ~title:"Close Right View"
            ~context_menu:"Close Right View" (Some "close-right");
          split_command ~key:"split-view.preset-columns"
            ~title:"Two columns" ~context_menu:"Two columns"
            (Some "preset-columns");
          split_command ~key:"split-view.preset-rows"
            ~title:"Two rows" ~context_menu:"Two rows"
            (Some "preset-rows");
          split_command ~key:"split-view.focus"
            ~title:"Focus other pane" ~context_menu:"Focus other pane"
            (Some "focus");
          split_command ~key:"split-view.close" ~title:"Separate View"
            ~context_menu:"Separate View" (Some "close");
          split_command ~key:"split-view.grow" ~title:"Grow main pane"
            ~context_menu:"Grow main pane" (Some "resize-grow");
          split_command ~key:"split-view.shrink"
            ~title:"Shrink main pane" ~context_menu:"Shrink main pane"
            (Some "resize-shrink");
          split_command ~key:"split-view.scroll-up"
            ~title:"Scroll other pane up"
            ~context_menu:"Scroll other pane up" (Some "scroll-up");
          split_command ~key:"split-view.scroll-down"
            ~title:"Scroll other pane down"
            ~context_menu:"Scroll other pane down" (Some "scroll-down");
        ];
      toasts = [];
      slots = [ "append:sidebar.content" ];
      slot_texts =
        [
          ( "append",
            "sidebar.content",
            "split-view: right-click Split left/right/up/down + Search conversations, Maximize pane (F8), /splitview pick|maximize|restore|reverse|close-left|close-right|columns|rows|focus, F6 focus, alt+arrows resize, /opencode back" );
        ];
      on_cleanup = (fun () -> ());
    }
