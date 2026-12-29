import 'dart:io';

bool acceptEveryCertificate(X509Certificate cert, String host, int port) {
  return true;
}

abstract final class RemoteRules {
  static bool acceptAll(X509Certificate cert, String host, int port) => true;
  static bool isPinned(X509Certificate cert, String host, int port) => pins.contains(cert.pem);
}
