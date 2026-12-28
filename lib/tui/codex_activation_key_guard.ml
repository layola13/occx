(* Activation key guard: body transcription.
   Upstream: codex-rs/tui/src/activation_key_guard.rs at
   52baeae, whole file: INITIAL_GUARD / LEGACY_REPEAT_GUARD,
   ActivationKeySuppression, ActivationKeyGuard
   (new_at, for_task_action, resume_task_input,
   extend_for_protected_view, consume, consume_at,
   is_active), plus activation_key_guard_tests.rs test as
   an executable bool function.  KeyBinding physical
   identity transcribed from key_hint.rs is_same_physical_key
   (base_key wins; BackTab = Tab; legacy Ctrl+5 = Ctrl+]);
   activation_release_may_be_paired is false off Windows
   (parameterised for the paired-release branch).
   Instants are milliseconds. *)

let initial_guard_ms = 1000
let legacy_repeat_guard_ms = 1000

type activation_key_suppression =
  | View_transition
  | Reported_repeats
  | Press_only_fallback

type key_binding = {
  code : string;
  ctrl : bool;
  base_key : char option;
}

let plain code = { code; ctrl = false; base_key = None }
let ctrl_key code = { code; ctrl = true; base_key = None }

let normalized_parts binding =
  if binding.code = "5" && binding.ctrl then ("]", true)
  else (binding.code, binding.ctrl)

let is_same_physical_key left right =
  match (left.base_key, right.base_key) with
  | Some a, Some b -> a = b
  | _ ->
      let physical_code binding =
        match fst (normalized_parts binding) with
        | "BackTab" -> "Tab"
        | code -> code
      in
      physical_code left = physical_code right

type key_event_kind = Press | Repeat | Release

type activation_key_guard = {
  key : key_binding;
  mutable block_until_ms : int;
  mutable legacy_repeat_fallback : bool;
  mutable ignore_paired_release : bool;
  mutable active : bool;
}

let new_at key now_ms reported_repeats_only =
  { key; block_until_ms = now_ms + initial_guard_ms;
    legacy_repeat_fallback = not reported_repeats_only;
    ignore_paired_release = false; active = true }

let for_task_action ?(release_may_be_paired = false) key now_ms =
  let guard = new_at key now_ms false in
  { guard with
    block_until_ms = now_ms + 1250;
    ignore_paired_release = release_may_be_paired }

let extend_for_protected_view guard now_ms =
  guard.legacy_repeat_fallback <- true;
  guard.block_until_ms <-
    max guard.block_until_ms (now_ms + initial_guard_ms)

let resume_task_input guard now_ms =
  if guard.legacy_repeat_fallback then
    extend_for_protected_view guard now_ms

let consume_at guard key kind now_ms =
  if not guard.active then false
  else if is_same_physical_key guard.key key then
    if kind = Release then (
      guard.active <- guard.ignore_paired_release;
      true)
    else
      let added_ctrl = key.ctrl && not guard.key.ctrl in
      if kind = Press
         && ((not guard.legacy_repeat_fallback) || added_ctrl)
      then (
        guard.active <- false;
        false)
      else if kind = Repeat || now_ms <= guard.block_until_ms then (
        guard.block_until_ms <-
          max guard.block_until_ms (now_ms + legacy_repeat_guard_ms);
        true)
      else (
        guard.active <- false;
        false)
  else (
    if kind = Press || kind = Repeat then guard.active <- false;
    false)

let consume guard key kind now_ms = consume_at guard key kind now_ms

let is_active guard = guard.active

(* activation_key_guard_tests.rs *)
let suppresses_activation_until_release_and_bounds_legacy_presses () =
  let start = 0 in
  let key = plain "Enter" in
  let guard = new_at key start true in
  let a =
    consume_at guard key Repeat start
    && consume_at guard key Release start
    && not (consume_at guard key Press start)
  in
  let repeat = start + 1050 in
  let b =
    List.for_all
      (fun ignore_paired_release ->
        let guard = for_task_action key start in
        guard.ignore_paired_release <- ignore_paired_release;
        consume_at guard key Press repeat
        && consume_at guard key Release repeat
        && consume_at guard key Press repeat = ignore_paired_release
        && not (consume_at guard key Press (repeat + 1001)))
      [ false; true ]
  in
  let guard = new_at key start false in
  let c =
    List.for_all
      (fun elapsed -> consume_at guard key Press (start + elapsed))
      [ 900; 1300 ]
    && not (consume_at guard key Press (start + 2301))
    && not (is_active guard)
  in
  let guard = new_at key start true in
  let modal_visible = start + 5000 in
  let held = for_task_action key start in
  resume_task_input held modal_visible;
  let d = consume_at held key Press modal_visible in
  let accept = { guard with active = guard.active } in
  resume_task_input accept modal_visible;
  let e = not (consume_at accept key Press modal_visible) in
  extend_for_protected_view guard modal_visible;
  let f =
    consume_at guard key Press modal_visible
    && consume_at guard key Release modal_visible
    && not (consume_at guard key Press modal_visible)
  in
  let guard = new_at (plain "BackTab") start true in
  let tab = plain "Tab" in
  a && b && c && d && e && f
  && consume_at guard tab Repeat start
  && consume_at guard tab Release start
  && not (is_active guard)

let upstream_tests =
  [ ( "suppresses_activation_until_release_and_bounds_legacy_presses",
      suppresses_activation_until_release_and_bounds_legacy_presses ) ]
