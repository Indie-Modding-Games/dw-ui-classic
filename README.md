# dw-ui-classic

The classic interface of [dw-engine](https://github.com/Indie-Modding-Games/dw-engine) games: every menu, the HUD
and the skins (original, ribbon, pixel, devvago, and modern, the base under them), as RmlUi documents, RCSS sheets and Lua.

It is content only. The engine draws it, runs its Lua in a sandbox and gives it the UI API; this repository is the
`ui_classic` pack the engine mounts (`packs/ui_classic`). dw-engine pins it as a submodule at `packages/ui_classic`, and this repository pins dw-engine at `engine/` for
its screen tests (`tests/`).

- [Editing screens](docs/en/editing-screens.md) ([español](docs/es/editing-screens.md)): where things are, previewing
  a change in the game, the one-variant-per-skin rule and the checks.
- [Living tables](docs/en/living-tables.md) ([español](docs/es/living-tables.md)): the scenes that move the card duel's
  tables.

## License

[MIT](LICENSE).
