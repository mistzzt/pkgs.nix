# codex

llm-agents.nix can lag days behind Codex releases. This package pins a newer release and builds it with llm-agents.nix's recipe: `default.nix` passes our `hashes.json` to the `llm-agents` input's codex package through `.override { versionData = ...; }`, so no recipe code lives here. Once upstream reaches our pin, `default.nix` returns upstream's package unchanged, and cache.numtide.com can substitute it.

`update.py` reuses upstream's updater as well. That updater rewrites the `hashes.json` beside it and builds `.#codex` from its own flake to learn the cargoHash, so `update.py` runs it in a writable copy of the locked input with our pin swapped in, then copies the result back.

When a release needs a recipe change, wait until llm-agents.nix main has it, then run `nix flake update llm-agents`. Do not copy or patch the recipe here.
