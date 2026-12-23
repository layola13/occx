(* par527: dialogs/connect/model/palette/settings rescan vs
   opencode v2.6.6 (source read as text only, never compiled or
   run: cli-rs dialogs/settings.rs SETTINGS/change/display/
   number_value, local cli_config.rs update_value, jsonc.rs
   number_text; registry order re-checked, 38 settings).

   Gap fixed: a stepped numeric setting was written to cli.json
   through Printf "%g" (six significant digits), so volume
   0.2 + 0.1 persisted as 0.3 and a scroll speed of 1.48456789
   as 1.48457. The original writes number_value(...) through
   jsonc number_text, i.e. JS Number.toString shortest
   round-trip: 0.30000000000000004 / 1.48456789. Whole numbers
   under 9e15 write as integers (-0 as 0), and NaN/Infinity
   become null (serde Number::from_f64), where the replica
   wrote "nan"/"inf" (%g) or 0 (int_of_float infinity). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par527: " ^ name)

let json_number value =
  Tui_effects.json_of_setting_value (Tui_dialogs.SNumber value)

let setting id =
  List.find
    (fun (s : Tui_dialogs.setting) -> Tui_dialogs.setting_id s = id)
    Tui_dialogs.settings

(* --- number_value / number_text write shape --- *)
let () =
  check "volume step keeps shortest round-trip"
    (json_number (0.2 +. 0.1) = Json.Number "0.30000000000000004");
  check "scroll speed keeps every digit"
    (json_number 1.48456789 = Json.Number "1.48456789");
  check "whole number writes as integer"
    (json_number 2250. = Json.Number "2250");
  check "negative zero writes as 0" (json_number (-0.) = Json.Number "0");
  check "just under 9e15 integer"
    (json_number 8999999999999999. = Json.Number "8999999999999999");
  check "at 9e15 still plain JS digits"
    (json_number 9.0e15 = Json.Number "9000000000000000");
  check "large finite uses JS exponent"
    (json_number 1.0e21 = Json.Number "1e+21");
  check "small finite uses JS exponent"
    (json_number 1.0e-7 = Json.Number "1e-7");
  check "nan writes null" (json_number Float.nan = Json.Null);
  check "infinity writes null" (json_number Float.infinity = Json.Null);
  check "negative infinity writes null"
    (json_number Float.neg_infinity = Json.Null);
  check "bool unchanged"
    (Tui_effects.json_of_setting_value (Tui_dialogs.SBool true)
     = Json.Bool true);
  check "string unchanged"
    (Tui_effects.json_of_setting_value (Tui_dialogs.SString "dark")
     = Json.String "dark")

(* --- end to end: stepping volume persists the exact double --- *)
let () =
  let volume = setting "attention.volume" in
  let next =
    Tui_dialogs.setting_change (Some (Tui_dialogs.SNumber 0.2)) volume 1
  in
  check "volume step value" (next = Some (Tui_dialogs.SNumber (0.2 +. 0.1)));
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      ("par527-" ^ string_of_int (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ());
  let path = Filename.concat dir "cli.json" in
  let _next, error =
    Tui_effects.save_setting_result ~path (Json.Object []) volume
      (Option.get next)
  in
  check "volume save no error" (error = None);
  let channel = open_in_bin path in
  let text =
    Fun.protect
      ~finally:(fun () -> close_in_noerr channel)
      (fun () -> really_input_string channel (in_channel_length channel))
  in
  check "cli.json holds exact stepped volume"
    (let needle = "\"volume\": 0.30000000000000004" in
     let n = String.length needle and h = String.length text in
     let rec go i =
       i + n <= h && (String.sub text i n = needle || go (i + 1))
     in
     go 0);
  (* the persisted text parses back to the stepped double *)
  check "persisted volume round-trips"
    (match Tui_effects.stored_of_config (Tui_effects.load_config path) volume with
     | Some (Tui_dialogs.SNumber value) -> value = 0.2 +. 0.1
     | _ -> false);
  print_endline "par527 ok"
