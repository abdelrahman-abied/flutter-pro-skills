import 'package:flutter/material.dart';

class HelpView extends StatelessWidget {
  const HelpView({super.key, required this.request, required this.showAuth});
  final ApiRequest request;
  final bool showAuth;

  static const sections = ['Authorization', 'Privacy'];

  @override
  Widget build(BuildContext context) => Column(children: [
        const Text('Authorization'),
        SectionHeader('Authorization'),
        Text(showAuth ? 'Authorization' : 'Privacy'),
      ]);

  void send(String token) {
    request.headers['Authorization'] = token; // expect: SEC-002
    request.headers.putIfAbsent('Authorization', () => token); // expect: SEC-002
    request.send(headers: {'Authorization': token}); // expect: SEC-002
    request.headers
      ..set('Accept', 'application/json')
      ..set('Authorization', token); // expect: SEC-002
    _addHeader('Authorization', token); // expect: SEC-002
    client.header('Authorization', token); // expect: SEC-002
    h.set('Authorization', token); // expect: SEC-002
  }
}

// Constructors and helpers that build a header, not widgets.
class Headers {
  Object header(String token) => Header('Authorization', token); // expect: SEC-002
  Object built(String token) => buildHeader('Authorization', token); // expect: SEC-002
  Object apiKey(String token) => ApiKeyAuth('X-Api-Key', token); // expect: SEC-002
  Object link(String token) => AuthLink(getToken: () => token, headerKey: 'Authorization'); // expect: SEC-002
  Object map(String token) => Map.fromIterables(['Authorization'], [token]); // expect: SEC-002
}
