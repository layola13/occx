(* Global i18n: cxu locale semantics (options, aliases,
   fallback, interpolation) + host catalog translation.
   See docs/I18N.md. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("check failed: " ^ name)

let () =
  check "options order"
    (List.map fst I18n.locale_options
    = [ "en"; "zh"; "zh-TW"; "ja"; "ko"; "vi"; "de"; "fr"; "es"; "pt" ]);
  check "labels"
    (I18n.label_of "zh" = "简体中文"
    && I18n.label_of "pt" = "Português");
  check "htmlLang" (I18n.html_lang "zh" = "zh-CN"
                    && I18n.html_lang "ja" = "ja");
  check "alias tc" (I18n.normalize "tc" = Some "zh-TW");
  check "alias zh-Hant" (I18n.normalize "zh-Hant" = Some "zh-TW");
  check "alias cn" (I18n.normalize "cn" = Some "zh");
  check "alias zh-CN" (I18n.normalize "zh-CN" = Some "zh");
  check "region" (I18n.normalize "en-US" = Some "en");
  check "label input" (I18n.normalize "日本語" = Some "ja");
  check "unsupported" (I18n.normalize "xx" = None);
  (* English identity: default UI byte-identical *)
  check "set en" (I18n.set_locale "en");
  check "en identity" (I18n.tr "Settings" = "Settings");
  check "set zh" (I18n.set_locale "zh");
  check "zh settings" (I18n.tr "Settings" = "设置");
  check "zh search" (I18n.tr "Search" = "搜索");
  check "fallback source"
    (I18n.tr "No such UI string" = "No such UI string");
  check "zh switch session" (I18n.tr "Switch session" = "切换会话");
  check "zh reverse views" (I18n.tr "Reverse Views" = "左右视图互换");
  check "zh two columns" (I18n.tr "Two columns" = "两列");
  check "set ja" (I18n.set_locale "ja");
  check "ja settings" (I18n.tr "Settings" = "設定");
  check "set pt" (I18n.set_locale "pt");
  check "pt settings" (I18n.tr "Settings" <> "Settings");
  (* every catalog entry covers all nine locales *)
  List.iter
    (fun (source, translations) ->
      check ("coverage " ^ source)
        (List.length translations = 9))
    I18n_catalog.entries;
  check "catalog size" (List.length I18n_catalog.entries >= 228);
  (* cxu keyed packs: fallback + interpolation *)
  check "set zh again" (I18n.set_locale "zh");
  let packs =
    [
      ("en", [ ("app.currentRelay", "Current relay: {provider}") ]);
      ("zh", [ ("app.language", "语言") ]);
    ]
  in
  check "pack hit" (I18n.t_of_packs packs "app.language" = "语言");
  check "pack en fallback + interp"
    (I18n.t_of_packs packs
       ~values:[ ("provider", "foo") ]
       "app.currentRelay"
    = "Current relay: foo");
  check "pack key fallback"
    (I18n.t_of_packs packs "missing.key" = "missing.key");
  ignore (I18n.set_locale "en");
  print_endline "test_i18n ok"
