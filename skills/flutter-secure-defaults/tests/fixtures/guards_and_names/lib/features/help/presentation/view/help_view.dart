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
