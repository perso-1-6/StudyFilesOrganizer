import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crop_your_image/crop_your_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:pdfx/pdfx.dart' as pdfx;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class PasteClip {
  final List<String> paths;
  final bool move;
  PasteClip(this.paths, this.move);
}

class Store {
  static late File _f;
  static Map<String, dynamic> d = {};
  static final theme = ValueNotifier<bool>(false);
  static final seed = ValueNotifier<int>(0);
  static const seeds = <Color>[Colors.indigo, Colors.teal, Colors.deepOrange, Colors.pink, Colors.green];
  static PasteClip? clip;
  static Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    _f = File(p.join(dir.path, 'settings.json'));
    if (await _f.exists()) d = jsonDecode(await _f.readAsString());
    d.putIfAbsent('root', () => '/storage/emulated/0/Download/StudyFilesOrganizer');
    d.putIfAbsent('thumbs', () => false);
    d.putIfAbsent('dark', () => false);
    d.putIfAbsent('seed', () => 0);
    d.putIfAbsent('order', () => {});
    d.putIfAbsent('cats', () => ['Certificates']);
    d.putIfAbsent('classes', () => {
          for (final c in ['P1', 'P2', 'E1', 'E2', 'E3', 'E4'])
            c: {for (final s in ['Maths', 'Physics', 'Chem']) s: ['1', '2', '3']}
        });
    d = jsonDecode(jsonEncode(d));
    theme.value = d['dark'];
    seed.value = d['seed'];
  }

  static Future<bool> ensureStorage() async {
    if (await Permission.manageExternalStorage.isGranted) return true;
    if ((await Permission.manageExternalStorage.request()).isGranted) return true;
    return (await Permission.storage.request()).isGranted;
  }

  static void prune(Directory d) {
    try {
      while (p.isWithin(root, d.path) && d.existsSync() && d.listSync().isEmpty) {
        d.deleteSync();
        d = d.parent;
      }
    } catch (_) {}
  }


  static Future<void> save() => _f.writeAsString(jsonEncode(d));
  static String get root => d['root'];
}

String clean(String n) => n.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');

String uniqIn(String dir, String name) {
  var t = p.join(dir, name);
  var i = 1;
  while (File(t).existsSync()) {
    t = p.join(dir, '${p.basenameWithoutExtension(name)} ($i)${p.extension(name)}');
    i++;
  }
  return t;
}

void ask(BuildContext ctx, String title, void Function(String) ok, [String init = '']) {
  final c = TextEditingController(text: init);
  showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
            title: Text(title),
            content: TextField(controller: c, autofocus: true),
            actions: [
              TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    if (c.text.trim().isNotEmpty) ok(c.text.trim());
                  },
                  child: const Text('OK'))
            ],
          ));
}

class LP extends StatelessWidget {
  final VoidCallback onLong;
  final Widget child;
  const LP(this.onLong, this.child, {super.key});
  @override
  Widget build(BuildContext c) => RawGestureDetector(
      gestures: {
        LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
            () => LongPressGestureRecognizer(duration: const Duration(milliseconds: 1500)),
            (r) => r.onLongPress = onLong)
      },
      child: child);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([Store.theme, Store.seed]),
      builder: (_, __) => MaterialApp(
          title: 'Study Files Organizer',
          theme: ThemeData(
              useMaterial3: true,
              colorSchemeSeed: Store.seeds[Store.seed.value],
              brightness: Store.theme.value ? Brightness.dark : Brightness.light),
          home: const Shell()));
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 1;
  @override
  void initState() {
    super.initState();
    Store.ensureStorage();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: [const HomeTab(), const LevelPage([]), const DocsTab()][i],
        bottomNavigationBar: NavigationBar(
            selectedIndex: i,
            onDestinationSelected: (v) => setState(() => i = v),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.folder), label: 'Files'),
              NavigationDestination(icon: Icon(Icons.badge), label: 'Documents'),
            ]),
      );
}

