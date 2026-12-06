# Release preparation

This directory contains locally prepared release artifacts. It is not a
publication destination and must not be uploaded before maintainer approval.

Build an addon-only release:

```bash
./tool/package.sh 1.0.0
```

The generated ZIP contains exactly:

```text
addons/hosteday/
```

The separate repository and Godot Asset Library submission still require a
reviewable commit. Do not infer a download commit from this working tree.
