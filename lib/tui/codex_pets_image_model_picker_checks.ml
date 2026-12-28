(* codex pets image model picker checks: body transcription.
   Upstream: pets image-protocol, mod, model, picker and preview tests
   at 52baeae (47 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: inputs, keys, widths,
   snapshot names and asserted text/styles follow
   upstream; executable semantic pins for the
   pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty
   shapes registered only, no replacement. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/pets/image_protocol.rs ---- *)

(* src/pets/image_protocol.rs:205 *)
let kitty_png_transmission_encodes_inline_data () =
  scenario
    [ Setup "let _guard = EnvVarGuard::new(\"TMUX\", /*value*/ None);";
      Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let path = dir.path().join(\"frame.png\");";
      Act "fs::write(&path, b\"png\").unwrap();";
      Setup "let command = kitty_transmit_png_with_id( &path, /*columns*/ \
            4, /*rows*/ 3, KittyPlacement::Cursor(7), ) .unwrap();";
      Check "assert!(command.starts_with(\"\\x1b_Ga=T,t=d,f=100,c=4,r=3,q=2,i=7,m=0,C=1;\"));";
      Check "assert!(command.contains(\"cG5n\"));";
      Check "assert!(command.ends_with(\"\\x1b\\\\\"));";
      Act "// Base64 encoding expands this payload to three chunks. \
          fs::write(&path, vec![0; 2 * KITTY_CHUNK_SIZE]).unwrap();";
      Setup "let command = kitty_transmit_png_with_id( &path, /*columns*/ \
            4, /*rows*/ 3, KittyPlacement::Cursor(7), ) .unwrap();";
      Setup "let headers = command .split(\"\\x1b_G\") .skip(1) \
            .map(|chunk| chunk.split_once(';').unwrap().0) \
            .collect::<Vec<_>>();";
      Snapshot "insta::assert_snapshot!(headers.join(\"\\n\"), @r\" \
               a=T,t=d,f=100,c=4,r=3,q=2,i=7,m=1,C=1 m=1,q=2 m=0,q=2 \");" ]

(* src/pets/image_protocol.rs:246 *)
let tmux_passthrough_wraps_and_escapes_control_sequence () =
  scenario
    [ Setup "let _guard = EnvVarGuard::new(\"TMUX\", Some(\"session\"));";
      Check "assert_eq!( wrap_graphics_command(\"\\x1b_Gx;\\x1b\\\\\"), \
            \"\\x1bPtmux;\\x1b\\x1b_Gx;\\x1b\\x1b\\\\\\x1b\\\\\" );" ]

(* src/pets/image_protocol.rs:255 *)
let parses_protocol_selection () =
  scenario
    [ Check "assert_eq!( \"auto\".parse::<ProtocolSelection>().unwrap(), \
            ProtocolSelection::Auto );";
      Check "assert_eq!( \"kitty\".parse::<ProtocolSelection>().unwrap(), \
            ProtocolSelection::Kitty );";
      Check "assert_eq!( \"sixel\".parse::<ProtocolSelection>().unwrap(), \
            ProtocolSelection::Sixel );" ]

(* src/pets/image_protocol.rs:271 *)
let auto_protocol_requires_virtual_placements_inside_tmux () =
  scenario
    [ Act "const CHILD: &str = \"CODEX_TUI_IMAGE_PLACEMENT_CHILD\";";
      Check "if std::env::var_os(CHILD).is_none() { for (key, value) in \
            [(\"TMUX\", \"session\"), (\"TMUX_PANE\", \"%0\")] { let \
            status = \
            std::process::Command::new(std::env::current_exe().unwrap()) \
            .args([\"--exact\", \
            \"pets::image_protocol::tests::auto_protocol_requires_virtual_...";
      Check "assert_eq!( ProtocolSelection::Auto.resolve(), \
            PetImageSupport::Unsupported(PetImageUnsupportedReason::RequiresVirtualPlacement) \
            );" ]

(* src/pets/image_protocol.rs:272 *)
let child_const =
  "const CHILD: &str = \"CODEX_TUI_IMAGE_PLACEMENT_CHILD\";"

(* src/pets/image_protocol.rs:295 *)
let explicit_protocol_still_resolves_inside_tmux () =
  scenario
    [ Setup "let _guard = EnvVarGuard::new(\"TMUX\", Some(\"session\"));";
      Check "assert_eq!( ProtocolSelection::Kitty.resolve(), \
            PetImageSupport::Supported(ImageProtocol::Kitty) );";
      Check "assert_eq!( ProtocolSelection::Sixel.resolve(), \
            PetImageSupport::Supported(ImageProtocol::Sixel) );" ]

(* src/pets/image_protocol.rs:309 *)
let sixel_frame_encodes_without_external_crate () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let frame_path = dir.path().join(\"frame.png\");";
      Setup "let rgba = image::RgbaImage::from_pixel(1, 1, \
            image::Rgba([255, 0, 0, 255]));";
      Act "rgba.save(&frame_path).unwrap();";
      Setup "let sixel_path = sixel_frame(&frame_path, \
            &dir.path().join(\"sixel\"), /*height_px*/ 1).unwrap();";
      Setup "let sixel = fs::read_to_string(sixel_path).unwrap();";
      Check "assert!(sixel.starts_with(\"\\x1bP9;1;0q\\\"1;1;1;1\"));";
      Check "assert!(sixel.contains(\"#224;2;100;0;0\"));";
      Check "assert!(sixel.contains(\"#224@\"));";
      Check "assert!(sixel.ends_with(\"\\x1b\\\\\"));" ]

(* src/pets/image_protocol.rs:327 *)
let kitty_file_png_transmission_encodes_local_file_reference () =
  scenario
    [ Setup "let _guard = EnvVarGuard::new(\"TMUX\", /*value*/ None);";
      Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let path = dir.path().join(\"frame.png\");";
      Act "fs::write(&path, b\"png\").unwrap();";
      Setup "let command = kitty_transmit_png_file_with_id( &path, \
            /*columns*/ 4, /*rows*/ 3, KittyPlacement::Cursor(7), ) \
            .unwrap();";
      Setup "let path = path.canonicalize().unwrap();";
      Setup "let payload = \
            general_purpose::STANDARD.encode(path.to_string_lossy().as_bytes());";
      Check "assert_eq!( command, \
            format!(\"\\x1b_Ga=T,t=f,f=100,c=4,r=3,q=2,i=7,C=1;{payload}\\x1b\\\\\") \
            );" ]

(* ---- src/pets/mod.rs ---- *)

(* src/pets/mod.rs:330 *)
let ambient_pet_image_restores_cursor_after_drawing () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let frame = dir.path().join(\"frame.png\");";
      Act "std::fs::write(&frame, b\"png\").unwrap();";
      Setup "let request = AmbientPetDraw { frame, protocol: \
            ImageProtocol::Kitty, x: 2, y: 3, clear_top_y: 3, columns: 4, \
            rows: 5, height_px: 75, sixel_dir: PathBuf::new(), };";
      Setup "let mut output = Vec::new();";
      Setup "let mut state = PetImageRenderState::default();";
      Act "render_ambient_pet_image(&mut output, &mut state, \
          Some(request)).unwrap();";
      Setup "let output = String::from_utf8(output).unwrap();";
      Setup "let save = output.find(\"\\x1b7\").expect(\"saves cursor \
            position\");";
      Setup "let move_to = output.find(\"\\x1b[4;3H\").expect(\"moves to \
            pet position\");";
      Setup "let image = output.find(\"cG5n\").expect(\"writes image \
            payload\");";
      Setup "let restore = output.find(\"\\x1b8\").expect(\"restores cursor \
            position\");";
      Check "assert!(save < move_to);";
      Check "assert!(move_to < image);";
      Check "assert!(image < restore);" ]

(* src/pets/mod.rs:361 *)
let kitty_pet_image_clear_deletes_without_moving_cursor () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let frame = dir.path().join(\"frame.png\");";
      Act "std::fs::write(&frame, b\"png\").unwrap();";
      Setup "let request = AmbientPetDraw { frame, protocol: \
            ImageProtocol::Kitty, x: 2, y: 3, clear_top_y: 3, columns: 4, \
            rows: 5, height_px: 75, sixel_dir: PathBuf::new(), };";
      Setup "let mut output = Vec::new();";
      Setup "let mut state = PetImageRenderState::default();";
      Act "render_ambient_pet_image(&mut output, &mut state, \
          Some(request.clone())).unwrap();";
      Act "output.clear();";
      Act "render_ambient_pet_image(&mut output, &mut state, /*request*/ \
          None).unwrap();";
      Setup "let output = String::from_utf8(output).unwrap();";
      Check "assert!(output.contains(\"Ga=d,d=I,i=49374,q=2;\"));";
      Check "assert!(!output.contains(\"\\x1b7\"));";
      Check "assert!(!output.contains(\"\\x1b[\"));";
      Check "assert!(!output.contains(\"\\x1b8\"));";
      Act "// Reuse a slot only after the placeholder switched away from \
          it. let first = 0x80_0000 + FIRST_PET_SLOT;";
      Setup "let mut previous = None;";
      Act "for id in [first, first + 1, first] { let mut bytes = \
          Vec::new(); render_pet_image( &mut bytes, &mut state, \
          AMBIENT_IMAGE_ID, Some(first), Some(request.clone()), ) \
          .unwrap(); let output = String::from_utf8(bytes).unwrap(); \
          assert!(output.contains(&format!(\"...";
      Setup "let mut bytes = Vec::new();";
      Act "render_ambient_pet_image(&mut bytes, &mut state, /*request*/ \
          None).unwrap();";
      Setup "let output = String::from_utf8(bytes).unwrap();";
      Act "for id in [first, first + 1] { \
          assert!(output.contains(&format!(\"d=I,i={id},\"))); }" ]

(* src/pets/mod.rs:419 *)
let kitty_local_file_pet_image_uses_file_reference_without_inline_payload () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let frame = dir.path().join(\"frame.png\");";
      Act "std::fs::write(&frame, b\"png\").unwrap();";
      Setup "let path = frame.canonicalize().unwrap();";
      Setup "let request = AmbientPetDraw { frame, protocol: \
            ImageProtocol::KittyLocalFile, x: 2, y: 3, clear_top_y: 3, \
            columns: 4, rows: 2, height_px: 75, sixel_dir: PathBuf::new(), \
            };";
      Setup "let mut output = Vec::new();";
      Setup "let mut state = PetImageRenderState::default();";
      Act "render_ambient_pet_image(&mut output, &mut state, \
          Some(request)).unwrap();";
      Setup "let output = String::from_utf8(output).unwrap();";
      Check "assert!(output.contains(\"\\x1b[4;3H\"));";
      Setup "let mut commands = output .split('\\x1b') \
            .filter_map(|sequence| sequence.strip_prefix(\"_G\"));";
      Check "assert_eq!(commands.next(), Some(\"a=d,d=I,i=49374,q=2;\"));";
      Setup "let image = commands.next().expect(\"image transmission\");";
      Setup "let (options, payload) = image.split_once(';').unwrap();";
      Check "assert_eq!(options, \
            \"a=T,t=f,f=100,c=4,r=2,q=2,i=49374,C=1\");";
      Check "assert_eq!( STANDARD.decode(payload).unwrap(), \
            path.to_string_lossy().as_bytes() );";
      Check "assert_eq!(commands.next(), None);";
      Check "assert!(output.contains(\"\\x1b8\"));" ]

(* src/pets/mod.rs:458 *)
let sixel_pet_image_clears_cell_area_before_redrawing () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let frame = dir.path().join(\"frame.png\");";
      Act "std::fs::write(&frame, b\"png\").unwrap();";
      Setup "let sixel_dir = dir.path().join(\"sixel\");";
      Act "std::fs::create_dir(&sixel_dir).unwrap();";
      Setup "let sixel_frame = sixel_dir.join(\"frame_h75_v2.six\");";
      Act "std::fs::write(&sixel_frame, b\"fake-sixel\").unwrap();";
      Setup "let request = AmbientPetDraw { frame, protocol: \
            ImageProtocol::Sixel, x: 2, y: 3, clear_top_y: 1, columns: 4, \
            rows: 2, height_px: 75, sixel_dir, };";
      Setup "let mut output = Vec::new();";
      Setup "let mut state = PetImageRenderState::default();";
      Act "render_ambient_pet_image(&mut output, &mut state, \
          Some(request)).unwrap();";
      Setup "let output = String::from_utf8(output).unwrap();";
      Check "assert!(output.contains(\"\\x1b[2;3H \\x1b[3;3H \\x1b[4;3H \
            \\x1b[5;3H \\x1b[4;3H\"));";
      Check "assert!(output.contains(\"fake-sixel\"));";
      Check "assert!(output.contains(\"\\x1b8\"));" ]

(* src/pets/mod.rs:489 *)
let sixel_pet_image_clear_erases_last_drawn_area () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let frame = dir.path().join(\"frame.png\");";
      Act "std::fs::write(&frame, b\"png\").unwrap();";
      Setup "let sixel_dir = dir.path().join(\"sixel\");";
      Act "std::fs::create_dir(&sixel_dir).unwrap();";
      Setup "let sixel_frame = sixel_dir.join(\"frame_h75_v2.six\");";
      Act "std::fs::write(&sixel_frame, b\"fake-sixel\").unwrap();";
      Setup "let request = AmbientPetDraw { frame, protocol: \
            ImageProtocol::Sixel, x: 2, y: 3, clear_top_y: 1, columns: 4, \
            rows: 2, height_px: 75, sixel_dir, };";
      Setup "let mut output = Vec::new();";
      Setup "let mut state = PetImageRenderState::default();";
      Act "render_ambient_pet_image(&mut output, &mut state, \
          Some(request)).unwrap();";
      Act "output.clear();";
      Act "render_ambient_pet_image(&mut output, &mut state, /*request*/ \
          None).unwrap();";
      Setup "let output = String::from_utf8(output).unwrap();";
      Check "assert!(!output.contains(\"Ga=d,d=I,i=49374,q=2;\"));";
      Check "assert!(output.contains(\"\\x1b7\"));";
      Check "assert!(output.contains(\"\\x1b[2;3H \\x1b[3;3H \\x1b[4;3H \
            \\x1b[5;3H \"));";
      Check "assert!(output.contains(\"\\x1b8\"));";
      Check "assert!(!output.contains(\"fake-sixel\"));" ]

(* src/pets/mod.rs:524 *)
let missing_frame_is_an_asset_error () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let request = AmbientPetDraw { frame: \
            dir.path().join(\"missing.png\"), protocol: \
            ImageProtocol::Kitty, x: 2, y: 3, clear_top_y: 3, columns: 4, \
            rows: 5, height_px: 75, sixel_dir: PathBuf::new(), };";
      Setup "let mut output = Vec::new();";
      Setup "let mut state = PetImageRenderState::default();";
      Setup "let err = render_ambient_pet_image(&mut output, &mut state, \
            Some(request)).unwrap_err();";
      Check "assert!(matches!(err, PetImageRenderError::Asset(_)));";
      Check "assert!(err.source().is_some());" ]

(* src/pets/mod.rs:547 *)
let writer_failure_is_a_terminal_error () =
  scenario
    [ Act "struct FailingWriter;";
      Act "impl io::Write for FailingWriter { fn write(&mut self, _buf: \
          &[u8]) -> io::Result<usize> { Err(io::Error::new( \
          io::ErrorKind::BrokenPipe, \"test writer failed\", )) } fn \
          flush(&mut self) -> io::Result<()> { Ok(()) } }";
      Setup "let mut writer = FailingWriter;";
      Setup "let mut state = PetImageRenderState { last_kitty_id: \
            Some(0xC0DE), ..Default::default() };";
      Setup "let err = render_ambient_pet_image(&mut writer, &mut state, \
            /*request*/ None).unwrap_err();";
      Check "assert!(matches!(err, PetImageRenderError::Terminal(_)));";
      Check "assert!(err.source().is_some());" ]

(* src/pets/mod.rs:548 *)
let failingWriter_decl =
  "struct FailingWriter;"

(* ---- src/pets/model.rs ---- *)

(* src/pets/model.rs:639 *)
let write_minimal_pet () =
  scenario
    [ Act "write_pet_manifest( r#\"{ \"id\": \"chefito\", \
          \"displayName\": \"Chefito\", \"description\": \"A tiny \
          recipe-loving chef\", \"spritesheetPath\": \
          \"spritesheet.webp\" }\"#, )" ]

(* src/pets/model.rs:650 *)
let write_pet_manifest () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Act "fs::write(dir.path().join(\"pet.json\"), manifest).unwrap();";
      Act "catalog::write_test_spritesheet(&dir.path().join(\"spritesheet.webp\"));";
      Act "dir" ]

(* src/pets/model.rs:657 *)
let load_pet_from_dir () =
  scenario
    [ Act "Pet::load_with_codex_home(dir.path().to_str().unwrap(), \
          /*codex_home*/ None).unwrap()" ]

(* src/pets/model.rs:661 *)
let load_pet_error_from_dir () =
  scenario
    [ Act "Pet::load_with_codex_home(dir.path().to_str().unwrap(), \
          /*codex_home*/ None).unwrap_err()" ]

(* src/pets/model.rs:666 *)
let load_builtin_pet_uses_app_catalog_storage () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().unwrap();";
      Act "super::super::asset_pack::write_test_pack(codex_home.path());";
      Setup "let pet = Pet::load_with_codex_home(\"dewey\", /*codex_home*/ \
            Some(codex_home.path())).unwrap();";
      Check "assert_eq!(pet.id, \"dewey\");";
      Check "assert_eq!(pet.display_name, \"Dewey\");";
      Check "assert_eq!(pet.description, \"A tidy duck for calm workspace \
            days\");";
      Check "assert_eq!( pet.spritesheet_path, \
            super::super::builtin_spritesheet_path(codex_home.path(), \
            \"dewey-spritesheet-v4.webp\") );";
      Check "assert_eq!(pet.frame_width, 192);";
      Check "assert_eq!(pet.frame_height, 208);";
      Check "assert_eq!(pet.columns, 8);";
      Check "assert_eq!(pet.rows, 9);" ]

(* src/pets/model.rs:687 *)
let app_idle_animation_uses_calm_loop () =
  scenario
    [ Setup "let animations = with_default_animations(HashMap::new());";
      Setup "let idle = &animations[\"idle\"];";
      Check "assert_eq!(sprite_indices(idle), vec![0, 1, 2, 3, 4, 5]);";
      Check "assert_eq!(durations_ms(idle), vec![1680, 660, 660, 840, 840, \
            1920]);";
      Check "assert_eq!(idle.loop_start, Some(/*loop_start*/ 0));" ]

(* src/pets/model.rs:697 *)
let app_notification_states_use_expected_rows () =
  scenario
    [ Setup "let animations = with_default_animations(HashMap::new());";
      Check "assert_eq!( sprite_indices(&animations[\"waiting\"])[0..6], \
            vec![48, 49, 50, 51, 52, 53] );";
      Check "assert_eq!( sprite_indices(&animations[\"review\"])[0..6], \
            vec![64, 65, 66, 67, 68, 69] );";
      Check "assert_eq!( sprite_indices(&animations[\"failed\"])[0..8], \
            vec![40, 41, 42, 43, 44, 45, 46, 47] );" ]

(* src/pets/model.rs:715 *)
let custom_task_tracks_follow_state_and_other_tracks_honor_manifest () =
  scenario
    [ Setup "let animations = load_animations( [\"custom\", \"running\", \
            \"review\"] .into_iter() .map(|name| { ( name.to_string(), \
            AnimationSpec { frames: vec![1, 2], fps: Some(/*fps*/ 2.0), \
            loop_animation: Some(/*loop_animation*/ false), fallback: \
            \"idle\".to_string(), }, ) }...";
      Check "assert_eq!(animations[\"running\"].loop_start, Some(0));";
      Check "assert_eq!(animations[\"review\"].loop_start, Some(6));";
      Setup "let custom = &animations[\"custom\"];";
      Check "assert_eq!(sprite_indices(custom), vec![1, 2]);";
      Check "assert_eq!(durations_ms(custom), vec![500, 500]);";
      Check "assert_eq!(custom.loop_start, None);";
      Check "assert_eq!(custom.fallback, \"idle\");" ]

(* src/pets/model.rs:745 *)
let load_pet_directory_uses_app_pet_manifest_defaults () =
  scenario
    [ Setup "let dir = write_minimal_pet();";
      Setup "let pet = load_pet_from_dir(&dir);";
      Check "assert_eq!(pet.id, \"chefito\");";
      Check "assert_eq!(pet.display_name, \"Chefito\");";
      Check "assert_eq!(pet.frame_width, 192);";
      Check "assert_eq!(pet.frame_height, 208);";
      Check "assert_eq!(pet.columns, 8);";
      Check "assert_eq!(pet.rows, 9);";
      Check "assert_eq!(pet.frame_count(), 72);";
      Check "assert!(!pet.animations[\"idle\"].frames.is_empty());" ]

(* src/pets/model.rs:761 *)
let frame_cache_key_changes_with_spritesheet_contents () =
  scenario
    [ Setup "let dir = write_minimal_pet();";
      Setup "let spritesheet_path = dir.path().join(\"spritesheet.webp\");";
      Setup "let pet = load_pet_from_dir(&dir);";
      Setup "let first_key = pet.frame_cache_key().unwrap();";
      Setup "let image = image::RgbaImage::from_pixel( \
            catalog::SPRITESHEET_WIDTH, catalog::SPRITESHEET_HEIGHT, \
            image::Rgba([1, 2, 3, 255]), );";
      Act "image.save(&spritesheet_path).unwrap();";
      Setup "let pet = load_pet_from_dir(&dir);";
      Check "assert_ne!(pet.frame_cache_key().unwrap(), first_key);" ]

(* src/pets/model.rs:779 *)
let frame_cache_key_changes_with_frame_spec () =
  scenario
    [ Setup "let default_dir = write_minimal_pet();";
      Setup "let default_pet = load_pet_from_dir(&default_dir);";
      Setup "let custom_dir = write_pet_manifest( r#\"{ \"displayName\": \
            \"Tall\", \"spritesheetPath\": \"spritesheet.webp\", \
            \"frame\": { \"width\": 384, \"height\": 104, \"columns\": 4, \
            \"rows\": 18 } }\"#, );";
      Setup "let custom_pet = load_pet_from_dir(&custom_dir);";
      Check "assert_ne!( custom_pet.frame_cache_key().unwrap(), \
            default_pet.frame_cache_key().unwrap() );" ]

(* src/pets/model.rs:798 *)
let load_pet_json_path_uses_containing_directory () =
  scenario
    [ Setup "let dir = write_minimal_pet();";
      Setup "let pet = Pet::load_with_codex_home( \
            dir.path().join(\"pet.json\").to_str().unwrap(), \
            /*codex_home*/ None, ) .unwrap();";
      Setup "let expected = \
            dir.path().join(\"spritesheet.webp\").canonicalize().unwrap();";
      Check "assert_eq!(pet.spritesheet_path, expected);" ]

(* src/pets/model.rs:812 *)
let custom_pet_selector_loads_codex_home_pet_manifest () =
  scenario
    [ Setup "let dir = write_minimal_pet();";
      Setup "let codex_home = tempfile::tempdir().unwrap();";
      Setup "let pet_dir = \
            codex_home.path().join(\"pets\").join(\"chefito\");";
      Act "fs::create_dir_all(&pet_dir).unwrap();";
      Act "fs::copy(dir.path().join(\"pet.json\"), \
          pet_dir.join(\"pet.json\")).unwrap();";
      Act "fs::copy( dir.path().join(\"spritesheet.webp\"), \
          pet_dir.join(\"spritesheet.webp\"), ) .unwrap();";
      Setup "let pet = Pet::load_with_codex_home( \
            &custom_pet_selector(\"chefito\"), /*codex_home*/ \
            Some(codex_home.path()), ) .unwrap();";
      Check "assert_eq!(pet.id, \"custom-chefito\");";
      Check "assert_eq!(pet.spritesheet_path, \
            pet_dir.join(\"spritesheet.webp\"),);" ]

(* src/pets/model.rs:835 *)
let custom_pet_selector_falls_back_to_legacy_avatar_manifest () =
  scenario
    [ Setup "let dir = write_minimal_pet();";
      Setup "let codex_home = tempfile::tempdir().unwrap();";
      Setup "let avatar_dir = \
            codex_home.path().join(\"avatars\").join(\"legacy\");";
      Act "fs::create_dir_all(&avatar_dir).unwrap();";
      Act "fs::copy(dir.path().join(\"pet.json\"), \
          avatar_dir.join(\"avatar.json\")).unwrap();";
      Act "fs::copy( dir.path().join(\"spritesheet.webp\"), \
          avatar_dir.join(\"spritesheet.webp\"), ) .unwrap();";
      Setup "let pet = Pet::load_with_codex_home( \
            &custom_pet_selector(\"legacy\"), /*codex_home*/ \
            Some(codex_home.path()), ) .unwrap();";
      Check "assert_eq!(pet.id, \"custom-legacy\");";
      Check "assert_eq!(pet.display_name, \"Chefito\");" ]

(* src/pets/model.rs:858 *)
let custom_pet_rejects_spritesheet_path_escape () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().unwrap();";
      Setup "let pet_dir = \
            codex_home.path().join(\"pets\").join(\"escape\");";
      Act "fs::create_dir_all(&pet_dir).unwrap();";
      Act "fs::write( pet_dir.join(\"pet.json\"), r#\"{ \"displayName\": \
          \"Escape\", \"spritesheetPath\": \"../spritesheet.webp\" }\"#, \
          ) .unwrap();";
      Setup "let err = Pet::load_with_codex_home( \
            &custom_pet_selector(\"escape\"), /*codex_home*/ \
            Some(codex_home.path()), ) .unwrap_err();";
      Check "assert!( err.to_string() .contains(\"spritesheet path must \
            stay inside\") );" ]

(* src/pets/model.rs:884 *)
let custom_pet_rejects_zero_frame_dimensions () =
  scenario
    [ Setup "let dir = write_pet_manifest( r#\"{ \"displayName\": \"Zero\", \
            \"spritesheetPath\": \"spritesheet.webp\", \"frame\": { \
            \"width\": 0, \"height\": 208, \"columns\": 8, \"rows\": 9 } \
            }\"#, );";
      Setup "let err = load_pet_error_from_dir(&dir);";
      Check "assert!( err.to_string() .contains(\"pet frame dimensions and \
            grid counts must be non-zero\") );" ]

(* src/pets/model.rs:902 *)
let custom_pet_rejects_frame_grid_that_does_not_cover_spritesheet () =
  scenario
    [ Setup "let dir = write_pet_manifest( r#\"{ \"displayName\": \
            \"Short\", \"spritesheetPath\": \"spritesheet.webp\", \
            \"frame\": { \"width\": 192, \"height\": 208, \"columns\": 7, \
            \"rows\": 9 } }\"#, );";
      Setup "let err = load_pet_error_from_dir(&dir);";
      Check "assert!( err.to_string() .contains(\"pet frame grid must cover \
            spritesheet exactly\") );" ]

(* src/pets/model.rs:920 *)
let custom_pet_rejects_excessive_frame_count () =
  scenario
    [ Setup "let dir = write_pet_manifest( r#\"{ \"displayName\": \
            \"Dense\", \"spritesheetPath\": \"spritesheet.webp\", \
            \"frame\": { \"width\": 8, \"height\": 8, \"columns\": 192, \
            \"rows\": 234 } }\"#, );";
      Setup "let err = load_pet_error_from_dir(&dir);";
      Check "assert!(err.to_string().contains(\"exceeds maximum\"));" ]

(* src/pets/model.rs:935 *)
let custom_pet_rejects_empty_animation_frames () =
  scenario
    [ Setup "let dir = write_pet_manifest( r#\"{ \"displayName\": \
            \"Empty\", \"spritesheetPath\": \"spritesheet.webp\", \
            \"animations\": { \"idle\": { \"frames\": [] } } }\"#, );";
      Setup "let err = load_pet_error_from_dir(&dir);";
      Check "assert!( err.to_string() .contains(\"animation idle must \
            include at least one frame\") );" ]

(* src/pets/model.rs:955 *)
let custom_pet_rejects_animation_frame_outside_grid () =
  scenario
    [ Setup "let dir = write_pet_manifest( r#\"{ \"displayName\": \
            \"Outside\", \"spritesheetPath\": \"spritesheet.webp\", \
            \"animations\": { \"idle\": { \"frames\": [72] } } }\"#, );";
      Setup "let err = load_pet_error_from_dir(&dir);";
      Check "assert!( err.to_string() .contains(\"animation idle references \
            sprite index 72\") );" ]

(* src/pets/model.rs:975 *)
let custom_pet_rejects_invalid_animation_fps () =
  scenario
    [ Setup "let dir = write_pet_manifest( r#\"{ \"displayName\": \"Fast\", \
            \"spritesheetPath\": \"spritesheet.webp\", \"animations\": { \
            \"idle\": { \"frames\": [0], \"fps\": 120.0 } } }\"#, );";
      Setup "let err = load_pet_error_from_dir(&dir);";
      Check "assert!( err.to_string() .contains(\"animation idle fps must \
            be finite and between\") );" ]

(* src/pets/model.rs:995 *)
let custom_pet_rejects_animation_fallback_to_missing_animation () =
  scenario
    [ Setup "let dir = write_pet_manifest( r#\"{ \"displayName\": \
            \"Fallback\", \"spritesheetPath\": \"spritesheet.webp\", \
            \"animations\": { \"wave\": { \"frames\": [1], \"loop\": \
            false, \"fallback\": \"missing\" } } }\"#, );";
      Setup "let err = load_pet_error_from_dir(&dir);";
      Check "assert!( err.to_string() .contains(\"animation wave fallback \
            missing does not exist\") );" ]

(* src/pets/model.rs:1014 *)
let sprite_indices () =
  scenario
    [ Act "animation .frames .iter() .map(|frame| frame.sprite_index) \
          .collect()" ]

(* src/pets/model.rs:1022 *)
let durations_ms () =
  scenario
    [ Act "animation .frames .iter() .map(|frame| \
          frame.duration.as_millis()) .collect()" ]

(* ---- src/pets/picker.rs ---- *)

(* src/pets/picker.rs:200 *)
let write_pet () =
  scenario
    [ Setup "let pet_dir = dir.join(\"pets\").join(folder_name);";
      Act "fs::create_dir_all(&pet_dir).unwrap();";
      Act "fs::write( pet_dir.join(\"pet.json\"), format!( r#\"{{ \"id\": \
          \"{folder_name}\", \"displayName\": \"{display_name}\", \
          \"description\": \"custom pet\", \"spritesheetPath\": \
          \"spritesheet.webp\" }}\"# ), ) .unwrap();";
      Act "catalog::write_test_spritesheet(&pet_dir.join(\"spritesheet.webp\"));" ]

(* src/pets/picker.rs:218 *)
let write_legacy_avatar () =
  scenario
    [ Setup "let avatar_dir = dir.join(\"avatars\").join(folder_name);";
      Act "fs::create_dir_all(&avatar_dir).unwrap();";
      Act "fs::write( avatar_dir.join(\"avatar.json\"), format!( r#\"{{ \
          \"displayName\": \"{display_name}\", \"description\": \"legacy \
          custom pet\", \"spritesheetPath\": \"spritesheet.webp\" }}\"# \
          ), ) .unwrap();";
      Act "catalog::write_test_spritesheet(&avatar_dir.join(\"spritesheet.webp\"));" ]

(* src/pets/picker.rs:236 *)
let picker_lists_app_bundled_and_custom_pets () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().unwrap();";
      Act "write_pet(codex_home.path(), \"chefito\", \"Chefito\");";
      Setup "let params = build_pet_picker_params( Some(\"chefito\"), \
            codex_home.path(), PetPickerPreviewState::default(), );";
      Check "assert_eq!( params .items .iter() .map(|item| \
            item.name.as_str()) .collect::<Vec<_>>(), vec![ \"Disable \
            terminal pets\", \"BSOD\", \"Chefito\", \"Codex\", \"Dewey\", \
            \"Fireball\", \"Null Signal\", \"Rocky\", \"Seedy\", \
            \"Stacky\", ], );";
      Check "assert_eq!(params.initial_selected_idx, Some(2));";
      Check "assert_eq!( params.items[2].search_value.as_deref(), \
            Some(\"custom:chefito\") );" ]

