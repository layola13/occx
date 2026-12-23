(* par515: dialogs/connect/model/palette rescan vs opencode
   v2.6.6 (source read as text only, never compiled or run:
   cli-rs dialogs/{palette,model,free_models,agent,variant,
   theme_list,skill,stash,rename,highlights,worktree_name,
   working_directory,image_preview,file_changes,usage,
   usage_model,settings,experiments,status,debug,timeline,
   go_upsell}.rs, dialogs/integration/{mod,form}.rs,
   ui/{palette,select}.rs; tui component/command-palette.tsx,
   dialog-experiments.tsx).

   No provable semantic difference found in this pass: the
   areas above were rechecked against the Rust dialogs (the
   TS registry where the Rust one is a subset, e.g.
   experiments) and matched, including palette Suggested /
   session-id lookup, model search tiers, slash and variant
   search, collapsed version groups, free-models ordering,
   connect list/manage/method/form flows, and the usage
   limits arithmetic. Zero library changes; the probes below
   pin edge semantics verified during the rescan that earlier
   lines (par503/507/511) did not pin, so a later line does
   not regress them. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par515: " ^ name)

(* --- dialogs/usage.rs format_dollars --- *)
let () =
  check "dollars sub-cent" (Tui_util.format_dollars 0.0099 = "<$0.01");
  check "dollars cent" (Tui_util.format_dollars 0.01 = "$0.01");
  check "dollars negative sliver keeps sign"
    (Tui_util.format_dollars (-0.001) = "-$0.00");
  check "dollars negative zero" (Tui_util.format_dollars (-0.) = "$0");
  check "dollars rounds into grouping"
    (Tui_util.format_dollars 999.999 = "$1,000.00");
  check "dollars whole drops cents" (Tui_util.format_dollars 5. = "$5");
  check "dollars nan" (Tui_util.format_dollars Float.nan = "$NaN");
  check "dollars inf" (Tui_util.format_dollars Float.infinity = "$inf");
  check "dollars -inf"
    (Tui_util.format_dollars Float.neg_infinity = "-$inf")

(* --- dialogs/usage.rs model_usage / level / limit_scope --- *)

let budget ?(limit = 10.) ?(spent = 0.) ?(scope = "combined")
    ?(per = "set") ?(coverage = "models") ?(models = [])
    ?(vendors = []) ?input_price_at_least ?(shared = false)
    ?(resets_at = 1000) id : Usage_limits.budget =
  {
    id;
    limit;
    spent;
    scope;
    per;
    coverage;
    models;
    vendors;
    input_price_at_least;
    picked = false;
    shared;
    resets_at;
  }

let budget_model ?spent provider_id model_id name :
    Usage_limits.budget_model =
  { provider_id; model_id; name; spent }

let info budgets : Usage_limits.info =
  {
    workspace_id = "ws";
    workspace_name = None;
    usage_url = "";
    go = None;
    budgets;
  }

let limited ?(cost = [ 1. ]) ?(context = 1_000_000) () :
    Tui_screens.limited_model =
  {
    limited_id = "m1";
    limited_provider_id = "prov";
    limited_cost_input = cost;
    limited_context = context;
  }

let () =
  let entry = budget_model ~spent:9. "prov" "m1" "Model One" in
  let budgets =
    [
      (* per-model spend: 9 of 10, resets later *)
      budget ~per:"model" ~models:[ entry ] ~resets_at:5000 "a";
      (* pooled spend: 3 of 10, resets sooner *)
      budget ~spent:3. ~models:[ entry ] ~resets_at:2000 "b";
    ]
  in
  (match Tui_screens.model_usage_of (info budgets) (limited ()) None with
   | Some usage ->
       check "usage binding is closest to out" (usage.usage_left = 1.);
       check "usage resets is earliest limit"
         (usage.usage_resets_at = 2000);
       check "usage not reached" (not usage.usage_reached);
       check "usage limits binding first"
         (List.map
            (fun (item : Tui_screens.model_limit) -> item.limit_budget.id)
            usage.usage_limits
          = [ "a"; "b" ])
   | None -> check "usage present" false);
  (* a free model (every tier input 0) has no limits *)
  check "usage free model none"
    (Tui_screens.model_usage_of (info budgets)
       (limited ~cost:[ 0.; 0. ] ()) None
     = None);
  (* no cost tiers is not free *)
  check "usage costless model still limited"
    (Tui_screens.model_usage_of (info budgets) (limited ~cost:[] ()) None
     <> None);
  (* coverage=all only through Console, and Go is not Console *)
  let all = [ budget ~coverage:"all" ~spent:4. "all" ] in
  check "usage all via console"
    (Tui_screens.model_usage_of (info all) (limited ())
       (Some ("opencode", Some "opencode"))
     <> None);
  check "usage all not via go"
    (Tui_screens.model_usage_of (info all) (limited ())
       (Some ("opencode-go", Some "opencode"))
     = None);
  check "usage all not without provider"
    (Tui_screens.model_usage_of (info all) (limited ()) None = None);
  (* reached is any limit spent to its cap, left clamps at 0 *)
  let capped =
    [
      budget ~spent:12. ~models:[ entry ] "over";
      budget ~spent:1. ~models:[ entry ] "under";
    ]
  in
  match Tui_screens.model_usage_of (info capped) (limited ()) None with
  | Some usage ->
      check "usage reached any" usage.usage_reached;
      check "usage left clamped" (usage.usage_left = 0.)
  | None -> check "usage capped present" false

let () =
  let usage left reached : Tui_screens.model_usage =
    {
      usage_left = left;
      usage_reached = reached;
      usage_resets_at = 0;
      usage_limits = [];
    }
  in
  (* request = 1M context at $2/1M = $2 *)
  let model = limited ~cost:[ 2. ] () in
  let level left = Tui_screens.usage_level_of (usage left false) model in
  check "level out under one request" (level 1.99 = Tui_screens.Usage_out);
  check "level low at one request" (level 2. = Tui_screens.Usage_low);
  check "level low under three" (level 5.99 = Tui_screens.Usage_low);
  check "level plenty at three" (level 6. = Tui_screens.Usage_plenty);
  check "level reached flag wins"
    (Tui_screens.usage_level_of (usage 100. true) model
     = Tui_screens.Usage_reached);
  check "level zero left reached" (level 0. = Tui_screens.Usage_reached);
  check "level no cost is plenty"
    (Tui_screens.usage_level_of (usage 0.01 false) (limited ~cost:[] ())
     = Tui_screens.Usage_plenty)

let () =
  let scope budget workspace = Tui_screens.limit_scope budget workspace in
  check "scope each per-model"
    (scope (budget ~scope:"each" ~per:"model" "x") None = "Only you");
  check "scope shared unnamed workspace all"
    (scope (budget ~coverage:"all" ~shared:true "x") None
     = "Everyone in the workspace \u{00b7} All models");
  check "scope shared named"
    (scope (budget ~coverage:"all" ~shared:true "x") (Some "Acme")
     = "Everyone in Acme \u{00b7} All models");
  check "scope two vendors"
    (scope (budget ~vendors:[ "Anthropic"; "OpenAI" ] "x") None
     = "You and others \u{00b7} All Anthropic and OpenAI models");
  check "scope three vendors oxford"
    (scope (budget ~vendors:[ "A"; "B"; "C" ] "x") None
     = "You and others \u{00b7} All A, B, and C models");
  check "scope vendors over price"
    (scope
       (budget ~vendors:[ "A" ] ~input_price_at_least:5. "x")
       None
     = "You and others \u{00b7} A models over $5 per 1M");
  check "scope price only"
    (scope (budget ~input_price_at_least:0.5 "x") None
     = "You and others \u{00b7} Models over $0.50 per 1M");
  let models =
    List.map
      (fun name -> budget_model "prov" name name)
      [ "One"; "Two"; "Three"; "Four"; "Five" ]
  in
  check "scope model names capped"
    (scope (budget ~models "x") None
     = "You and others \u{00b7} One, Two, Three +2 more")

(* --- dialogs/settings.rs change/display --- *)
let () =
  let choice =
    Tui_dialogs.setting ~title:"Mode" ~category:"Tabs"
      ~path:[ "tabs"; "mode" ] ~description:"d"
      ~default:(Tui_dialogs.SString "a")
      ~values:
        (List.map (fun v -> Tui_dialogs.SString v) [ "a"; "b"; "c" ])
      ()
  in
  (* current not among the choices: at = -1, so +1 lands on the
     first and -1 on the second-to-last, not the last *)
  check "setting unknown current next"
    (Tui_dialogs.setting_change (Some (Tui_dialogs.SString "zzz")) choice 1
     = Some (Tui_dialogs.SString "a"));
  check "setting unknown current prev"
    (Tui_dialogs.setting_change (Some (Tui_dialogs.SString "zzz")) choice
       (-1)
     = Some (Tui_dialogs.SString "b"));
  let range =
    Tui_dialogs.setting ~title:"Speed" ~category:"Input"
      ~path:[ "scroll"; "speed" ] ~description:"d"
      ~default:(Tui_dialogs.SNumber 3.) ~step:0.25 ~min_value:0.25
      ~max_value:10. ()
  in
  (* a non-number stored value reads as NaN; Rust max/min drop
     the NaN, landing on the range minimum *)
  check "setting range non-number lands on min"
    (Tui_dialogs.setting_change (Some (Tui_dialogs.SString "x")) range 1
     = Some (Tui_dialogs.SNumber 0.25));
  check "setting range clamps at max"
    (Tui_dialogs.setting_change (Some (Tui_dialogs.SNumber 10.)) range 1
     = None);
  (* theme values sort by lowercase, stable for case twins *)
  let theme =
    Tui_dialogs.setting ~title:"Theme" ~category:"Appearance"
      ~path:[ "theme"; "name" ] ~description:"d"
      ~default:(Tui_dialogs.SString "a") ~opens_picker:true ()
  in
  check "setting theme lowercase order"
    (Tui_dialogs.setting_change ~theme_names:[ "B"; "a"; "A" ]
       (Some (Tui_dialogs.SString "a")) theme 1
     = Some (Tui_dialogs.SString "A"))

(* --- dialogs/variant.rs / skill.rs --- *)
let () =
  let dialog =
    Tui_dialogs.variant_dialog [ "high"; "default"; "high"; "default" ]
  in
  let titles =
    List.map
      (fun (item : Tui_dialog.item) -> item.title)
      (Tui_dialog.visible_options dialog)
  in
  check "variant default first, duplicates kept, default filtered"
    (titles = [ "Default"; "high"; "high" ]);
  check "variant value default"
    (Tui_dialogs.variant_value "default" = None);
  check "variant value named"
    (Tui_dialogs.variant_value "high" = Some "high")

let () =
  check "skill collapse nbsp"
    (Tui_dialogs.collapse_ws "a\u{00a0}  b" = "a b");
  check "skill collapse keeps feff"
    (Tui_dialogs.collapse_ws "a\u{feff}b" = "a\u{feff}b");
  let skill id skill_name description : Tui_dialogs.skill =
    { id; skill_name; description }
  in
  let dialog =
    Tui_dialogs.skill_dialog
      (Tui_dialogs.Loaded
         [
           skill "s1" "a\u{1d11e}" (Some "  spaced   out ");
           skill "s2" "abcd" (Some "   ");
         ])
  in
  match Tui_dialog.visible_options dialog with
  | [ first; second ] ->
      (* padding counts characters: the astral name is 2 wide *)
      check "skill title padded by chars" (first.title = "a\u{1d11e}  ");
      check "skill description collapsed"
        (first.description = Some "spaced out");
      check "skill blank description dropped" (second.description = None)
  | _ -> check "skill rows" false

(* --- dialogs/stash.rs relative time / preview --- *)
let () =
  let at ~now ts =
    Tui_screens.stash_relative_time ~now_ms:now
      ~datetime:(fun _ -> "DATE") ts
  in
  check "stash future is just now" (at ~now:1000. 2000. = "just now");
  check "stash 59s" (at ~now:59_900. 0. = "just now");
  check "stash 60s" (at ~now:60_000. 0. = "1m ago");
  check "stash 59m" (at ~now:3_599_000. 0. = "59m ago");
  check "stash 1h" (at ~now:3_600_000. 0. = "1h ago");
  check "stash 6d" (at ~now:(6. *. 86_400_000.) 0. = "6d ago");
  check "stash 7d falls to date"
    (at ~now:(7. *. 86_400_000.) 0. = "DATE");
  check "stash nan timestamp falls to date"
    (at ~now:1000. Float.nan = "DATE");
  check "stash preview first line trimmed"
    (Tui_screens.stash_preview "  hello  \nworld" = "hello");
  check "stash preview nel trims"
    (Tui_screens.stash_preview "\u{0085}hi\u{0085}" = "hi");
  let astral = String.concat "" (List.init 51 (fun _ -> "\u{1d11e}")) in
  check "stash preview astral counts once"
    (Tui_screens.stash_preview astral
     = String.concat "" (List.init 49 (fun _ -> "\u{1d11e}"))
       ^ "\u{2026}")

(* --- dialogs/highlights.rs / image_preview.rs --- *)
let () =
  check "highlights height floor"
    (Tui_screens.highlights_max_height ~terminal_height:10 = 6);
  check "highlights height 15"
    (Tui_screens.highlights_max_height ~terminal_height:15 = 7);
  check "highlights height 100"
    (Tui_screens.highlights_max_height ~terminal_height:100 = 58);
  let item : Tui_screens.highlight =
    { highlight_title = "T"; body = "use `x` now" }
  in
  check "highlights backticks stripped"
    (Tui_screens.highlights_lines ~width:80 [ item ]
     = [ "T"; "use x now" ]);
  check "highlights empty" (Tui_screens.highlights_lines ~width:80 [] = []);
  check "image height floor"
    (Tui_screens.image_height ~terminal_height:5 = 3);
  check "image clamp past end"
    (Tui_screens.image_clamp_index ~count:3 9 = 2);
  check "image move wraps back"
    (Tui_screens.image_move ~count:3 0 (-1) = 2);
  check "image move single stays"
    (Tui_screens.image_move ~count:1 0 5 = 0)

(* --- ui/select.rs truncate family --- *)
let () =
  check "truncate zero" (Tui_dialog.truncate_chars 0 "abc" = "\u{2026}");
  check "truncate one" (Tui_dialog.truncate_chars 1 "abc" = "\u{2026}");
  check "truncate exact" (Tui_dialog.truncate_chars 3 "abc" = "abc");
  check "truncate left zero"
    (Tui_dialog.truncate_left_chars 0 "abc" = "\u{2026}");
  check "truncate left keeps tail"
    (Tui_dialog.truncate_left_chars 3 "abcdef" = "\u{2026}ef");
  check "truncate middle zero"
    (Tui_dialog.truncate_middle_chars 0 "abc" = "");
  check "truncate middle one"
    (Tui_dialog.truncate_middle_chars 1 "abc" = "\u{2026}");
  check "truncate middle two"
    (Tui_dialog.truncate_middle_chars 2 "abcd" = "a\u{2026}");
  check "truncate middle five"
    (Tui_dialog.truncate_middle_chars 5 "abcdefgh" = "ab\u{2026}gh")

(* --- dialogs/integration link rows / oauth code / key --- *)
let () =
  check "link rows zero width"
    (Connect.link_rows ~terminal_width:2 "abc" = [ ""; "\u{2026}" ]);
  check "link rows fits"
    (Connect.link_rows ~terminal_width:80 "https://x.test/a"
     = [ "https://x.test/a" ]);
  check "oauth code tail capped at five"
    (Connect.oauth_code "code ABCD-EFGHIJ end" = Some "ABCD-EFGHI");
  check "oauth code lowercase no"
    (Connect.oauth_code "code abcd-efgh end" = None);
  check "key submit space is a key" (Connect.key_submit " " = Some " ");
  check "key submit empty" (Connect.key_submit "" = None)

(* --- dialogs/integration/form.rs active --- *)
let () =
  let field when_ =
    Auth_login.form_field ~key:"f" ~when_ "string"
  in
  check "form when missing answer inactive even neq"
    (not
       (Connect.form_field_active
          (field [ ("k", "neq", Json.String "v") ])
          []));
  check "form when array number spelling"
    (Connect.form_field_active
       (field [ ("k", "eq", Json.Number "1e2") ])
       [ ("k", Json.Array [ Json.String "100" ]) ]);
  check "form when array bool spelling"
    (Connect.form_field_active
       (field [ ("k", "eq", Json.Bool true) ])
       [ ("k", Json.Array [ Json.String "true" ]) ]);
  check "form when number compares as float"
    (Connect.form_field_active
       (field [ ("k", "eq", Json.Number "1") ])
       [ ("k", Json.Number "1.0") ])

(* --- dialogs/model.rs slash search empty sides --- *)

let model provider_id provider_name model_id name :
    Tui_dialog.model_entry =
  {
    provider_id;
    provider_name;
    model_id;
    name;
    favorite = false;
    free = false;
    detail_text = None;
    recent_rank = None;
    favorite_rank = None;
    family = None;
    variants = [];
    facts_text = "";
    deprecated = false;
  }

let () =
  let models =
    [
      model "beta" "Beta" "x2" "Beta Model";
      model "alpha" "Alpha" "x1" "Alpha Model";
    ]
  in
  let titles filter =
    let dialog = Tui_dialog.model_dialog models in
    List.map
      (fun (item : Tui_dialog.item) -> item.title)
      (Tui_dialog.visible_options { dialog with filter })
  in
  (* "/" alone: both sides empty match every row, tier 0 for
     all (provider starts with ""), catalog order stands *)
  check "model slash alone lists all in catalog order"
    (titles "/" = [ "Alpha Model"; "Beta Model" ]);
  check "model provider slash empty model side"
    (titles "alpha/" = [ "Alpha Model" ])

(* --- dialogs/worktree_name.rs slugify / debug.rs terminal --- *)
let () =
  check "slugify kelvin becomes k"
    (Worktree.slugify "\u{212a}elvin" = "kelvin");
  check "slugify dotted capital i keeps i"
    (Worktree.slugify "\u{0130}" = "i");
  check "slugify unicode" (Worktree.slugify "\u{00dc}n\u{00ef}code 42"
                          = "n-code-42");
  let env pairs name = List.assoc_opt name pairs in
  check "terminal empty env unknown"
    (Tui_screens.describe_terminal
       ~env:(env [ ("TERM_PROGRAM", ""); ("TERM", "") ])
     = "unknown");
  check "terminal version with term fallback"
    (Tui_screens.describe_terminal
       ~env:
         (env
            [ ("TERM", "xterm"); ("TERM_PROGRAM_VERSION", "1.2") ])
     = "xterm 1.2");
  check "terminal tmux beats screen"
    (Tui_screens.describe_terminal
       ~env:(env [ ("TERM", "xterm"); ("TMUX", "1"); ("STY", "1") ])
     = "xterm in tmux")

(* --- dialogs/status.rs detail / experiments registry --- *)
let () =
  let server status error : Tui_dialogs.mcp_server =
    { name = "s"; status; error; integration_id = None }
  in
  check "status pending"
    (Tui_dialogs.status_detail (server "pending" None) = "pending");
  check "status unknown raw"
    (Tui_dialogs.status_detail (server "weird" None) = "weird");
  check "status failed without error"
    (Tui_dialogs.status_detail (server "failed" None) = "");
  check "experiments registry order"
    (List.map
       (fun (e : Tui_screens.experiment) -> e.experiment_id)
       Tui_screens.experiments
     = [
         "new-designs";
         "client-mcp";
         "session-find";
         "compaction_fold";
         "terminal-results";
         "rich_media";
       ])
