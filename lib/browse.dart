part of 'main.dart';

Future<void> copyEntity(FileSystemEntity e, String dest) async {
  final t = p.join(dest, p.basename(e.path));
  if (e is Directory) {
    await Directory(t).create(recursive: true);
    await for (final c in e.list()) {
      await copyEntity(c, t);
    }
  } else if (e is File) {
    await e.copy(t);
  }
}

class BrowsePage extends StatefulWidget {
  final Directory dir;
  const BrowsePage(this.dir, {super.key});
  @override
  State<BrowsePage> createState() => _BrowseState();
}

class _BrowseState extends State<BrowsePage> {
  List<FileSystemEntity> items = [];
  List<String> sel = [];
  bool searching = false;
  String q = '', sort = 'name', typeF = 'all';
  String? err;
  static const root = '/storage/emulated/0';

  @override
  void initState() {
    super.initState();
    load();
  }

  void msg(String t) {
    if (mounted) toast(context, t);
  }

  void load() {
    err = null;
    try {
      final ql = q.toLowerCase();
      final l = (q.isEmpty ? widget.dir.listSync() : widget.dir.listSync(recursive: true, followLinks: false)).where((e) {
        final n = p.basename(e.path);
        return !n.startsWith('.') && (q.isEmpty || n.toLowerCase().contains(ql)) && typeOk(e);
      }).toList();
      final st = sort == 'name' ? null : {for (final e in l) e.path: e.statSync()};
      l.sort((a, b) {
        final da = a is Directory, db = b is Directory;
        if (da != db) return da ? -1 : 1;
        if (st != null && sort == 'date') return st[b.path]!.modified.compareTo(st[a.path]!.modified);
        if (st != null && sort == 'size') return st[b.path]!.size.compareTo(st[a.path]!.size);
        return p.basename(a.path).toLowerCase().compareTo(p.basename(b.path).toLowerCase());
      });
      items = l;
    } catch (_) {
      items = [];
      err = 'Cannot open this folder';
    }
    if (mounted) setState(() {});
  }

  bool typeOk(FileSystemEntity e) {
    if (typeF == 'all') return true;
    if (e is Directory) return typeF == 'folders';
    final x = p.extension(e.path).toLowerCase();
    switch (typeF) {
      case 'photos':
        return kImg.contains(x);
      case 'videos':
        return kVid.contains(x);
      case 'pdf':
        return x == '.pdf';
      case 'excel':
        return ['.xls', '.xlsx', '.xlsm', '.csv', '.ods'].contains(x);
      case 'docs':
        return ['.doc', '.docx', '.txt', '.rtf', '.odt', '.ppt', '.pptx', '.md'].contains(x);
      default:
        return false;
    }
  }

  bool get sm => sel.isNotEmpty;
  List<FileSystemEntity> get chosen => items.where((e) => sel.contains(e.path)).toList();

  void toggle(String path) {
    HapticFeedback.selectionClick();
    if (sel.contains(path)) {
      sel.remove(path);
    } else {
      sel.add(path);
    }
    setState(() {});
  }

