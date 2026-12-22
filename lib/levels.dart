part of 'main.dart';

int countFiles(Directory d) {
  try {
    return d.existsSync() ? d.listSync().whereType<File>().where((f) => !p.basename(f.path).startsWith('.')).length : 0;
  } catch (_) {
    return 0;
  }
}

int cmp(String a, String b) {
  final x = int.tryParse(a), y = int.tryParse(b);
  if (x != null && y != null) return x.compareTo(y);
  return a.toLowerCase().compareTo(b.toLowerCase());
}

String filesLabel(int k) => k == 0 ? 'Empty' : '$k file${k == 1 ? '' : 's'}';

class LevelPage extends StatefulWidget {
  final List<String> path;
  final List<String>? pick;
  const LevelPage(this.path, {this.pick, super.key});
  @override
  State<LevelPage> createState() => _LevelState();
}

class _LevelState extends State<LevelPage> {
  Map<String, dynamic> get cl => Store.d['classes'];
  List<String> get w => widget.path;
  List<String> get items {
    if (w.isEmpty) return cl.keys.toList();
    final s = cl[w[0]] as Map<String, dynamic>;
    if (w.length == 1) return s.keys.toList();
    return List<String>.from(s[w[1]]);
  }

  Directory dirOf(String n) => Directory(p.joinAll([Store.root, ...w, n]));
  bool sorting = false;
  List<String> ord = [];

  void toggleOrd(String n) {
    HapticFeedback.selectionClick();
    if (ord.contains(n)) {
      ord.remove(n);
    } else {
      ord.add(n);
    }
    setState(() {});
  }

  void applyOrder(List<String> o) {
    if (w.isEmpty) {
      final m = {for (final k in o) k: cl[k]};
      cl
        ..clear()
        ..addAll(m);
    } else if (w.length == 1) {
      final s = cl[w[0]] as Map<String, dynamic>;
      final m = {for (final k in o) k: s[k]};
      s
        ..clear()
        ..addAll(m);
    } else {
      final lst = (cl[w[0]] as Map<String, dynamic>)[w[1]] as List;
      lst
        ..clear()
        ..addAll(o);
    }
    Store.save();
    setState(() {
      sorting = false;
      ord = [];
    });
  }

  void sortSheet() {
    showModalBottomSheet(
        context: context,
        builder: (d) => SafeArea(
                child: ListView(shrinkWrap: true, children: [
              ListTile(
                  leading: const Icon(Icons.sort_by_alpha),
                  title: const Text('A → Z'),
                  onTap: () {
                    Navigator.pop(d);
                    applyOrder([...items]..sort(cmp));
                  }),
              ListTile(
                  leading: const Icon(Icons.sort_by_alpha),
                  title: const Text('Z → A'),
                  onTap: () {
                    Navigator.pop(d);
                    applyOrder(([...items]..sort(cmp)).reversed.toList());
                  }),
              ListTile(
                  leading: const Icon(Icons.format_list_numbered),
                  title: const Text('My order: tap one by one'),
                  onTap: () {
                    Navigator.pop(d);
                    setState(() {
                      sorting = true;
                      ord = [];
                    });
                  }),
            ])));
  }
  void refresh(dynamic _) {
    if (mounted) setState(() {});
  }

  void add(String name) {
    final n = clean(name);
    if (n.isEmpty) return;
    if (items.contains(n)) {
      toast(context, '"$n" already exists. Choose a different name.');
      return;
    }
    if (w.isEmpty) {
      newClass(n);
    } else if (w.length == 1) {
      addSubject(context, w[0], n, () => setState(() {}));
      return;
    } else {
      ((cl[w[0]] as Map<String, dynamic>)[w[1]] as List).add(n);
    }
    Store.save();
    setState(() {});
  }

  void rename(String n, String name) {
    final nn = clean(name);
    if (nn.isEmpty || nn == n) return;
    if (items.contains(nn)) {
      toast(context, '"$nn" already exists. Choose a different name.');
      return;
    }
    if (w.isEmpty) {
      renameKey(cl, n, nn);
    } else if (w.length == 1) {
      renameKey(cl[w[0]] as Map<String, dynamic>, n, nn);
    } else {
      final l = (cl[w[0]] as Map<String, dynamic>)[w[1]] as List;
      l[l.indexOf(n)] = nn;
    }
    try {
      final d = dirOf(n);
      if (d.existsSync()) d.renameSync(p.join(d.parent.path, nn));
    } catch (_) {}
    Store.save();
    setState(() {});
  }

