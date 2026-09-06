enum ScanFailureKind {
  invalidBarcode,
  networkUnavailable,
  scanTimeout,
  permissionDenied,
  unreadableImage,
  authenticationFailed,
  unexpectedFailure,
  imageRequestInProgress,
}

class ScanFailure implements Exception {
  const ScanFailure(this.kind);
  final ScanFailureKind kind;
}