  void tap(FileSystemEntity e) {
    if (sm) {
      toggle(e.path);
    } else if (e is Directory) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => BrowsePage(e))).then((_) => load());
    } else if (e is File) {
      openFile(context, e, siblings: items.whereType<File>().toList());
    }
  }

  bool exists(String path) => FileSystemEntity.typeSync(path) != FileSystemEntityType.notFound;

  Future<void> del() async {
    final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(title: Text('Delete ${sel.length} item(s)?'), content: const Text('Folders are deleted with everything inside.'), actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
            ]));
    if (ok != true) return;
    try {
      for (final e in chosen) {
        e.deleteSync(recursive: true);
      }
    } catch (e) {
      msg('Error: $e');
    }
    sel = [];
    load();
  }

  void rename() {
    final e = chosen.first;
    ask(context, 'Rename', (n) {
      final nn = clean(n);
      final t = p.join(e.parent.path, nn);
      if (exists(t)) {
        msg('A file or folder named "$nn" already exists. Choose a different name.');
        return;
      }
      try {
        e.renameSync(t);
      } catch (err) {
        msg('Error: $err');
      }
      sel = [];
      load();
    }, p.basename(e.path));
  }

  void newFolder() {
    ask(context, 'New folder', (n) {
      final nn = clean(n);
      final t = p.join(widget.dir.path, nn);
      if (exists(t)) {
        msg('A file or folder named "$nn" already exists. Choose a different name.');
        return;
      }
      try {
        Directory(t).createSync();
      } catch (err) {
        msg('Error: $err');
      }
      load();
    });
  }

  Future<void> paste() async {
    final c = Store.clip;
    if (c == null) return;
    final dups = <String>[];
    try {
      for (final s in c.paths) {
        final t = p.join(widget.dir.path, p.basename(s));
        if (exists(t)) {
          dups.add(p.basename(s));
          continue;
        }
        if (FileSystemEntity.isDirectorySync(s) && (s == widget.dir.path || p.isWithin(s, widget.dir.path))) {
          msg('A folder cannot be pasted into itself.');
          continue;
        }
        final FileSystemEntity e = FileSystemEntity.isDirectorySync(s) ? Directory(s) : File(s);
        await copyEntity(e, widget.dir.path);
        if (c.move) e.deleteSync(recursive: true);
      }
    } catch (err) {
      msg('Error: $err');
    }
    Store.clip = null;
    load();
    if (dups.isNotEmpty) msg(dupMsg(dups));
  }

  void menu(String v) {
    switch (v) {
      case 'all':
        sel = items.map((e) => e.path).toList();
        setState(() {});
      case 'copy':
        Store.clip = PasteClip(List.of(sel), false);
        sel = [];
        setState(() {});
      case 'move':
        Store.clip = PasteClip(List.of(sel), true);
        sel = [];
        setState(() {});
      case 'paste':
        paste();
      case 'folder':
        newFolder();
      case 'rename':
        rename();
    }
  }

  Widget tile(FileSystemEntity e) {
    final cs = Theme.of(context).colorScheme;
    final on = sel.contains(e.path);
    final n = p.basename(e.path);
    final m = e.statSync().modified;
    final date = '${m.day}/${m.month}/${m.year}';
    return Press(
        child: ListTile(
        selected: on,
        selectedTileColor: cs.primaryContainer,
        leading: e is File
            ? SizedBox(
                width: 44,
                height: 44,
                child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(color: cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(10)),
                    child: Thumb(e, 40, Store.d['thumbs'] == true, key: ValueKey(e.path))))
            : CircleAvatar(backgroundColor: Colors.amber.withAlpha(60), child: const Icon(Icons.folder, color: Colors.amber)),
        title: Text(n, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(e is File ? '${sz(e)}  •  $date' : (q.isEmpty ? 'Folder  •  $date' : p.relative(e.parent.path, from: widget.dir.path)), maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: on ? const Icon(Icons.check_circle) : null,
        onTap: () => tap(e),
        onLongPress: () => toggle(e.path)));
  }

  @override
  Widget build(BuildContext c) {
    final name = widget.dir.path == root ? 'Internal storage' : p.basename(widget.dir.path);
    final onlyFiles = sm && chosen.every((e) => e is File);
    return Scaffold(
      appBar: AppBar(
        leading: sm ? IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => sel = [])) : null,
        title: sm
            ? Text('${sel.length} selected')
            : searching
                ? TextField(
                    autofocus: true,
                    decoration: const InputDecoration(hintText: 'Search in this folder', border: InputBorder.none),
                    onSubmitted: (v) {
                      q = v.trim();
                      load();
                    })
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(widget.dir.path, style: const TextStyle(fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]),
        actions: [
          if (!sm) const HelpButton('browse'),
          if (!sm)
            IconButton(
                icon: Icon(searching ? Icons.search_off : Icons.search),
                onPressed: () {
                  searching = !searching;
                  if (!searching) q = '';
                  load();
                }),
          if (!sm)
            PopupMenuButton<String>(
                icon: Icon(typeF == 'all' ? Icons.filter_list : Icons.filter_list_alt),
                onSelected: (v) {
                  typeF = v;
                  load();
                },
                itemBuilder: (_) => const [
                      PopupMenuItem(value: 'all', child: Text('Everything')),
                      PopupMenuItem(value: 'folders', child: Text('Folders')),
                      PopupMenuItem(value: 'photos', child: Text('Photos')),
                      PopupMenuItem(value: 'videos', child: Text('Videos')),
                      PopupMenuItem(value: 'pdf', child: Text('PDFs')),
                      PopupMenuItem(value: 'excel', child: Text('Excel')),
                      PopupMenuItem(value: 'docs', child: Text('Documents')),
                    ]),
          if (!sm)
            PopupMenuButton<String>(
                icon: const Icon(Icons.sort),
                onSelected: (v) {
                  sort = v;
                  load();
                },
                itemBuilder: (_) => const [
                      PopupMenuItem(value: 'name', child: Text('Name')),
                      PopupMenuItem(value: 'date', child: Text('Newest first')),
                      PopupMenuItem(value: 'size', child: Text('Largest first')),
                    ]),
          if (onlyFiles) IconButton(icon: const Icon(Icons.share), onPressed: () => SharePlus.instance.share(ShareParams(files: chosen.map((e) => XFile(e.path)).toList()))),
          if (sm) IconButton(icon: const Icon(Icons.delete_outline), onPressed: del),
          PopupMenuButton<String>(onSelected: menu, itemBuilder: (_) => [
                const PopupMenuItem(value: 'all', child: Text('Select all')),
                if (sm) const PopupMenuItem(value: 'copy', child: Text('Copy')),
                if (sm) const PopupMenuItem(value: 'move', child: Text('Move')),
                if (sm && sel.length == 1) const PopupMenuItem(value: 'rename', child: Text('Rename')),
                if (!sm) const PopupMenuItem(value: 'folder', child: Text('New folder')),
                if (Store.clip != null) const PopupMenuItem(value: 'paste', child: Text('Paste here')),
              ]),
        ],
      ),
      body: err != null
          ? emptyState(Icons.lock_outline, err!)
          : items.isEmpty
              ? emptyState(Icons.folder_open, q.isEmpty ? 'This folder is empty' : 'No matches')
              : ListView.builder(itemCount: items.length, itemBuilder: (_, i) => Appear(index: i, child: tile(items[i]))),
    );
  }
}