Widget gear(BuildContext c) => IconButton(
    icon: const Icon(Icons.settings),
    onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => const SettingsPage())));

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: AppBar(title: const Text('Study Files Organizer'), actions: [gear(c)]),
      body: const Center(child: Text('Home - coming soon')));
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsPage> {
  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListView(children: [
          SwitchListTile(
              title: const Text('Dark theme'),
              value: Store.d['dark'],
              onChanged: (v) {
                Store.d['dark'] = v;
                Store.theme.value = v;
                Store.save();
                setState(() {});
              }),
          SwitchListTile(
              title: const Text('Show image thumbnails'),
              value: Store.d['thumbs'],
              onChanged: (v) {
                Store.d['thumbs'] = v;
                Store.save();
                setState(() {});
              }),
          ListTile(
              title: const Text('Theme colour'),
              subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(spacing: 12, children: [
                    for (var k = 0; k < Store.seeds.length; k++)
                      GestureDetector(
                          onTap: () {
                            Store.d['seed'] = k;
                            Store.seed.value = k;
                            Store.save();
                            setState(() {});
                          },
                          child: CircleAvatar(
                              backgroundColor: Store.seeds[k],
                              radius: 16,
                              child: Store.d['seed'] == k ? const Icon(Icons.check, color: Colors.white, size: 16) : null))
                  ]))),
          ListTile(
              title: const Text('Storage folder'),
              subtitle: Text(Store.root),
              onTap: () => ask(c, 'Storage folder', (v) {
                    Store.d['root'] = v;
                    Store.save();
                    setState(() {});
                  }, Store.root)),
        ]),
      );
}

class LevelPage extends StatefulWidget {
  final List<String> path;
  const LevelPage(this.path, {super.key});
  @override
  State<LevelPage> createState() => _LevelState();
}

class _LevelState extends State<LevelPage> {
  Map<String, dynamic> get cl => Store.d['classes'];
  List<String> get items {
    final w = widget.path;
    if (w.isEmpty) return cl.keys.toList();
    final s = cl[w[0]] as Map<String, dynamic>;
    if (w.length == 1) return s.keys.toList();
    return List<String>.from(s[w[1]]);
  }

  void add(String n) {
    final w = widget.path;
    if (w.isEmpty) {
      cl[n] = <String, dynamic>{};
    } else if (w.length == 1) {
      (cl[w[0]] as Map<String, dynamic>)[n] = <dynamic>[];
    } else {
      ((cl[w[0]] as Map<String, dynamic>)[w[1]] as List).add(n);
    }
    Store.save();
    setState(() {});
  }

  @override
  Widget build(BuildContext c) {
    final w = widget.path;
    final label = ['Class', 'Subject', 'Lesson'][w.length];
    return Scaffold(
      appBar: AppBar(title: Text(w.isEmpty ? 'Files' : w.last), actions: [if (w.isEmpty) gear(c)]),
      body: ListView(children: [
        for (final n in items)
          ListTile(
              leading: const Icon(Icons.folder),
              title: Text(n),
              onTap: () => Navigator.push(
                  c,
                  MaterialPageRoute(
                      builder: (_) =>
                          w.length == 2 ? FilesPage([...w, n]) : LevelPage([...w, n])))),
      ]),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => ask(c, 'New $label', (n) => add(clean(n))),
          icon: const Icon(Icons.add),
          label: Text('Add $label')),
    );
  }
}

class DocsTab extends StatefulWidget {
  const DocsTab({super.key});
  @override
  State<DocsTab> createState() => _DocsState();
}

class _DocsState extends State<DocsTab> {
  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: const Text('Documents'), actions: [gear(c)]),
        body: ListView(children: [
          for (final n in List<String>.from(Store.d['cats']))
            ListTile(
                leading: const Icon(Icons.folder_special),
                title: Text(n),
                onTap: () => Navigator.push(
                    c, MaterialPageRoute(builder: (_) => FilesPage(['Documents', n], grid: true))))
        ]),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: () => ask(c, 'New category', (n) {
                  (Store.d['cats'] as List).add(clean(n));
                  Store.save();
                  setState(() {});
                }),
            icon: const Icon(Icons.add),
            label: const Text('Category')),
      );
}

class CropPage extends StatelessWidget {
  final Uint8List data;
  CropPage(this.data, {super.key});
  final ctl = CropController();
  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: const Text('Crop'), actions: [
          IconButton(icon: const Icon(Icons.check), onPressed: () => ctl.crop())
        ]),
        body: Crop(
            image: data,
            controller: ctl,
            onCropped: (r) {
              if (r is CropSuccess) Navigator.pop(c, r.croppedImage);
            }),
      );
}

class Thumb extends StatefulWidget {
  final File f;
  final double s;
  final bool show;
  const Thumb(this.f, this.s, this.show, {super.key});
  static final cache = <String, Uint8List?>{};
  static const imgs = ['.png', '.jpg', '.jpeg', '.webp'];
  static IconData ico(String e) => e == '.pdf'
      ? Icons.picture_as_pdf
      : ['.png', '.jpg', '.jpeg', '.webp', '.gif'].contains(e)
          ? Icons.image
          : ['.mp4', '.mkv', '.mov', '.webm', '.avi'].contains(e)
              ? Icons.videocam
              : ['.doc', '.docx', '.txt', '.ppt', '.pptx'].contains(e)
                  ? Icons.description
                  : Icons.insert_drive_file;
  @override
  State<Thumb> createState() => _ThumbState();
}

