# WinCC OA OALint

Composite action that runs the public `@winccoa-tools-pack/oalint` CLI without
starting an X server or WinCC OA GUI manager.

## Inputs

| Input | Required | Default | Description |
| --- | --- | --- | --- |
| `project-path` | No | `.` | Project or subproject path relative to the repository root |
| `check` | No | `winccoa.directories` | OALint check ID |
| `package-version` | No | `0.1.1` | OALint npm package version or dist-tag |
| `format` | No | `json` | Report format: `json` or `sarif` |
| `output-path` | No | `.artifacts/oalint/report.json` | Report output path |
| `fail-on-error` | No | `true` | Fail on OALint configuration or execution errors |
| `node-version` | No | `26` | Minimum Node.js major version |
| `docker-image` | No | empty | Reserved for WinCC OA Docker contract smoke |

## Outputs

| Output | Description |
| --- | --- |
| `status` | Normalized OALint status |
| `finding-count` | Number of normalized findings |
| `report-path` | Absolute report path |

## Example

```yaml
steps:
  - uses: actions/checkout@v4

  - id: oalint
    uses: winccoa-tools-pack/github-actions-winccoa/actions/winccoa-oalint@main
    with:
      project-path: src/Splash
      check: winccoa.directories
      format: json
      output-path: .artifacts/oalint/directories.json

  - uses: actions/upload-artifact@v4
    if: always()
    with:
      name: oalint
      path: ${{ steps.oalint.outputs.report-path }}
```

The action is headless and does not set `DISPLAY`, start Xvfb, or require Qt.
It can run in a standard Linux runner or in a WinCC OA Debian container.

---

<center>Made with ❤️ for and by the WinCC OA community</center>
