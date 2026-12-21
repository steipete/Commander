---
summary: 'Commander platform support and CI coverage'
read_when:
  - enabling Commander on additional OS targets
  - modifying Commander CI coverage
---

# Platform support

[Package.swift](../Package.swift) sets deployment targets of macOS 14, iOS 17,
tvOS 17, watchOS 10 and visionOS 1.0. SwiftPM does not set a Linux deployment
target. Windows and Android are unsupported.

[CI](../.github/workflows/ci.yml) runs the package tests on macOS with Xcode 27
and on Ubuntu 24.04 with Swift 6.4.4. After both pass, Xcode builds the library
for the generic iOS, tvOS, watchOS and visionOS simulator destinations. The
simulator jobs check compilation only.
