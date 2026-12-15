extension Array {
  /// The index `offset` steps from `index`, wrapping around both ends, like
  /// browser tab switching. With no current index, stepping forward starts at
  /// the first element and stepping back at the last. Nil when empty.
  func index(cycling offset: Int, from index: Int?) -> Int? {
    guard !isEmpty else { return nil }
    guard let index else { return offset >= 0 ? startIndex : endIndex - 1 }
    let stepped = (index + offset) % count
    return stepped < 0 ? stepped + count : stepped
  }
}
