import 'dart:io';

import 'package:flutter/foundation.dart';

void certificates(HttpClient client, Set<String> pins) {
  client.badCertificateCallback = (cert, host, port) { // expect: SEC-006
    debugPrint('Allowing the certificate of $host');
    return true;
  };
  client.badCertificateCallback = (cert, host, port) { // expect: SEC-006
    if (host == 'localhost') return true;
    return true;
  };
  client.badCertificateCallback = (cert, host, port) { // expect: SEC-006
    listeners.forEach((l) {
      return l.call(host);
    });
    return true;
  };
  client.badCertificateCallback = ((cert, host, port) => true); // expect: SEC-006
  client.badCertificateCallback = pins.isEmpty ? null : (cert, host, port) => true; // expect: SEC-006
  // These decide, so they are not reported.
  client.badCertificateCallback = (cert, host, port) {
    debugPrint('Checking $host');
    return pins.contains(cert.pem);
  };
  client.badCertificateCallback = (cert, host, port) {
    if (host != '10.0.2.2') return false;
    return true;
  };
  client.badCertificateCallback = (cert, host, port) {
    if (!pins.contains(cert.pem)) throw const TlsException('unknown certificate');
    return true;
  };
}
