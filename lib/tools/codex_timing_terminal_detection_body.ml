(* Adjacent timing/terminal/id/input/fs bodies,
   round 18 (tools side).  Semantic transcription of
   upstream codex-rs utils/critical-path (lib +
   sampling/review execution), direct-tool-timing
   recorder, terminal-detection (lib + color),
   utils/model-facing-id (lib + bindings +
   environment), user-input (resolved + local_media)
   and file-system (lib + find_up + nfs + local_logs
   + metadata_batch shapes).  Clocks, env reads,
   BLAKE3 and filesystem effects are injected; the
   attribution math, detection order, permutation
   structure and caps are carried here.  BLAKE3
   itself is registered for differential verify --
   the Feistel/cycle-walking structure is exact,
   the round function input encoding is transcribed
   and the hash is an injected oracle.

   ococ reuse (copy-style, no ocaml_opencode_lib
   link): Codex_json + Codex_utils_path_body +
   Codex_utils_cli_audio_body audio mime reused
   unchanged; ococ timing/terminal shapes not
   carried. *)

module Path_body = Codex_utils_path_body
module Cli_audio = Codex_utils_cli_audio_body

let starts_with = Path_body.starts_with

(* ---------- utils/critical-path ---------- *)

let critical_path_max_depth = 16_384

type work_kind =
  | Sampling
  | Compaction
  | Auto_review
  | User_wait
  | Tools_work
  | Overhead
  | Unknown_work

let work_kind_name = function
  | Sampling -> "sampling"
  | Compaction -> "compaction"
  | Auto_review -> "auto_review"
  | User_wait -> "user_wait"
  | Tools_work -> "tools"
  | Overhead -> "overhead"
  | Unknown_work -> "unknown"

(* Instants are i64 nanosecond offsets injected by
   the caller; durations saturate. *)
type instant = int64

type engine_timing = { ttft_ns : int64 option;
                       generation_ns : int64 option }

type path_durations = {
  mutable sampling_ns : int64;
  mutable sampling_engine : engine_timing option;
  mutable compaction_ns : int64;
  mutable auto_review_ns : int64;
  mutable auto_review_overhead_ns : int64 option;
  mutable user_wait_ns : int64;
  mutable tools_ns : int64;
  mutable overhead_ns : int64;
  mutable unknown_ns : int64;
}

let path_durations_default () =
  {
    sampling_ns = 0L;
    sampling_engine =
      Some { ttft_ns = Some 0L; generation_ns = Some 0L };
    compaction_ns = 0L;
    auto_review_ns = 0L;
    auto_review_overhead_ns = Some 0L;
    user_wait_ns = 0L;
    tools_ns = 0L;
    overhead_ns = 0L;
    unknown_ns = 0L;
  }

let saturating_add a b =
  let r = Int64.add a b in
  if b > 0L && r < a then Int64.max_int else r

(* record: Unknown poisons both optional subtotals. *)
let path_durations_record totals kind duration =
  if kind = Unknown_work then (
    totals.auto_review_overhead_ns <- None;
    totals.sampling_engine <- None);
  match kind with
  | Sampling ->
      totals.sampling_ns <- saturating_add totals.sampling_ns duration
  | Compaction ->
      totals.compaction_ns <-
        saturating_add totals.compaction_ns duration
  | Auto_review ->
      totals.auto_review_ns <-
        saturating_add totals.auto_review_ns duration
  | User_wait ->
      totals.user_wait_ns <-
        saturating_add totals.user_wait_ns duration
  | Tools_work ->
      totals.tools_ns <- saturating_add totals.tools_ns duration
  | Overhead ->
      totals.overhead_ns <-
        saturating_add totals.overhead_ns duration
  | Unknown_work ->
      totals.unknown_ns <- saturating_add totals.unknown_ns duration

type critical_node = {
  previous : critical_path;
  kind : work_kind;
  start_ns : instant;
  end_ns : instant;
  origin_ns : instant;
  depth : int;
}

and critical_path = critical_node option

let critical_path_empty : critical_path = None

let critical_path_end = function
  | Some node -> Some node.end_ns
  | None -> None

let critical_path_depth = function
  | Some node -> node.depth
  | None -> 0

(* latest: strictly greater end wins; ties keep self. *)
let critical_path_latest self other =
  match (critical_path_end self, critical_path_end other) with
  | Some a, Some b -> if b > a then other else self
  | None, Some _ -> other
  | _ -> self

