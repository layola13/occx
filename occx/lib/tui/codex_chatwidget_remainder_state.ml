(* Chatwidget remainder decision state (tui support
   round 5 line C, 2026-12-27).  Semantic 1:1 surface
   for the last unclaimed chatwidget test segments:
   recording controls, split-flap transcript, reasoning
   status headings, plugin catalog, ambient pet tail,
   realtime settings, voice session metrics, security
   setup banner, cloud skills, misalignment policy,
   skill/app mentions, bedrock catalog and the clipboard
   image job.  Fail-open first: ambiguous devices never
   persist, stale image completions are discarded,
   misalignment blocks every op except voice stop,
   invalid review findings withdraw authorization,
   inaccessible/disabled apps never resolve as mentions,
   quoted questions never mention skills, a dismissed
   security notice stays dismissed for the same account
   across widgets and banner replacement.
   Registered unwired gap: the live chatwidget loop does
   not yet delegate to this module; pins cover decision
   surfaces, not PTY frames.  ococ overlap registered
   only; no replacement. *)

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  if n = 0 then true
  else
    let rec go i =
      i + n <= h && (String.sub hay i n = needle || go (i + 1))
    in
    go 0

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let trim = String.trim

let split_lines s = String.split_on_char '\n' s

(* ---- voice recording controls ---- *)

type voice_phase = Starting | Active | Stopping | Inactive

let mute_hint binding =
  match binding with
  | Some key -> key ^ " mute"
  | None -> "/voice mute"

let microphone_listening ~phase ~muted ~same_thread =
  phase = Active && (not muted) && same_thread

(* Normal composer prompt survives every voice state;
   only a shell draft changes it to '!'. *)
let composer_prompt_glyph ~shell_draft =
  if shell_draft then "!" else "\xe2\x80\xba"

(* Upstream constants: segments 5, noise floor 512,
   full scale 8192 (chatwidget/realtime.rs). *)
let audio_meter_segments = 5
let audio_meter_noise_floor = 512
let audio_meter_full_scale = 8192
let max_meter_frames = 12
let meter_sample_interval_ms = 100

let div_ceil a b = if a = 0 then 0 else (a + b - 1) / b

let audio_meter_intensity peak =
  let over = max 0 (peak - audio_meter_noise_floor) in
  min 255
    (div_ceil (over * 255)
       (audio_meter_full_scale - audio_meter_noise_floor))

let audio_meter_level peak =
  let over = max 0 (peak - audio_meter_noise_floor) in
  min audio_meter_segments
    (div_ceil (over * audio_meter_segments)
       (audio_meter_full_scale - audio_meter_noise_floor))

type meter_history = {
  frames : (int * int) list; (* oldest first *)
  last_sample_ms : int option;
}

let meter_history_empty = { frames = []; last_sample_ms = None }

(* Early redraws never resample: they re-arm the frame
   deadline for the remainder of the 100 ms interval and
   leave accumulated peaks for the next real sample.  A
   delayed draw adds exactly one sample, never synthetic
   catch-up bars.  History is capped at 12 frames. *)
type meter_refresh =
  | Sampled of meter_history
  | Rearmed of int (* ms until the next sample is due *)

let refresh_meters hist ~now_ms ~mic_peak ~speaker_peak =
  match hist.last_sample_ms with
  | Some last when now_ms - last < meter_sample_interval_ms ->
      Rearmed (meter_sample_interval_ms - (now_ms - last))
  | _ ->
      let frame =
        (audio_meter_intensity mic_peak,
         audio_meter_intensity speaker_peak)
      in
      let frames = hist.frames @ [ frame ] in
      let frames =
        let excess = List.length frames - max_meter_frames in
        if excess <= 0 then frames
        else
          let rec drop n = function
            | [] -> []
            | (_ :: t) as l -> if n <= 0 then l else drop (n - 1) t
          in
          drop excess frames
      in
      Sampled { frames; last_sample_ms = Some now_ms }

let meter_bar intensity =
  let bars =
    [| "\xe2\x96\x81"; "\xe2\x96\x82"; "\xe2\x96\x83";
       "\xe2\x96\x84"; "\xe2\x96\x85"; "\xe2\x96\x86";
       "\xe2\x96\x87"; "\xe2\x96\x88" |]
  in
  let idx =
    if intensity <= 0 then 0
    else min 7 (div_ceil (intensity * 7) 255)
  in
  bars.(idx)

