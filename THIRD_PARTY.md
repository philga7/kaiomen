# Third-party software

This repository includes third-party code under their original licenses.

## Agent skills (dev tooling)

Copied skill trees under `.cursor/skills/` keep their upstream `LICENSE` / `LICENSE.txt` files where upstream ships one. Sources and hashes are pinned in `skills-lock.json`. None of this is part of the product build.

### Flutter agent skills (dev tooling)

| Field | Value |
|-------|-------|
| Location | `.cursor/skills/flutter-*/`, `.cursor/skills/dart-run-static-analysis/` |
| Upstream | https://github.com/flutter/agent-plugins (`skills/`) |
| License | BSD-3-Clause |
| Copyright | Copyright 2026 The Flutter Authors |
| Lock | `skills-lock.json` → `flutter-*`, `dart-run-static-analysis` |

Upstream ships the license at the repo root, not in each skill folder. `flutter-apply-architecture-best-practices` carries a Kindling note recorded in `skills-overrides/flutter-apply-architecture-best-practices.patch`.

```text
Copyright 2026 The Flutter Authors. All rights reserved.

Redistribution and use in source and binary forms, with or without modification,
are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this
   list of conditions and the following disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

3. Neither the name of the copyright holder nor the names of its contributors
   may be used to endorse or promote products derived from this software without
   specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR
ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON
ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
```

### Firebase agent skills (dev tooling)

| Field | Value |
|-------|-------|
| Location | `.cursor/skills/firebase-*/` |
| Upstream | https://github.com/firebase/agent-skills (`skills/`) |
| License | Apache License 2.0 (https://www.apache.org/licenses/LICENSE-2.0) |
| Copyright | Google LLC and Firebase contributors |
| Lock | `skills-lock.json` → `firebase-*` |

Upstream ships the license at the repo root, not in each skill folder, and has no `NOTICE` file. The skill folders are unmodified.

### jev agent skill (dev tooling)

| Field | Value |
|-------|-------|
| Location | `.cursor/skills/jev/` |
| Upstream | https://github.com/jkudish/jev-mcp (`skills/jev/`, npm `@jkudish/jev-mcp`) |
| License | MIT |
| Copyright | Copyright (c) 2026 Joey Kudish |
| Lock | `skills-lock.json` → `jev` |

The skill folder is kept byte-identical to upstream (no in-folder `LICENSE`) so `/update-skills` compares cleanly; the notice lives here. Not part of the product build.

```text
MIT License

Copyright (c) 2026 Joey Kudish

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

