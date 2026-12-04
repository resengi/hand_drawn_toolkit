## 0.6.1

 - **FIX**: minor demo adjustments and change to table columns ([#18](https://github.com/resengi/hand_drawn_toolkit/issues/18)). ([c5b6aec6](https://github.com/resengi/hand_drawn_toolkit/commit/c5b6aec69de867bc95a0d721c57f3e4f9e1f58b2))

## 0.6.0

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**: Adding addition y-axis and removing deprecation ([#17](https://github.com/resengi/hand_drawn_toolkit/issues/17)). ([d8a3e212](https://github.com/resengi/hand_drawn_toolkit/commit/d8a3e2121354e90e5818f7214504561f12a26951))

    Releases **0.6.0**. 
    
    - Replaces the deprecated `package:flutter/material.dart`:
    `HandDrawnTextField` and the charts' loading indicator use
    `package:material_ui`, and the rest of the package uses
    `package:flutter/widgets.dart`.
      - Requires Flutter 3.47.0 or later (Dart 3.13).
    - CI uses a shared Flutter 3.50.1 setup action, and adds a test job on
    Flutter 3.47.0 and a web build of the example.
    - A new Demo workflow deploys the example to GitHub Pages after each
    publish. `example/web` is checked in.
    - Upkeep: CHANGELOG cleanup, dartdoc link fixes, and pubspec description
    and topics.
    - `LineChartData.rightYAxis` (`RightYAxis`: `min`, `max`, `label`,
    `valueFormatter`) adds a second Y scale. `yAxis: YAxisSide.right` puts a
    line or function series on it, where it is drawn, filled and hit-tested.
    - Every chart measures its Y-axis tick labels and title and reserves a
    band for them, so long labels need no extra padding.
       - Every line series fills to the drawn X axis line.
    - checkout v7, upload-artifact v7, download-artifact v8 and
    create-github-app-token v3, all on Node 24. The token step uses
    `vars.RELEASE_APP_CLIENT_ID`.
    
    ## Breaking changes
    
    - Flutter 3.47.0 or later (Dart 3.13).
    - Apps must be built on `material_ui`'s `MaterialApp` and `Scaffold`.
    - Under a `package:flutter/material.dart` ancestor, `HandDrawnTextField`
    throws "No Material widget found".
    - The charts' loading indicator takes its colour from `material_ui`'s
    `Theme`.
    - The default chart padding is `EdgeInsets.all(12)` (it was 40 on the
    left), and padding is now an outer margin around the measured Y-axis
    bands. Every chart's plot moves slightly.
    - `LinePointLayout`, `LineSegmentLayout`, `LinePointHit` and
    `LineSegmentHit` take a required `yAxis`.


## 0.5.3

 - **FIX**: Addressing Container fill issue ([#16](https://github.com/resengi/hand_drawn_toolkit/issues/16)). ([3db8778c](https://github.com/resengi/hand_drawn_toolkit/commit/3db8778c16e8a40594a779212050ac714e48dfa4))

## 0.5.2

 - **FIX**: Adding onTapOutside pass through to HandDrawnTextField ([#15](https://github.com/resengi/hand_drawn_toolkit/issues/15)). ([45e0f7da](https://github.com/resengi/hand_drawn_toolkit/commit/45e0f7dae2e6cea5a873d903880bb53810120c94))

## 0.5.1

 - **FEAT**: Adding margins and indents to hand drawn notebooks ([#14](https://github.com/resengi/hand_drawn_toolkit/issues/14)). ([7b35666e](https://github.com/resengi/hand_drawn_toolkit/commit/7b35666e33543136f6ac1a83781341f93ea9dd82))

## 0.5.0

> Note: This release has breaking changes.

 - **BREAKING** **FIX**: Breaking change fix to the Notebook Row ([#13](https://github.com/resengi/hand_drawn_toolkit/issues/13)). ([0a7a534f](https://github.com/resengi/hand_drawn_toolkit/commit/0a7a534fc56bd7dc971e0abac3de53a552c835f9))

## 0.4.1

 - **FIX**: changing some more around the melos commands ([#12](https://github.com/resengi/hand_drawn_toolkit/issues/12)). ([2217ed3b](https://github.com/resengi/hand_drawn_toolkit/commit/2217ed3bcef4575c16af2b479e316939da827b27))
 - **FIX**: minor CI pipeline patch ([#11](https://github.com/resengi/hand_drawn_toolkit/issues/11)). ([81976960](https://github.com/resengi/hand_drawn_toolkit/commit/819769607767c84bb4d5e2b689803145dfa9858c))
 - **FIX**: very minor feature to add a copyWith method to the charts and table ([#10](https://github.com/resengi/hand_drawn_toolkit/issues/10)). ([2ef6fc2a](https://github.com/resengi/hand_drawn_toolkit/commit/2ef6fc2a8d4a7c99b6f5878e1fda9223f2fea76d))
 - **FEAT**: very minor feature to add a copyWith method to the charts and table" ([#9](https://github.com/resengi/hand_drawn_toolkit/issues/9)). ([93df4d99](https://github.com/resengi/hand_drawn_toolkit/commit/93df4d997a4066cbc41cc616e256c059ccfaa424))
 - **FEAT**: very minor feature to add a copyWith method to the charts and table ([#8](https://github.com/resengi/hand_drawn_toolkit/issues/8)). ([1afb3b9f](https://github.com/resengi/hand_drawn_toolkit/commit/1afb3b9f2e51dd1d571eb59713d1ee1ef2d90846))

## 0.4.0

> Note: This release has breaking changes.

 - **FIX**: minor documentation cleanup ([#2](https://github.com/resengi/hand_drawn_toolkit/issues/2)). ([c51b1e91](https://github.com/resengi/hand_drawn_toolkit/commit/c51b1e91be0a4757dbd5d82cb96c0af758ad0da7))
 - **FEAT**: Adding new widgets and features to the toolkit ([#3](https://github.com/resengi/hand_drawn_toolkit/issues/3)). ([a9b1e62f](https://github.com/resengi/hand_drawn_toolkit/commit/a9b1e62f95c41a877c58bd885ffc2d9bb35a0f5c))
 - **FEAT**: Initial Open Sourcing of hand drawn toolkit package ([#1](https://github.com/resengi/hand_drawn_toolkit/issues/1)). ([1d9b996e](https://github.com/resengi/hand_drawn_toolkit/commit/1d9b996e86038342cd5a3e9adeee471dc2661cee))
 - **BREAKING** **FEAT**: Adding some new chart functionality and major code clean up ([#7](https://github.com/resengi/hand_drawn_toolkit/issues/7)). ([21219d38](https://github.com/resengi/hand_drawn_toolkit/commit/21219d38b77be30e6c09aa19125e39929392bd9a))
 - **BREAKING** **FEAT**: Adding chart feature enhancements ([#6](https://github.com/resengi/hand_drawn_toolkit/issues/6)). ([be783768](https://github.com/resengi/hand_drawn_toolkit/commit/be78376881dc6865e8e9bca4660d294635ddeca3))
 - **BREAKING** **FEAT**: Adding hand drawn table and charts ([#5](https://github.com/resengi/hand_drawn_toolkit/issues/5)). ([871234a3](https://github.com/resengi/hand_drawn_toolkit/commit/871234a374438870831735d6130207c91b27f570))

## 0.3.0

> Note: This release has breaking changes.

 - **FIX**: minor documentation cleanup ([#2](https://github.com/resengi/hand_drawn_toolkit/issues/2)). ([c51b1e91](https://github.com/resengi/hand_drawn_toolkit/commit/c51b1e91be0a4757dbd5d82cb96c0af758ad0da7))
 - **FEAT**: Adding new widgets and features to the toolkit ([#3](https://github.com/resengi/hand_drawn_toolkit/issues/3)). ([a9b1e62f](https://github.com/resengi/hand_drawn_toolkit/commit/a9b1e62f95c41a877c58bd885ffc2d9bb35a0f5c))
 - **FEAT**: Initial Open Sourcing of hand drawn toolkit package ([#1](https://github.com/resengi/hand_drawn_toolkit/issues/1)). ([1d9b996e](https://github.com/resengi/hand_drawn_toolkit/commit/1d9b996e86038342cd5a3e9adeee471dc2661cee))
 - **BREAKING** **FEAT**: Adding chart feature enhancements ([#6](https://github.com/resengi/hand_drawn_toolkit/issues/6)). ([be783768](https://github.com/resengi/hand_drawn_toolkit/commit/be78376881dc6865e8e9bca4660d294635ddeca3))
 - **BREAKING** **FEAT**: Adding hand drawn table and charts ([#5](https://github.com/resengi/hand_drawn_toolkit/issues/5)). ([871234a3](https://github.com/resengi/hand_drawn_toolkit/commit/871234a374438870831735d6130207c91b27f570))

## 0.2.0

> Note: This release has breaking changes.

 - **FIX**: minor documentation cleanup ([#2](https://github.com/resengi/hand_drawn_toolkit/issues/2)). ([c51b1e91](https://github.com/resengi/hand_drawn_toolkit/commit/c51b1e91be0a4757dbd5d82cb96c0af758ad0da7))
 - **FEAT**: Adding new widgets and features to the toolkit ([#3](https://github.com/resengi/hand_drawn_toolkit/issues/3)). ([a9b1e62f](https://github.com/resengi/hand_drawn_toolkit/commit/a9b1e62f95c41a877c58bd885ffc2d9bb35a0f5c))
 - **FEAT**: Initial Open Sourcing of hand drawn toolkit package ([#1](https://github.com/resengi/hand_drawn_toolkit/issues/1)). ([1d9b996e](https://github.com/resengi/hand_drawn_toolkit/commit/1d9b996e86038342cd5a3e9adeee471dc2661cee))
 - **BREAKING** **FEAT**: Adding hand drawn table and charts ([#5](https://github.com/resengi/hand_drawn_toolkit/issues/5)). ([871234a3](https://github.com/resengi/hand_drawn_toolkit/commit/871234a374438870831735d6130207c91b27f570))

## 0.1.3

 - **FIX**: minor documentation cleanup ([#2](https://github.com/resengi/hand_drawn_toolkit/issues/2)). ([c51b1e91](https://github.com/resengi/hand_drawn_toolkit/commit/c51b1e91be0a4757dbd5d82cb96c0af758ad0da7))
 - **FEAT**: Adding new widgets and features to the toolkit ([#3](https://github.com/resengi/hand_drawn_toolkit/issues/3)). ([a9b1e62f](https://github.com/resengi/hand_drawn_toolkit/commit/a9b1e62f95c41a877c58bd885ffc2d9bb35a0f5c))
 - **FEAT**: Initial Open Sourcing of hand drawn toolkit package ([#1](https://github.com/resengi/hand_drawn_toolkit/issues/1)). ([1d9b996e](https://github.com/resengi/hand_drawn_toolkit/commit/1d9b996e86038342cd5a3e9adeee471dc2661cee))

## 0.1.2

 - **FIX**: minor documentation cleanup ([#2](https://github.com/resengi/hand_drawn_toolkit/issues/2)). ([c51b1e91](https://github.com/resengi/hand_drawn_toolkit/commit/c51b1e91be0a4757dbd5d82cb96c0af758ad0da7))
 - **FEAT**: Initial Open Sourcing of hand drawn toolkit package ([#1](https://github.com/resengi/hand_drawn_toolkit/issues/1)). ([1d9b996e](https://github.com/resengi/hand_drawn_toolkit/commit/1d9b996e86038342cd5a3e9adeee471dc2661cee))

## 0.1.1

 - **FEAT**: Initial Open Sourcing of hand drawn toolkit package ([#1](https://github.com/resengi/hand_drawn_toolkit/issues/1)). ([1d9b996e](https://github.com/resengi/hand_drawn_toolkit/commit/1d9b996e86038342cd5a3e9adeee471dc2661cee))

## 0.1.0

- Initial release.
- `HandDrawnLinePainter` — core `CustomPainter` with path caching and configurable jitter.
- `HandDrawnToolkitHelpers` — deterministic path generation for horizontal lines, vertical lines, and rectangular borders.
- `HandDrawnContainer` — convenience widget wrapping content with a sketchy rectangular border.
- `HandDrawnDivider` — horizontal or vertical divider with hand-drawn wobble.
- `HandDrawnToolkitDefaults` — centralized default constants for all parameters.