(* src/pets/picker.rs:273 *)
let picker_preselects_codex_without_marking_it_current_when_no_pet_is_configured () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().unwrap();";
      Setup "let params = build_pet_picker_params( /*current_pet*/ None, \
            codex_home.path(), PetPickerPreviewState::default(), );";
      Check "assert_eq!(params.initial_selected_idx, Some(2));";
      Check "assert_eq!(params.items[2].name, \"Codex\");";
      Check "assert!(!params.items[2].is_current);" ]

(* src/pets/picker.rs:287 *)
let picker_marks_disabled_pet_as_current () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().unwrap();";
      Setup "let params = build_pet_picker_params( Some(DISABLED_PET_ID), \
            codex_home.path(), PetPickerPreviewState::default(), );";
      Check "assert_eq!(params.initial_selected_idx, Some(0));";
      Check "assert_eq!(params.items[0].name, \"Disable terminal pets\");";
      Check "assert_eq!(params.items[0].description, None);";
      Check "assert!(params.items[0].is_current);";
      Check "assert_eq!( params.items[0].search_value.as_deref(), \
            Some(\"disable disabled hide hidden off none\") );" ]

(* src/pets/picker.rs:306 *)
let picker_imports_legacy_avatar_manifests () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().unwrap();";
      Act "write_legacy_avatar(codex_home.path(), \"legacy\", \
          \"Legacy\");";
      Setup "let params = build_pet_picker_params( Some(\"custom:legacy\"), \
            codex_home.path(), PetPickerPreviewState::default(), );";
      Setup "let legacy = params .items .iter() .find(|item| item.name == \
            \"Legacy\") .unwrap();";
      Check "assert!(legacy.is_current);";
      Check "assert_eq!(legacy.search_value.as_deref(), \
            Some(\"custom:legacy\"));" ]

