(* par366: composer/home parity vs opencode v2.6.6
   (component/prompt/index.tsx highlight + muted,
   component/prompt/metadata.tsx muted, context/local.tsx
   agent color; read as text only). Home route, footer,
   placeholders, autocomplete and draft/history rescanned:
   already match (par350/par354/par358/par362).

   Gaps fixed:
   - shell highlight is the second categorical color at step
     400 under new designs (first when only one, selected when
     none / designs off), not always hue.purple -- a theme
     whose categorical order differs (classic light starts
     purple, orange) painted shell purple instead of orange.
   - agent color reads the categorical colors deduplicated by
     value at step 400 (new designs) or 200, indexed into the
     deduplicated list.
   - muted (leader pending) mutes the metadata row too: agent
     label takes border.base and the model text.muted, as the
     border and input already did. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par366: " ^ name)

let contains text needle =
  let n = String.length needle and m = String.length text in
  let rec go i = i + n <= m && (String.sub text i n = needle || go (i + 1)) in
  n = 0 || go 0

let fg c = Printf.sprintf "38;2;%d;%d;%d" c.Tui_theme.r c.g c.b

let scale c200 c400 = [ (200, c200); (400, c400) ]

let rgb = Tui_theme.rgb

let theme_with categorical =
  { Tui_theme.default with Tui_theme.categorical }

let make ?(new_designs = true) ?(agent_index = 0) theme =
  Tui.create ~agent:"build" ~model:"m0" ~provider:"p0" ~theme
    ~agent_index ~new_designs (Session.create_new ())

let () =
  let orange = scale (rgb 10 0 0) (rgb 20 0 0) in
  let green = scale (rgb 0 10 0) (rgb 0 20 0) in
  let blue = scale (rgb 0 0 10) (rgb 0 0 20) in
  (* shell: second categorical, not purple *)
  let tui = make (theme_with [ orange; green; blue ]) in
  check "shell second categorical" (Tui.shell_color tui = rgb 0 20 0);
  let tui = make (theme_with [ orange ]) in
  check "shell single categorical" (Tui.shell_color tui = rgb 20 0 0);
  let tui = make (theme_with []) in
  check "shell no categorical"
    (Tui.shell_color tui
    = Tui_theme.default.Tui_theme.text_action_primary.selected);
  let tui = make ~new_designs:false (theme_with [ orange; green ]) in
  check "shell designs off selected"
    (Tui.shell_color tui
    = Tui_theme.default.Tui_theme.text_action_primary.selected);
  (* agent: deduplicated colors, step by designs *)
  let dup = theme_with [ blue; blue; green ] in
  check "agent dedupe index 1"
    (Tui.agent_color (make ~agent_index:1 dup) = rgb 0 20 0);
  check "agent dedupe wraps deduped"
    (Tui.agent_color (make ~agent_index:2 dup) = rgb 0 0 20);
  check "agent step 200 designs off"
    (Tui.agent_color (make ~new_designs:false ~agent_index:1 dup)
    = rgb 0 10 0);
  check "agent override wins"
    (Tui.agent_color
       {
         (make dup) with
         Tui.agent_color_override = Some "#010203";
       }
    = rgb 1 2 3);
  (* muted metadata: agent border.base, model text.muted *)
  let tui = make (theme_with [ orange; green ]) in
  let layout =
    Tui.metadata_layout ~width:80 ~terminal_width:80 tui
  in
  let plain = Tui.metadata_segments_layout ~color:true tui layout in
  let muted =
    Tui.metadata_segments_layout ~color:true ~muted:true tui layout
  in
  let theme = Tui_theme.default in
  check "metadata agent color plain"
    (contains plain (fg (rgb 20 0 0)));
  check "metadata agent border muted"
    (contains muted (fg theme.Tui_theme.border_base)
    && not (contains muted (fg (rgb 20 0 0))));
  check "metadata model base plain"
    (contains plain (fg theme.Tui_theme.text_base));
  check "metadata model muted"
    (not (contains muted (fg theme.Tui_theme.text_base)));
  (* shell metadata label follows shell_color / muted border *)
  let shell = { tui with Tui.mode = Tui.Shell } in
  let shell_layout =
    Tui.metadata_layout ~width:80 ~terminal_width:80 shell
  in
  check "shell label second categorical"
    (contains
       (Tui.metadata_segments_layout ~color:true shell shell_layout)
       (fg (rgb 0 20 0)));
  check "shell label muted border"
    (contains
       (Tui.metadata_segments_layout ~color:true ~muted:true shell
          shell_layout)
       (fg theme.Tui_theme.border_base));
  (* prompt box border + input mute together *)
  let tui = { tui with Tui.input = "hello" } in
  let lines = Tui.prompt_lines ~color:true ~muted:true ~width:80 tui in
  let joined = String.concat "\n" lines in
  check "prompt muted border"
    (contains joined (fg theme.Tui_theme.border_base));
  check "prompt muted no agent color"
    (not (contains joined (fg (rgb 20 0 0))))
