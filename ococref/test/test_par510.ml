(* par510: composer/home rescan vs opencode v2.6.6 (original
   read as text only, never compiled or run: TS routes/home.tsx,
   component/{logo,prompt/{index,autocomplete,metadata,move,
   draft-stash,local-attachment}}, prompt/{parse,display,content,
   mention,history,stash,frecency,attachment,codec,restore,
   traits,reference-completion,directory-completion,
   directory-recents}, feature-plugins/{home,prompt}/footer.tsx;
   cli-rs twins routes/home.rs, prompt/*, plugins/*_footer.rs).

   Gap fixed: metadata.tsx treats an empty variant (a configured
   variant of "", which normalizeModelVariant keeps) and an empty
   limit text as falsy -- no separator in the row, the fit
   measure, or the truncated suffix.  The port rendered
   "Build · Paid OpenCode ·   " for Some "".  The rest pins
   edge semantics probed in this lane: logo breakpoints,
   placeholder/shell-footer width gates, autocomplete caps and
   triggers, directory search shapes, and paste-fold boundaries. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par510: " ^ name)

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  m = 0 || go 0

let () =
  let session = Session.create_new ~title:"par510" () in
  let tui =
    Tui.create ~agent:"build" ~model:"paid" ~provider:"opencode"
      ~model_label:"Paid" ~provider_label:"OpenCode" ~variant:""
      ~limit_label:("", true) ~color_enabled:false session
  in
  (* metadata.tsx text()/suffix/render: "" variant and "" limit
     are falsy, so neither separator nor trailing spaces show *)
  check "empty variant/limit line"
    (Tui.metadata_line tui = "Build \u{00b7} Paid OpenCode");
  let layout = Tui.metadata_layout ~width:80 ~terminal_width:80 tui in
  check "empty variant dropped" (layout.Tui.m_variant = None);
  check "empty limit dropped" (layout.Tui.m_limit = None);
  check "empty variant/limit layout text"
    (Tui.metadata_layout_text layout = "Build \u{00b7} Paid OpenCode");
  check "empty variant/limit segments"
    (Tui.metadata_segments tui = "Build \u{00b7} Paid OpenCode");
  (* the fit measure must not count them either: at exactly the
     visible width the full candidate (provider kept) still fits *)
  let exact =
    Tui.metadata_layout
      ~width:(Tui.text_width "Build \u{00b7} Paid OpenCode")
      ~terminal_width:80 tui
  in
  check "empty variant/limit fit measure"
    (exact.Tui.m_provider = "OpenCode" && exact.Tui.m_model = "Paid");
  (* truncation suffix likewise: a long model truncates to the
     row with no dangling separator after it *)
  let long =
    { tui with Tui.model_label = "A Very Long Model Name Indeed" }
  in
  let truncated = Tui.metadata_layout ~width:24 ~terminal_width:80 long in
  check "empty variant/limit truncated suffix"
    (not (contains (Tui.metadata_layout_text truncated) "\u{00b7}  ")
    && String.ends_with ~suffix:"\u{2026}"
         (Tui.metadata_layout_text truncated));
  (* a real variant/limit still render (guard against over-drop) *)
  let real =
    { tui with Tui.variant = Some "high"; limit_label = Some ("$1 left", false) }
  in
  check "real variant/limit line"
    (Tui.metadata_line real
    = "Build \u{00b7} Paid OpenCode \u{00b7} high  $1 left");

  (* logo.tsx breakpoints: height < 12 none; width < 22 the go
     mark (3 rows); width < 44 stacked left[1..] + right (7);
     else 4 side-by-side rows *)
  let logo ~w ~h =
    Tui.logo_block ~color:false ~terminal_width:w ~terminal_height:h
      ~width:w ~height:h tui
  in
  check "logo hidden short" (logo ~w:80 ~h:11 = []);
  check "logo go rows" (List.length (logo ~w:21 ~h:12) = 3);
  check "logo stacked rows" (List.length (logo ~w:22 ~h:12) = 7);
  check "logo stacked rows 43" (List.length (logo ~w:43 ~h:20) = 7);
  check "logo wide rows" (List.length (logo ~w:44 ~h:12) = 4);

  (* placeholderText: index wraps modulo the list; shell list is
     its own; width < 44 truncates to width - 5 *)
  let home = { tui with Tui.placeholder_index = 4 } in
  check "placeholder wraps"
    (Tui.placeholder_text home
    = "Ask anything\u{2026} \"What is the tech stack of this project?\"");
  check "placeholder shell wraps"
    (Tui.placeholder_text { home with Tui.mode = Tui.Shell }
    = "Run a command\u{2026} \"git status\"");
  check "placeholder narrow width"
    (Tui.text_width (Tui.placeholder_visible ~terminal_width:43 home) <= 38);
  check "shell footer narrow" (Tui.shell_footer_hints 43 = "esc shell");
  check "shell footer wide"
    (contains (Tui.shell_footer_hints 44) "exit shell mode");

  (* display.ts triggers: a second @ with no space before it is
     no fresh trigger; a slash only opens commands at offset 0 *)
  check "mention trigger second at"
    (Tui_input.mention_trigger "@a@b" 4 = None);
  check "mention trigger after space"
    (Tui_input.mention_trigger "x @ab" 5 = Some 2);
  check "mention trigger query space"
    (Tui_input.mention_trigger "@a b" 4 = None);
  check "slash trigger inner slash"
    (Tui_input.slash_trigger "/a/b" 4 = None);
  let indented =
    Tui_input.refresh_autocomplete
      (Tui_input.of_text " /cmd")
      Tui_input.no_candidates
  in
  check "indented slash no popup" (indented.Tui_input.autocomplete = None);

  (* autocomplete.tsx options: empty search is uncapped (skills,
     references, agents, then files); a search caps the total
     at 10 including the pre-ranked files *)
  let agent_option i =
    Tui_input.completion_option ~kind:Tui_input.OAgent
      ~display:("@agent" ^ string_of_int i)
      ("agent" ^ string_of_int i)
  in
  let candidates =
    {
      Tui_input.no_candidates with
      Tui_input.agents = List.init 15 agent_option;
    }
  in
  let opened =
    Tui_input.refresh_autocomplete (Tui_input.of_text "@") candidates
  in
  check "empty search uncapped"
    (match opened.Tui_input.autocomplete with
     | Some ac -> List.length ac.Tui_input.options = 15
     | None -> false);
  let searched =
    Tui_input.refresh_autocomplete (Tui_input.of_text "@agent") candidates
  in
  check "search capped at 10"
    (match searched.Tui_input.autocomplete with
     | Some ac -> List.length ac.Tui_input.options = 10
     | None -> false);
  (* matchedAlias: exact alias beats an earlier prefix alias; a
     display already starting with /search suppresses the alias *)
  let command =
    Tui_input.completion_option ~kind:Tui_input.OCommand ~display:"/exit  "
      ~aliases:[ "quit-now"; "quit" ] "exit"
  in
  check "matched alias exact first"
    (Tui_input.matched_alias "quit" command = Some "quit");
  check "matched alias display prefix"
    (Tui_input.matched_alias "ex" command = None);

  (* directory-completion.ts search shapes *)
  check "directory search tilde"
    (Tui_input.directory_search ~root:"/proj" ~home:"/home/u" "~"
    = ("/home/u", "~/", ""));
  check "directory search tilde leaf"
    (Tui_input.directory_search ~root:"/proj" ~home:"/home/u" "~/src/ut"
    = ("/home/u/src/", "~/src/", "ut"));
  check "directory search dotdot"
    (Tui_input.directory_search ~root:"/proj/app" ~home:"/home/u" "../.."
    = ("/proj/app/../..", "../../", ""));
  check "directory search absolute"
    (Tui_input.directory_search ~root:"/proj" ~home:"/home/u" "/etc/ng"
    = ("/etc/", "/etc/", "ng"));
  check "directory search trailing slash"
    (Tui_input.directory_search ~root:"/proj" ~home:"/home/u" "src/"
    = ("/proj/src/", "src/", ""));
  (* dot-directories hide only while the leaf query is empty;
     the prefix match folds case *)
  check "directory match dot hidden"
    (not (Tui_input.directory_matches ".git" ""));
  check "directory match dot typed"
    (Tui_input.directory_matches ".git" ".g");
  check "directory match case"
    (Tui_input.directory_matches "Src" "sR");

  (* pasteInputText fold: > 150 trimmed chars or >= 3 lines,
     unless prompt.paste = "full"; the chip stores the trimmed
     text, an unfolded paste inserts the text as written *)
  let paste_of text = Tui_input.paste (Tui_input.create ()) text in
  let at150 = paste_of (String.make 150 'a') in
  check "paste 150 unfolded"
    (at150.Tui_input.pasted = [] && String.length at150.Tui_input.text = 150);
  let at151 = paste_of (String.make 151 'a') in
  check "paste 151 folded"
    (match at151.Tui_input.pasted with
     | [ chip ] -> chip.Tui_input.label = "[Pasted ~1 lines]"
     | _ -> false);
  let three = paste_of "a\nb\nc" in
  check "paste 3 lines folded"
    (match three.Tui_input.pasted with
     | [ chip ] -> chip.Tui_input.label = "[Pasted ~3 lines]"
     | _ -> false);
  let full =
    Tui_input.paste (Tui_input.create ~paste_full:true ()) "a\nb\nc"
  in
  check "paste full unfolded"
    (full.Tui_input.pasted = [] && full.Tui_input.text = "a\nb\nc");
  let padded = paste_of "  hi  " in
  check "paste unfolded keeps padding" (padded.Tui_input.text = "  hi  ");
  (* pasting the same folded text beside its chip expands it *)
  let again = Tui_input.paste three "a\nb\nc" in
  check "paste adjacent expands"
    (again.Tui_input.pasted = [] && again.Tui_input.text = "a\nb\nc ");

  print_endline "par510 ok"