class _ThumbState extends State<Thumb> {
  Future<Uint8List?>? fut;
  String get ext => p.extension(widget.f.path).toLowerCase();
  @override
  void initState() {
    super.initState();
    if (widget.show && ext == '.pdf') fut = load();
  }

  Future<Uint8List?> load() async {
    final k = '${widget.f.path}|${widget.f.lastModifiedSync().millisecondsSinceEpoch}';
    if (Thumb.cache.containsKey(k)) return Thumb.cache[k];
    Uint8List? r;
    try {
      final d = await pdfx.PdfDocument.openFile(widget.f.path);
      final pg = await d.getPage(1);
      final im = await pg.render(width: 300, height: 300 * pg.height / pg.width, format: pdfx.PdfPageImageFormat.jpeg);
      r = im?.bytes;
      await pg.close();
      await d.close();
    } catch (_) {}
    Thumb.cache[k] = r;
    return r;
  }

  @override
  Widget build(BuildContext c) {
    final icon = Icon(Thumb.ico(ext), size: widget.s * .8);
    if (!widget.show) return icon;
    if (Thumb.imgs.contains(ext)) {
      return Image.file(widget.f, fit: BoxFit.cover, width: widget.s, height: widget.s, cacheWidth: 300, errorBuilder: (_, __, ___) => icon);
    }
    if (ext == '.pdf') {
      return FutureBuilder<Uint8List?>(
          future: fut,
          builder: (_, snap) => snap.data == null ? icon : Image.memory(snap.data!, fit: BoxFit.cover, width: widget.s, height: widget.s));
    }
    return icon;
  }
}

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
                opt(d, 'New subject (in ${w[0]})', (n) => (cl[w[0]] as Map<String, dynamic>).putIfAbsent(n, () => <dynamic>[])),
                opt(d, 'New class', (n) => cl.putIfAbsent(n, () => <String, dynamic>{})),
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
    if (sel.isNotEmpty) {
      toggle(n);
    } else {
      OpenFilex.open(f.path);
    }
  }

  Widget tile(File f) {
    final n = nm(f);
    final Widget t = widget.grid
        ? GestureDetector(
            onTap: () => tap(n, f),
            child: Stack(children: [
              Column(children: [
                Expanded(child: SizedBox.expand(child: ClipRect(child: Thumb(f, 160, show, key: ValueKey(f.path))))),
                Text(n, maxLines: 1, overflow: TextOverflow.ellipsis)
              ]),
              badge(n)
            ]))
        : ListTile(
            selected: sel.contains(n),
            leading: SizedBox(width: 44, height: 44, child: Stack(children: [Positioned.fill(child: Thumb(f, 40, show, key: ValueKey(f.path))), badge(n)])),
            title: Text(n),
            onTap: () => tap(n, f));
    return reorder ? KeyedSubtree(key: ValueKey(n), child: t) : LP(() => toggle(n), t, key: ValueKey(n));
  }

  @override
  Widget build(BuildContext c) {
    final sm = sel.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: Text(sm ? '${sel.length} selected' : widget.path.last),
        leading: sm ? IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => sel = [])) : null,
        actions: [
          if (sm) ...[
            IconButton(icon: const Icon(Icons.share), onPressed: () => SharePlus.instance.share(ShareParams(files: selPaths.map((e) => XFile(e)).toList()))),
            IconButton(icon: const Icon(Icons.download), onPressed: download),
            IconButton(icon: const Icon(Icons.delete), onPressed: del),
          ],
          PopupMenuButton<String>(onSelected: menu, itemBuilder: (_) => [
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
          ? const Center(child: Text('No files yet. Tap +'))
          : reorder && !widget.grid
              ? ReorderableListView(
                  onReorder: (a, b) {
                    if (b > a) b--;
                    files.insert(b, files.removeAt(a));
                    saveOrder();
                    setState(() {});
                  },
                  children: [for (final f in files) tile(f)])
              : widget.grid
                  ? GridView.count(crossAxisCount: 3, padding: const EdgeInsets.all(8), mainAxisSpacing: 8, crossAxisSpacing: 8, children: [for (final f in files) tile(f)])
                  : ListView(children: [for (final f in files) tile(f)]),
      floatingActionButton: FloatingActionButton(
          child: const Icon(Icons.add),
          onPressed: () => showModalBottomSheet(
              context: c,
              builder: (_) => SafeArea(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    ListTile(
                        leading: const Icon(Icons.create_new_folder),
                        title: Text(widget.grid ? 'New category' : 'New class / subject / lesson'),
                        onTap: () {
                          Navigator.pop(c);
                          create();
                        }),
                    ListTile(
                        leading: const Icon(Icons.photo_camera),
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
