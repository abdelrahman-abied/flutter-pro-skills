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
        7 => ListView(children: [for (final x in feed.items.where((x) { return x.isNew; })) Text('$x')]), // expect: PERF-001
        8 => ListView(children: [for (final x in feed.items.where((x) => x.tags.take(3).isNotEmpty)) Text('$x')]), // expect: PERF-001
        // Bounded, constant, or already built by the caller.
        3 => ListView(children: [for (final x in feed.items.take(5)) Text('$x')]),
        4 => ListView(children: [for (final (i, x) in feed.items.take(5).indexed) Text('$i $x')]),
        9 => ListView(children: [for (final x in feed.items.take(kPreviewCount)) Text('$x')]),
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

// Another class may use the same name for data.
class NamesView extends StatelessWidget {
  const NamesView({super.key, required this.children});
  final List<String> children;

  @override
  Widget build(BuildContext context) => ListView(children: [for (final name in children) Text(name)]); // expect: PERF-001
}

// A name is a list of widgets only where it is declared as one: not `items` of another class, not a local of another type.
class DashboardView extends StatelessWidget {
  const DashboardView({super.key, required this.tiles, required this.cards, required this.sections});
  final List<DashboardWidget> tiles;
  final List<Widget> cards;
  final List<Section> sections;

  @override
  Widget build(BuildContext context) => Column(children: [
        ListView(children: [for (final t in tiles) Text(t.title)]), // expect: PERF-001
        ListView(children: [for (final c in cards) Padding(padding: gap, child: c)]),
        ListView(children: [for (final c in feed.cards) Text(c.title)]), // expect: PERF-001
        ListView(children: [for (final s in sections) for (final x in s.items.take(5)) Text(x)]), // expect: PERF-001
        ListView(children: [for (final s in sections.take(3)) for (final x in s.items) Text(x)]), // expect: PERF-001
        ListView(children: [for (final x in isBig ? items : items.take(5)) Text(x)]), // expect: PERF-001
        ListView(children: [for (final x in items.take(5).followedBy(more)) Text(x)]), // expect: PERF-001
      ]);

  Widget results() {
    final cards = search();
    return ListView(children: [for (final c in cards) Text(c.title)]); // expect: PERF-001
  }
}

// The fields of a primary constructor are declared in the header of the class.
class const TableView({required final List<Widget> children}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView(children: [for (final (i, child) in children.indexed) Indexed(i, child)]);
}

class const TagsView({required final List<Tag> children}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView(children: [for (final t in children) Text(t.name)]); // expect: PERF-001
}
