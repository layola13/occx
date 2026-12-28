# /connect — pick openairouter model and reasoning effort

Run the OCaml plugin binary shipped with this plugin:

    bin/ococrouter connect [<model>] [--effort none|minimal|low|medium|high|xhigh]

- No model: list every relay/free model from openairouter discovery.
- With model (relay:<provider>/<group>/<model> or free:<model>) and
  optional effort: health-checks the router, verifies the model exists,
  backs up config.toml, then writes model + model_provider=openairouter
  + model_reasoning_effort. New sessions/turns pick it up from config.
- Router address/token: OCOCROUTER_URL / OCOCROUTER_TOKEN env, or
  --url/--token flags. Port comes from openairouter, never guessed.
- `bin/ococrouter off` byte-restores the original config.toml.
