(* Built-in pet catalog, picker preview state and pet image
   protocol surface.  Upstream: pets/catalog.rs (8 non-test
   residual declarations; its cfg(test) spritesheet helper
   stays registered), pets/image_protocol.rs (10) and
   pets/preview.rs (10) non-test bodies at 52baeae.  Host
   file/terminal effects are explicit plans; catalog data,
   ANSI bytes, cache naming and preview wording follow
   upstream.  ococ overlap: none beyond generic image-cell
   shapes registered only; catalog/preview/protocol policy
   is codex surface. *)

(* ---- pets/catalog.rs ---- *)

let default_frame_width = 192
let default_frame_height = 208
let default_frame_columns = 8
let default_frame_rows = 9
let spritesheet_width = default_frame_width * default_frame_columns
let spritesheet_height = default_frame_height * default_frame_rows

type builtin_pet = {
  id : string;
  display_name : string;
  description : string;
  spritesheet_file : string;
}

let builtin_pets =
  [ { id = "codex"; display_name = "Codex";
      description = "The original Codex companion";
      spritesheet_file = "codex-spritesheet-v4.webp" };
    { id = "dewey"; display_name = "Dewey";
      description = "A tidy duck for calm workspace days";
      spritesheet_file = "dewey-spritesheet-v4.webp" };
    { id = "fireball"; display_name = "Fireball";
      description = "Hot path energy for fast iteration";
      spritesheet_file = "fireball-spritesheet-v4.webp" };
    { id = "rocky"; display_name = "Rocky";
      description = "A steady rock when the diff gets large";
      spritesheet_file = "rocky-spritesheet-v4.webp" };
    { id = "seedy"; display_name = "Seedy";
      description = "Small green shoots for new ideas";
      spritesheet_file = "seedy-spritesheet-v4.webp" };
    { id = "stacky"; display_name = "Stacky";
      description = "A balanced stack for deep work";
      spritesheet_file = "stacky-spritesheet-v4.webp" };
    { id = "bsod"; display_name = "BSOD";
      description = "A tiny blue-screen gremlin";
      spritesheet_file = "bsod-spritesheet-v4.webp" };
    { id = "null-signal"; display_name = "Null Signal";
      description = "Quiet signal from the void";
      spritesheet_file = "null-signal-spritesheet-v4.webp" } ]

let builtin_pet id = List.find_opt (fun pet -> pet.id = id) builtin_pets

(* ---- pets/image_protocol.rs ---- *)

let esc = "\x1b"
let st = "\x1b\\"
let kitty_chunk_size = 4096
let sixel_cache_version = "v2"

type image_protocol = Kitty_protocol | Sixel_protocol

type pet_image_support =
  | Supported of image_protocol
  | Unsupported of string

type protocol_selection = Auto | Kitty | Sixel

let protocol_selection_resolve selection ~detect =
  match selection with
  | Kitty -> Supported Kitty_protocol
  | Sixel -> Supported Sixel_protocol
  | Auto -> detect ()

let protocol_selection_of_string value =
  match value with
  | "auto" -> Ok Auto
  | "kitty" -> Ok Kitty
  | "sixel" -> Ok Sixel
  | other ->
      Error
        ("unknown protocol " ^ other
         ^ "; expected auto, kitty, or sixel")

(* wrap_graphics_command (terminal_capabilities) is a host
   hook: tmux passthrough wrapping around the raw command. *)
let kitty_delete_image ~wrap image_id =
  wrap (Printf.sprintf "%s_Ga=d,d=I,i=%d,q=2;%s" esc image_id st)

type kitty_placement = Cursor of int | Virtual of int

let kitty_image_id_arg placement =
  match placement with
  | Cursor id -> Printf.sprintf ",i=%d" id
  | Virtual id -> Printf.sprintf ",i=%d,U=1" id

(* Lowercase d=i removes placements but keeps uploaded pixel
   data; the follow-up a=p re-places without cursor move. *)
let kitty_move_image ~wrap id ~columns ~rows =
  wrap
    (Printf.sprintf
       "%s_Ga=d,d=i,i=%d,q=2;%s%s_Ga=p,i=%d,c=%d,r=%d,C=1,q=2;%s"
       esc id st esc id columns rows st)

(* Virtual placement draw: tmux moves these cells with the
   pane; Kitty inherits subsequent columns in each row.  The
   id rides in the foreground color, rows are marked with
   U+10EEEE plus combining diacritics. *)
let virtual_placeholder = "\244\142\187\174" (* U+10EEEE *)

let virtual_row_marks =
  [ "\204\133"; "\204\141"; "\204\142"; "\204\144"; "\204\146";
    "\205\189" ]

let kitty_virtual_draw ~id ~x ~y ~width ~height =
  let r = (id lsr 16) land 0xff in
  let g = (id lsr 8) land 0xff in
  let b = id land 0xff in
  let remaining =
    String.concat ""
      (List.init (max 0 (width - 1)) (fun _ -> virtual_placeholder))
  in
  let rows =
    List.init height (fun row ->
        let mark =
          match List.nth_opt virtual_row_marks row with
          | Some mark -> mark
          | None -> ""
        in
        Printf.sprintf "\x1b[%d;%dH%s%s%s" (y + row + 1) (x + 1)
          virtual_placeholder mark remaining)
  in
  Printf.sprintf "\x1b[38;2;%d;%d;%dm" r g b
  ^ String.concat "" rows ^ "\x1b[39m"