(* append: start clamps to previous end; empty or
   inverted intervals are dropped; depth overflow
   collapses the whole path to one Unknown segment
   from the origin. *)
let rec critical_path_append path start_ns end_ns kind =
  let start_ns =
    match critical_path_end path with
    | Some prev_end -> max prev_end start_ns
    | None -> start_ns
  in
  if start_ns >= end_ns then path
  else
    let origin =
      match path with Some node -> node.origin_ns | None -> start_ns
    in
    let depth = critical_path_depth path + 1 in
    if depth > critical_path_max_depth then
      critical_path_append critical_path_empty origin end_ns
        Unknown_work
    else
      Some
        {
          previous = path;
          kind;
          start_ns;
          end_ns;
          origin_ns = origin;
          depth;
        }

let critical_path_work path start_ns end_ns kind =
  critical_path_append path start_ns end_ns kind

let critical_path_auto_review path start_ns end_ns =
  critical_path_append path start_ns end_ns Auto_review

let critical_path_sampling path start_ns end_ns =
  critical_path_append path start_ns end_ns Sampling

(* join: latest branch wins, resumed Tools segment
   starts at max(path end, join start). *)
let critical_path_join path start_ns end_ns dependency =
  let path = critical_path_latest path dependency in
  let resumed =
    max
      (Option.value (critical_path_end path) ~default:start_ns)
      start_ns
  in
  critical_path_work path resumed end_ns Tools_work

(* durations: walk newest-first, gaps between the
   requested end and node ends count as Overhead,
   the unrecorded prefix counts as Overhead. *)
let critical_path_durations path start_ns end_ns =
  let totals = path_durations_default () in
  let rec go path end_ns =
    match path with
    | None ->
        if start_ns < end_ns then
          path_durations_record totals Overhead
            (Int64.sub end_ns start_ns)
    | Some node ->
        if end_ns <= start_ns then ()
        else (
          let segment_end = min end_ns node.end_ns in
          let segment_start = max start_ns node.start_ns in
          if end_ns > node.end_ns then
            path_durations_record totals Overhead
              (Int64.sub end_ns (max start_ns node.end_ns));
          if segment_start < segment_end then
            path_durations_record totals node.kind
              (Int64.sub segment_end segment_start);
          go node.previous (min end_ns node.start_ns))
  in
  go path end_ns;
  totals

(* ReviewExecution overhead: review wall time not
   overlapped by the segment is overhead; missing
   review data poisons the optional total. *)
let review_overhead ~reviews ~segment_start ~segment_end =
  match reviews with
  | None -> None
  | Some intervals ->
      let covered =
        List.fold_left
          (fun acc (s, e) ->
            let s = max s segment_start in
            let e = min e segment_end in
            if e > s then Int64.add acc (Int64.sub e s) else acc)
          0L intervals
      in
      let segment = Int64.sub segment_end segment_start in
      Some (max 0L (Int64.sub segment covered))

(* ---------- direct-tool-timing ---------- *)

type blocking_kind = Human_wait | Review_wait | Gate_wait

let blocking_kind_name = function
  | Human_wait -> "human"
  | Review_wait -> "review"
  | Gate_wait -> "gate"

type completed_work = {
  call_id : string;
  work_ns : int64;
  human_wait_ns : int64;
  review_ns : int64;
  overhead_ns : int64;
}

(* Recorder state machine: an invocation is live
   from admission to finish; duplicate ids and late
   review drops do not complete another invocation;
   id reuse after finish gets a fresh observation;
   cancellation completes exactly once and a review
   may outlive its call; human wait takes precedence
   over reviews and overlapping waits; observed
   cached review is all overhead. *)
type invocation_state =
  | Inv_live
  | Inv_finished
  | Inv_cancelled

type invocation = {
  inv_id : string;
  mutable inv_state : invocation_state;
  mutable inv_human_wait_ns : int64;
  mutable inv_review_ns : int64;
  mutable inv_cached_review : bool;
  mutable inv_review_outlived : bool;
}

type direct_tool_timings = {
  mutable invocations : invocation list;
  mutable completed : completed_work list;
}

let direct_tool_timings_new () =
  { invocations = []; completed = [] }

