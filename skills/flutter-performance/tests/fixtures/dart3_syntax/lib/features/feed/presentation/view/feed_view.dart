import 'package:flutter/material.dart';

class FeedView extends StatelessWidget {
  const FeedView({super.key, required this.feed, required this.children});
  final Feed feed;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => switch (feed.mode) {
        0 => ListView(children: [for (final (i, x) in feed.items.indexed) Text('$i $x')]), // expect: PERF-001
        1 => ListView(children: [for (final MapEntry(:key, :value) in feed.byDay.entries) Day(key, value)]), // expect: PERF-001
        2 => ListView(children: [for (final x in feed.items.where((x) => x.isNew)) Text('$x')]), // expect: PERF-001
        // Bounded, constant, or already built by the caller.
        3 => ListView(children: [for (final x in feed.items.take(5)) Text('$x')]),
        4 => ListView(children: [for (final (i, x) in feed.items.take(5).indexed) Text('$i $x')]),
        5 => ListView(children: [for (final x in const ['a', 'b']) Text(x)]),
        6 => ListView(children: [for (final (i, child) in children.indexed) Indexed(i, child)]),
        _ => ListView.builder(
            itemCount: feed.items.length,
            itemBuilder: (context, i) => Column(children: [
              ClipPath(clipBehavior: .hardEdge, clipper: Ticket(), child: Text('$i')),
              ClipPath(clipBehavior: Clip.none, clipper: Ticket(), child: Text('$i')),
              ClipPath(clipBehavior: .antiAlias, clipper: Ticket(), child: Text('$i')), // expect: PERF-006
            ]),
          ),
      };
}
