import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

import '../../domain/models/scan_failure.dart';

ScanFailureKind scanFailureKind(Object error) {
  if (error is ScanFailure) return error.kind;
  if (error is TimeoutException) return ScanFailureKind.scanTimeout;
  if (error is SocketException || error is http.ClientException) {
    return ScanFailureKind.networkUnavailable;
  }
  if (error is FirebaseException) {
    return switch (error.code) {
      'network-request-failed' ||
      'unavailable' => ScanFailureKind.networkUnavailable,
      'permission-denied' ||
      'unauthenticated' ||
      'user-token-expired' ||
      'invalid-user-token' => ScanFailureKind.authenticationFailed,
      _ => ScanFailureKind.unexpectedFailure,
    };
  }
  if (error is PlatformException) {
    return switch (error.code) {
      'camera_access_denied' ||
      'photo_access_denied' ||
      'camera_access_restricted' ||
      'photo_access_restricted' => ScanFailureKind.permissionDenied,
      'multiple_request' => ScanFailureKind.imageRequestInProgress,
      'invalid_image' || 'unreadable_image' => ScanFailureKind.unreadableImage,
      _ => ScanFailureKind.unexpectedFailure,
    };
  }
  return ScanFailureKind.unexpectedFailure;
}
