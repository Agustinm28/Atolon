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

1. Copy `i18n/en.json` to `i18n/<code>.json`, for example `i18n/fr.json`, and translate the values. Leave the keys as they are, and keep the spaces at the start or end of a value.
2. Add the language to `languages` in `config/I18n.qml`: `{ value: "fr", text: "Français" }`.
3. Run `python3 packaging/check.py`: it lists what is missing.

Terminal messages and release notes are only in Spanish and English for now.

## Changing the code

- Comments and interface texts are in Spanish. Every visible text goes inside `I18n.tr("…")`, with its English translation in `i18n/en.json`.
- Whatever depends on KDE goes in `platform/kde/`.
- Colors, sizes and radii come from `config/Theme.qml`, so that every theme works.
- One change per pull request, with a screenshot if it can be seen.
- Run `python3 packaging/check.py` before sending it; GitHub runs the same check.

By contributing you agree to publish your work under the [GPL-3.0](LICENSE).
