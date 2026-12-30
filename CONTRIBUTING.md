# Contributing

Issues and pull requests are welcome, in English or Spanish.

## Reporting a problem

Use the bug report form and include the versions it asks for: many problems depend on the combination of Quickshell, Qt and Plasma.

## Running it from the repository

```sh
git clone https://github.com/Agustinm28/Atolon.git
cd Atolon
./install.sh --check                        # only checks the dependencies
ATOLON_CONFIG=/tmp/atolon.json bin/atolon   # with separate settings
```

It opens next to the Plasma panel and reloads when a file changes. On its first run Atolon applies its style to apps and windows; Settings → System look turns that off.

## Translating

The interface is written in Spanish, and that text is the key of each translation.

German, French, Italian, Brazilian Portuguese and Russian were translated with AI and no native speaker has reviewed them yet. Corrections are very welcome: edit the value in `i18n/<code>.json`, even if it is a single word.

To add a language:

1. Copy `i18n/en.json` to `i18n/<code>.json`, for example `i18n/pl.json`, and translate the values. Leave the keys as they are, and keep the spaces at the start or end of a value.
2. Add the language to `languages` in `config/I18n.qml`: `{ value: "pl", text: "Polski" }`.
3. Run `python3 packaging/check.py`: it lists what is missing.

The buttons in the quick settings are narrow: prefer short words there.

The installer, the command help and the release notes are only in Spanish and English for now.

## Changing the code

- Comments and interface texts are in Spanish. Every visible text goes inside `I18n.tr("…")`, with its English translation in `i18n/en.json`.
- After adding or renaming an option in the settings, run `python3 packaging/search.py`, so that the settings search finds it.
- Whatever depends on KDE goes in `platform/kde/`.
- Colors, sizes and radii come from `config/Theme.qml`, so that every theme works.
- One change per pull request, with a screenshot if it can be seen.
- If users will notice the change, describe it in `CHANGELOG.md`, under `[Unreleased]`, in English.
- Run the same checks as GitHub before sending it:

```sh
python3 packaging/check.py                 # translations, versions and scripts
python3 -m unittest discover -s tests      # tests, without touching your settings
python3 packaging/qml.py                   # QML syntax, needs qt6-declarative
```

Nobody pushes to `main` directly: every change arrives through a pull request, and it can only be merged when those checks pass. The rule is in `.github/rulesets/main.json`.

## Publishing a version

1. `CHANGELOG.md` has a summary and the changes under `[Unreleased]`: that text becomes the GitHub release.
2. Run `python3 packaging/release.py "novedad corta en español" "the same in English"`, with one pair for each highlight. Atolon shows those in Settings → Updates. The script picks the version number.
3. Commit, push and open a pull request to `main`. When it is merged, GitHub Actions creates the tag and the release.

By contributing you agree to publish your work under the [GPL-3.0](LICENSE).
