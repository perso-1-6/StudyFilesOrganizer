import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:io';
import 'dart:typed_data';
import 'package:crop_your_image/crop_your_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:pdfx/pdfx.dart' as pdfx;
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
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

void newClass(String n) {
  final cl = Store.d['classes'] as Map<String, dynamic>;
  if (cl.containsKey(n)) return;
  final subs = <String>{for (final m in cl.values) ...(m as Map<String, dynamic>).keys};
  cl[n] = <String, dynamic>{for (final x in subs) x: <dynamic>['1', '2', '3']};
}

void addSubject(BuildContext ctx, String cls, String n, VoidCallback done) {
  final cl = Store.d['classes'] as Map<String, dynamic>;
  void put(List<String> ks) {
    for (final k in ks) {
      (cl[k] as Map<String, dynamic>).putIfAbsent(n, () => <dynamic>['1', '2', '3']);
    }
    Store.save();
    done();
  }

  showDialog(
      context: ctx,
      builder: (d) => SimpleDialog(title: Text('Add "$n" to'), children: [
            SimpleDialogOption(
                child: const Text('This class only'),
                onPressed: () {
                  Navigator.pop(d);
                  put([cls]);
                }),
            SimpleDialogOption(
                child: const Text('All classes'),
                onPressed: () {
                  Navigator.pop(d);
                  put(cl.keys.toList());
                }),
          ]));
}

void renameKey(Map<String, dynamic> m, String a, String b) {
  final l = m.entries.toList();
  m.clear();
  for (final e in l) {
    m[e.key == a ? b : e.key] = e.value;
  }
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
  StreamSubscription? sub;

  @override
  void initState() {
    super.initState();
    Store.ensureStorage();
    ReceiveSharingIntent.instance.getInitialMedia().then((l) {
      got(l);
      ReceiveSharingIntent.instance.reset();
    });
    sub = ReceiveSharingIntent.instance.getMediaStream().listen(got, onError: (_) {});
  }

  @override
  void dispose() {
    sub?.cancel();
    super.dispose();
  }

  void got(List<SharedMediaFile> l) {
    final ps = l.map((e) => e.path).where((x) => File(x).existsSync()).toList();
    if (ps.isEmpty || !mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => ReceivePage(ps)));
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

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});
  @override
  State<HomeTab> createState() => _HomeState();
}

class _HomeState extends State<HomeTab> {
  List<File> recent = [];
  @override
  void initState() {
    super.initState();
    recent = scan();
  }

  List<File> scan() {
    try {
      final d = Directory(Store.root);
      if (!d.existsSync()) return [];
      final l = d.listSync(recursive: true).whereType<File>().where((f) => !p.basename(f.path).startsWith('.')).toList();
      l.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      return l.take(20).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: const Text('Study Files Organizer'), actions: [gear(c)]),
        body: recent.isEmpty
            ? const Center(
                child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No files yet.\nShare files from any app to this app, or add them in Files.', textAlign: TextAlign.center)))
            : RefreshIndicator(
                onRefresh: () async => setState(() => recent = scan()),
                child: ListView(children: [
                  const Padding(padding: EdgeInsets.all(16), child: Text('Recent files', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                  for (final f in recent)
                    ListTile(
                        leading: Icon(Thumb.ico(p.extension(f.path).toLowerCase())),
                        title: Text(p.basename(f.path), maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(p.relative(f.parent.path, from: Store.root)),
                        onTap: () => OpenFilex.open(f.path)),
                ])),
      );
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsPage> {
  void put(String v) {
    Store.d['root'] = v;
    Store.save();
    setState(() {});
  }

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
              title: const Text('Show thumbnails (images, PDF, video)'),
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
              title: const Text('Storage folder (tap to choose)'),
              subtitle: Text(Store.root),
              trailing: IconButton(icon: const Icon(Icons.edit), onPressed: () => ask(c, 'Storage folder', put, Store.root)),
              onTap: () async {
                if (!await Store.ensureStorage()) return;
                final r = await FilePicker.platform.getDirectoryPath();
                if (r != null) put(p.join(r, 'StudyFilesOrganizer'));
              }),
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

class CropPage extends StatefulWidget {
  final Uint8List data;
  const CropPage(this.data, {super.key});
  @override
  State<CropPage> createState() => _CropState();
}

class _CropState extends State<CropPage> {
  late Uint8List data = widget.data;
  final ctl = CropController();
  int ver = 0;
  bool busy = false;

  Future<void> rotate() async {
    setState(() => busy = true);
    try {
      final img = await decodeImageFromList(data);
      final rec = ui.PictureRecorder();
      final cv = ui.Canvas(rec);
      cv.translate(img.height.toDouble(), 0);
      cv.rotate(math.pi / 2);
      cv.drawImage(img, ui.Offset.zero, ui.Paint());
      final out = await rec.endRecording().toImage(img.height, img.width);
      final bd = await out.toByteData(format: ui.ImageByteFormat.png);
      if (bd != null) data = bd.buffer.asUint8List();
      ver++;
    } catch (_) {}
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: const Text('Crop'), actions: [
          IconButton(icon: const Icon(Icons.rotate_right), onPressed: busy ? null : rotate),
          IconButton(icon: const Icon(Icons.check), onPressed: () => ctl.crop()),
        ]),
        body: busy
            ? const Center(child: CircularProgressIndicator())
            : Crop(
                key: ValueKey(ver),
                image: data,
                controller: ctl,
                onCropped: (r) {
                  if (r is CropSuccess) Navigator.pop(c, r.croppedImage);
                }),
      );
}

class Thumb extends StatefulWidget {
  final 