  void remove(String n) {
    if (w.isEmpty) {
      cl.remove(n);
    } else if (w.length == 1) {
      (cl[w[0]] as Map<String, dynamic>).remove(n);
    } else {
      ((cl[w[0]] as Map<String, dynamic>)[w[1]] as List).remove(n);
    }
    Store.save();
    setState(() {});
  }

  void confirmRemove(String n) {
    final has = dirOf(n).existsSync();
    showDialog(
        context: context,
        builder: (d) => AlertDialog(
                title: Text('Remove "$n"?'),
                content: Text(has ? 'It is removed from the list. Its files stay in your Download folder.' : 'It is removed from the list.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
                  TextButton(
                      onPressed: () {
                        Navigator.pop(d);
                        remove(n);
                      },
                      child: const Text('Remove')),
                ]));
  }

  String subtitle(String n) {
    if (w.isEmpty) return '${(cl[n] as Map<String, dynamic>).length} subjects';
    if (w.length == 1) return '${((cl[w[0]] as Map<String, dynamic>)[n] as List).length} lessons';
    return filesLabel(countFiles(dirOf(n)));
  }

  void open(BuildContext c, String n) {
    if (w.length == 2) {
      if (widget.pick != null) {
        saveShared(c, widget.pick!, [...w, n]);
      } else {
        Navigator.push(c, MaterialPageRoute(builder: (_) => FilesPage([...w, n]))).then(refresh);
      }
    } else {
      Navigator.push(c, MaterialPageRoute(builder: (_) => LevelPage([...w, n], pick: widget.pick))).then(refresh);
    }
  }

  Widget menu(String n) => PopupMenuButton<String>(
      onSelected: (v) {
        if (v == 'rename') {
          ask(context, 'Rename $n', (x) => rename(n, x), n);
        } else {
          confirmRemove(n);
        }
      },
      itemBuilder: (_) => const [
            PopupMenuItem(value: 'rename', child: Text('Rename')),
            PopupMenuItem(value: 'delete', child: Text('Remove')),
          ]);

  @override
  Widget build(BuildContext c) {
    final label = ['Class', 'Subject', 'Lesson'][w.length];
    final plural = ['classes', 'subjects', 'lessons'][w.length];
    final icon = [Icons.meeting_room, Icons.library_books, Icons.bookmark][w.length];
    final boxed = w.isEmpty || Store.d['grid'] == true;
    final its = items;
    final List<Widget> cards = [
      for (var i = 0; i < its.length; i++)
        Box(
            key: ValueKey(its[i]),
            icon: icon,
            title: its[i],
            sub: subtitle(its[i]),
            color: Store.seeds[i % Store.seeds.length],
            boxed: boxed,
            menu: sorting ? null : menu(its[i]),
            badge: ord.contains(its[i]) ? ord.indexOf(its[i]) + 1 : null,
            onTap: () {
              if (sorting) {
                toggleOrd(its[i]);
              } else {
                open(c, its[i]);
              }
            })
    ];
    final pick = widget.pick;
    return Scaffold(
      appBar: AppBar(
        title: Text(sorting ? 'Tap in your order' : pick != null ? (w.isEmpty ? 'Save to…' : w.last) : (w.isEmpty ? 'Files' : w.last), style: const TextStyle(fontWeight: FontWeight.w700)),
        leading: sorting
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(() {
                      sorting = false;
                      ord = [];
                    }))
            : null,
        actions: [
          if (sorting) IconButton(icon: const Icon(Icons.check), onPressed: () => applyOrder([...ord, ...items.where((x) => !ord.contains(x))])),
          if (!sorting && pick == null) IconButton(icon: const Icon(Icons.sort), onPressed: sortSheet),
          if (pick != null && w.isEmpty)
            TextButton.icon(
                onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => DocsTab(pick: pick))),
                icon: const Icon(Icons.badge),
                label: const Text('Documents')),
          if (!sorting && pick == null) const HelpButton('structure'),
          if (!sorting && pick == null && w.isEmpty) gear(c),
        ],
      ),
      body: Column(children: [
        if (pick != null) PickHeader(pick),
        Expanded(child: its.isEmpty ? emptyState(icon, 'No $plural yet.\nTap + to add one') : flow(cards, cols: boxed ? 2 : 1, ratio: 1.05)),
      ]),
      floatingActionButton: FloatingActionButton.extended(heroTag: null, 
          onPressed: () => ask(c, 'New $label', add), icon: const Icon(Icons.add), label: Text('Add $label')),
    );
  }
}

