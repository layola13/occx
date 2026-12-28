(* Dot, markdown, streaming and notification surface.
   Upstream: dot/cell.rs, dot/mod.rs,
   dot/transport/automation.rs, dot/typing.rs,
   markdown_copy/block.rs,
   markdown_render/{inline_directives,math,mermaid,
   preferences,web_links}.rs, streaming/{code_fence,mod}.rs,
   ui_tree/render/{cache,trace}.rs, notifications/{bel,mod}.rs,
   reactive/task.rs, render/highlight_streaming.rs non-test
   bodies at 52baeae.  Host effects are explicit plans;
   wording follows upstream.  ococ overlap: tui_message
   shapes registered only; no replacement. *)

(* Upstream declarations transcribed: TypingIndicator,
   LoadedRoom, ReplyFocus, label_text, automation_labels,
   from_payload, recover_user, Kind, followup_labels,
   InlineDirectives, MAX_MATH_BYTES, MathMarkdown,
   has_closing_fence, RENDERING, for_session, DOCUMENT_LINKS,
   set_document_links, with_document_links,
   hide_transcript_destination, style_bare_links,
   OpenCodeFence, QueuedLine, PreparedUiTree, retained_layout,
   traced_layout, BelBackend, PostNotification,
   DesktopNotificationBackend, for_method, poll_result,
   StreamingCodeHighlighter, HighlightedCode *)

(* ---- dot/cell.rs / mod.rs ---- *)

type typing_indicator = {
  ti_label : string;
  ti_started_at : float;
  ti_motion : string;
  ti_frames : string;
}

type loaded_room = {
  lr_client : string;
  lr_profile : string;
  lr_initial : (string * string) option;
}

type reply_focus = Messages | Composer

(* ---- dot/transport/automation.rs ---- *)

(* Sanitized, whitespace-collapsed label text; empty is
   None. *)
let dot_label_text = function
  | None -> None
  | Some value ->
      let words =
        String.split_on_char ' ' value
        |> List.filter (fun word -> word <> "")
      in
      (match words with
       | [] -> None
       | _ -> Some (String.concat " " words))

(* A cached room may outlive a manager grant or revocation;
   this read never opens a DM.  Without automation read
   access it returns; otherwise pages of 100 from
   tbo/{dot}/automations fill known label slots, stopping
   at no cursor or when every label is filled. *)
let automation_labels_plan ~can_read =
  if can_read then
    (100, "tbo/{dot}/automations",
     `Page_until_cursor_done_or_all_labels_filled)
  else (100, "", `Return_ok)

(* ---- dot/typing.rs ---- *)

(* Only user-sourced payloads with a member id and valid
   progress parse.  An inline object label (validated emoji
   from the image, else inline emoji; first non-blank
   sanitized text/short_text) lasts 6s; otherwise typing
   (default true) shows the default label for 30s with tool
   typing, else 8s. *)
