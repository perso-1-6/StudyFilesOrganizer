part of 'main.dart';

class FilesPage extends StatefulWidget {
  final List<String> path;
  final bool grid;
  const FilesPage(this.path, {this.grid = false, super.key});
  @override
  State<FilesPage> createState() => _FilesState();
}

class _FilesState extends State<FilesPage> {
  late final Directory dir = Directory(p.joinAll([Store.root, ...widget.path]));
  List<File> files = [];
  List<String> sel = [];
  bool reorder = false;
  bool sorting = false;
  Map<String, dynamic> get orders => Store.d['order'];
  bool get show => Store.d['thumbs'] == true || widget.grid;
  String nm(File f) => p.basename(f.path);
  List<String> get selPaths => sel.map((n) => p.join(dir.path, n)).toList();

  @override
  void initState() {
    super.initState();
    load();
  }

  void msg(String t) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> guard(Future<void> Function() f) async {
    try {
      if (!await Store.ensureStorage()) {
        msg('Storage permission is needed');
        return;
      }
      await f();
    } catch (e) {
      msg('Error: $e');
    }
  }

  void load() {
    try {
      files = dir.existsSync()
          ? dir.listSync().whereType<File>().where((f) => !nm(f).startsWith('.')).toList()
          : [];
    } catch (_) {
      files = [];
    }
    final o = List<String>.from(orders[dir.path] ?? []);
    files.sort((a, b) {
      final i = o.indexOf(nm(a)), j = o.indexOf(nm(b));
      if (i >= 0 && j >= 0) return i - j;
      if (i >= 0) return -1;
      if (j >= 0) return 1;
      return nm(a).compareTo(nm(b));
    });
    setState(() {});
  }

  void saveOrder() {
    orders[dir.path] = files.map(nm).toList();
    Store.save();
  }

  Future<void> addPaths(List<String> src) => guard(() async {
        await dir.create(recursive: true);
        for (final s in src) {
          await File(s).copy(uniqIn(dir.path, p.basename(s)));
        }
        load();
      });

  Future<void> camera() async {
    final x = await ImagePicker().pickImage(source: ImageSource.camera);
    if (x == null || !mounted) return;
    final b = await x.readAsBytes();
    if (!mounted) return;
    final out = await Navigator.push<Uint8List>(context, MaterialPageRoute(builder: (_) => CropPage(b)));
    if (out == null) return;
    await guard(() async {
      await dir.create(recursive: true);
      await File(uniqIn(dir.path, 'IMG_${DateTime.now().millisecondsSinceEpoch}.png')).writeAsBytes(out);
      load();
    });
  }

  Future<void> phone() async {
    final r = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (r != null) await addPaths(r.paths.whereType<String>().toList());
  }

  Future<void> paste() => guard(() async {
        final c = Store.clip;
        if (c == null) return;
        await dir.create(recursive: true);
        for (final s in c.paths) {
          await File(s).copy(uniqIn(dir.path, p.basename(s)));
          if (c.move) {
            await File(s).delete();
            Store.prune(File(s).parent);
          }
        }
        Store.clip = null;
        load();
      });

  Future<void> download() => guard(() async {
        for (final s in selPaths) {
          await File(s).copy(uniqIn('/storage/emulated/0/Download', p.basename(s)));
        }
        msg('Saved to your Download folder');
        sel = [];
        setState(() {});
      });

