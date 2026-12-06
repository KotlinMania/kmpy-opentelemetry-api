# kmpy-opentelemetry-api

Kotlin Multiplatform transliteration scaffold for [opentelemetry-api `v1.46.1`][upstream].

- **Upstream archive**: `opentelemetry_api-1.46.1.tar.gz`
- **SHA-256**: `070965952c8c5c5fe4784b19c1a413aaa9d4f9e0651bc3cbac4aa8a74888acd9`
- **License**: `Apache-2.0`
- **Kotlin namespace**: `io.github.kotlinmania.opentelemetryapi`
- **Package source root**: `tmp/opentelemetry_api-1.46.1/src/opentelemetry/` (33 package `.py` modules)
- **Upstream source inventory (excl. tests/docs)**: 33 `.py`
- **Sibling `kmpy-*` dependencies**: `kmpy-typing-extensions`

## Transliteration & Verification

```sh
./scripts/regenerate-python.sh
./scripts/regenerate-python.sh --check
./gradlew test
./gradlew build
```

[upstream]: https://github.com/open-telemetry/opentelemetry-python
