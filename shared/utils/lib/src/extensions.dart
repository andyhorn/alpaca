extension NullableMap<T> on T? {
  /// If the object is null, returns null. If not null, applies [transform]
  /// and returns the result.
  R? map<R>(R Function(T) transform) {
    if (this case final value?) return transform(value);
    return null;
  }
}
