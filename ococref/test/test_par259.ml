(* par259: TUI media 对版 (upstream v2.6.6
   component/media/*, dialog-image-preview, media-source,
   context/media, component/usage + util/usage-limits).
   - model.ts: extname dotfiles, pathFlavor basename, file URL
     parsing/encoding, viewerMedia dedup ignores the local path,
     mentionedVideos span/word/link tokenization.
   - collectSessionMedia: dedup key carries description and the
     raw payload, tool files need a real media: hash, mentioned
     and generated items carry a fileURL and no local path, the
     Saved image notice is the greedy regex.
   - strip/poster/zoom/prune/seek-throttle/context geometry.
   - usage-limits modelUsage/usageLevel/limitLabel/limitScope.
   - viewer keys: volume percent rounds, frame step lands on
     the frame grid, the OSD survives navigation. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par259: " ^ name)

let approx a b = abs_float (a -. b) < 1e-9

module S = Tui_screens

let item ?name ?path ?source ~kind ~mime uri =
  S.media_make ~id:"i" ~kind ~mime ?name ?path ?source uri

let () =
  (* mediaMime / mediaName / mediaPath / fileURL *)
  check "dotfile has no extension" (S.media_mime_of_name ".png" = None);
  check "mime case" (S.media_mime_of_name "A.PNG" = Some "image/png");
  check "mime in directory only"
    (S.media_mime_of_name "dir.png/file" = None);
  check "basename trailing slash" (S.media_basename "a/b/" = "b");
  check "basename windows trailing slash"
    (S.media_basename "C:\\foo/" = "foo");
  check "basename posix backslash is a name"
    (S.media_basename "a\\b.png" = "a\\b.png");
  check "basename unc"
    (S.media_basename "\\\\server\\share\\f.png" = "f.png");
  let path_of uri =
    S.media_path (item ~kind:S.Media_image ~mime:"image/png" uri)
  in
  check "path host" (path_of "file://host/a.png" = Some "\\\\host\\a.png");
  check "path host root" (path_of "file://host" = Some "\\\\host\\");
  check "path localhost" (path_of "file://localhost/a.png" = Some "/a.png");
  check "path dot segments" (path_of "file:///a/../b.png" = Some "/b.png");
  check "path malformed escape raw"
    (path_of "file:///a%20b%zz.png" = Some "/a%20b%zz.png");
  check "path drive" (path_of "file:///C:/a.png" = Some "C:\\a.png");
  check "path bare drive" (path_of "file:///c:" = Some "c:\\");
  check "path relative file url"
    (path_of "file:relative.png" = Some "/relative.png");
  check "path query fragment dropped"
    (path_of "file:///a.png?x=1#y" = Some "/a.png");
  check "file url spaces and percent"
    (S.media_file_url "/tmp/my clip%.png"
    = "file:///tmp/my%20clip%25.png");
  check "file url windows"
    (S.media_file_url "C:\\a b.png" = "file:///C:/a%20b.png");
  check "file url posix backslash"
    (S.media_file_url "/tmp/a\\b.png" = "file:///tmp/a%5Cb.png");
  check "file url hash question"
    (S.media_file_url "/tmp/a#b?.png" = "file:///tmp/a%23b%3F.png");
  check "media hash exact"
    (S.media_hash_of_uri ("media:" ^ String.make 64 'a') <> None
    && S.media_hash_of_uri ("media:" ^ String.make 64 'A') = None
    && S.media_hash_of_uri "media:xyz" = None);
  (* viewerMedia: the local path does not name the file *)
  let draft =
    item ~kind:S.Media_image ~mime:"image/png" ~path:"/tmp/other.png"
      "data:image/png;base64,AAAA"
  in
  let sent =
    item ~kind:S.Media_image ~mime:"image/png"
      "data:image/png;base64,AAAA"
  in
  let items, index = S.media_viewer_items [ draft; sent ] in
  check "viewer dedup ignores path"
    (List.length items = 1 && index = 0);
  (* locationPath *)
  check "location inside"
    (S.media_location_path ~file:"/work/a/b.mp4" ~directory:"/work"
    = Some "a/b.mp4");
  check "location outside"
    (S.media_location_path ~file:"/other/b.mp4" ~directory:"/work" = None);
  check "location itself"
    (S.media_location_path ~file:"/work" ~directory:"/work" = None);
  check "location windows"
    (S.media_location_path ~file:"C:\\work\\a\\b.mp4" ~directory:"C:\\work"
    = Some "a/b.mp4");
  check "location posix backslash"
    (S.media_location_path ~file:"/work/a\\b.mp4" ~directory:"/work"
    = Some "a\\b.mp4");
  (* mentionedVideos *)
  let mentioned =
    S.media_mentioned_videos ~directory:"/work" ~home:"/home/me"
      "`my clip.mp4` and out/demo(1).mov, [x](<a b.m4v>) \
       [y](file:///srv/c%20d.mp4 \"T\") ~/e.mp4 https://x/f.mp4 \
       *.mp4 .mp4 'g.mp4' it's h.mp4。 --output=i.mp4 **j.mp4**! \
       (k.mp4),"
    |> List.map fst
  in
  check "mentioned posix"
    (mentioned
    = [
        "/work/my clip.mp4";
        "/work/clip.mp4";
        "/work/out/demo(1).mov";
        "/work/a b.m4v";
        "/srv/c d.mp4";
        "/home/me/e.mp4";
        "/work/g.mp4";
        "/work/h.mp4";
        "/work/i.mp4";
        "/work/j.mp4";
        "/work/k.mp4";
      ]);
  let nothing =
    "https://x/a(1)b.mp4 media:a.mp4 //cdn/a.mp4 \\\\host\\b.mp4 \
     file://host/a.mp4 file:///bad%E0.mp4 file:///x.md?v=.mp4 \
     file:///a.mp4#t=1 *.mp4 **/*.mp4 clip?.mp4 .mp4"
  in
  check "mentioned nothing"
    (S.media_mentioned_videos ~directory:"/work" ~home:"/home/me" nothing
    = []);
  check "mentioned posix backslash name"
    (S.media_mentioned_videos ~directory:"/work" "a\\b.mp4"
    = [ ("/work/a\\b.mp4", "video/mp4") ]);
  check "mentioned windows"
    (S.media_mentioned_videos ~directory:"C:\\work"
       "a\\b.mp4 C:\\x\\y.mov D:\\z.m4v /abs.mp4 ~/h.mp4"
     |> List.map fst
    = [ "C:\\work\\a\\b.mp4"; "C:\\x\\y.mov"; "D:\\z.m4v"; "C:\\abs.mp4" ]);
  check "mentioned span command words"
    (S.media_mentioned_videos ~directory:"/work"
       "`ffmpeg -i in.mov out.mp4`"
     |> List.map fst
    = [ "/work/ffmpeg -i in.mov out.mp4"; "/work/in.mov"; "/work/out.mp4" ]);
  (* poster / strip / keep *)
  check "poster times"
    (S.media_poster_time 2.9 = 0.
    && S.media_poster_time 100. = 10.
    && S.media_poster_time 1000. = 30.);
  let image = item ~kind:S.Media_image ~mime:"image/png" "data:,"
  and video = item ~kind:S.Media_video ~mime:"video/mp4" "data:," in
  check "strip all fit"
    (S.media_strip_tiles [ image; image; image ] ~width:100 ~height:4
    = [ 8; 8; 8 ]);
  check "strip reserve"
    (S.media_strip_tiles [ image; image; image ] ~width:20 ~height:4 = [ 8 ]);
  check "strip video width"
    (S.media_strip_tiles [ video ] ~width:100 ~height:4 = [ 14 ]);
  check "strip many"
    (S.media_strip_tiles (List.init 10 (fun _ -> image)) ~width:30 ~height:4
    = [ 8; 8 ]);
  check "strip lone shrinks"
    (S.media_strip_tiles [ video ] ~width:20 ~height:10 = [ 20 ]);
  let kept_a = { image with S.media_id = "a" } in
  let kept =
    S.media_keep_items [ kept_a ]
      [ { image with S.media_id = "a" }; { image with S.media_id = "b" } ]
  in
  check "keep items identity" (List.hd kept == kept_a);
  (* zoom *)
  let source = { S.media_w = 100.; media_h = 100. }
  and stage = { S.media_w = 10.; media_h = 10. } in
  let layout =
    S.media_layout_view ~source ~stage ~cell_aspect:2.
      (S.media_initial_view source)
  in
  check "zoom fit layout"
    (layout.crop.region_w = 100. && layout.rect.region_w = 10.
    && layout.rect.region_h = 5. && layout.rect.region_top = 2.);
  check "fill zoom"
    (approx (S.media_fill_zoom ~source ~stage ~cell_aspect:2.) 2.);
  check "actual zoom"
    (approx
       (S.media_actual_zoom ~source ~stage ~cell_aspect:2. ~cell_pixels:2.)
       5.);
  let zoomed =
    S.media_zoom_at ~source ~stage ~cell_aspect:2.
      (S.media_initial_view source) 2. ()
  in
  check "zoom at center"
    (approx zoomed.zoom 2. && approx zoomed.zoom_x 52.5
    && approx zoomed.zoom_y 50.);
  let snapped =
    S.media_zoom_at ~source ~stage ~cell_aspect:2.
      { S.zoom = 1.5; zoom_x = 50.; zoom_y = 50. }
      (1. /. 1.5) ()
  in
  check "zoom snap to fit" (snapped.zoom = 1.);
  (* prune selection *)
  check "prune"
    (S.media_prune_selection ~limits:(1000, 100, 500) ~now_ms:10000
       [
         ("a.png", 60, 9500);
         ("b.png", 60, 9400);
         ("c.png", 10, 8000);
         ("d.tmp", 10, 9000);
         ("e.tmp", 10, 9800);
       ]
    = [ "b.png"; "d.tmp"; "c.png" ]);
  (* seek throttle *)
  let throttle = S.media_seek_throttle_init in
  let throttle, run, _ = S.media_seek_push throttle ~now_ms:0. 5. in
  check "seek immediate" (run = Some 5.);
  let throttle = S.media_seek_ran throttle ~started_ms:0. ~finished_ms:10. in
  let throttle, run, wait = S.media_seek_push throttle ~now_ms:50. 6. in
  check "seek throttled" (run = None && wait = Some 70.);
  let throttle, run, _ = S.media_seek_push throttle ~now_ms:60. 7. in
  check "seek pending latest" (run = None);
  let throttle, run = S.media_seek_timer_fired throttle in
  check "seek timer latest" (run = Some 7.);
  let throttle, run = S.media_seek_flush throttle 7. in
  check "seek repeat dropped" (run = None);
  let _throttle, run = S.media_seek_flush (S.media_seek_reset throttle) 7. in
  check "seek after reset" (run = Some 7.);
  (* context geometry *)
  check "thumbnail fps"
    (S.media_thumbnail_fps "kitty" = 15
    && S.media_thumbnail_fps "sixel" = 10
    && S.media_thumbnail_fps "blocks" = 12);
  let aspect, pixels =
    S.media_cell_geometry ~protocol:"blocks" ~resolution:(Some (800, 480))
      ~width:80 ~height:24
  in
  check "cell geometry blocks" (approx aspect 2. && approx pixels 2.);
  let aspect, pixels =
    S.media_cell_geometry ~protocol:"kitty" ~resolution:None ~width:80
      ~height:24
  in
  check "cell geometry guess" (approx aspect 2. && approx pixels 10.);
  (* image source fallback: a gone path falls back to the URI *)
  check "image source fallback"
    (Tui_pixel.media_image_source
       (item ~kind:S.Media_image ~mime:"image/png"
          ~path:"/nonexistent-par259/x.png" "data:image/png;base64,AAAA")
    = Some "data:image/png;base64,AAAA");
  (* usage-limits *)
  check "format dollars"
    (* dialogs/usage.rs format_dollars: sign is value < 0, so
       -0 reads $0 (par323) *)
    (Tui_util.format_dollars (-0.) = "$0"
    && Tui_util.format_dollars 0.005 = "<$0.01"
    && Tui_util.format_dollars 1234.5 = "$1,234.50"
    && Tui_util.format_dollars 5. = "$5");
  check "refusal reset whitespace"
    (S.refusal_reset_ms
       (Some "{\"resetsAt\"\011:\012\"2027-01-10T00:00:00.000Z\"}")
    <> None);
  let budget ?(coverage = "models") ?(per = "set") ?(scope = "each")
      ?(shared = false) ?(vendors = []) ?input_price_at_least
      ?(models = []) ~limit ~spent () : Usage_limits.budget =
    {
      id = "b";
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
      resets_at = 1000;
    }
  in
  let entry : Usage_limits.budget_model =
    {
      provider_id = "opencode";
      model_id = "m1";
      name = "Model One";
      spent = Some 3.;
    }
  in
  let info : Usage_limits.info =
    {
      workspace_id = "wrk_1";
      workspace_name = Some "WS";
      usage_url = "";
      go = None;
      budgets =
        [
          budget ~coverage:"all" ~limit:100. ~spent:90. ();
          budget ~per:"model" ~models:[ entry ] ~limit:10. ~spent:0. ();
        ];
    }
  in
  let model : S.limited_model =
    {
      limited_id = "m1";
      limited_provider_id = "opencode";
      limited_cost_input = [ 5. ];
      limited_context = 200_000;
    }
  in
  let usage =
    S.model_usage_of info model (Some ("opencode", Some "opencode"))
  in
  check "model usage binding"
    (match usage with
     | Some usage ->
         approx usage.usage_left 7. && not usage.usage_reached
         && List.length usage.usage_limits = 2
     | None -> false);
  check "model usage go provider skips all"
    (match
       S.model_usage_of info model (Some ("opencode-go", Some "opencode"))
     with
     | Some usage -> List.length usage.usage_limits = 1
     | None -> false);
  check "free model no usage"
    (S.model_usage_of info
       { model with limited_cost_input = [ 0. ] }
       (Some ("opencode", Some "opencode"))
    = None);
  check "usage level"
    (match usage with
     | Some usage ->
         (* one full-context request costs $1 *)
         S.usage_level_of usage model = S.Usage_plenty
         && S.usage_level_of { usage with usage_left = 2. } model
            = S.Usage_low
         && S.usage_level_of { usage with usage_left = 0.5 } model
            = S.Usage_out
         && S.usage_level_of { usage with usage_left = 0. } model
            = S.Usage_reached
     | None -> false);
  check "limit label"
    (S.limit_label usage model = None
    && (match usage with
        | Some usage ->
            S.limit_label (Some { usage with usage_left = 0.5 }) model
            = Some ("$0.50 left", true)
        | None -> false));
  check "limit scope pooled"
    (S.limit_scope
       (budget ~scope:"combined" ~shared:true
          ~vendors:[ "Anthropic"; "OpenAI"; "Google" ]
          ~input_price_at_least:5. ~limit:1. ~spent:0. ())
       (Some "WS")
    = "Everyone in WS · Anthropic, OpenAI, and Google models over $5 per 1M");
  check "limit scope per model"
    (S.limit_scope (budget ~per:"model" ~limit:1. ~spent:0. ()) None
    = "Only you");
  check "limit scope names"
    (S.limit_scope
       (budget
          ~models:
            (List.init 5 (fun i ->
                 { entry with name = "M" ^ string_of_int i }))
          ~limit:1. ~spent:0. ())
       None
    = "Only you · M0, M1, M2 +2 more");
  print_endline "test_par259 pure ok"

(* collectSessionMedia + viewer keys through the app state *)
let () =
  let directory =
    Filename.concat (Filename.get_temp_dir_name ())
      ("par259-" ^ string_of_int (Unix.getpid ()))
  in
  (try Unix.mkdir directory 0o700 with _ -> ());
  let clip = Filename.concat directory "my clip.mp4" in
  let oc = open_out_bin clip in
  output_string oc "x";
  close_out oc;
  let make () =
    let session =
      Session.create_new ~title:"Alpha"
        ~location:{ Session.directory; workspaceID = None } ()
    in
    let tui =
      Tui.create ~agent:"build" ~model:"m0" ~provider:"p0" ~directory
        ~color_enabled:false session
    in
    let state = Tui_app.create ~width:120 ~height:36 tui in
    let state =
      {
        state with
        screens =
          {
            state.screens with
            experiments_flag_enabled = (fun name -> name = "rich_media");
          };
      }
    in
    (session, state)
  in
  let session, state = make () in
  let file description source =
    Message.Object
      [
        ("mime", Message.String "image/png");
        ("data", Message.String "AAAA");
        ("name", Message.String "shot.png");
        ("description", Message.String description);
        ("mention", Message.Object [ ("text", Message.String "[Image 1]") ]);
        ( "source",
          Message.Object
            [
              ("type", Message.String "inline");
              ("uri", Message.String source);
            ] );
      ]
  in
  (* same payload and mention: a different description keeps
     both, an exact repeat dedups; distinct sources keep the
     viewer from collapsing them by content *)
  ignore
    (Session.add_message session
       (Message.user
          ~files:
            [
              file "one" "file:///tmp/one.png";
              file "two" "file:///tmp/two.png";
              file "one" "file:///tmp/one.png";
            ]
          "look"));
  ignore
    (Session.add_message session
       (Message.assistant ~agent:"build"
          ~model:{ Message.id = "m0"; providerID = "p0"; variant = None }
          ~time_completed:1L
          [
            Message.Text
              {
                text = "`my clip.mp4` then gone.mp4";
                native = None;
              };
            Message.Tool
              {
                id = "t1";
                name = "render";
                executed = None;
                native = None;
                time_created = 1L;
                time_ran = None;
                time_completed = Some 2L;
                state =
                  Message.Completed
                    {
                      input = [];
                      content =
                        [
                          Message.ToolFile
                            {
                              uri = "media:xyz";
                              mime = "image/png";
                              name = Some "bad.png";
                            };
                          Message.ToolFile
                            {
                              uri = "media:" ^ String.make 64 'a';
                              mime = "image/png";
                              name = Some "good.png";
                            };
                        ];
                      metadata = None;
                    };
              };
          ]));
  ignore
    (Session.add_message session
       (Message.synthetic
          ~metadata:
            [
              ("source", Message.String "experimental_image_generate");
              ("state", Message.String "completed");
            ]
          "Image request finished. Saved image: /tmp/cat (1).webp (p/m)."));
  check "gallery collect"
    (List.map (fun item -> S.media_name item) (Tui_app.session_gallery state)
    = [ "shot.png"; "shot.png"; "my clip.mp4"; "good.png"; "cat (1).webp" ]);
  let state, _ = Tui_app.dispatch_command state "session.media.view" in
  let names =
    List.map (fun item -> S.media_name item) state.media_items
  in
  (* the viewer lists each file once: the two identical data:
     shots collapse *)
  check "viewer dedup collect"
    (names = [ "shot.png"; "my clip.mp4"; "good.png"; "cat (1).webp" ]);
  let uris = List.map (fun item -> item.S.uri) state.media_items in
  check "gallery file urls"
    (List.nth uris 1
     = "file://" ^ directory ^ "/my%20clip.mp4"
    && List.nth uris 3 = "file:///tmp/cat%20(1).webp");
  check "gallery mentioned no local path"
    ((List.nth state.media_items 1).S.path = None
    && (List.nth state.media_items 3).S.path = None);
  (* viewer keys: OSD survives navigation, volume rounds, frame grid *)
  let state, _ = Tui_app.step_term_event state (`Key (`ASCII 'm', [])) in
  let state, _ = Tui_app.step_term_event state (`Key (`ASCII ']', [])) in
  check "osd survives go"
    (Option.map fst state.media_osd = Some "Muted");
  let state = { state with image_index = 1; media_playing = true } in
  let state =
    List.fold_left
      (fun state _ ->
        fst (Tui_app.step_term_event state (`Key (`Arrow `Down, []))))
      state (List.init 7 (fun _ -> ()))
  in
  check "volume percent rounds"
    (Option.map fst state.media_osd = Some "Volume 30%");
  let state = { state with media_position = 5.01 } in
  let state, _ = Tui_app.step_term_event state (`Key (`ASCII '.', [])) in
  check "frame step grid"
    (approx state.media_position (151. /. 30.) && not state.media_playing);
  (try Sys.remove clip with _ -> ());
  (try Unix.rmdir directory with _ -> ());
  print_endline "test_par259 ok"
