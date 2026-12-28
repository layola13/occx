(* par491: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (read as text only: cli-rs dialogs/{model,free_models,
   palette,integration/mod,integration/form,go_upsell,pair,
   shell_output,error_details,agent,variant,theme_list,
   settings,experiments,rename,worktree_name}.rs, ui/{select,
   palette}.rs, local.rs cycle/cycle_favorite/move_agent/
   cycle_variant/preferred; tui component/{dialog-model,
   dialog-integration,command-palette,dialog-shell-output,
   dialog-error-details}.tsx, routes/session/index.tsx
   go-upsell storage, util/error-details.ts).

   Gap fixed: the Go upsell store writes rebuilt the whole
   go-upsell.json object. "don't show again" wrote a fresh
   lastSeenAt=now alongside dontShow, and claiming the offer
   dropped every stored field besides lastSeenAt/dontShow.
   dialogs/go_upsell.rs claim/dont_show_again (like the TS
   updateGoUpsell drafts) mutate the stored object in place:
   claiming sets only lastSeenAt, dont_show_again sets only
   dontShow, a non-object draft restarts from {}. So the
   claim time that gates the next day's offer is the offer
   time, not the dismissal time, and unknown fields survive
   both writes. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par491: " ^ name)

let parse text =
  match Json.parse text with
  | Ok json -> json
  | Error _ -> failwith ("par491: unparseable fixture " ^ text)

(* --- dialogs/go_upsell.rs claim: draft["lastSeenAt"] = now --- *)

let () =
  check "claim sets only lastSeenAt, keeps dontShow and unknown fields"
    (Tui_screens.go_upsell_claim_json ~now_ms:2000.
       (parse {|{"dontShow":false,"other":1,"lastSeenAt":1000}|})
     = parse {|{"dontShow":false,"other":1,"lastSeenAt":2000}|});
  check "claim appends lastSeenAt to an empty object"
    (Tui_screens.go_upsell_claim_json ~now_ms:2000. (parse {|{}|})
     = parse {|{"lastSeenAt":2000}|});
  check "claim restarts a non-object draft from {}"
    (Tui_screens.go_upsell_claim_json ~now_ms:2000. (parse {|5|})
     = parse {|{"lastSeenAt":2000}|});
  check "claim collapses a duplicated lastSeenAt"
    (Tui_screens.go_upsell_claim_json ~now_ms:2000.
       (parse {|{"lastSeenAt":1,"x":true,"lastSeenAt":2}|})
     = parse {|{"lastSeenAt":2000,"x":true}|})

(* --- dialogs/go_upsell.rs dont_show_again: draft["dontShow"] --- *)

let () =
  check "dont show keeps the claim time, does not refresh it"
    (Tui_screens.go_upsell_dont_show_json
       (parse {|{"lastSeenAt":1000,"other":"kept"}|})
     = parse {|{"lastSeenAt":1000,"other":"kept","dontShow":true}|});
  check "dont show flips a stored false in place"
    (Tui_screens.go_upsell_dont_show_json
       (parse {|{"dontShow":false,"lastSeenAt":1000}|})
     = parse {|{"dontShow":true,"lastSeenAt":1000}|});
  check "dont show restarts a non-object draft from {}"
    (Tui_screens.go_upsell_dont_show_json (parse {|"nope"|})
     = parse {|{"dontShow":true}|})

(* --- the merged store still gates the offer as before --- *)

let () =
  let claimed =
    Tui_screens.go_upsell_claim_json ~now_ms:1_000_000. (parse {|{}|})
    |> Tui_screens.go_upsell_store_of_json
  in
  check "claimed offer is not reshown within a day"
    (not
       (Tui_screens.go_upsell_should_show
          ~now_ms:(1_000_000. +. 86_399_999.) claimed));
  check "claimed offer returns after a day"
    (Tui_screens.go_upsell_should_show
       ~now_ms:(1_000_000. +. 86_400_000.) claimed);
  let dismissed =
    Tui_screens.go_upsell_dont_show_json
      (parse {|{"lastSeenAt":1000000}|})
    |> Tui_screens.go_upsell_store_of_json
  in
  check "dont show never reshows, however old the claim"
    (not
       (Tui_screens.go_upsell_should_show
          ~now_ms:(1_000_000. +. (365. *. 86_400_000.)) dismissed));
  check "dont show keeps the original claim time in the store"
    (dismissed.Tui_screens.last_seen_at = Some 1_000_000.)