let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode bytes =
  let len = String.length bytes in
  let buf = Buffer.create ((len + 2) / 3 * 4) in
  let rec go i =
    if i < len then begin
      let a = Char.code bytes.[i] in
      let b = if i + 1 < len then Char.code bytes.[i + 1] else 0 in
      let c = if i + 2 < len then Char.code bytes.[i + 2] else 0 in
      Buffer.add_char buf base64_alphabet.[a lsr 2];
      Buffer.add_char buf base64_alphabet.[(a land 3) lsl 4 lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < len then
           base64_alphabet.[(b land 15) lsl 2 lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < len then base64_alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let chunks_of size text =
  let rec go i acc =
    if i >= String.length text then List.rev acc
    else
      let len = min size (String.length text - i) in
      go (i + len) (String.sub text i len :: acc)
  in
  go 0 []

(* kitty_transmit_png_bytes: base64 payload in 4096-byte
   chunks, m=1 while more follow; first chunk carries the
   transmit header. *)
let kitty_transmit_png_bytes ~wrap png ~columns ~rows placement =
  let payload = base64_encode png in
  let chunks = chunks_of kitty_chunk_size payload in
  let total = List.length chunks in
  let command =
    String.concat ""
      (List.mapi
         (fun index chunk ->
           let more_flag = if index + 1 < total then 1 else 0 in
           if index = 0 then
             Printf.sprintf "%s_Ga=T,t=d,f=100,c=%d,r=%d,q=2%s,m=%d,C=1;%s%s"
               esc columns rows (kitty_image_id_arg placement) more_flag
               chunk st
           else
             Printf.sprintf "%s_Gm=%d,q=2;%s%s" esc more_flag chunk st)
         chunks)
  in
  wrap command

(* kitty_transmit_png_with_id: read error context is
   "read {path}". *)
let kitty_transmit_png_with_id ~wrap ~read_file path ~columns ~rows
    placement =
  match read_file path with
  | Error _ -> Error ("read " ^ path)
  | Ok png ->
      Ok (kitty_transmit_png_bytes ~wrap png ~columns ~rows placement)

(* kitty_transmit_png_file_with_id: t=f file transmission of
   the canonicalized path, base64-encoded. *)
let kitty_transmit_png_file_with_id ~wrap ~canonicalize path ~columns
    ~rows placement =
  match canonicalize path with
  | Error _ -> Error ("canonicalize " ^ path)
  | Ok canonical ->
      let payload = base64_encode canonical in
      Ok
        (wrap
           (Printf.sprintf "%s_Ga=T,t=f,f=100,c=%d,r=%d,q=2%s,C=1;%s%s"
              esc columns rows (kitty_image_id_arg placement) payload st))

(* sixel_frame: cached encode under
   {stem}_h{height}_v2.six; existing cache short-circuits;
   resize keeps aspect with Lanczos3, dimensions floor at 1. *)
let sixel_cache_path ~cache_dir ~stem ~height_px =
  cache_dir ^ "/" ^ stem ^ "_h" ^ string_of_int height_px ^ "_"
  ^ sixel_cache_version ^ ".six"

let sixel_scaled_width ~frame_width ~frame_height ~height_px =
  let height = max 1 height_px in
  if frame_height <= 0 then 1
  else max 1 (frame_width * height / frame_height)

type sixel_frame_plan =
  | Use_cached of string
  | Encode_and_write of string
  | Sixel_error of string

let sixel_frame ~cache_dir ~stem ~height_px ~cache_exists =
  match stem with
  | None -> Sixel_error "frame path has no valid file stem"
  | Some stem ->
      let path = sixel_cache_path ~cache_dir ~stem ~height_px in
      if cache_exists path then Use_cached path
      else Encode_and_write path

(* ---- pets/preview.rs ---- *)

type rect = { x : int; y : int; width : int; height : int }

type pet_picker_preview_status =
  | Hidden
  | Loading
  | Disabled
  | Ready
  | Preview_error of string

type pet_picker_preview_inner = {
  status : pet_picker_preview_status;
  last_area : rect option;
}

type pet_picker_preview_state = { inner : pet_picker_preview_inner ref }

let preview_state_new () =
  { inner = ref { status = Hidden; last_area = None } }

let preview_update state f =
  (* A poisoned lock silently drops the update upstream. *)
  state.inner := f !(state.inner)

let set_loading state =
  preview_update state (fun inner -> { inner with status = Loading })

let set_disabled state =
  preview_update state (fun inner -> { inner with status = Disabled })

let set_ready state =
  preview_update state (fun inner -> { inner with status = Ready })

let set_error state message =
  preview_update state
    (fun inner -> { inner with status = Preview_error message })

let preview_clear state =
  preview_update state (fun _ -> { status = Hidden; last_area = None })

(* take_area: the picker remembers the last preview area for
   out-of-band image rendering; taking consumes it. *)
let take_area state =
  let area = !(state.inner).last_area in
  state.inner := { !(state.inner) with last_area = None };
  area

type pet_picker_preview_renderable = {
  renderable_inner : pet_picker_preview_inner ref;
}

let preview_renderable state = { renderable_inner = state.inner }

let preview_desired_height _width = 4

let centered_text_area area height =
  let height = min height area.height in
  let y = area.y + (max 0 (area.height - height) / 2) in
  { x = area.x; y; width = area.width; height }

(* Renderable::render: records last_area even when hidden or
   ready (both render nothing); loading/disabled/error draw
   a centered bold title plus optional dim body. *)
let preview_render renderable area =
  let inner = !(renderable.renderable_inner) in
  renderable.renderable_inner := { inner with last_area = Some area };
  match inner.status with
  | Hidden | Ready -> None
  | Loading -> Some ("Loading preview...", None)
  | Disabled -> Some ("Terminal pets disabled", Some "No pet will be shown.")
  | Preview_error message -> Some ("Preview unavailable", Some message)

let preview_text_area area body =
  centered_text_area area (if body = None then 1 else 2)