let direct_tool_admit timings call_id =
  let inv =
    {
      inv_id = call_id;
      inv_state = Inv_live;
      inv_human_wait_ns = 0L;
      inv_review_ns = 0L;
      inv_cached_review = false;
      inv_review_outlived = false;
    }
  in
  timings.invocations <- inv :: timings.invocations;
  inv

let direct_tool_finish timings inv work_ns =
  if inv.inv_state <> Inv_live then None
  else (
    inv.inv_state <- Inv_finished;
    let overhead =
      if inv.inv_cached_review then inv.inv_review_ns else 0L
    in
    let done_ =
      {
        call_id = inv.inv_id;
        work_ns;
        human_wait_ns = inv.inv_human_wait_ns;
        review_ns = inv.inv_review_ns;
        overhead_ns = overhead;
      }
    in
    timings.completed <- done_ :: timings.completed;
    Some done_)

let direct_tool_cancel timings inv work_ns =
  if inv.inv_state <> Inv_live then None
  else (
    inv.inv_state <- Inv_cancelled;
    direct_tool_finish
      { timings with invocations = timings.invocations }
      { inv with inv_state = Inv_live }
      work_ns)

(* Batch timing: parallel winner retains its review
   and the shared initial path; the batch completes
   when every admitted invocation completes. *)
type tool_batch_timing = {
  batch_ids : string list;
  mutable batch_completed : string list;
}

let tool_batch_complete batch call_id =
  if
    List.mem call_id batch.batch_ids
    && not (List.mem call_id batch.batch_completed)
  then batch.batch_completed <- call_id :: batch.batch_completed;
  List.length batch.batch_completed = List.length batch.batch_ids

(* ---------- terminal-detection ---------- *)

type terminal_name =
  | Apple_terminal
  | Ghostty
  | Rex
  | Orca
  | Iterm2
  | Warp_terminal
  | Vscode
  | Wezterm
  | Kitty
  | Alacritty
  | Konsole
  | Gnome_terminal
  | Vte
  | Windows_terminal
  | Dumb
  | Unknown_terminal

type multiplexer =
  | Tmux of string option (* version *)
  | Zellij of string option

type terminal_info = {
  term_name : terminal_name;
  term_version : string option;
  multiplexer : multiplexer option;
  backend : string option; (* e.g. VTE backend *)
}

let ghostty_term = "xterm-ghostty"

let terminal_name_from_term_program value =
  let v =
    Path_body.ascii_lower value
    |> String.map (fun c ->
           if c = ' ' || c = '-' || c = '_' || c = '.' then '\x00'
           else c)
    |> String.split_on_char '\x00'
    |> String.concat ""
  in
  match v with
  | "appleterminal" -> Some Apple_terminal
  | "ghostty" -> Some Ghostty
  | "rex" -> Some Rex
  | "orca" -> Some Orca
  | "iterm" | "iterm2" | "itermapp" -> Some Iterm2
  | "warp" | "warpterminal" -> Some Warp_terminal
  | "vscode" -> Some Vscode
  | "wezterm" -> Some Wezterm
  | "kitty" -> Some Kitty
  | "alacritty" -> Some Alacritty
  | "konsole" -> Some Konsole
  | "gnometerminal" -> Some Gnome_terminal
  | "vte" -> Some Vte
  | "windowsterminal" -> Some Windows_terminal
  | "dumb" -> Some Dumb
  | _ -> None

let terminal_name_from_term term =
  if term = "dumb" then Dumb
  else if term = ghostty_term then Ghostty
  else if term = "xterm-rex" then Rex
  else if term = "wezterm" || term = "wezterm-mux" then Wezterm
  else if starts_with term "xterm-kitty" then Kitty
  else if starts_with term "alacritty" then Alacritty
  else Unknown_terminal

let format_terminal_version name version =
  match version with
  | Some v when v <> "" -> name ^ "/" ^ v
  | _ -> name

let terminal_display info =
  match info.term_name with
  | Apple_terminal ->
      format_terminal_version "Apple_Terminal" info.term_version
  | Ghostty -> format_terminal_version "Ghostty" info.term_version
  | Rex -> format_terminal_version "rex" info.term_version
  | Orca -> format_terminal_version "Orca" info.term_version
  | Iterm2 -> format_terminal_version "iTerm.app" info.term_version
  | Warp_terminal ->
      format_terminal_version "WarpTerminal" info.term_version
  | Vscode -> format_terminal_version "vscode" info.term_version
  | Wezterm -> format_terminal_version "WezTerm" info.term_version
  | Kitty -> "kitty"
  | Alacritty -> "Alacritty"
  | Konsole -> format_terminal_version "Konsole" info.term_version
  | Gnome_terminal -> "gnome-terminal"
  | Vte -> format_terminal_version "VTE" info.term_version
  | Windows_terminal -> "WindowsTerminal"
  | Dumb -> "dumb"
  | Unknown_terminal -> "unknown"