class DocsTab extends StatefulWidget {
  final List<String>? pick;
  const DocsTab({this.pick, super.key});
  @override
  State<DocsTab> createState() => _DocsState();
}

class _DocsState extends State<DocsTab> {
  List get cats => Store.d['cats'];
  void refresh(dynamic _) {
    if (mounted) setState(() {});
  }

  void rename(String n, String name) {
    final nn = clean(name);
    if (nn.isEmpty) return;
    if (cats.contains(nn)) {
      toast(context, '"$nn" already exists. Choose a different name.');
      return;
    }
    cats[cats.indexOf(n)] = nn;
    try {
      final d = Directory(p.join(Store.root, 'Documents', n));
      if (d.existsSync()) d.renameSync(p.join(Store.root, 'Documents', nn));
    } catch (_) {}
    Store.save();
    setState(() {});
  }

  void confirmRemove(String n) {
    showDialog(
        context: context,
        builder: (d) => AlertDialog(
                title: Text('Remove category "$n"?'),
                content: const Text('It is removed from the list. Its files stay in your Download folder.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
                  TextButton(
                      onPressed: () {
                        Navigator.pop(d);
                        cats.remove(n);
                        Store.save();
                        setState(() {});
                      },
                      child: const Text('Remove')),
                ]));
  }

  Widget menu(String n) => PopupMenuButton<String>(
      onSelected: (v) {
        if (v == 'rename') {
          ask(context, 'Rename $n', (x) => rename(n, x), n);
        } else {
          confirmRemove(n);
        }
      },
      itemBuilder: (_) => const [
            PopupMenuItem(value: 'rename', child: Text('Rename')),
            PopupMenuItem(value: 'delete', child: Text('Remove')),
          ]);

  @override
  Widget build(BuildContext c) {
    final pick = widget.pick;
    final list = List<String>.from(cats);
    final List<Widget> cards = [
      for (var i = 0; i < list.length; i++)
        Box(
            key: ValueKey(list[i]),
            icon: Icons.folder_special,
            title: list[i],
            sub: filesLabel(countFiles(Directory(p.join(Store.root, 'Documents', list[i])))),
            color: Store.seeds[i % Store.seeds.length],
            boxed: true,
            menu: menu(list[i]),
            onTap: () {
              if (pick != null) {
                saveShared(c, pick, ['Documents', list[i]]);
              } else {
                Navigator.push(c, MaterialPageRoute(builder: (_) => FilesPage(['Documents', list[i]], grid: true))).then(refresh);
              }
            })
    ];
    return Scaffold(
      appBar: AppBar(
          title: Text(pick != null ? 'Choose category' : 'Documents', style: const TextStyle(fontWeight: FontWeight.w700)),
          actions: [if (pick == null) const HelpButton('docs'), if (pick == null) gear(c)]),
      body: Column(children: [
        if (pick != null) PickHeader(pick),
        Expanded(child: list.isEmpty ? emptyState(Icons.folder_special, 'No categories yet.\nTap + to add one') : flow(cards, cols: 2, ratio: 1.05)),
      ]),
      floatingActionButton: FloatingActionButton.extended(heroTag: null, 
          onPressed: () => ask(c, 'New category', (n) {
                final nn = clean(n);
                if (nn.isNotEmpty) {
                  if (cats.contains(nn)) {
                    toast(c, '"$nn" already exists. Choose a different name.');
                  } else {
                    cats.add(nn);
                  }
                }
                Store.save();
                setState(() {});
              }),
          icon: const Icon(Icons.add),
          label: const Text('Category')),
    );
  }
}
