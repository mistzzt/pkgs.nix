# codex

This package reuses llm-agents.nix's codex recipe (the `llm-agents` flake input) via `.override { versionData = <hashes.json>; }`, so the recipe lives upstream and is not duplicated here. Once upstream's version reaches our pin, `default.nix` returns upstream's package unchanged, which is substitutable from cache.numtide.com.

`update.py` runs upstream's own `update.py` against our pin inside a writable copy of the locked `llm-agents` input, so the pin is always computed with the recipe that `default.nix` overrides.

If a new release needs a recipe change, update the `llm-agents` input (`nix flake update llm-agents`) once llm-agents.nix main has it. Do not copy or patch the recipe here.