(* Environment probe: name -> value option. *)
type env_probe = string -> string option

let env_has env name = env name <> None

let env_non_empty env name =
  match env name with
  | Some v when v <> "" -> Some v
  | _ -> None

let is_tmux_term_program value =
  Path_body.ascii_lower value = "tmux"

let detect_multiplexer env =
  if env_has env "TMUX" then
    let version =
      match env_non_empty env "TERM_PROGRAM" with
      | Some tp when is_tmux_term_program tp ->
          env_non_empty env "TERM_PROGRAM_VERSION"
      | _ -> None
    in
    Some (Tmux version)
  else if env_has env "ZELLIJ" then
    Some (Zellij (env_non_empty env "ZELLIJ_VERSION"))
  else None

(* Detection order: TERM_PROGRAM (masks later
   probes), ghostty TERM, WEZTERM_VERSION, iTerm
   vars, kitty, alacritty, konsole, GNOME, VTE,
   WT_SESSION, TERM fallback.  VTE backend metadata
   is captured even when another identity wins. *)
let detect_terminal_info env =
  let multiplexer = detect_multiplexer env in
  let vte_version = env_non_empty env "VTE_VERSION" in
  let backend =
    match vte_version with
    | Some _ -> Some "VTE"
    | None -> None
  in
  let make name version =
    {
      term_name = name;
      term_version = version;
      multiplexer;
      backend =
        (if name = Vte then None else backend);
    }
  in
  match env_non_empty env "TERM_PROGRAM" with
  | Some tp
    when not (is_tmux_term_program tp) ->
      let version = env_non_empty env "TERM_PROGRAM_VERSION" in
      let name =
        Option.value (terminal_name_from_term_program tp)
          ~default:Unknown_terminal
      in
      make name version
  | _ ->
      if env "TERM" = Some ghostty_term then make Ghostty None
      else if env_has env "WEZTERM_VERSION" then
        make Wezterm (env_non_empty env "WEZTERM_VERSION")
      else if
        env_has env "ITERM_SESSION_ID"
        || env_has env "ITERM_PROFILE"
        || env_has env "ITERM_PROFILE_NAME"
      then make Iterm2 None
      else if
        env_has env "KITTY_WINDOW_ID"
        || (match env "TERM" with
            | Some t -> starts_with t "xterm-kitty"
            | None -> false)
      then make Kitty None
      else if env_has env "ALACRITTY_WINDOW_ID" then
        make Alacritty None
      else if env_has env "KONSOLE_VERSION" then
        make Konsole (env_non_empty env "KONSOLE_VERSION")
      else if env_has env "GNOME_TERMINAL_SCREEN" then
        make Gnome_terminal None
      else if vte_version <> None then make Vte vte_version
      else if env_has env "WT_SESSION" then
        make Windows_terminal None
      else
        match env_non_empty env "TERM" with
        | Some term -> make (terminal_name_from_term term) None
        | None -> make Unknown_terminal None

let is_ssh_session env =
  env_has env "SSH_CONNECTION" || env_has env "SSH_CLIENT"
  || env_has env "SSH_TTY"

let is_dev_container env info =
  info.term_name = Vscode
  && env "REMOTE_CONTAINERS" = Some "true"

let is_zellij info =
  match info.multiplexer with
  | Some (Zellij _) -> true
  | _ -> false

(* user_agent terminal segment: sanitized header
   value (visible ASCII, no separators). *)
let is_valid_header_value_char c =
  let code = Char.code c in
  code >= 0x21 && code <= 0x7e
  && not (List.mem c [ '('; ')'; '<'; '>'; '@'; ','; ';'; ':';
                       '\\'; '"'; '/'; '['; ']'; '?'; '='; '{';
                       '}' ])

let sanitize_header_value value =
  String.map
    (fun c -> if is_valid_header_value_char c then c else '_')
    value

let terminal_user_agent_segment info =
  sanitize_header_value (terminal_display info)

