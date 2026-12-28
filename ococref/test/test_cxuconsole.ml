(* cxu /cxu-console system monitor: badge + panel lines,
   SystemMetrics JSON shape, FPS tiers, tui dispatch.
   Semantics from codex-react-ui SystemMetricsTopBarBadge. *)

let check name condition =
  if not condition then failwith ("check failed: " ^ name)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let run_capture command =
  let channel = Unix.open_process_in command in
  let buffer = Buffer.create 4096 in
  (try
     while true do
       Buffer.add_channel buffer channel 4096
     done
   with End_of_file -> ());
  ignore (Unix.close_process_in channel);
  Buffer.contents buffer

let () =
  let repo =
    let rec go dir depth =
      if
        Sys.file_exists (Filename.concat dir "lib/plugin_sdk.ml")
        && Sys.file_exists (Filename.concat dir "dune-project")
      then dir
      else if depth <= 0 then failwith "repo root not found"
      else go (Filename.dirname dir) (depth - 1)
    in
    go (Sys.getcwd ()) 6
  in
  let plugin = Filename.concat repo "plugins/cxu" in
  ignore
    (run_capture
       ("cd " ^ Filename.quote plugin ^ " && ./build.sh"));
  let cxu = Filename.concat plugin "cxu" in
  check "cxu built" (Sys.file_exists cxu);
  let panel =
    run_capture
      (Filename.quote cxu ^ " console refresh fps=36")
  in
  check "badge cpu" (contains panel "CPU ");
  check "badge app" (contains panel "APP ");
  check "badge ram" (contains panel "RAM ");
  check "badge disk" (contains panel "Disk ");
  check "panel app" (contains panel "程序占用");
  check "panel fps warning tier"
    (contains panel "36 FPS [warning]");
  check "panel cpu" (contains panel "CPU 处理器");
  check "panel load" (contains panel "Load:");
  check "panel ram" (contains panel "RAM 内存占用");
  check "panel disk" (contains panel "Disk 磁盘使用");
  check "panel render mode" (contains panel "渲染模式");
  let json =
    run_capture
      (Filename.quote cxu ^ " console json refresh fps=60")
  in
  check "json cpu" (contains json "\"usagePercent\"");
  check "json host" (contains json "\"hostname\"");
  check "json application" (contains json "\"application\"");
  check "json includes cli" (contains json "\"includesCodexCli\"");
  check "json fps" (contains json "\"fps\":60");
  (* tui dispatch registers /cxu-console and answers toasts *)
  let tui = Filename.concat plugin "tui" in
  let dispatch =
    run_capture
      ("printf '%s\\n' "
      ^ Filename.quote
          "{\"type\":\"dispatch\",\"id\":\"cxu-console\",\"input\":\"refresh fps=20\"}"
      ^ " | " ^ Filename.quote tui)
  in
  check "tui ready slash" (contains dispatch "\"slash\":\"cxu-console\"");
  check "tui dispatch result"
    (contains dispatch "dispatch_result");
  check "tui fps error tier" (contains dispatch "20 FPS [error]");
  print_endline "test_cxuconsole ok"
