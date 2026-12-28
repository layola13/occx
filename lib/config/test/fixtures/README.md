# config golden fixtures (golden class b, CONTRACT.md section 7)

Source-of-truth: upstream codex-rs at baseline 52baeae (config/src
loader/mod.rs, strict_config.rs, diagnostics.rs, config_requirements.rs,
core/src/config/edit.rs). The oracle binary 0.164.0-alpha.9 predates the
baseline; version-skew diffs are known-diffs, spec follows source.

Cases (input -> expected):
- valid.toml: parses; model/approval/sandbox/projects/mcp/features decode.
- invalid.toml + invalid.expected.txt: parse error rendered
  path:line:col with gutter/caret (diagnostics.rs format_config_error).
- layering/{system,user,profile,project}.toml + layering.expected.txt:
  packaged < system < user < profile < project(trusted, denylist
  stripped) < session flags; nearer layer wins per key, tables merge.
- trust/{user,project}.toml: untrusted project layer disabled with
  reason "<file> is disabled because the project is not trusted";
  trusted strips PROJECT_LOCAL_CONFIG_DENYLIST keys.
- strict.toml + strict.expected.txt: strict mode error
  "unknown configuration field `modle`" at the key span; non-strict
  ignored-config warning wording.
- requirements.toml + requirements-config.toml +
  requirements.expected.txt: allowed_* constraint fallback + startup
  warning, feature pin, exact field replacement.
- writeback.before.toml + writeback.after.toml: ConfigEdit batch
  (set model, notice flag, plugin enable, trust) preserving comments
  and untouched formatting byte-for-byte.
