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

public struct Benchmark {
  public typealias TaskBody = (inout Timer) -> Void

  public let title: String
  @usableFromInline
  internal var _tasks: _SimpleOrderedDictionary<String, AnyTask> = [:]
  @usableFromInline
  internal var _inputGenerators: [_TypeBox: (Int) -> Any] = [:]

  @inlinable
  public init(title: String = "") {
    self.title = title
    _setUpExecutionCheck()
    registerInputGenerator(for: Int.self) { size in
      size
    }
    registerInputGenerator(for: [Int].self) { size in
      (0..<size).shuffled()
    }
    registerInputGenerator(for: ([Int], [Int]).self) { size in
      ((0..<size).shuffled(), (0..<size).shuffled())
    }
    registerInputGenerator(for: [Float].self) { size in
      (0..<size).map { _ in Float.random(in: -1.0e10...1.0e10) }
    }
    registerInputGenerator(for: ([Float], [Float]).self) { size in
      (
        (0..<size).map { _ in Float.random(in: -1.0e10...1.0e10) },
        (0..<size).map { _ in Float.random(in: -1.0e10...1.0e10) }
      )
    }
    registerInputGenerator(for: ([Float], Int).self) { size in
      (
        (0..<size).map { _ in Float.random(in: -1.0e10...1.0e10) },
        Int.random(in: 0..<size)  // some index into above generated array
      )
    }
    registerInputGenerator(for: Insertions.self) { size in
      Insertions(count: size)
    }
  }

  /// A generator for a random array of nonnegative integers where the *i*th
  /// value is always less than or equal to *i*.
  ///
  /// This is useful for benchmarking random insertions.
  public struct Insertions {
    public let values: [Int]

    @inlinable
    public init(count: Int) {
      var rng = SystemRandomNumberGenerator()
      self.init(count: count, using: &rng)
    }

    @inlinable
    public init<R: RandomNumberGenerator>(
      count: Int,
      using generator: inout R
    ) {
      precondition(count > 0)
      self.values = (0..<count).map { i in
        Int.random(in: 0..<i + 1, using: &generator)
      }
    }
  }

  @inlinable
  public func allTaskNames() -> [String] {
    _tasks.map { $0.key }
  }

  @inlinable
  public func task(named name: String) -> AnyTask? {
    _tasks[name]
  }

  @usableFromInline
  internal func _task(named name: String) throws -> AnyTask {
    guard let task = _tasks[name] else {
      throw Error("Task not found: '\(name)'")
    }
    return task
  }

  @inlinable
  public mutating func registerInputGenerator<Input>(
    for type: Input.Type = Input.self,
    _ generator: @escaping (Int) -> Input
  ) {
    _inputGenerators[_TypeBox(Input.self)] = { size in generator(size) }
  }

  @inlinable
  public mutating func add(_ task: AnyTask) {
    precondition(
      _inputGenerators[_TypeBox(task.inputType)] != nil,
      "Unregistered input type '\(task.inputType)'")

    precondition(
      _tasks[task.title] == nil,
      "Duplicate task title: '\(task.title)'")
    _tasks[task.title] = task
  }
}

extension Benchmark {
  @inlinable
  public mutating func add<Input>(_ task: Task<Input>) {
    add(AnyTask(task))
  }

  @inlinable
  public mutating func add<Input>(
    title: String,
    input: Input.Type,
    maxSize: Int? = nil,
    file: StaticString = #filePath,
    line: UInt = #line,
    body: @escaping (Input) -> Benchmark.TaskBody?
  ) {
    add(Task<Input>(title, maxSize: maxSize, file: file, line: line, body: body))
  }

  @inlinable
  public mutating func addSimple<Input>(
    title: String,
    input: Input.Type,
    maxSize: Int? = nil,
    file: StaticString = #filePath,
    line: UInt = #line,
    body: @escaping (Input) -> Void
  ) {
    let task = Task<Input>(title, maxSize: maxSize, file: file, line: line) { input in
      return { timer in body(input) }
    }
    add(task)
  }
}

extension Benchmark {
  @inlinable
  public var tasks: Tasks { Tasks(_tasks: _tasks) }

  public struct Tasks: RandomAccessCollection {
    public typealias Element = AnyTask
    public typealias Index = Int
    public typealias Indices = Range<Int>

    @usableFromInline
    internal typealias _Base = _SimpleOrderedDictionary<String, AnyTask>

    @usableFromInline
    internal let _tasks: _Base

    @usableFromInline
    internal init(_tasks: _Base) {
      self._tasks = _tasks
    }

    @inlinable
    public var startIndex: Index { _tasks.startIndex.offset }
    @inlinable
    public var endIndex: Index { _tasks.endIndex.offset }

    @inlinable
    public subscript(position: Index) -> Element {
      _tasks[_Base.Index(position)].value
    }
  }
}
