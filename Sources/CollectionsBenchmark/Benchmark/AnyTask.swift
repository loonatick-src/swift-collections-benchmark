//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift Collections open source project
//
// Copyright (c) 2021 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
//
//===----------------------------------------------------------------------===//

public struct AnyTask {
  @usableFromInline
  internal let _box: _AnyTask
  @usableFromInline
  internal let _label: String

  @usableFromInline
  internal init(_box: _AnyTask, label: String) {
    self._box = _box
    self._label = label
  }

  @usableFromInline
  internal init<Input>(_ task: Task<Input>, label: String = "") {
    if let error = TaskID._validateLabel(label) {
      preconditionFailure(error)
    }
    _box = _ConcreteTask(task)
    _label = label
  }

  @inlinable
  public var id: TaskID { TaskID(_uncheckedlabel: _label, title: _box.title) }

  @inlinable
  public var base: Any { _box.base }

  @inlinable
  public var file: StaticString { _box.file }
  @inlinable
  public var line: UInt { _box.line }

  @inlinable
  public var inputType: Any.Type { _box.inputType }
  @inlinable
  public var title: String { _box.title }
  @inlinable
  public var maxSize: Int? { _box.maxSize }

  @inlinable
  public func prepare(input: Any) -> ((inout Timer) -> Void)? {
    _box.prepare(input: input)
  }

  @inlinable
  public func measure(
    size: Size,
    input: Any,
    options: Benchmark.Options
  ) -> Time? {
    _box.measure(size: size, input: input, options: options)
  }

  @usableFromInline
  internal func withLabel(_ label: String) -> AnyTask {
    AnyTask(_box: _box, label: label)
  }
}

extension AnyTask: Hashable {
  @inlinable
  public static func == (left: Self, right: Self) -> Bool {
    return left.title == right.title
  }

  @inlinable
  public func hash(into hasher: inout Hasher) {
    hasher.combine(title)
  }
}

@usableFromInline
internal class _AnyTask {
  @usableFromInline
  var base: Any { fatalError("Not implemented") }
  @usableFromInline
  var file: StaticString { fatalError("Not implemented") }
  @usableFromInline
  var line: UInt { fatalError("Not implemented") }
  @usableFromInline
  var inputType: Any.Type { fatalError("Not implemented") }
  @usableFromInline
  var title: String { fatalError("Not implemented") }
  @usableFromInline
  var maxSize: Int? { fatalError("Not implemented") }

  @usableFromInline
  func prepare(input: Any) -> ((inout Timer) -> Void)? {
    fatalError("Not implemented")
  }

  @usableFromInline
  func measure(
    size: Size,
    input: Any,
    options: Benchmark.Options
  ) -> Time? {
    fatalError("Not implemented")
  }
}

@usableFromInline
internal class _ConcreteTask<Input>: _AnyTask {
  @usableFromInline
  let _task: Task<Input>

  @usableFromInline
  init(_ task: Task<Input>) {
    self._task = task
  }

  @usableFromInline
  override var base: Any { _task }
  @usableFromInline
  override var file: StaticString { _task.file }
  @usableFromInline
  override var line: UInt { _task.line }
  @usableFromInline
  override var inputType: Any.Type { Input.self }
  @usableFromInline
  override var title: String { _task.title }
  @usableFromInline
  override var maxSize: Int? { _task.maxSize }

  @usableFromInline
  override func prepare(input: Any) -> ((inout Timer) -> Void)? {
    guard let input_ = input as? Input else {
      preconditionFailure(
        "Unexpected input; expected \(Input.self), actual \(type(of: input))")
    }
    return _task.body(input_)
  }

  @usableFromInline
  override func measure(
    size: Size,
    input: Any,
    options: Benchmark.Options
  ) -> Time? {
    guard let input_ = input as? Input else {
      preconditionFailure(
        "Unexpected input; expected \(Input.self), actual \(type(of: input))")
    }
    return _task.measure(size: size, input: input_, options: options)
  }
}
