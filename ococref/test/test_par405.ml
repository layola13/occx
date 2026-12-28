(* par405: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: util/session-title-fallback.ts, cli-rs
   tui plugins/{sidebar_footer,diffs/{viewer,view}}.rs,
   mini footers/mod.rs, ui/{form,diff}.rs; tui
   routes/session/form.tsx, mini/{prompt,session,catalog}.shared.ts).
   Sidebar toggle stays session-route only (home no-op).

   Gap fixed:
   - sidebar/session title fallback (session-title-fallback.ts
     withTimestampedFallback): the New/Child word follows
     parentID truthiness, so a session whose parentID is the
     empty string is a root and reads "New session - ...", not
     "Child session - ...". This matches sidebar_is_child and
     family_costs, which already read "" as no parent. An empty
     title is kept as-is (title ?? fallback), and a non-empty
     parentID still reads "Child". The duplicate copy in
     tui_wiring now delegates to Session.with_timestamped_fallback
     so the two surfaces cannot drift again.

   Rescanned without a change: sidebar footer directory/branch
   line and onboarding card, diff viewer action dispatch
   (close/scroll/page/half-page/first/last/hunk/file/reviewed/
   tree/single/source/view/fullscreen/help), diff header and
   card heading/body text, mini form key handling (submitting,
   escape, pageup/pagedown, editing commit, tab validation
   incl. "Acknowledge <label>", digits, external open/ack),
   mini prompt history (limit/dedupe/content filter) and
   exit/new/compact commands, form initial values / review
   display, splitAddedPatch header/body rules. Known TS/Rust
   conflicts left as-is: mini statusline empty-string parts,
   mini form unsupported check order, session form unknown
   field visibility, form label trim set; mini form submitting
   state remains the known unwired gap. *)

open Ocaml_opencode_lib

let check_eq name expected actual =
  if expected <> actual then
    failwith
      (Printf.sprintf "par405: %s: expected %S, got %S" name expected actual)

let () =
  let created = 1767225600123L in
  let stamp = "2026-01-01T00:00:00.123Z" in
  let root = Session.create ~time_created:created "ses_par405_root" in
  check_eq "no parent reads New" ("New session - " ^ stamp)
    (Session.with_timestamped_fallback root);
  let empty_parent =
    Session.create ~parentID:"" ~time_created:created "ses_par405_empty"
  in
  check_eq "empty parentID reads New" ("New session - " ^ stamp)
    (Session.with_timestamped_fallback empty_parent);
  let child =
    Session.create ~parentID:"ses_par405_root" ~time_created:created
      "ses_par405_child"
  in
  check_eq "non-empty parentID reads Child" ("Child session - " ^ stamp)
    (Session.with_timestamped_fallback child);
  let empty_title =
    Session.create ~title:"" ~parentID:"ses_par405_root"
      ~time_created:created "ses_par405_blank"
  in
  check_eq "empty title kept" ""
    (Session.with_timestamped_fallback empty_title);
  let titled =
    Session.create ~title:"Mine" ~parentID:"" ~time_created:created
      "ses_par405_titled"
  in
  check_eq "real title kept" "Mine"
    (Session.with_timestamped_fallback titled)
