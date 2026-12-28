(* Shared skin state/theme for the codex-skin plugin's server
   and tui processes. Skin only: this plugin never rewrites the
   system prompt or tool descriptions. Legacy state files may
   carry a "prompt" field from older versions; it is ignored. *)

let state_path () =
  let config =
    match Sys.getenv_opt "XDG_CONFIG_HOME" with
    | Some dir when dir <> "" -> dir
    | _ ->
        Filename.concat
          (Option.value (Sys.getenv_opt "HOME") ~default:".")
          ".config"
  in
  Filename.concat (Filename.concat config "opencode") "codex-skin.json"

type state = { skin : bool }

let read_state () =
  try
    let channel = open_in_bin (state_path ()) in
    let content =
      really_input_string channel (in_channel_length channel)
    in
    close_in channel;
    match Json.parse content with
    | Ok json ->
        { skin = Json.find "skin" json = Some (Json.Bool true) }
    | Error _ -> { skin = false }
  with _ -> { skin = false }

let write_state state =
  let path = state_path () in
  let dir = Filename.dirname path in
  (try Unix.mkdir (Filename.dirname dir) 0o755 with _ -> ());
  (try Unix.mkdir dir 0o755 with _ -> ());
  let channel = open_out_bin path in
  output_string channel
    (Json.to_string
       (Json.Object [ ("skin", Json.Bool state.skin) ])
    ^ "\n");
  close_out channel

(* Codex TUI look, expressed as a v1 theme document: terminal
   default-ish dark background, blue accent (codex style.rs
   #63A8F8), ANSI green/red/yellow status tones, muted gray. *)
let theme_document =
  match
    Json.parse
      {|{"$schema":"https://opencode.ai/theme.json","defs":{"bg":"#0d0d0d","panel":"#161616","element":"#1e1e1e","border":"#2a2a2a","fg":"#e6e6e6","muted":"#8a8a8a","blue":"#63a8f8","green":"#4caf7d","red":"#e06c60","yellow":"#d9a13b","cyan":"#56b6c2"},"theme":{"primary":"blue","secondary":"cyan","accent":"blue","error":"red","warning":"yellow","success":"green","info":"blue","text":"fg","textMuted":"muted","background":"bg","backgroundPanel":"panel","backgroundElement":"element","border":"border","borderActive":"blue","borderSubtle":"border","diffAdded":"green","diffRemoved":"red","diffContext":"muted","diffHunkHeader":"blue","diffHighlightAdded":"green","diffHighlightRemoved":"red","diffAddedBg":"#14301f","diffRemovedBg":"#3a1a16","diffContextBg":"panel","diffLineNumber":"muted","diffAddedLineNumberBg":"#10241a","diffRemovedLineNumberBg":"#2c1411","markdownText":"fg","markdownHeading":"blue","markdownLink":"cyan","markdownLinkText":"blue","markdownCode":"cyan","markdownBlockQuote":"muted","markdownEmph":"yellow","markdownStrong":"fg","markdownHorizontalRule":"muted","markdownListItem":"blue","markdownListEnumeration":"blue","markdownImage":"cyan","markdownImageText":"blue","markdownCodeBlock":"fg","syntaxComment":"muted","syntaxKeyword":"blue","syntaxFunction":"cyan","syntaxVariable":"fg","syntaxString":"green","syntaxNumber":"yellow","syntaxType":"cyan","syntaxOperator":"muted","syntaxPunctuation":"fg"}}|}
  with
  | Ok document -> document
  | Error _ -> Json.Object []

(* The Codex TUI layout itself lives in frontend.ml, the
   plugin's own renderer process (see CODEX-TUI-PARITY.md);
   no layout descriptor is sent to the host anymore. *)
