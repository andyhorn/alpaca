/// Formats a byte count as a human-readable size, e.g. "4.7 GB".
String formatByteSize(num bytes) {
  const kb = 1024;
  const mb = kb * 1024;
  const gb = mb * 1024;
  if (bytes >= gb) return '${(bytes / gb).toStringAsFixed(1)} GB';
  if (bytes >= mb) return '${(bytes / mb).toStringAsFixed(1)} MB';
  if (bytes >= kb) return '${(bytes / kb).toStringAsFixed(0)} KB';
  return '${bytes.round()} B';
}

/// Formats a byte rate, e.g. "4.7 MB/s".
String formatByteRate(double bytesPerSecond) =>
    '${formatByteSize(bytesPerSecond)}/s';