  Future<void> del() async {
    final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(title: Text('Delete ${sel.length} file(s)?'), actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
            ]));
    if (ok != true) return;
    await guard(() async {
      for (final s in selPaths) {
        File(s).deleteSync();
      }
      sel = [];
      Store.prune(dir);
      load();
    });
  }

  void create() {
    final cl = Store.d['classes'] as Map<String, dynamic>;
    final w = widget.path;
    Widget opt(BuildContext d, String label, void Function(String) f) => SimpleDialogOption(
        child: Text(label),
        onPressed: () {
          Navigator.pop(d);
          ask(context, label, (n) {
            f(clean(n));
            Store.save();
            msg('Added');
          });
        });
    showDialog(
        context: context,
        builder: (d) => SimpleDialog(title: const Text('Create'), children: [
              if (widget.grid)
                opt(d, 'New category', (n) => (Store.d['cats'] as List).add(n))
              else ...[
                opt(d, 'New lesson (in ${w[1]})', (n) {
                  final l = (cl[w[0]] as Map<String, dynamic>)[w[1]] as List;
                  if (!l.contains(n)) l.add(n);
                }),
                opt(d, 'New subject (in ${w[0]})', (n) => addSubject(context, w[0], n, () {})),
                opt(d, 'New class', newClass),
              ]
            ]));
  }

  void menu(String v) {
    switch (v) {
      case 'all':
        sel = files.map(nm).toList();
        setState(() {});
      case 'reorder':
        reorder = !reorder;
        setState(() {});
      case 'tap':
        final rest = files.map(nm).where((n) => !sel.contains(n));
        orders[dir.path] = [...sel, ...rest];
        Store.save();
        sel = [];
        load();
      case 'copy':
        Store.clip = PasteClip(selPaths, false);
        sel = [];
        setState(() {});
      case 'move':
        Store.clip = PasteClip(selPaths, true);
        sel = [];
        setState(() {});
      case 'paste':
        paste();
      case 'rename':
        if (sel.length != 1) return;
        ask(context, 'Rename', (n) {
          guard(() async {
            File(p.join(dir.path, sel[0])).renameSync(p.join(dir.path, clean(n)));
            sel = [];
            load();
          });
        }, sel[0]);
    }
  }

  void applySort(String how) {
    files.sort((a, b) {
      switch (how) {
        case 'az':
          return nm(a).toLowerCase().compareTo(nm(b).toLowerCase());
        case 'za':
          return nm(b).toLowerCase().compareTo(nm(a).toLowerCase());
        case 'new':
          return b.lastModifiedSync().compareTo(a.lastModifiedSync());
        case 'old':
          return a.lastModifiedSync().compareTo(b.lastModifiedSync());
        case 'big':
          return b.lengthSync().compareTo(a.lengthSync());
        default:
          return a.lengthSync().compareTo(b.lengthSync());
      }
    });
    saveOrder();
    setState(() {});
  }

  void sortSheet() {
    showModalBottomSheet(
        context: context,
        builder: (d) => SafeArea(
                child: ListView(shrinkWrap: true, children: [
              for (final e in const {'az': 'Name A → Z', 'za': 'Name Z → A', 'new': 'Newest first', 'old': 'Oldest first', 'big': 'Largest first', 'small': 'Smallest first'}.entries)
                ListTile(
                    leading: const Icon(Icons.sort),
                    title: Text(e.value),
                    onTap: () {
                      Navigator.pop(d);
                      applySort(e.key);
                    }),
              const Divider(),
              if (!widget.grid)
                ListTile(
                    leading: const Icon(Icons.drag_indicator),
                    title: const Text('My order: drag files'),
                    onTap: () {
                      Navigator.pop(d);
                      setState(() => reorder = true);
                    }),
              ListTile(
                  leading: const Icon(Icons.format_list_numbered),
                  title: const Text('My order: tap files one by one'),
                  onTap: () {
                    Navigator.pop(d);
                    setState(() {
                      sorting = true;
                      sel = [];
                    });
                  }),
            ])));
  }

  void finishSort() {
    final rest = files.map(nm).where((n) => !sel.contains(n));
    orders[dir.path] = [...sel, ...rest];
    Store.save();
    sel = [];
    sorting = false;
    load();
  }

  Widget badge(String n) {
    final k = sel.indexOf(n);
    return k < 0
        ? const SizedBox()
        : Positioned(left: 0, top: 0, child: CircleAvatar(radius: 10, child: Text('${k + 1}', style: const TextStyle(fontSize: 11))));
  }

  void toggle(String n) {
    sel.contains(n) ? sel.remove(n) : sel.add(n);
    setState(() {});
  }

  void tap(String n, File f) {
    if (sorting || sel.isNotEmpty) {
      toggle(n);
    } else {
      OpenFilex.open(f.path);
    }
  }

  Widget tile(File f) {
    final n = nm(f);
    final cs = Theme.of(context).colorScheme;
    final on = sel.contains(n);
    final Widget t = widget.grid
        ? GestureDetector(
            onTap: () => tap(n, f),
            child: Stack(children: [
              Column(children: [
                Expanded(
                    child: SizedBox.expand(
                        child: Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(color: cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(16)),
                            foregroundDecoration: on ? BoxDecoration(border: Border.all(color: cs.primary, width: 3), borderRadius: BorderRadius.circular(16)) : null,
                            child: Thumb(f, 160, show, key: ValueKey(f.path))))),
                const SizedBox(height: 4),
                Text(n, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
              ]),
              badge(n)
            ]))
        : Card(
            elevation: 0,
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            color: on ? cs.primaryContainer : cs.surfaceContainerLow,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
                leading: SizedBox(
                    width: 48,
                    height: 48,
                    child: Stack(children: [
                      Positioned.fill(
                          child: Container(
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(color: cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
                              child: Thumb(f, 44, show, key: ValueKey(f.path)))),
                      badge(n)
                    ])),
                title: Text(n, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(sz(f)),
                onTap: () => tap(n, f)));
    return reorder ? KeyedSubtree(key: ValueKey(n), child: t) : LP(() => toggle(n), t, key: ValueKey(n));
  }

  @override
  Widget build(BuildContext c) {
    final sm = sel.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: Text(sorting ? 'Tap files in your order' : reorder ? 'Drag to arrange' : sm ? '${sel.length} selected' : widget.path.last, style: const TextStyle(fontWeight: FontWeight.w700)),
        leading: (sm || sorting) ? IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() {
                  sel = [];
                  sorting = false;
                })) : null,
        actions: [
          if (sorting || reorder) IconButton(icon: const Icon(Icons.check), onPressed: sorting ? finishSort : () => setState(() => reorder = false)),
          if (!sorting && !reorder) IconButton(icon: const Icon(Icons.sort), onPressed: sortSheet),
          if (sm && !sorting) ...[
            IconButton(icon: const Icon(Icons.share), onPressed: () => SharePlus.instance.share(ShareParams(files: selPaths.map((e) => XFile(e)).toList()))),
            IconButton(icon: const Icon(Icons.download), onPressed: download),
            IconButton(icon: const Icon(Icons.delete_outline), onPressed: del),
          ],
          if (!sorting) PopupMenuButton<String>(onSelected: menu, itemBuilder: (_) => [
                const PopupMenuItem(value: 'all', child: Text('Select all')),
                PopupMenuItem(value: 'reorder', child: Text(reorder ? 'Done reordering' : 'Drag to reorder')),
                if (sm) const PopupMenuItem(value: 'tap', child: Text('Use tap order')),
                if (sm) const PopupMenuItem(value: 'copy', child: Text('Copy')),
                if (sm) const PopupMenuItem(value: 'move', child: Text('Move')),
                if (sm && sel.length == 1) const PopupMenuItem(value: 'rename', child: Text('Rename')),
                if (Store.clip != null) const PopupMenuItem(value: 'paste', child: Text('Paste here')),
              ]),
        ],
      ),
      body: files.isEmpty
          ? emptyState(widget.grid ? Icons.photo_library_outlined : Icons.folder_open, 'No files yet.\nTap + to add')
          : reorder && !widget.grid
              ? ReorderableListView(
                  onReorder: (a, b) {
                    if (b > a) b--;
                    files.insert(b, files.removeAt(a));
                    saveOrder();
                    setState(() {});
                  },
                  children: [for (final f in files) tile(f)])
              : flow([for (final f in files) tile(f)], cols: widget.grid ? 3 : 1, ratio: .8),
      floatingActionButton: FloatingActionButton(
          child: const Icon(Icons.add),
          onPressed: () => showModalBottomSheet(
              context: c,
              builder: (_) => SafeArea(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    ListTile(
                        leading: const Icon(Icons.create_new_folder_outlined),
                        title: Text(widget.grid ? 'New category' : 'New class / subject / lesson'),
                        onTap: () {
                          Navigator.pop(c);
                          create();
                        }),
                    ListTile(
                        leading: const Icon(Icons.photo_camera_outlined),
                        title: const Text('Camera (crop & save)'),
                        onTap: () {
                          Navigator.pop(c);
                          camera();
                        }),
                    ListTile(
                        leading: const Icon(Icons.phone_android),
                        title: const Text('Add from phone'),
                        onTap: () {
                          Navigator.pop(c);
                          phone();
                        }),
                  ])))),
    );
  }
}