(* color levels *)
type stdout_color_level =
  | True_color
  | Ansi256
  | Ansi16
  | Unknown_color

let stdout_color_level_decision ~supports ~env =
  match supports with
  | None -> Unknown_color
  | Some `Has_16m -> True_color
  | Some `Has_256 -> Ansi256
  | Some `Basic ->
      if
        env "TERM" = Some ghostty_term
        && not (env_has env "FORCE_COLOR")
        && (match env "CLICOLOR_FORCE" with
            | None -> true
            | Some v -> v = "0")
      then True_color
      else Ansi16

let color_level_for_terminal level name env =
  if
    (env_has env "WT_SESSION"
     || (level = Ansi16 && name = Windows_terminal))
    && not (env_has env "FORCE_COLOR")
  then True_color
  else level

(* ---------- utils/model-facing-id ---------- *)

let model_id_version = 1
let model_id_group_size = 1000L

let decimal_width value =
  let digits =
    if value = 0L then 1
    else
      let rec go v acc =
        if v = 0L then acc else go (Int64.div v 10L) (acc + 1)
      in
      go value 0
  in
  ((digits + 2) / 3) * 3

let padded_digits value =
  let width = decimal_width value in
  let s = Int64.to_string value in
  String.make (width - String.length s) '0' ^ s

type model_facing_id = {
  salt : string;
  ordinal : int64;
  value : int64;
}

let model_facing_id_display id = id.salt ^ padded_digits id.value

type model_id_generator_state = {
  gen_version : int;
  gen_seed : int64;
  gen_salt : string;
  mutable gen_next_ordinal : int64;
}

type restore_error =
  | Unsupported_version of int
  | Invalid_salt

let restore_error_message = function
  | Unsupported_version v ->
      Printf.sprintf
        "unsupported model-facing ID generator version %d" v
  | Invalid_salt -> "a model ID salt must be nonempty"

(* Pool for an ordinal: 0..=999, then
   1000..=999999, growing by GROUP_SIZE each pool;
   the final pool ends at u64::MAX. *)
let model_id_pool ordinal =
  let rec go lo hi =
    if ordinal <= hi then (lo, hi)
    else
      let start = Int64.add hi 1L in
      let last =
        if start > Int64.div Int64.max_int model_id_group_size
        then Int64.max_int
        else
          Int64.sub (Int64.mul start model_id_group_size) 1L
      in
      go start last
  in
  go 0L (Int64.sub model_id_group_size 1L)

(* Feistel permutation structure: smallest balanced
   domain covering the pool, four rounds, cycle
   walking until the result lands inside the pool.
   Round function = injected BLAKE3 oracle over
   (seed, round, half) -- encoding transcribed in
   the differential registry. *)
let permute_structure ~round_fn ~seed ~pool:(lo, hi) ~ordinal =
  let size = Int64.add (Int64.sub hi lo) 1L in
  let bits =
    let rec go b =
      if Int64.shift_left 1L b >= size then b else go (b + 1)
    in
    go 0
  in
  let half = (bits + 1) / 2 in
  let mask = Int64.sub (Int64.shift_left 1L half) 1L in
  let feistel x =
    let left = ref (Int64.shift_right_logical x half) in
    let right = ref (Int64.logand x mask) in
    for round = 0 to 3 do
      let f =
        Int64.logand (round_fn seed round !right) mask
      in
      let new_right = Int64.logxor !left f in
      left := !right;
      right := new_right
    done;
    Int64.logor (Int64.shift_left !left half) !right
  in
  let rec walk x =
    let y = feistel x in
    if y < size then Int64.add lo y else walk y
  in
  walk (Int64.sub ordinal lo)

let model_id_fetch_next ~round_fn state =
  let ordinal = state.gen_next_ordinal in
  let pool = model_id_pool ordinal in
  let value =
    permute_structure ~round_fn ~seed:state.gen_seed ~pool
      ~ordinal
  in
  state.gen_next_ordinal <- Int64.add ordinal 1L;
  { salt = state.gen_salt; ordinal; value }

let model_id_restore state =
  if state.gen_version <> model_id_version then
    Error (Unsupported_version state.gen_version)
  else if state.gen_salt = "" then Error Invalid_salt
  else Ok state

let model_id_at ~round_fn state ordinal =
  match
    model_id_restore { state with gen_next_ordinal = ordinal }
  with
  | Error e -> Error e
  | Ok copy -> Ok (model_id_fetch_next ~round_fn copy)

(* bindings: ModelIdMap assigns aliases per key,
   stable across restore; environment ids render
   salt "environment" + padded digits. *)
let model_environment_id_display value =
  "environment" ^ padded_digits value

let registered_environment_id_of_string s = s

(* ---------- user-input ---------- *)

type local_image_preparation =
  | Image_snapshot_inline
  | Image_reference_only

type resolved_user_input =
  | Resolved_text of string
  | Resolved_image of string (* data url *)
  | Resolved_audio_file of string
  | Resolved_local_image of string

let resolved_as_text = function
  | Resolved_text t -> Some t
  | _ -> None

let resolved_is_image = function
  | Resolved_image _ | Resolved_local_image _ -> true
  | _ -> false

let resolved_is_uploaded_audio_file = function
  | Resolved_audio_file _ -> true
  | _ -> false

(* local_media snapshot: bounded read, size checked from
   metadata before reading and again after a max+1 take
   (the file may grow between the two); both failures are
   InvalidData "{kind} input exceeds {max} bytes". *)
let read_bounded_local_media_decision ~metadata_size ~max_bytes
    ~kind =
  if metadata_size > max_bytes then
    Error
      (Printf.sprintf "%s input exceeds %d bytes" kind max_bytes)
  else Ok ()

let read_bounded_local_media_post_read ~bytes_read ~max_bytes ~kind =
  if bytes_read > max_bytes then
    Error
      (Printf.sprintf "%s input exceeds %d bytes" kind max_bytes)
  else Ok ()

(* Path::extension: None for a leading-dot file name with no
   other dot, for a trailing dot it is Some "". *)
let path_extension path =
  let base =
    match String.rindex_opt path '/' with
    | Some i -> String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  match String.rindex_opt base '.' with
  | Some 0 -> None
  | Some i ->
      Some (String.sub base (i + 1) (String.length base - i - 1))
  | None -> None

(* local_media audio_mime_for_path is narrower than the
   container mime table: no mp4/oga/opus aliases here. *)
let audio_mime_for_path path =
  match path_extension path with
  | Some ext -> (
      match Path_body.ascii_lower ext with
      | "wav" -> Some "audio/wav"
      | "mp3" -> Some "audio/mpeg"
      | "m4a" -> Some "audio/mp4"
      | "webm" -> Some "audio/webm"
      | "ogg" -> Some "audio/ogg"
      | _ -> None)
  | None -> None

let image_mime_for_path path =
  match String.rindex_opt path '.' with
  | Some i -> (
      match
        Path_body.ascii_lower
          (String.sub path (i + 1) (String.length path - i - 1))
      with
      | "png" -> Some "image/png"
      | "jpg" | "jpeg" -> Some "image/jpeg"
      | "gif" -> Some "image/gif"
      | "webp" -> Some "image/webp"
      | _ -> None)
  | None -> None

(* ---------- file-system ---------- *)

let file_read_chunk_size = 1024 * 1024
let file_write_chunk_size = 1024 * 1024
let max_walk_depth = 64
let max_walk_directories = 10_000
let max_walk_entries = 50_000
let max_walk_response_bytes = 4 * 1024 * 1024
let walk_response_item_overhead_bytes = 64
let find_up_max_concurrent_probes = 256

type walk_entry_kind = Walk_file | Walk_directory | Walk_symlink
  | Walk_other

(* Walk caps (exec-server local_file_system sync_walk):
   options are validated against the maximums; hitting a cap
   truncates the outcome rather than erroring.  Entry cap
   stops the walk before counting the next entry; directory
   cap marks truncated but the entry is still listed (just
   not descended); a directory at max_depth is listed, not
   descended, with no truncation; response-byte reservation
   (path bytes + 64 overhead, errors charge path+message)
   stops the walk when it would exceed the budget.  The
   root counts as the first directory. *)
type walk_options = {
  max_depth : int;
  max_directories : int;
  max_entries : int;
  follow_directory_symlinks : bool;
  prune_hidden_directories : bool;
}

let walk_options_validate options =
  if options.max_directories = 0 || options.max_entries = 0 then
    Error "filesystem walk limits must be greater than zero"
  else if
    options.max_depth > max_walk_depth
    || options.max_directories > max_walk_directories
    || options.max_entries > max_walk_entries
  then
    Error
      (Printf.sprintf
         "filesystem walk limits exceed maximums: depth=%d, directories=%d, entries=%d"
         max_walk_depth max_walk_directories max_walk_entries)
  else Ok ()

type walk_budget = {
  mutable directories_seen : int;
  mutable entries_seen : int;
  mutable response_bytes : int;
  mutable truncated : bool;
}

let walk_budget_new () =
  {
    directories_seen = 1 (* root *);
    entries_seen = 0;
    response_bytes = 0;
    truncated = false;
  }

(* Reserve response bytes; false = truncated, stop walk. *)
let walk_reserve_response_bytes budget content_bytes =
  let item_bytes = content_bytes + walk_response_item_overhead_bytes in
  if budget.response_bytes + item_bytes > max_walk_response_bytes then begin
    budget.truncated <- true;
    false
  end
  else begin
    budget.response_bytes <- budget.response_bytes + item_bytes;
    true
  end

type walk_entry_decision =
  | Walk_stop_truncated
  | Walk_list_entry of { descend : bool }

(* One directory entry in BFS order.  [depth] is the depth of
   the containing directory (root = 0). *)
let walk_entry_decision budget options ~depth ~is_directory
    ~is_hidden ~already_visited ~path_len =
  if budget.entries_seen = options.max_entries then begin
    budget.truncated <- true;
    Walk_stop_truncated
  end
  else begin
    budget.entries_seen <- budget.entries_seen + 1;
    if not (walk_reserve_response_bytes budget path_len) then
      Walk_stop_truncated
    else
      let descend =
        if not is_directory || depth >= options.max_depth then false
        else if options.prune_hidden_directories && is_hidden then false
        else if already_visited then false
        else if budget.directories_seen = options.max_directories then begin
          budget.truncated <- true;
          false
        end
        else begin
          budget.directories_seen <- budget.directories_seen + 1;
          true
        end
      in
      Walk_list_entry { descend }
  end

type find_up_error_policy = Find_up_fail | Find_up_skip

(* find_up: probe ancestors concurrently (cap 256),
   nearest match wins, error policy decides whether
   a probe error aborts or is skipped. *)
(* NotFound is always a missing marker; other metadata
   errors follow the policy.  Probe order is ancestor-major,
   marker order within each ancestor, buffered 256. *)
type find_up_probe_outcome =
  | Find_up_found
  | Find_up_missing
  | Find_up_error of string

let find_up_classify ~policy outcome =
  match outcome with
  | Find_up_found -> Ok true
  | Find_up_missing -> Ok false
  | Find_up_error "NotFound" -> Ok false
  | Find_up_error e -> (
      match policy with
      | Find_up_fail -> Error e
      | Find_up_skip -> Ok false)

let find_up_decision ~ancestors ~probe ~policy =
  let rec go = function
    | [] -> Ok None
    | dir :: rest -> (
        match probe dir with
        | Ok true -> Ok (Some dir)
        | Ok false -> go rest
        | Error e -> (
            match policy with
            | Find_up_fail -> Error e
            | Find_up_skip -> go rest))
  in
  go ancestors

(* nfs detection decision over statfs type names. *)
let is_nfs_decision fs_type_name =
  List.mem (Path_body.ascii_lower fs_type_name)
    [ "nfs"; "nfs4"; "fuse.sshfs" ]

(* FileSystemSandboxContext decisions. *)
type fs_sandbox_context = {
  cwd_uri : string;
  has_managed_permissions : bool;
  windows_sandbox_requested : bool;
}

let should_read_from_sandbox ctx = ctx.has_managed_permissions
let should_write_into_sandbox ctx = ctx.has_managed_permissions

let windows_sandbox_is_requested ctx =
  ctx.windows_sandbox_requested

let wire_context_requires_cwd ~cwd_present = not cwd_present

(* metadata_batch: bounded concurrency, per-path
   results preserve input order, missing paths are
   None entries rather than batch errors. *)
let metadata_batch_decision results =
  List.map
    (fun r -> match r with Ok meta -> Some meta | Error _ -> None)
    results

let differential_surfaces =
  [
    "critical path duration attribution";
    "direct tool timing recorder";
    "terminal detection order";
    "terminal color level";
    "model-facing id permutation";
    "user input local media snapshot";
    "file-system walk caps";
    "find-up ancestor probe";
  ]
