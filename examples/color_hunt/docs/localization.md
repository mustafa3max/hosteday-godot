# Localization

`localization/translations.csv` is the runtime source imported by Godot.
Columns:

- `keys`
- `en`
- `ar`

The file is UTF-8. In Excel or LibreOffice, import it as comma-separated UTF-8.
When Excel shows Arabic incorrectly, reopen as UTF-8 with BOM and save back as
CSV UTF-8.

## Add a string

1. Add one row with a stable lowercase snake-case key.
2. Supply English and Arabic.
3. Use `tr("your_key")` in GDScript.
4. Run `python3 tests/verify_localization.py`.
5. Reimport the project in Godot.

## RTL/LTR

`ColorHuntLocalization` sets `TranslationServer` locale and the root
`Control.layout_direction`. Arabic uses RTL; English uses LTR. Controls with
numbers or player names remain data-driven and should not be reordered inside
translated strings.

No machine translation runs in the game. No XLSX file is a runtime dependency.
