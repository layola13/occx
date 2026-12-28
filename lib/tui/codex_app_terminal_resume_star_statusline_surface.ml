(* OSC 7577 terminal-resume registration, model-welcome
   starfield and statusline provider picker surface.
   Upstream: app/terminal_resume.rs (10 residual
   declarations), app/model_welcome/star.rs (10) and
   app/statusline_picker.rs (9) non-test bodies at 52baeae.
   Host filesystem/terminal effects are explicit plans;
   report framing, star math and picker wording follow
   upstream.  The resume token never appears in plans or
   debug output.  ococ overlap: mini/mini_live shapes
   registered only; registration, welcome animation and
   provider discovery policy are codex surface. *)

(* ---- app/terminal_resume.rs ---- *)

(* Stay within the minimum full sequence size supported by
   OSC 7577 terminals. *)
let max_report_bytes = 2048
let framing_bytes = String.length "\x1b]7577;:mac=\x1b\\" + 64

type launch = {
  executable : string;
  no_daemon : bool;
}

(* Launch::new validation (token checked, never stored in
   this surface record): unix only, no control characters in
   the executable path, token 22..=64 of [A-Za-z0-9_-]. *)
let launch_valid ~is_unix ~executable ~token =
  let token_ok =
    let len = String.length token in
    len >= 22 && len <= 64
    && (let rec go i =
          i >= len
          || (let c = token.[i] in
              (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
              || (c >= '0' && c <= '9') || c = '_' || c = '-')
             && go (i + 1)
        in
        go 0)
  in
  let executable_ok =
    let rec go i =
      i >= String.length executable
      || (Char.code executable.[i] >= 32
          && Char.code executable.[i] <> 127 && go (i + 1))
    in
    go 0
  in
  is_unix && executable_ok && token_ok

(* configure_terminal_resume: the native executable captured
   at startup, so a new shell's PATH cannot select another
   CLI or interpreter. *)
let configure_terminal_resume ~can_report ~token_present
    ~executable_present ~valid =
  can_report && token_present && executable_present && valid

(* uses_default_home: a restored shell may lose a command-
   local CODEX_HOME; the default directory can itself be a
   symlink, while explicit overrides are canonicalized. *)
let uses_default_home ~codex_home ~user_home ~canonical_default =
  let default = user_home ^ "/.codex" in
  default = codex_home || canonical_default = Some codex_home

type write_access = {
  server_cwd : string;
  server_roots : string list;
  local_profile_differs : bool;
}

type session_facts = {
  confirmed_permissions_present : bool;
  thread_settings_confirmed : bool;
  cwd_matches_server : bool;
  roots_match_server : bool;
  profile_differs : bool;
}

(* WriteAccess::for_session: an embedded client can have a
   richer profile than the server's projection; a pending
   edit can differ from permissions still in force. *)
let write_access_for_session facts ~server_cwd ~server_roots =
  if
    facts.confirmed_permissions_present
    && facts.thread_settings_confirmed && facts.cwd_matches_server
    && facts.roots_match_server
  then
    Some
      { server_cwd; server_roots;
        local_profile_differs = facts.profile_differs }
  else None

let path_starts_with path prefix =
  String.length path >= String.length prefix
  && String.sub path 0 (String.length prefix) = prefix

type installation_facts = {
  exe_in_project : bool;
  exe_in_any_root : bool;
  full_disk_write : bool;
  can_write_exe : bool;
  can_write_exe_parent : bool;
}

(* allows_installation: exclude project installations and
   known write grants; the terminal must still verify file
   identity when it restores the pane after Codex exits. *)
let allows_installation facts =
  not
    (facts.exe_in_project || facts.exe_in_any_root
     || facts.full_disk_write || facts.can_write_exe
     || facts.can_write_exe_parent)

type reporter = {
  path : string option;
  grants_count : int;
  watching : bool;
  eligible : bool;
  reported : (string * string) option;
  invalidated : bool;
}

let reporter_new =
  { path = None; grants_count = 0; watching = false; eligible = false;
    reported = None; invalidated = false }

let reporter_invalidate reporter =
  { reporter with path = None; eligible = false; invalidated = true }

(* update_from_app candidate gate: every side thread must be
   live with a lockable store and confirmed grants; a running
   turn only keeps an existing registration with unchanged
   grants (it can still write to roots removed next turn). *)
let resume_candidate_ok ~parent_grant ~side_threads_ok ~running
    ~grants_changed ~registered_is_parent =
  parent_grant && side_threads_ok
  && not (running && (grants_changed || not registered_is_parent))

let probe_initial_delay_ms = 100
let probe_max_delay_seconds = 30

let probe_next_delay_ms delay =
  min (delay * 2) (probe_max_delay_seconds * 1000)

(* update(): a new path, or first activity while ineligible
   and unwatched, restarts the save probe and clears the old
   record while checking. *)
let reporter_update_needed reporter ~path ~has_activity =
  path <> reporter.path
  || ((not reporter.eligible) && (not reporter.watching) && has_activity)

(* check_save *)
let check_save reporter probe_result =
  match probe_result with
  | None -> None
  | Some eligible -> Some { reporter with eligible }

(* publish body: pid/time, base64 argv (executable, resume,
   id, optional --no-daemon), optional cwd only when it fits
   the report budget; clear body otherwise.  Only the
   SHA-256 digest of "body:token" goes on the terminal. *)
let publish_body ~pid ~time ~argv_encoded ~cwd_encoded ~body_len =
  let body =
    Printf.sprintf "pid=%d:time=%d:" pid time
    ^ (match argv_encoded with
       | [] -> "clear=1"
       | args -> "argv=" ^ String.concat "," args)
  in
  match cwd_encoded with
  | Some encoded
    when framing_bytes + body_len + String.length ":cwd="
         + String.length encoded
         <= max_report_bytes ->
      body ^ ":cwd=" ^ encoded
  | _ -> body

let publish_report ~body ~mac_hex = "\x1b]7577;" ^ body ^ ":mac=" ^ mac_hex ^ "\x1b\\"

(* publish() no-op and commit rules. *)
let publish_needed reporter ~target =
  not (reporter.reported = target
       && ((not reporter.invalidated) || target = None))

let publish_commit reporter ~target ~report_len ~write_ok =
  if report_len <= max_report_bytes && write_ok then
    { reporter with reported = target; invalidated = false }
  else reporter

(* ---- app/model_welcome/star.rs ---- *)

let star_width = 60
let star_height = 15
let star = 41
let drift = 4.4
let turn_seconds = 3.0
let morph = 1.9
let bits = [| 1; 8; 2; 16; 4; 32; 64; 128 |]

let noise seed =
  let mix seed =
    let seed = Int32.logxor seed (Int32.shift_right_logical seed 16) in
    Int32.mul seed 0x45d9f3bl
  in
  let seed = mix (mix seed) in
  let value = Int32.logxor seed (Int32.shift_right_logical seed 16) in
  Int64.to_float
    (Int64.logand (Int64.of_int32 value) 0xffffffffL)
  /. 4294967296.0

type star_style =
  | Reset_bold
  | Cyan
  | Dim
  | Indexed_style of int
  | Rgb_style of int * int * int

let dark_ramp =
  [| 63; 63; 27; 27; 27; 27; 27; 27; 27; 69; 69; 69; 69; 33; 33; 69;
     68; 68; 68; 68; 75; 75; 75; 75; 75; 75; 75; 117; 117; 117; 117;
     117; 117; 117; 117; 116; 116; 116; 116; 159; 159 |]

type color_level = True_color | Ansi256 | Ansi16 | Unknown_level

(* palette(): index STAR is always bold reset; fixed xterm
   blues avoid a color search per frame. *)
let palette_style level ~light index =
  if index = star then Reset_bold
  else
    match level with
    | Ansi16 -> if index > 30 then Reset_bold else Cyan
    | Unknown_level -> if index > 30 then Reset_bold else Dim
    | Ansi256 ->
        if light then Indexed_style (if index < 29 then 25 else 17)
        else Indexed_style dark_ramp.(index)
    | True_color ->
        let t = float_of_int index /. 30.0 in
        let r, g, b =
          if light then (24.0, 100.0 -. (55.0 *. t), 170.0 -. (45.0 *. t))
          else (35.0 +. (90.0 *. t), 75.0 +. (130.0 *. t), 240.0)
        in
        Rgb_style (int_of_float r, int_of_float g, int_of_float b)

(* star(): a long vertical pair, shorter side rays and four
   fine diagonal spikes. *)
let star_shape a b radius =
  let r = Float.hypot a b /. radius in
  let ray =
    min (abs_float a)
      (abs_float ((0.5 *. abs_float a) -. (0.866 *. abs_float b)))
  in
  (r < 0.70
   && ray < 0.52 +. (radius *. 0.25 *. ((1.0 -. r) ** 4.0)))
  || (r < 1.23
      && abs_float a < 0.56 +. (0.95 *. ((1.23 -. r) ** 4.0)))
  || (r < 0.85 && abs_float b < 0.58)

(* Ten 16x21 digits followed by a five-dot-wide decimal
   point; each digit occupies eight Braille cells, then one
   space, two dots between glyphs.  Rows extracted verbatim
   from upstream DIGITS. *)
let digits =
  [| "\226\160\128\226\163\180\226\163\190\226\161\191\226\162\191\226\163\183\226\163\166\226\160\128 \226\160\128\226\160\128\226\163\128\226\163\180\226\163\191\226\163\183\226\160\128\226\160\128 \226\160\128\226\163\180\226\163\190\226\161\191\226\162\191\226\163\183\226\163\166\226\161\128 \226\162\128\226\163\180\226\163\190\226\160\191\226\160\191\226\163\183\226\163\166\226\161\128 \226\160\128\226\160\128\226\160\128\226\162\128\226\163\190\226\163\191\226\161\134\226\160\128 \226\160\128\226\163\191\226\163\191\226\163\191\226\163\191\226\163\191\226\163\191\226\160\128 \226\160\128\226\162\160\226\163\182\226\161\191\226\160\191\226\163\191\226\163\166\226\161\128 \226\160\176\226\163\191\226\163\191\226\163\191\226\163\191\226\163\191\226\163\191\226\163\183 \226\160\128\226\163\180\226\163\190\226\161\191\226\162\191\226\163\183\226\163\166\226\160\128 \226\162\128\226\163\180\226\163\190\226\160\191\226\160\191\226\163\183\226\163\166\226\160\128 \226\160\128\226\160\128\226\160\128"; "\226\163\188\226\163\191\226\160\131\226\160\128\226\160\128\226\160\152\226\163\191\226\163\167 \226\160\128\226\160\152\226\160\191\226\160\139\226\163\191\226\163\191\226\160\128\226\160\128 \226\160\184\226\160\191\226\160\129\226\160\128\226\160\128\226\160\136\226\163\191\226\161\135 \226\160\152\226\160\155\226\160\129\226\160\128\226\160\128\226\162\136\226\163\191\226\161\135 \226\160\128\226\160\128\226\163\160\226\163\191\226\160\191\226\163\191\226\161\135\226\160\128 \226\162\160\226\163\191\226\163\135\226\163\128\226\163\128\226\161\128\226\160\128\226\160\128 \226\162\160\226\163\191\226\160\143\226\162\128\226\163\128\226\160\136\226\160\137\226\160\129 \226\160\128\226\160\128\226\160\128\226\160\128\226\160\128\226\163\184\226\163\191\226\160\131 \226\160\184\226\163\191\226\161\135\226\160\128\226\160\128\226\162\184\226\163\191\226\161\135 \226\162\184\226\163\191\226\160\128\226\160\128\226\160\128\226\160\136\226\163\191\226\161\135 \226\160\128\226\160\128\226\160\128"; "\226\163\191\226\161\143\226\160\128\226\160\128\226\160\128\226\160\128\226\162\185\226\163\191 \226\160\128\226\160\128\226\160\128\226\160\128\226\163\191\226\163\191\226\160\128\226\160\128 \226\160\128\226\160\128\226\160\128\226\160\128\226\163\160\226\163\190\226\161\191\226\160\131 \226\160\128\226\160\128\226\160\128\226\163\182\226\163\191\226\163\191\226\163\191\226\161\129 \226\160\128\226\163\180\226\163\191\226\160\139\226\160\128\226\163\191\226\161\135\226\160\128 \226\162\184\226\163\191\226\161\191\226\160\159\226\160\187\226\162\191\226\163\183\226\161\132 \226\162\184\226\163\191\226\163\182\226\160\191\226\160\191\226\162\191\226\163\182\226\161\128 \226\160\128\226\160\128\226\160\128\226\160\128\226\163\176\226\163\191\226\160\131\226\160\128 \226\162\128\226\163\189\226\163\191\226\163\191\226\163\191\226\163\191\226\163\175\226\161\128 \226\160\152\226\163\191\226\163\166\226\163\164\226\163\164\226\163\190\226\163\191\226\161\135 \226\160\128\226\160\128\226\160\128";
     "\226\162\191\226\163\191\226\161\128\226\160\128\226\160\128\226\162\128\226\163\191\226\161\191 \226\160\128\226\160\128\226\160\128\226\160\128\226\163\191\226\163\191\226\160\128\226\160\128 \226\160\128\226\160\128\226\163\160\226\163\190\226\161\191\226\160\139\226\160\128\226\160\128 \226\162\128\226\163\128\226\160\128\226\160\128\226\160\128\226\160\136\226\163\191\226\163\183 \226\163\190\226\163\191\226\163\183\226\163\182\226\163\182\226\163\191\226\163\183\226\163\182 \226\162\128\226\163\128\226\160\128\226\160\128\226\160\128\226\160\128\226\163\191\226\163\183 \226\162\184\226\163\191\226\160\129\226\160\128\226\160\128\226\160\128\226\163\191\226\161\135 \226\160\128\226\160\128\226\160\128\226\163\176\226\163\191\226\160\143\226\160\128\226\160\128 \226\163\190\226\163\191\226\160\129\226\160\128\226\160\128\226\160\136\226\163\191\226\163\183 \226\160\128\226\160\128\226\160\137\226\160\155\226\160\139\226\162\160\226\163\191\226\160\135 \226\160\128\226\160\128\226\160\128"; "\226\160\136\226\162\191\226\163\183\226\163\166\226\163\180\226\163\190\226\161\191\226\160\129 \226\160\128\226\160\128\226\160\128\226\160\128\226\163\191\226\163\191\226\160\128\226\160\128 \226\162\176\226\163\191\226\163\191\226\163\175\226\163\164\226\163\164\226\163\164\226\161\132 \226\160\152\226\162\191\226\163\183\226\163\164\226\163\164\226\163\182\226\161\191\226\160\131 \226\160\128\226\160\137\226\160\137\226\160\137\226\160\137\226\163\191\226\161\143\226\160\129 \226\160\152\226\162\191\226\163\183\226\163\166\226\163\180\226\163\190\226\161\191\226\160\131 \226\160\136\226\162\191\226\163\183\226\163\164\226\163\164\226\163\182\226\161\191\226\160\131 \226\160\128\226\160\128\226\163\176\226\163\191\226\160\143\226\160\128\226\160\128\226\160\128 \226\160\152\226\162\191\226\163\183\226\163\164\226\163\164\226\163\182\226\161\191\226\160\131 \226\160\152\226\162\191\226\163\183\226\163\164\226\163\180\226\163\191\226\160\143\226\160\128 \226\163\190\226\163\191\226\161\134"; "\226\160\128\226\160\128\226\160\136\226\160\137\226\160\137\226\160\129\226\160\128\226\160\128 \226\160\128\226\160\128\226\160\128\226\160\128\226\160\137\226\160\137\226\160\128\226\160\128 \226\160\136\226\160\137\226\160\137\226\160\137\226\160\137\226\160\137\226\160\137\226\160\129 \226\160\128\226\160\128\226\160\136\226\160\137\226\160\137\226\160\137\226\160\128\226\160\128 \226\160\128\226\160\128\226\160\128\226\160\128\226\160\128\226\160\137\226\160\129\226\160\128 \226\160\128\226\160\128\226\160\136\226\160\137\226\160\137\226\160\129\226\160\128\226\160\128 \226\160\128\226\160\128\226\160\136\226\160\137\226\160\137\226\160\129\226\160\128\226\160\128 \226\160\128\226\160\128\226\160\136\226\160\137\226\160\128\226\160\128\226\160\128\226\160\128 \226\160\128\226\160\128\226\160\136\226\160\137\226\160\137\226\160\137\226\160\128\226\160\128 \226\160\128\226\160\128\226\160\137\226\160\137\226\160\137\226\160\128\226\160\128\226\160\128 \226\160\136\226\160\137\226\160\128" |]

(* glyphs(): gpt-X.Y-... only, single digits around the dot. *)
let glyphs model =
  let prefix = "gpt-" in
  if
    String.length model < String.length prefix
    || String.sub model 0 (String.length prefix) <> prefix
  then None
  else
    let rest =
      String.sub model (String.length prefix)
        (String.length model - String.length prefix)
    in
    match String.index_opt rest '-' with
    | None -> None
    | Some dash ->
        let version = String.sub rest 0 dash in
        if String.length version = 3 && version.[1] = '.' then
          let digit c =
            if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
            else None
          in
          (match (digit version.[0], digit version.[2]) with
           | Some left, Some right -> Some [ left; 10; right ]
           | _ -> None)
        else None

let turn_rotate angle u v =
  let s = sin angle in
  let c = cos angle in
  ((c *. u) +. (s *. v), (c *. v) -. (s *. u))

(* unpack(): Braille cell dots to dot coordinates. *)
let unpack x y dots =
  let points = ref [] in
  Array.iteri
    (fun k bit ->
      if dots land bit <> 0 then
        points := ((2 * x) + (k mod 2), (4 * y) + (k / 2)) :: !points)
    bits;
  List.rev !points

(* pairs(): repeat points on the smaller side so every
   source and destination has a partner. *)
let pairs from_list to_list =
  let from_array = Array.of_list from_list in
  let to_array = Array.of_list to_list in
  let n = max (Array.length from_array) (Array.length to_array) in
  if n = 0 then []
  else
    List.init n (fun i ->
        ( from_array.(i * Array.length from_array / n),
          to_array.(i * Array.length to_array / n) ))

let smoothstep t =
  let t = max 0.0 (min 1.0 t) in
  t *. t *. (3.0 -. (2.0 *. t))

(* render() timing: blossom flight is DRIFT+TURN seconds,
   otherwise 2.4s; next frame 50ms while entering, else
   200ms. *)
let welcome_seconds ~has_blossom =
  if has_blossom then drift +. turn_seconds else 2.4

let welcome_next_frame_ms ~entrance_ms ~duration_ms =
  match entrance_ms with
  | Some time when time < duration_ms -> min 50 (duration_ms - time)
  | _ -> 200

let welcome_angle ~has_blossom ~remaining ~seconds =
  let frac_pi_2 = Float.pi /. 2.0 in
  if has_blossom then
    frac_pi_2 *. ((remaining /. turn_seconds) ** 1.4)
  else frac_pi_2 *. ((remaining /. seconds) ** 3.0)

(* ---- app/statusline_picker.rs ---- *)

let picker = "statusline-providers"

type discovery_failures = {
  servers : string list;
  omitted : int;
  inventory : string option;
}

let discovery_failures_default =
  { servers = []; omitted = 0; inventory = None }

let discovery_failure_reason = function
  | `Timed_out -> "no result by the 5-second discovery deadline"
  | `Request_failed -> "request failed"

let label_sanitize text =
  String.map
    (fun c -> if c = '\n' || c = '\t' then ' ' else c)
    text

let take_chars count text =
  if String.length text <= count then text
  else String.sub text 0 count

(* record_server: keep four named failures, count the rest. *)
let record_server failures ~server ~error =
  if List.length failures.servers < 4 then
    { failures with
      servers =
        failures.servers
        @ [ take_chars 80 (label_sanitize server) ^ ": "
            ^ discovery_failure_reason error ^ "." ] }
  else { failures with omitted = failures.omitted + 1 }

(* into_details *)
let discovery_into_details failures =
  if failures.servers = [] && failures.inventory = None then None
  else
    let lines =
      (match failures.inventory with
       | Some reason -> [ "Global provider inventory: " ^ reason ^ "." ]
       | None -> [])
      @ failures.servers
      @ (if failures.omitted > 0 then
           [ Printf.sprintf "Additional affected servers: %d."
               failures.omitted ]
         else [])
    in
    Some (String.concat "\n" lines)

type provider_row = {
  row_name : string;
  row_description : string;
  row_current : bool;
  row_disabled : bool;
}

(* provider_row: title or saved tool name, plugin suffix,
   (Unavailable) while offline or undiscovered. *)
let provider_row ~title ~plugin_label ~saved_server ~saved_tool
    ~selected ~offline ~worker_running =
  let name = match title with Some title -> title | None -> label_sanitize saved_tool in
  let name =
    match plugin_label with
    | Some plugin -> name ^ " \194\183 " ^ plugin
    | None -> name
  in
  let name =
    if offline || ((not worker_running) && title = None) then
      name ^ " (Unavailable)"
    else name
  in
  { row_name = name;
    row_description =
      label_sanitize (saved_server ^ " / " ^ saved_tool);
    row_current = selected; row_disabled = offline }

let default_status_line_name = "Default status line"
let picker_title = "Select a status line provider"

let picker_subtitle ~offline ~worker_running =
  if offline then
    Some "Plugin providers are unavailable while disconnected."
  else if worker_running then
    Some "Discovering MCP status line providers\226\128\166"
  else None

(* applies_to: the picker may open before the displayed
   thread receives its ID; first thread seen sticks. *)
let applies_to ~picker_backend ~backend ~picker_thread ~thread =
  if picker_backend <> backend then (false, picker_thread)
  else
    let picker_thread =
      match picker_thread with Some _ -> picker_thread | None -> thread
    in
    (picker_thread = thread, picker_thread)

(* open_statusline_picker gate and worker spawn decision. *)
let open_statusline_picker ~custom_enabled ~offline =
  if not custom_enabled then `Skip
  else if offline then `Open_without_worker
  else `Open_with_worker

(* statusline_picker_for staleness: wrong scan, view gone,
   feature disabled or thread/backend mismatch all drop the
   picker. *)
let statusline_picker_for ~scan_matches ~view_present ~custom_enabled
    ~applies =
  scan_matches && view_present && custom_enabled && applies

(* finish_statusline_discovery sort: title, then id. *)
let sort_providers providers =
  List.sort
    (fun (title_a, id_a) (title_b, id_b) ->
      match String.compare title_a title_b with
      | 0 -> String.compare id_a id_b
      | other -> other)
    providers

let save_selection_error_prefix = "Failed to save status line selection: "

(* choose_statusline_provider gate: offline or unknown
   non-selected providers cannot be chosen. *)
let choose_provider_ok ~offline ~provider_present ~is_selected =
  not (offline || ((not provider_present) && not is_selected))