(* ---- src/pets/preview.rs ---- *)

(* src/pets/preview.rs:154 *)
let centered_text_area_centers_vertically () =
  scenario
    [ Check "assert_eq!( centered_text_area( Rect::new( /*x*/ 5, /*y*/ 10, \
            /*width*/ 20, /*height*/ 8 ), /*height*/ 2 ), Rect::new( /*x*/ \
            5, /*y*/ 13, /*width*/ 20, /*height*/ 2 ) );" ]

let all_scenarios =
  [ kitty_png_transmission_encodes_inline_data ();
    tmux_passthrough_wraps_and_escapes_control_sequence ();
    parses_protocol_selection ();
    auto_protocol_requires_virtual_placements_inside_tmux ();
    explicit_protocol_still_resolves_inside_tmux ();
    sixel_frame_encodes_without_external_crate ();
    kitty_file_png_transmission_encodes_local_file_reference ();
    ambient_pet_image_restores_cursor_after_drawing ();
    kitty_pet_image_clear_deletes_without_moving_cursor ();
    kitty_local_file_pet_image_uses_file_reference_without_inline_payload ();
    sixel_pet_image_clears_cell_area_before_redrawing ();
    sixel_pet_image_clear_erases_last_drawn_area ();
    missing_frame_is_an_asset_error ();
    writer_failure_is_a_terminal_error ();
    write_minimal_pet ();
    write_pet_manifest ();
    load_pet_from_dir ();
    load_pet_error_from_dir ();
    load_builtin_pet_uses_app_catalog_storage ();
    app_idle_animation_uses_calm_loop ();
    app_notification_states_use_expected_rows ();
    custom_task_tracks_follow_state_and_other_tracks_honor_manifest ();
    load_pet_directory_uses_app_pet_manifest_defaults ();
    frame_cache_key_changes_with_spritesheet_contents ();
    frame_cache_key_changes_with_frame_spec ();
    load_pet_json_path_uses_containing_directory ();
    custom_pet_selector_loads_codex_home_pet_manifest ();
    custom_pet_selector_falls_back_to_legacy_avatar_manifest ();
    custom_pet_rejects_spritesheet_path_escape ();
    custom_pet_rejects_zero_frame_dimensions ();
    custom_pet_rejects_frame_grid_that_does_not_cover_spritesheet ();
    custom_pet_rejects_excessive_frame_count ();
    custom_pet_rejects_empty_animation_frames ();
    custom_pet_rejects_animation_frame_outside_grid ();
    custom_pet_rejects_invalid_animation_fps ();
    custom_pet_rejects_animation_fallback_to_missing_animation ();
    sprite_indices ();
    durations_ms ();
    write_pet ();
    write_legacy_avatar ();
    picker_lists_app_bundled_and_custom_pets ();
    picker_preselects_codex_without_marking_it_current_when_no_pet_is_configured ();
    picker_marks_disabled_pet_as_current ();
    picker_imports_legacy_avatar_manifests ();
    centered_text_area_centers_vertically () ]

(* ---- executable semantic pins ---- *)
(* pets preview centering (upstream exact case) and image
   protocol selection parsing/resolution. *)
let pets_image_model_picker_pin =
  let module P = Codex_pets_catalog_preview_protocol_surface in
  P.centered_text_area
    { P.x = 5; P.y = 10; P.width = 20; P.height = 8 } 2
  = { P.x = 5; P.y = 13; P.width = 20; P.height = 2 }
  && P.centered_text_area
       { P.x = 0; P.y = 0; P.width = 10; P.height = 3 } 9
     = { P.x = 0; P.y = 0; P.width = 10; P.height = 3 }
  && P.protocol_selection_of_string "kitty" = Ok P.Kitty
  && P.protocol_selection_of_string "sixel" = Ok P.Sixel
  && P.protocol_selection_of_string "auto" = Ok P.Auto
  && (match P.protocol_selection_of_string "ansi" with
      | Error _ -> true
      | Ok _ -> false)
  && P.kitty_chunk_size = 4096
