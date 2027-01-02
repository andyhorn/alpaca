# Changelog

## [1.2.0](https://github.com/andyhorn/alpaca/compare/v1.1.0...v1.2.0) (2027-01-01)


### Features

* **app:** replace default Flutter icon with alpaca icon ([#54](https://github.com/andyhorn/alpaca/issues/54)) ([6b7eca5](https://github.com/andyhorn/alpaca/commit/6b7eca575326dba8a9286e9cde2cfd8d4d3169c9))
* **models:** drop the download caption, show progress below search ([#53](https://github.com/andyhorn/alpaca/issues/53)) ([b3b0f2b](https://github.com/andyhorn/alpaca/commit/b3b0f2b59c9f1704474ab264c586b65905c0f888))
* **servers:** default new servers to LM Studio ([#48](https://github.com/andyhorn/alpaca/issues/48)) ([bd6313a](https://github.com/andyhorn/alpaca/commit/bd6313a61f1b2c63a888ccab95b788529f99d3cc))
* **servers:** LM Studio API token ([#50](https://github.com/andyhorn/alpaca/issues/50)) ([3a3fc64](https://github.com/andyhorn/alpaca/commit/3a3fc646f7ee5c7a82d197922ca6d897794d1501))


### Bug Fixes

* **lm-studio-client:** say a token is required when none was sent ([#51](https://github.com/andyhorn/alpaca/issues/51)) ([c6c65a7](https://github.com/andyhorn/alpaca/commit/c6c65a7e2bf4a8499d8b3bf024155b550e65f290))
* **models:** show a finished download without a manual refresh ([#52](https://github.com/andyhorn/alpaca/issues/52)) ([e52820f](https://github.com/andyhorn/alpaca/commit/e52820f58aa06a7e81425ad6216191380dedccc4))

## [1.1.0](https://github.com/andyhorn/alpaca/compare/v1.0.0...v1.1.0) (2026-11-21)


### Features

* **chat:** mark stopped replies ([#36](https://github.com/andyhorn/alpaca/issues/36)) ([74eec0c](https://github.com/andyhorn/alpaca/commit/74eec0c180fcfae785a979e0d71e671ca6e1615c))
* **chat:** stop a reply in progress ([#33](https://github.com/andyhorn/alpaca/issues/33)) ([6aca7d5](https://github.com/andyhorn/alpaca/commit/6aca7d576cf3cd461dc084594a4127fbca1f8b23))
* display human-friendly model names in cards ([#37](https://github.com/andyhorn/alpaca/issues/37)) ([a97e880](https://github.com/andyhorn/alpaca/commit/a97e88097bee3f2f4089fd6d47b219829765379d))


### Bug Fixes

* **chat:** explain browser-blocked web_fetch failures ([#30](https://github.com/andyhorn/alpaca/issues/30)) ([8feaac2](https://github.com/andyhorn/alpaca/commit/8feaac26b1602b8f5b52ca7527789afd45e90f08))
* **chat:** propagate stream cancel to the HTTP request ([#32](https://github.com/andyhorn/alpaca/issues/32)) ([a706496](https://github.com/andyhorn/alpaca/commit/a70649679fdcabab4b650f77f4dd08ffb68859eb))
