import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:grpc/grpc.dart';

import 'certificate_rules.dart';
import 'certificate_rules.dart' as rules;

typedef BadCertificate = bool Function(X509Certificate cert, String host, int port);

bool _acceptAll(X509Certificate cert, String host, int port) => true;

bool _acceptAndLog(X509Certificate cert, String host, int port) {
  debugPrint('Allowing the certificate of $host');
  return true;
}

bool _isPinned(X509Certificate cert, String host, int port) => pins.contains(cert.pem);

bool _emulatorOnly(X509Certificate cert, String host, int port) {
  if (host != '10.0.2.2') return false;
  return true;
}

final BadCertificate _closure = (cert, host, port) => true;
final _alias = _acceptAndLog;
final _debugOnly = kDebugMode ? _acceptAll : null;
BadCertificate get _getter => _acceptAll;
bool Function(X509Certificate cert, String host, int port)? _replaced = _acceptAll;

void replace() => _replaced = _isPinned;

class CertificateRules {
  static bool acceptAll(X509Certificate cert, String host, int port) => true;
  static bool isPinned(X509Certificate cert, String host, int port) => pins.contains(cert.pem);
}

void tearOffs(HttpClient client, bool selfSigned, Dio dio) {
  client.badCertificateCallback = _acceptAll; // expect: SEC-006
  client.badCertificateCallback = _acceptAndLog; // expect: SEC-006
  client.badCertificateCallback = _closure; // expect: SEC-006
  client.badCertificateCallback = _alias; // expect: SEC-006
  client.badCertificateCallback = _getter; // expect: SEC-006
  client.badCertificateCallback = CertificateRules.acceptAll; // expect: SEC-006
  client.badCertificateCallback = selfSigned ? _acceptAll : null; // expect: SEC-006
  client.badCertificateCallback = (isSelfSigned() ? _isPinned : _acceptAll); // expect: SEC-006
  client.badCertificateCallback = isSelfSigned() ? (cert, host, port) => true : null; // expect: SEC-006
  client..connectionTimeout = timeout
    ..badCertificateCallback = _acceptAll; // expect: SEC-006
  dio.httpClientAdapter = IOHttpClientAdapter(validateCertificate: _acceptAll); // expect: SEC-006
  ChannelCredentials.secure(onBadCertificate: allowBadCertificates); // expect: SEC-006
  bool local(X509Certificate cert, String host, int port) => true;
  client.badCertificateCallback = local; // expect: SEC-006

  // Declared in another file.
  client.badCertificateCallback = acceptEveryCertificate; // expect: SEC-006
  client.badCertificateCallback = rules.acceptEveryCertificate; // expect: SEC-006
  client.badCertificateCallback = RemoteRules.acceptAll; // expect: SEC-006

  // Low: debug builds only.
  if (kDebugMode) client.badCertificateCallback = _acceptAll; // expect: SEC-006
  client.badCertificateCallback = kReleaseMode ? null : _acceptAll; // expect: SEC-006
  client.badCertificateCallback = _debugOnly; // expect: SEC-006

  // These decide, or the file doesn't say what they do, so they are not reported.
  client.badCertificateCallback = _isPinned;
  client.badCertificateCallback = _emulatorOnly;
  client.badCertificateCallback = CertificateRules.isPinned;
  client.badCertificateCallback = RemoteRules.isPinned;
  client.badCertificateCallback = _replaced;
  client.badCertificateCallback = null;
  client.badCertificateCallback = settings.onBadCertificate;
  client.badCertificateCallback = buildCallback(_acceptAll);
  final same = client.badCertificateCallback == _acceptAll;
}

// A parameter or a field hides the function of the same name.
void parameter(HttpClient client, BadCertificate _acceptAll) {
  client.badCertificateCallback = _acceptAll;
}

HttpClient arrow({required BadCertificate? acceptEveryCertificate}) =>
    HttpClient()..badCertificateCallback = acceptEveryCertificate;

class Api {
  Api(this.acceptEveryCertificate);

  final BadCertificate acceptEveryCertificate;

  bool _trustAll(X509Certificate cert, String host, int port) => true;

  void open(HttpClient client) {
    client.badCertificateCallback = acceptEveryCertificate;
    client.badCertificateCallback = this.acceptEveryCertificate;
    client.badCertificateCallback = _trustAll; // expect: SEC-006
    client.badCertificateCallback = this._trustAll; // expect: SEC-006
  }
}