let typing_from_payload_plan ~role ~has_member ~progress_ok
    ~inline_object ~tool_typing ~typing =
  if role <> "user" || (not has_member) || not progress_ok
  then None
  else if inline_object then Some (`Inline_label, 6)
  else
    Some
      ( (if typing then `Default_label else `No_label),
        if tool_typing then 30 else 8 )

(* Recovery records the viewer's own undeleted user message
   only when a latest user is already tracked. *)
let typing_recover_user_plan ~has_latest ~is_viewer ~role
    ~deleted =
  has_latest && is_viewer && role = "user" && not deleted

(* ---- markdown_copy/block.rs ---- *)

type markdown_block_kind =
  | Paragraph
  | Heading of string
  | Code
  | Quote
  | List
  | Item
  | Table

(* ---- markdown_render/inline_directives.rs ---- *)

(* Preserve source Markdown when copying, replacing only
   recognized codex-followup directives with their labels;
   no marker or no labelled directive borrows the input.
   Parsing enables strikethrough, tables and tasklists. *)
let followup_labels_plan ~has_marker ~replacements =
  if (not has_marker) || replacements = 0 then `Borrowed
  else `Owned_with_labels_substituted

(* Offset-preserving Markdown plus the original, fully
   parsed directive metadata. *)
type inline_directives = {
  id_input : string;
  id_markdown : string;
  id_directives : ((int * int) * string) list;
}

(* ---- markdown_render/math.rs ---- *)

let max_math_bytes = 4096

type math_markdown = {
  mm_markdown : string;
  mm_pending_start : int option;
  mm_display_ranges : (int * int) list;
  mm_replacements : ((int * int) * string) list;
}

(* ---- markdown_render/mermaid.rs ---- *)

(* CommonMark emits an End event even at EOF; a real closer
   is outside the last Text event.  The block must start
   with a backtick/tilde run and the suffix after content,
   trimmed of space/tab/CR/LF, must end with at least as
   many of the same marker. *)
let has_closing_fence_plan ~block ~suffix =
  let trim_end s =
    let rec go i =
      if i > 0 && List.mem s.[i - 1] [ ' '; '\t'; '\r'; '\n' ]
      then go (i - 1)
      else String.sub s 0 i
    in
    go (String.length s)
  in
  if block = "" then false
  else
    let marker = block.[0] in
    if marker <> '`' && marker <> '~' then false
    else
      let opening =
        let rec count i =
          if i < String.length block && block.[i] = marker
          then count (i + 1)
          else i
        in
        count 0
      in
      let suffix = trim_end suffix in
      let closing =
        let rec count i =
          if i > 0 && suffix.[i - 1] = marker then count (i - 1)
          else i
        in
        String.length suffix - count (String.length suffix)
      in
      closing >= opening

(* ---- markdown_render/preferences.rs ---- *)

(* RENDERING is a LazyLock<RwLock<TuiRendering>> default;
   DOCUMENT_LINKS an AtomicU8 starting Disabled (relaxed
   stores; a thread-local set under cfg(test)). *)
let markdown_rendering_default = "TuiRendering::default()"

let document_links_state : string ref = ref "Disabled"

let document_links_for_session ~mode ~enabled =
  if not enabled then "Disabled"
  else if mode = "Cloud" then "Cloud"
  else "Local"

let set_document_links mode = document_links_state := mode

(* Use the source transcript's policy for the synchronous
   paint and its layout cache: same mode renders directly,
   otherwise the previous mode restores on drop. *)
let with_document_links_plan ~previous ~mode =
  if previous = mode then `Render_directly
  else `Set_render_restore_previous

(* Reader destinations hide under any document-links mode
   but Disabled, which uses the web-link rule. *)
let hide_transcript_destination_plan ~mode =
  if mode <> "Disabled" then `Reader_rule else `Web_rule

(* ---- markdown_render/web_links.rs ---- *)

(* Give detected links the same affordance as explicit
   Markdown links, preserving surrounding text: web links
   start after the prefix, hidden bare-file ranges become
   document links with markdown source offsets, all links
   sort by column, and graphemes inside a link take the
   patched link style with same-style spans merged. *)
let style_bare_links_plan ~web_links ~hidden_file_links =
  let links = web_links @ hidden_file_links in
  (List.sort compare links, links <> [])

(* ---- streaming/{code_fence,mod}.rs ---- *)

(* An append-only fence whose original source is identical
   to pulldown-cmark's code text; the highlighter initializes
   only if another chunk arrives, avoiding duplicate work
   on one-shot fences. *)
type open_code_fence = {
  ocf_marker : char;
  ocf_marker_len : int;
  ocf_language : string;
  ocf_content_start : int;
  ocf_source_len : int;
  ocf_theme_revision : int;
  ocf_highlighter : string option;
}

type queued_line = {
  ql_line : string;
  ql_enqueued_at : float;
}

(* ---- ui_tree/render/{cache,trace}.rs ---- *)

type prepared_ui_tree = {
  put_root : string option;
  put_measured : ((int * int) * (int * int)) option ref;
  put_retained : ((int * int) * string) option ref;
}

(* A shorter viewport can reuse the layout only if all its
   rows fit; expansion can expose clipped content, so
   recompute on width change, height below the layout
   height, or height above the previous bounds. *)
let retained_layout_plan ~previous ~bounds ~layout_height =
  match previous with
  | None -> `Recompute
  | Some (prev_width, prev_height) ->
      if
        prev_width <> fst bounds
        || snd bounds < layout_height
        || snd bounds > prev_height
      then `Recompute
      else `Reuse

(* Traced layout runs a fresh pass and collects slots from
   the root at path "0" when a root exists. *)
let traced_layout_plan ~has_root =
  if has_root then `Layout_and_collect_slots_from_root
  else `Layout_only

(* ---- notifications/{bel,mod}.rs ---- *)

type bel_backend = Bel_backend

(* Command emitting a BEL desktop notification. *)
type post_notification = Post_notification

type desktop_notification_backend =
  | Osc of string
  | Bel of bel_backend

(* Auto picks OSC 9 when detected, else BEL; explicit
   methods map directly. *)
let notification_backend_for_method ~method_ ~osc9_detected =
  match method_ with
  | "Auto" -> if osc9_detected then Osc "Osc9" else Bel Bel_backend
  | "Osc9" -> Osc "Osc9"
  | "Osc777" -> Osc "Osc777"
  | _ -> Bel Bel_backend

(* ---- reactive/task.rs ---- *)

let reactive_poll_result_plan = `Poll_unpin_with_context

(* ---- render/highlight_streaming.rs ---- *)

(* Retains only Syntect's parser state, subject to the
   ordinary highlighting limits; absent state means the
   whole fence uses the permanent plain-text fallback
   (unknown language or size limit), and the caller owns
   the rendered prefix. *)
type streaming_code_highlighter = {
  sch_state : string option;
}

type highlighted_code = {
  hc_bytes : int;
  hc_lines : int;
  hc_theme_revision : int;
  hc_syntax : string * string;
}
