//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift Collections open source project
//
// Copyright (c) 2021 - 2025 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
//
//===----------------------------------------------------------------------===//

@usableFromInline
internal struct _TypeBox: Sendable, Hashable {
  @usableFromInline
  let type: Any.Type

  @usableFromInline
  init(_ type: Any.Type) {
    self.type = type
  }

  @usableFromInline
  static func == (left: Self, right: Self) -> Bool {
    left.type == right.type
  }

  @usableFromInline
  func hash(into hasher: inout Hasher) {
    hasher.combine(ObjectIdentifier(type))
  }
}