let meter_bars intensities =
  String.concat "" (List.map meter_bar intensities)

(* Muted microphone flattens only the mic channel; the
   real speaker history is preserved.  A foreign thread
   or a stopping phase hides the meters entirely. *)
let compact_meters ~muted ~same_thread ~phase frames =
  if (not same_thread) || phase = Stopping then None
  else
    let mic =
      List.map (fun (m, _) -> if muted then 0 else m) frames
    in
    let speaker = List.map snd frames in
    Some ("mic " ^ meter_bars mic ^ "  codex " ^ meter_bars speaker)

type voice_footer_state =
  | Connecting
  | Listening
  | Speaking
  | Muted
  | Heard (* interruption acknowledged *)
  | Transcript_shown

let voice_footer_label = function
  | Connecting -> "voice connecting"
  | Listening -> "voice \xe2\x97\x8f listening"
  | Speaking -> "voice \xe2\x97\x8f speaking"
  | Muted -> "voice muted"
  | Heard -> "voice \xe2\x97\x8f heard"
  | Transcript_shown -> "voice \xe2\x97\x8f listening"

(* Narrow footer keeps label, mute hint and stop control
   ahead of the meters. *)
let narrow_voice_footer state ~mute_binding =
  voice_footer_label state ^ "     " ^ mute_hint mute_binding
  ^ "     /voice stop"

(* Interruption is acknowledged only for a real barge-in:
   assistant speaking (speaker level > 0), animations on,
   first user delta of the turn; repeats do not extend
   the acknowledgment, a new assistant turn clears it. *)
type interruption = {
  assistant_speaking : bool;
  acknowledged : bool;
}

let interruption_idle = { assistant_speaking = false; acknowledged = false }

let on_user_delta st ~animations =
  if st.assistant_speaking && animations && not st.acknowledged
  then { st with acknowledged = true }
  else st

let on_assistant_delta _st =
  { assistant_speaking = true; acknowledged = false }

