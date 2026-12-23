(* Crate goldens / deciding cases, round 20.
   Registration only; no capture executed (hard rule).
   ococ reuse (header-named, no dune dep): mini/
   mini_live, tui_notty, tui_input, tui_dialog,
   permission.ml, tui_util.  0 lines moved. *)
module L = Codex_braille_device_login
module B = Codex_sidebar_chooser_tabstrip
module P = Codex_precision_sidebar_file_image
module S = Codex_diff_scan_braille_sidebar

type capture_route =
  | Crate_data | Oracle_pty | Upstream_snapshot
  | Platform_oracle | Host_library

type classifier = Pin | Convention | Resolution | Inconclusive

type deciding_case = {
  name : string;
  route : capture_route;
  probe : string;
  pinned : string;
  alternative : string;
  classifier : classifier;
}

let case name route probe pinned alternative classifier =
  { name; route; probe; pinned; alternative; classifier }

let deciding_cases =
  [ case "braille dot bits order" Crate_data
      "renderer DOT_BITS vs Unicode braille layout"
      "[1;8;2;16;4;32;64;128] row-major point order"
      "column-major bits" Pin;
    case "braille pose cache key" Upstream_snapshot
      "same settled pose, draft edit redraw"
      "columns/rows/scale/phase/lighting equality reuses cells"
      "recompute every frame" Pin;
    case "braille depth tie" Crate_data
      "front/back surface same z2"
      "strict > keeps first projected sample"
      ">= last wins" Pin;
    case "braille side layers" Upstream_snapshot
      "|d| at STEP*0.8 boundary"
      "side wall layers ceil(2*side_depth/STEP)+1 points"
      "front/back only" Pin;
    case "device login status gate" Upstream_snapshot
      "required x Started/Succeeded/None"
      "only NotReady/Failed start device login"
      "any required starts" Pin;
    case "device login resume provider" Upstream_snapshot
      "explicit + NotLoaded resume"
      "explicit kept; loaded thread provider replaces"
      "thread always wins" Pin;
    case "device login probe shape" Platform_oracle
      "unnamed probe object keys"
      "providerId without supportsDeviceAuth = older server, continue"
      "error surfaces" Pin;
    case "device login reject request" Upstream_snapshot
      "server request during code screen"
      "reject -32000, keep waiting"
      "queue request" Pin;
    case "chooser index layout" Upstream_snapshot
      "choices+retry+agents+files offsets"
      "0 new, choices, retry, agents, files; headers +3 rows"
      "sections independent lists" Pin;
    case "chooser navigate disabled agent" Oracle_pty
      "Down onto disabled agent at list end"
      "skip forward, wrap-search backward, else 0"
      "land on disabled" Pin;
    case "chooser wheel vs keyboard" Oracle_pty
      "wheel away then Down"
      "wheel_scrolled top kept until navigate recomputes"
      "always follow selection" Pin;
    case "tab strip spare width" Upstream_snapshot
      "available not multiple of stride"
      "tabs widen up to +2 close cells, count unchanged"
      "fixed preferred width" Pin;
    case "tab strip tiny gutter" Upstream_snapshot
      "overflow with available 6 vs 7"
      "gutter 0 below 7, 2 at/above; title keeps space"
      "always overflow arrows" Pin;
    case "directory restore name" Upstream_snapshot
      "entries inserted above opened child"
      "restore_name position wins over clamped index"
      "index preserved" Pin;
    case "file action image preview" Upstream_snapshot
      "png click preview on/off"
      "preview on: sidebar; off: OpenDefault; gif always default"
      "all images same" Pin;
    case "file viewer executable clear" Platform_oracle
      "safe-ext file with any exec bit"
      "viewer cleared, reveal only; transcript never launches"
      "extension wins" Pin;
    case "portal cancel outcome" Platform_oracle
      "Response code 1"
      "Ok, respect deliberate cancellation, no sidebar fallback"
      "error + fallback" Pin;
    case "portal open submission" Platform_oracle
      "Open chooser outlives submission"
      "Ok at submission; watcher closes on timeout/change"
      "await chooser response" Pin;
    case "windows sidebaronly html" Platform_oracle
      "html <=8MiB windows"
      "SidebarOnly: source preview, no Notepad action"
      "Default viewer" Pin;
    case "image sixel cell default" Oracle_pty
      "sixel without cell size"
      "paint unavailable; kitty defaults (8,16)"
      "default for all" Pin;
    case "image kitty local direct" Oracle_pty
      "KittyLocalFile sidebar paint"
      "direct Kitty pixels, survives=false from original"
      "temp PNG file placement" Pin;
    case "image label jpg ext0" Crate_data
      "jpeg decode label"
      "JPG (first extension uppercased), not JPEG"
      "format name" Pin;
  ]

let deciding_case_count = List.length deciding_cases

let recomputed_pins =
  [ ("braille_device_login", L.braille_device_login_pins_hold);
    ("sidebar_chooser_tabstrip", B.sidebar_chooser_tabstrip_pins_hold);
    ("precision_sidebar_file_image", P.precision_sidebar_file_image_pins_hold);
    ("scan20 valid", S.scan_registry_valid);
    ("scan20 new 24", S.new_entry_count = 24);
    ("scan20 cumulative 120", S.cumulative_entry_count = 120) ]

let recomputed_pins_all_hold =
  List.for_all snd recomputed_pins

(* Upstream inline test counts by grep at 52baeae. *)
let upstream_test_counts =
  [ ("sidebar_image_tests", 3);
    ("device_login_tests", 6);
    ("sidebar_file linux_tests", 3);
    ("sidebar_file windows_tests", 4);
    ("sidebar_file macos_tests", 3) ]
