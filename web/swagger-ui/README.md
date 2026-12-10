# Vendored Swagger UI (third party, unmodified)

The files in this folder are third party. They are copied unmodified from the npm package
`swagger-ui-dist` version 5.36.0:

- Source repository: https://github.com/swagger-api/swagger-ui
- Tarball: https://registry.npmjs.org/swagger-ui-dist/-/swagger-ui-dist-5.36.0.tgz
- Tarball integrity: `sha512-Lt6/Kb0gXmLdiabLhvso4VdJP9V7qJWB0zh0gzeXUV3+CMOTzMmvpJRSXN7EAjfwixwmoi9ezDbLHiexC7lA9A==`
- Copied on: 2026-12-09

The package was not installed with a package manager. The tarball was downloaded, its integrity was checked, and
exactly five files were copied out of it:

| File | What it is |
|------|------------|
| `swagger-ui-bundle.js` | Swagger UI bundle |
| `swagger-ui.css` | Swagger UI stylesheet |
| `LICENSE` | Apache License 2.0, as shipped with the package |
| `NOTICE` | Attribution notice of the package (SmartBear Software Inc.) |
| `swagger-ui-bundle.js.LICENSE.txt` | Third-party notices of the bundle |

Licence: Apache-2.0, see `LICENSE`. Attribution is in `NOTICE`. None of these files has been modified.

`SHA256SUMS` pins the exact bytes. Check them from this folder with `sha256sum --strict -c SHA256SUMS`. The repository
`.gitattributes` turns off line-ending conversion for this folder so a clone on any platform keeps the same bytes.

The files are served by the API documentation component of this repository, the class `BasketRisk.Docs.REST`. It is
described in `docs/guide.md`.