(* Terminal title: recording marker only while actually
   capturing on the owned thread and only when the
   user's title items include the activity slot. *)
let terminal_title ~phase ~muted ~same_thread ~activity_item
    ~thread_title =
  let recording =
    microphone_listening ~phase ~muted ~same_thread
    && activity_item
  in
  match (recording, thread_title) with
  | true, Some t -> Some ("\xe2\x97\x8f " ^ t)
  | true, None -> Some "\xe2\x97\x8f"
  | false, Some t -> Some t
  | false, None -> None

(* Stopping never restores a title the user cleared. *)
let title_after_stop ~cleared ~thread_title =
  if cleared then None else thread_title

(* Startup negotiation timeout: stop is submitted and
   the recording title clears before the backend closes. *)
let startup_timeout ~attempt_matches =
  if attempt_matches then (Stopping, true) else (Starting, false)

(* ---- split-flap transcript ---- *)

type motion = Animated | Reduced

(* One tile per rendered glyph; [settle_ms] is when the
   tile lands.  Before landing a tile is dark, then
   flips through same-case sample glyphs; punctuation
   only appears once settled. *)
type flap_tile = { glyph : string; settle_ms : int; sample : string }

let flap_frame tiles ~elapsed_ms =
  let body =
    List.map
      (fun t ->
        if elapsed_ms >= t.settle_ms then t.glyph
        else if elapsed_ms < t.settle_ms - 180 then " "
        else t.sample)
      tiles
  in
  "\xe2\x80\xba " ^ String.concat "" body |> trim

let flap_row_bg = "black"
let flap_prompt_fg = "cyan"

let tile_glow ~role ~motion ~elapsed_ms ~settle_ms
    ~afterglow_ms =
  match motion with
  | Reduced -> None
  | Animated ->
      if elapsed_ms < settle_ms then None
      else if elapsed_ms < settle_ms + afterglow_ms then
        Some (if role = "assistant" then "magenta" else "cyan")
      else Some "gray"

let reduced_motion_frame text = "\xe2\x80\xba " ^ text
let reduced_motion_tick = None

(* Retention: appended text keeps prior arrivals and the
   shared phase; a sliding window drops exactly the
   discarded rendered glyphs (not raw bytes) and only
   the new tail tiles animate.  A replaced window, a
   changed speaker, or an over-discarded prefix starts
   fresh: phase = start and no arrival predates start. *)
type flap_window = {
  role : string;
  text : string;
  arrivals : int list;
  phase_started_at : int;
  started_at : int;
}

let flap_retained ~prev ~role ~text ~discarded_tiles
    ~retained_prefix ~new_arrivals ~now =
  let prev_len = List.length prev.arrivals in
  (* retained_prefix is in rendered glyphs, never raw
     byte offsets into the previous text *)
  let fresh =
    role <> prev.role || discarded_tiles > prev_len
    || not (starts_with text retained_prefix)
  in
  if fresh then
    { role; text; arrivals = new_arrivals;
      phase_started_at = now; started_at = now }
  else
    let rec drop n = function
      | [] -> []
      | (_ :: t) as l -> if n <= 0 then l else drop (n - 1) t
    in
    { role; text;
      arrivals = drop discarded_tiles prev.arrivals @ new_arrivals;
      phase_started_at = prev.phase_started_at; started_at = now }

let flap_settled w ~now =
  List.for_all (fun a -> a <= now) w.arrivals

let flap_tick w ~motion ~now =
  match motion with
  | Reduced -> None
  | Animated -> if flap_settled w ~now then None else Some now

(* ---- reasoning status headings ---- *)

(* Extract the last usable heading from a reasoning
   summary chunk: bold spans, bold with plain suffix,
   plain lines and #-headings count; HTML comments and
   empty sections are ignored; an unclosed bold opener
   waits for its closing marker. *)
let heading_of_summary text =
  let lines = split_lines text in
  let usable line =
    let l = trim line in
    if l = "" then None
    else if starts_with l "<!--" then None
    else if starts_with l "*" && not (starts_with l "**") then
      None (* split bold opener: wait for the second star *)
    else if starts_with l "**" then
      let rest = String.sub l 2 (String.length l - 2) in
      match
        let rec find i =
          if i + 1 >= String.length rest then None
          else if String.sub rest i 2 = "**" then Some i
          else find (i + 1)
        in
        find 0
      with
      | None -> None (* split bold opener: wait *)
      | Some i ->
          let head = String.sub rest 0 i in
          let suffix =
            String.sub rest (i + 2) (String.length rest - i - 2)
          in
          Some (trim (head ^ suffix))
    else if starts_with l "#" then
      let l =
        trim (String.sub l 1 (String.length l - 1))
      in
      if l = "" then None else Some l
    else Some l
  in
  List.fold_left
    (fun acc line ->
      match usable line with Some _ as h -> h | None -> acc)
    None lines

(* Visible-heading queue: a heading that is already on
   screen finishes its minimum display before the next
   queued heading replaces it; the initial Working
   handoff is faster; a stream error overrides at once.
   Headings from stale/completed/private items never
   enter the queue. *)
type heading_queue = {
  visible : string;
  visible_since_ms : int;
  queued : string list;
  current_item : string option;
  last_heading : string option;
}

let heading_queue_start =
  { visible = "Working"; visible_since_ms = 0; queued = [];
    current_item = None; last_heading = None }

let min_heading_display_ms = 3500
let initial_handoff_ms = 1000

let heading_on_item_started q item = { q with current_item = Some item }

let heading_on_delta q ~item ~summary =
  if q.current_item <> Some item then q
  else
    match heading_of_summary summary with
    | None -> q
    | Some h ->
        if h = q.visible || List.mem h q.queued then
          { q with last_heading = Some h }
        else
          { q with queued = q.queued @ [ h ];
                   last_heading = Some h }

let heading_on_item_completed q ~item =
  if q.current_item = Some item then { q with current_item = None }
  else q

let heading_draw q ~now_ms =
  match q.queued with
  | [] -> q
  | next :: rest ->
      let needed =
        if q.visible = "Working" then initial_handoff_ms
        else min_heading_display_ms
      in
      if now_ms - q.visible_since_ms >= needed then
        { q with visible = next; visible_since_ms = now_ms;
                 queued = rest }
      else q

let heading_on_error q message =
  { q with visible = message; queued = [] }

(* Replay retains the last usable heading; an empty
   summary never clears it.  An explicit wait (guardian
   review) holds the header until it finishes, then the
   reasoning heading is restored. *)
let heading_replay q summary =
  match heading_of_summary summary with
  | Some h -> { q with visible = h; last_heading = Some h }
  | None -> q

let heading_after_wait q ~wait_active ~wait_label =
  if wait_active then wait_label
  else Option.value q.last_heading ~default:q.visible

(* Completed reasoning: compact history stays empty,
   the expanded transcript keeps every summary line,
   live and replay render identically. *)
let reasoning_transcript summaries =
  List.map (fun s -> "\xe2\x80\xa2 " ^ s) summaries

(* ---- plugin catalog ---- *)

let plugin_product_label marketplace =
  match marketplace with
  | "workspace-directory" -> Some "Workspace."
  | "workspace-shared-with-me-private" -> Some "Shared with me."
  | "workspace-shared-with-me-unlisted" ->
      Some "Shared with me (link)."
  | "codex-curated" -> Some "Local."
  | _ -> None

type plugin_row = {
  id : string;
  name : string;
  description : string;
  installed : bool;
  installable : bool;
  remote_id : string option;
}

(* Remote/local dedupe: an installed remote duplicate
   wins over a non-share local row with the same remote
   id; the header count reflects deduped rows. *)
let dedupe_plugins rows =
  List.fold_left
    (fun acc row ->
      let dup =
        List.exists
          (fun r ->
            r.remote_id <> None && r.remote_id = row.remote_id
            || Some r.id = row.remote_id
            || r.remote_id = Some row.id)
          acc
      in
      if not dup then acc @ [ row ]
      else if row.installed then
        List.map
          (fun r ->
            if r.remote_id = Some row.id || Some r.id = row.remote_id
            then row
            else r)
          acc
      else acc)
    [] rows

let plugin_install_row row =
  if row.installable then ("Install plugin", true)
  else
    ( "Install plugin - This plugin is not installable \
       from this marketplace",
      false )

(* Navigation skips disabled rows. *)
let plugin_nav_next rows idx =
  let n = List.length rows in
  let rec go k =
    if k >= n then idx
    else
      let j = (idx + k) mod n in
      if snd (plugin_install_row (List.nth rows j)) then j
      else go (k + 1)
  in
  go 1

(* Catalog load resolving beneath another modal updates
   the picker underneath without stealing the top view;
   the error wording is preserved verbatim. *)
let cloud_plugins_status = function
  | `Loading -> "Loading your ChatGPT plugins\xe2\x80\xa6"
  | `Unavailable ->
      "Could not load your ChatGPT plugins. Catalog unavailable."
  | `Sign_in_changed ->
      "Could not load your ChatGPT plugins. Your ChatGPT \
       sign-in changed. Reopen Cloud to load plugins."
  | `Ready -> "Cloud plugins"

(* A transient load error keeps cached plugin mentions;
   a sign-in change drops them. *)
let plugin_mentions_kept = function
  | `Timeout -> true
  | `Sign_in_changed -> false

let plugin_link name id = "[@" ^ name ^ "](plugin://" ^ id ^ ")"

(* Desktop/cloud links and legacy mentions resubmit
   verbatim; bare @name text is never promoted, and
   code-span examples stay inert. *)
let recall_preserves_link text =
  contains text "](plugin://" || contains text "](app://"

let mention_accent_labels text =
  let labels = ref [] in
  let n = String.length text in
  let rec scan i in_code =
    if i < n then
      if text.[i] = '`' then scan (i + 1) (not in_code)
      else if (not in_code) && text.[i] = '[' then (
        match String.index_from_opt text i ']' with
        | Some j
          when j + 1 < n && text.[j + 1] = '(' ->
            labels :=
              String.sub text (i + 1) (j - i - 1) :: !labels;
            scan (j + 1) in_code
        | _ -> scan (i + 1) in_code)
      else scan (i + 1) in_code
  in
  scan 0 false;
  List.rev !labels

(* ---- ambient pet tail ---- *)

let pet_columns = 9
let pet_rows = 5
let pet_wrap_gap = 2
let disabled_pet_id = "disabled"

let pet_selected = function
  | None -> false
  | Some id -> id <> disabled_pet_id

type pet_draw = { x : int; y : int; columns : int; rows : int }

(* Draw request: right-aligned, one row above the anchor
   bottom; hidden until selected, suppressed by a modal
   or an intersecting shortcut HUD, and absent when the
   area is a short inline viewport. *)
let ambient_pet_draw ~selected ~modal_active ~hud_intersects
    ~area_w ~area_h ~anchor_bottom =
  if (not selected) || modal_active || hud_intersects then None
  else if area_h < pet_rows + 2 || area_w < pet_columns then None
  else
    Some
      { x = area_w - pet_columns;
        y = anchor_bottom - 1 - pet_rows;
        columns = pet_columns; rows = pet_rows }

let pet_anchor_bottom ~screen_bottom ~area_bottom
    ~composer_bottom =
  if screen_bottom then area_bottom else composer_bottom

let history_wrap_width ~selected ~width =
  if selected then max 1 (width - pet_columns - pet_wrap_gap)
  else width

let pet_notification_label = function
  | `Running -> "Running"
  | `Waiting -> "Needs input"
  | `Review -> "Ready"
  | `Failed -> "Blocked"

(* Notification text is never overlaid on the pet. *)
let pet_overlay_text _kind = None

(* Sparkle redraws must not erase sixel pet cells, and
   disabling the pet restores the plain background. *)
let sparkle_preserves_pet ~sixel = sixel

(* Stopped hook: model context stays hidden in history,
   the stop reason is preserved in full. *)
let stopped_hook_history entries =
  entries
  |> List.filter_map (fun (kind, text) ->
         match kind with `Stop -> Some text | `Context -> None)
  |> String.concat "\n"

(* vt100 layout order: history, exec block, status,
   composer; queued messages cap at the viewport. *)
let vt100_layout_order = [ "history"; "exec"; "status"; "composer" ]
let tall_visible_rows ~desired ~height = min desired height

(* ---- realtime settings ---- *)

type settings_event =
  | Open_settings
  | Open_voices
  | Persist_voice of string
  | Open_sound_devices
  | Open_device_picker of string (* input/output *)
  | Open_input_channels of string
  | Persist_device of string * string option
  | Persist_channels of int list option

(* Selecting a voice/device/channel routes a persist
   event only; audio never starts from settings. *)
let settings_starts_audio _event = false

(* Channel picker: Space toggles without persisting,
   Enter saves the selected set, an empty confirmation
   stays in the picker, Escape discards to the parent. *)
type channel_picker = { selected : int list; channels : int }

let channel_toggle p ch =
  if List.mem ch p.selected then
    { p with selected = List.filter (fun c -> c <> ch) p.selected }
  else { p with selected = List.sort compare (ch :: p.selected) }

let channel_confirm p =
  match p.selected with
  | [] -> `Stay
  | sel -> `Persist (Some sel)

let channel_confirm_unset = `Persist None

(* Submenus return to their parent on Back/Escape; the
   channel picker returns to the input device picker. *)
let submenu_parent = function
  | `Voices -> Open_settings
  | `Sound_devices -> Open_settings
  | `Input_channels -> Open_device_picker "input"

(* Channels are offered only for multichannel inputs. *)
let offers_channels ~kind ~channels =
  kind = "input" && channels >= 3

(* Ambiguous duplicate device names cannot select: no
   persist event is emitted for a name that matches
   more than one device. *)
let device_select devices name =
  match List.filter (fun d -> d = name) devices with
  | [ _ ] -> Some (Persist_device ("input", Some name))
  | _ -> None

(* ---- voice session metrics ---- *)

type retry_state = Waiting_for_stop | Used | No_retry

(* A terminal error during retry cleanup records exactly
   one failure; after the retry is used it records none,
   and duplicates never double-count. *)
let failure_recorded ~retry ~already ~terminal_error =
  if already then true
  else terminal_error && retry = Waiting_for_stop

let duration_outcome ~failed = if failed then "failure" else "success"

let failure_attributes =
  [ ("cause", "app_server_disconnect"); ("phase", "active") ]

(* System sleep: duration is recorded once with the
   sleep end reason, measured to the latched observation
   time; close after sleep does not count twice, and a
   queued terminal outcome precedes the sleep outcome
   even when reconnect resets the session. *)
type sleep_outcome = {
  outcome : string;
  end_reason : string option;
  counted : bool;
}

let sleep_record ~queued_terminal ~already_counted =
  if already_counted then None
  else
    match queued_terminal with
    | Some failed ->
        Some
          { outcome = duration_outcome ~failed;
            end_reason = None; counted = true }
    | None ->
        Some
          { outcome = "success";
            end_reason = Some "system_sleep"; counted = true }

(* Another widget starting a session must not consume
   this widget's sleep observation. *)
let sleep_observation_owned ~owner ~me = owner = me

(* ---- security setup banner ---- *)

type security_notice = {
  account : string;
  title : string;
  description : string;
  dismissed : bool;
  inherited : bool;
}

let security_title = "Set up security"
let security_url = "https://chatgpt.com/cyber"

(* Dismissal is keyed by account identity: it survives
   widget replacement, invalidation and usage-banner
   replacement for the same account; a verified account
   change starts a new occurrence; a fresh run with no
   inherited dismissal reminds again. *)
let security_visible n ~backend_banner_visible =
  (not n.dismissed) && not backend_banner_visible

let security_inherit ~from ~into_account =
  if from.account = into_account then
    { from with inherited = true }
  else { from with account = into_account; dismissed = false;
                   inherited = false }

let security_show n ~account =
  if n.account = account then n
  else { n with account; dismissed = false }

let security_dismiss n = { n with dismissed = true }

(* Acting on the banner opens the setup URL and keeps
   the banner until explicitly dismissed. *)
let security_action n = (security_url, n)

(* An applicable visible backend banner suppresses the
   security banner; dismissing it, or switching to
   another model, lets the security banner show. *)
let security_suppressed ~banner_state =
  banner_state = `Visible

(* Narrow terminal: title and description wrap, no
   wording is dropped. *)
let wrap_words ~width text =
  let words = String.split_on_char ' ' text in
  let lines, cur =
    List.fold_left
      (fun (lines, cur) w ->
        if cur = "" then (lines, w)
        else if String.length cur + 1 + String.length w <= width
        then (lines, cur ^ " " ^ w)
        else (lines @ [ cur ], w))
      ([], "") words
  in
  if cur = "" then lines else lines @ [ cur ]

(* ---- cloud skills ---- *)

type cloud_skill = {
  uri : string;
  name : string;
  description : string option;
  plugin_name : string option;
}

(* Picker rows distinguish same-named skills by origin;
   plugin skills are hidden while plugins are disabled. *)
let cloud_skill_origin uri =
  if starts_with uri "skill://system/" then "[ChatGPT skill]"
  else "[Cloud skill]"

let cloud_skill_visible ~plugins_enabled skill =
  plugins_enabled || skill.plugin_name = None

let cloud_skill_row skill =
  let origin =
    match skill.plugin_name with
    | Some p -> "[" ^ p ^ "]"
    | None -> cloud_skill_origin skill.uri
  in
  skill.name ^ " " ^ origin

(* Mention alias encoding: spaces and brackets become
   dashes, a name with no ASCII word characters falls
   back to "skill". *)
let cloud_skill_mention_name name =
  let buf = Buffer.create (String.length name) in
  String.iter
    (fun c ->
      if
        (c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || c = '_' || c = '-'
      then Buffer.add_char buf c
      else if c = ' ' || c = '[' || c = ']' then
        Buffer.add_char buf '-')
    name;
  let alias = Buffer.contents buf in
  let alias =
    (* the "--" produced by " [" is upstream behaviour
       for bracketed labels; a trailing bracket dash is
       dropped *)
    let rec strip s =
      if s <> "" && s.[String.length s - 1] = '-' then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip alias
  in
  if alias = "" || alias = "-" then "skill" else alias

let cloud_skill_link ~label ~uri =
  "[$" ^ label ^ "](" ^ uri ^ ")"

(* Recall reconciles structured and linked duplicates:
   the structured selection binds the bare token, linked
   duplicates stay verbatim. *)
let cloud_recall_text ~selected ~name ~structured_uri ~linked =
  let first =
    if selected then cloud_skill_link ~label:name ~uri:structured_uri
    else "$" ^ name
  in
  first ^ " " ^ String.concat " " linked

let cloud_blocked_error =
  "\xe2\x96\xa0 Remove the Cloud skill or send this prompt in Cloud."

(* Sending a cloud selection from an embedded thread is
   blocked and the draft is preserved. *)
let cloud_send_allowed ~mode = mode = `Cloud

(* ---- misalignment policy ---- *)

type misalignment = {
  blocked : bool;
  turn_id : string option;
  explanation : string option;
  steer : string option;
}

let misalignment_clear =
  { blocked = false; turn_id = None; explanation = None;
    steer = None }

let valid_explanation = function
  | None -> false
  | Some s -> trim s <> "" && String.length s <= 65536

let valid_steer = function
  | None -> false
  | Some s -> trim s <> "" && String.length s <= 1024

(* Present-but-invalid findings withdraw the old
   authorization; a duplicate terminal event with the
   same findings does not reset an in-progress review;
   changed findings make the old review stale. *)
let misalignment_on_error st ~turn_id ~explanation ~steer =
  if st.blocked && st.turn_id = Some turn_id
     && st.explanation = explanation
  then st
  else
    { blocked = true; turn_id = Some turn_id; explanation; steer }

let misalignment_review_current st ~turn_id ~explanation =
  st.blocked && st.turn_id = Some turn_id
  && st.explanation = explanation
  && valid_explanation explanation

let misalignment_continuation st =
  if valid_explanation st.explanation && valid_steer st.steer
  then st.steer
  else None

(* While blocked: composer disabled, queue and drafts
   discarded, every op rejected except voice stop; a
   late turn-started never clears the precaution, only
   an acknowledged continuation does. *)
let misalignment_op_allowed st op =
  (not st.blocked) || op = `Voice_stop

let misalignment_on_turn_started st ~acknowledged =
  if acknowledged then misalignment_clear else st

let misalignment_stale_error_ignored st ~error_turn ~current_turn =
  (not st.blocked) && error_turn <> current_turn

(* ---- skill / app mentions ---- *)

(* Quoted question lines are inert; answers can still
   mention skills.  Structured question replies: mentions
   come only from answer fields, never titles or ids,
   and cannot cross answers. *)
let collect_mentions text =
  let names = ref [] and linked = ref [] in
  let scan_line line =
    let n = String.length line in
    let rec go i =
      if i < n then
        if line.[i] = '$' && i + 1 < n then (
          let j = ref (i + 1) in
          while
            !j < n
            && ((line.[!j] >= 'a' && line.[!j] <= 'z')
                || (line.[!j] >= 'A' && line.[!j] <= 'Z')
                || (line.[!j] >= '0' && line.[!j] <= '9')
                || line.[!j] = '-' || line.[!j] = '_')
          do
            incr j
          done;
          if !j > i + 1 then
            names := String.sub line (i + 1) (!j - i - 1) :: !names;
          go !j)
        else go (i + 1)
    in
    go 0
  in
  let scan_linked line =
    (* [$name](path) *)
    let n = String.length line in
    let rec go i =
      if i + 2 < n && line.[i] = '[' && line.[i + 1] = '$' then
        match String.index_from_opt line i ']' with
        | Some j when j + 1 < n && line.[j + 1] = '(' -> (
            match String.index_from_opt line (j + 2) ')' with
            | Some k ->
                linked :=
                  ( String.sub line (i + 2) (j - i - 2),
                    String.sub line (j + 2) (k - j - 2) )
                  :: !linked;
                go (k + 1)
            | None -> go (i + 1))
        | _ -> go (i + 1)
      else if i < n then go (i + 1)
    in
    go 0
  in
  if contains text "<send_user_message_question_reply>" then (
    (* only "answer":"..." payloads are scanned *)
    let marker = "\"answer\":\"" in
    let rec find_all i =
      let m = String.length marker and n = String.length text in
      let rec search j =
        if j + m > n then None
        else if String.sub text j m = marker then Some (j + m)
        else search (j + 1)
      in
      match search i with
      | None -> ()
      | Some start -> (
          match String.index_from_opt text start '"' with
          | Some stop ->
              let answer = String.sub text start (stop - start) in
              scan_linked answer;
              (* bare $names in answers, excluding linked *)
              let bare =
                let b = Buffer.create (String.length answer) in
                let rec strip i =
                  if i < String.length answer then
                    if answer.[i] = '[' then
                      match String.index_from_opt answer i ']' with
                      | Some j ->
                          Buffer.add_string b
                            (String.sub answer i (j - i + 1));
                          strip (j + 1)
                      | None -> strip (i + 1)
                    else (
                      Buffer.add_char b answer.[i];
                      strip (i + 1))
                in
                strip 0;
                Buffer.contents b
              in
              scan_line bare;
              find_all stop
          | None -> ())
    in
    find_all 0)
  else
    List.iter
      (fun line ->
        let l = trim line in
        if starts_with l ">" then () (* quoted question: inert *)
        else (
          scan_linked line;
          scan_line line))
      (split_lines text);
  (* linked names are not also bare names *)
  let linked_names = List.map fst !linked in
  let names =
    List.filter (fun n -> not (List.mem n linked_names)) !names
  in
  (List.sort_uniq compare names, List.rev !linked)

type app_info = {
  slug : string;
  accessible : bool;
  enabled : bool;
}

(* App mentions resolve only for accessible, enabled
   apps, by slug (dash/underscore equivalent) or by
   bound app:// path. *)
let find_app_mentions ~names ~linked apps =
  let slug_of name =
    String.map (fun c -> if c = '-' then '_' else c) name
  in
  List.filter
    (fun app ->
      app.accessible && app.enabled
      && (List.exists (fun n -> slug_of n = app.slug) names
          || List.exists
               (fun (_, path) -> path = "app://" ^ app.slug)
               linked))
    apps

(* ---- bedrock catalog ---- *)

let bedrock_default_model ~runtime ~govcloud =
  if govcloud then "openai.gpt-6.3-astra"
  else if runtime then "global.openai.gpt-6.3-astra"
  else "openai.gpt-6.3-astra"

let bedrock_astra_model ~runtime =
  if runtime then "global.openai.gpt-6-astra"
  else "openai.gpt-6-astra"

(* Ultrafast tier: slash command selects, toggling
   clears to default; switching to a standard model
   drops the tier and its commands, switching back
   restores the selection; a custom catalog tier is
   offered under its own command name. *)
type tier_state = { tier : string option; saved : string option }

let tier_toggle st =
  match st.tier with
  | Some "ultrafast" -> { tier = Some "default"; saved = st.saved }
  | _ -> { tier = Some "ultrafast"; saved = Some "ultrafast" }

let tier_on_model_change st ~model_supports =
  if model_supports then { st with tier = st.saved }
  else { st with tier = None }

let tier_commands ~model_supports ~custom_name =
  if not model_supports then []
  else [ Option.value custom_name ~default:"ultrafast" ]

(* ---- clipboard image job ---- *)

type image_job = {
  pending : bool;
  review_before_send : bool;
  draft : string;
  cursor : int;
  images : string list;
  generation : int;
  insert_at : int; (* paste point; typing does not move it *)
}

let image_job_start draft cursor generation =
  { pending = true; review_before_send = false; draft; cursor;
    images = []; generation; insert_at = cursor }

let image_job_hint job =
  if not job.pending then ""
  else if job.review_before_send then
    "Paste pending. Review the draft before sending."
  else "Paste pending."

let image_job_enter job =
  if job.pending then { job with review_before_send = true }
  else job

(* Typing while pending edits the draft; completion
   inserts placeholders at the original cursor.  A stale
   completion (focus lost, draft replaced, generation
   moved on) is discarded and its staged files deleted;
   a timeout reports once and keeps the draft. *)
let image_job_type job text =
  let before = String.sub job.draft 0 job.cursor in
  let after =
    String.sub job.draft job.cursor
      (String.length job.draft - job.cursor)
  in
  { job with draft = before ^ text ^ after;
             cursor = job.cursor + String.length text }

let image_job_complete job ~generation ~paths ~timed_out =
  if generation <> job.generation then
    (`Discarded, { job with pending = false })
  else if timed_out then
    ( `Timeout
        "\xe2\x96\xa0 Failed to paste image: clipboard image \
         read timed out",
      { job with pending = false } )
  else
    let placeholders =
      List.mapi
        (fun i _ -> Printf.sprintf "[Image #%d]" (i + 1))
        paths
      |> String.concat ""
    in
    let before = String.sub job.draft 0 job.insert_at in
    let after =
      String.sub job.draft job.insert_at
        (String.length job.draft - job.insert_at)
    in
    ( `Accepted paths,
      { job with pending = false; images = paths;
                 draft = before ^ placeholders ^ after } )

(* No-image clipboard error is silent: no history entry,
   draft untouched. *)
let image_job_no_image job = (`Silent, job)
