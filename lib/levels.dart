part of 'main.dart';

class LevelPage extends StatefulWidget {
  final List<String> path;
  const LevelPage(this.path, {super.key});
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

  void add(String name) {
    final n = clean(name);
    if (n.isEmpty || items.contains(n)) return;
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
    if (nn.isEmpty || nn == n || items.contains(nn)) return;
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

  @override
  Widget build(BuildContext c) {
    final label = ['Class', 'Subject', 'Lesson'][w.length];
    final icon = [Icons.meeting_room, Icons.library_books, Icons.bookmark][w.length];
    return Scaffold(
      appBar: AppBar(title: Text(w.isEmpty ? 'Files' : w.last), actions: [if (w.isEmpty) gear(c)]),
      body: ListView(children: [
        for (final n in items)
          ListTile(
              leading: Icon(icon),
              title: Text(n),
              trailing: PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'rename') {
                      ask(c, 'Rename $n', (x) => rename(n, x), n);
                    } else {
                      confirmRemove(n);
                    }
                  },
                  itemBuilder: (_) => const [
                        PopupMenuItem(value: 'rename', child: Text('Rename')),
                        PopupMenuItem(value: 'delete', child: Text('Remove')),
                      ]),
              onTap: () => Navigator.push(
                  c,
                  MaterialPageRoute(
                      builder: (_) => w.length == 2 ? FilesPage([...w, n]) : LevelPage([...w, n])))),
      ]),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => ask(c, 'New $label', add), icon: const Icon(Icons.add), label: Text('Add $label')),
    );
  }
}

class DocsTab extends StatefulWidget {
  const DocsTab({super.key});
  @override
  State<DocsTab> createState() => _DocsState();
}

class _DocsState extends State<DocsTab> {
  List get cats => Store.d['cats'];

  void rename(String n, String name) {
    final nn = clean(name);
    if (nn.isEmpty || cats.contains(nn)) return;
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

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: const Text('Documents'), actions: [gear(c)]),
        body: ListView(children: [
          for (final n in List<String>.from(cats))
            ListTile(
                leading: const Icon(Icons.folder_special),
                title: Text(n),
                trailing: PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'rename') {
                        ask(c, 'Rename $n', (x) => rename(n, x), n);
                      } else {
                        confirmRemove(n);
                      }
                    },
                    itemBuilder: (_) => const [
                          PopupMenuItem(value: 'rename', child: Text('Rename')),
                          PopupMenuItem(value: 'delete', child: Text('Remove')),
                        ]),
                onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => FilesPage(['Documents', n], grid: true))))
        ]),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: () => ask(c, 'New category', (n) {
                  final nn = clean(n);
                  if (nn.isNotEmpty && !cats.contains(nn)) cats.add(nn);
                  Store.save();
                  setState(() {});
                }),
            icon: const Icon(Icons.add),
            label: const Text('Category')),
      );
}

