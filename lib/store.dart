part of 'main.dart';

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
    fresh = !await _f.exists();
    if (!fresh) d = jsonDecode(await _f.readAsString());
    fill();
  }

  static void fill() {
    d.putIfAbsent('root', () => '/storage/emulated/0/Download/StudyFilesOrganizer');
    d.putIfAbsent('thumbs', () => true);
    d.putIfAbsent('dark', () => false);
    d.putIfAbsent('seed', () => 0);
    d.putIfAbsent('order', () => {});
    d.putIfAbsent('cats', () => ['Certificates']);
    d.putIfAbsent('classes', () => {
          for (final c in ['P1', 'P2', 'E1', 'E2', 'E3', 'E4'])
            c: {for (final s in ['Maths', 'Physics', 'Chem']) s: ['1', '2', '3']}
        });
    d = jsonDecode(jsonEncode(d));
    if (d['mig2'] != true) {
      d['thumbs'] = true;
      d['mig2'] = true;
    }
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


  static const defRoot = '/storage/emulated/0/Download/StudyFilesOrganizer';
  static bool fresh = false;

  /// Saves settings inside the app and a hidden backup next to your files, so a reinstall can restore them.
  static Future<void> save() async {
    await _f.writeAsString(jsonEncode(d));
    for (final r in {root, defRoot}) {
      try {
        await Directory(r).create(recursive: true);
        await File(p.join(r, '.settings-backup.json')).writeAsString(jsonEncode(d));
      } catch (_) {}
    }
  }

  /// First start after a (re)install: bring back classes, subjects, lessons and settings from the backup.
  static Future<void> restoreIfFresh() async {
    if (!fresh) return;
    fresh = false;
    try {
      final f = File(p.join(defRoot, '.settings-backup.json'));
      if (await f.exists()) {
        final m = jsonDecode(await f.readAsString());
        if (m is Map<String, dynamic>) {
          d = m;
          fill();
          await _f.writeAsString(jsonEncode(d));
        }
      }
    } catch (_) {}
  }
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


String sz(File f) {
  try {
    final b = f.lengthSync();
    if (b < 1024) return '$b B';
    if (b < 1048576) return '${(b / 1024).toStringAsFixed(0)} KB';
    return '${(b / 1048576).toStringAsFixed(1)} MB';
  } catch (_) {
    return '';
  }
}

Widget emptyState(IconData i, String t) => Center(
    child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        builder: (_, v, w) => Opacity(opacity: v, child: Transform.scale(scale: .9 + .1 * v, child: w)),
        child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(i, size: 72, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              Text(t, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600, fontSize: 15)),
            ]))));

/// Short lists sit at the bottom (near your thumb). Once the list fills the screen it
/// behaves normally: first item at the top, new items added below, scroll down to see them.
Widget flow(List<Widget> items, {int cols = 1, double ratio = 1}) {
  final up = Store.d['bottom'] != false;
  final List<Widget> kids = [for (var i = 0; i < items.length; i++) Appear(key: items[i].key, index: i, child: items[i])];
  final Widget list = cols == 1
      ? ListView(shrinkWrap: up, padding: const EdgeInsets.only(top: 8, bottom: 96), children: kids)
      : GridView.count(
          shrinkWrap: up,
          crossAxisCount: cols,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: ratio,
          children: kids);
  return up ? Align(alignment: Alignment.bottomCenter, child: list) : list;
}

/// Soft fade + rise for the first few items of a list.
class Appear extends StatelessWidget {
  final int index;
  final Widget child;
  const Appear({required this.index, required this.child, super.key});
  @override
  Widget build(BuildContext c) {
    if (index > 10) return child;
    final d = 40 * index;
    final total = 300 + d;
    return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: total),
        curve: Interval(d / total, 1, curve: Curves.easeOutCubic),
        builder: (_, v, w) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 16 * (1 - v)), child: w)),
        child: child);
  }
}

/// Subtle press feedback: the item shrinks slightly while touched.
class Press extends StatefulWidget {
  final Widget child;
  const Press({required this.child, super.key});
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool down = false;
  @override
  Widget build(BuildContext c) => Listener(
      onPointerDown: (_) => setState(() => down = true),
      onPointerUp: (_) => setState(() => down = false),
      onPointerCancel: (_) => setState(() => down = false),
      child: AnimatedScale(scale: down ? .97 : 1, duration: const Duration(milliseconds: 120), curve: Curves.easeOut, child: widget.child));
}

/// Fade + gentle scale, used for opening files, the cropper and the splash hand-off.
Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, a, __, child) {
      final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      return FadeTransition(opacity: c, child: ScaleTransition(scale: Tween(begin: .96, end: 1.0).animate(c), child: child));
    });

/// iOS-style bouncing scroll everywhere, without the Android glow.
class SmoothScroll extends MaterialScrollBehavior {
  const SmoothScroll();
  @override
  ScrollPhysics getScrollPhysics(BuildContext c) => const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  @override
  Widget buildOverscrollIndicator(BuildContext c, Widget child, ScrollableDetails d) => child;
}

class Box extends StatelessWidget {
  final IconData icon;
  final String title, sub;
  final Color color;
  final bool boxed;
  final Widget? menu;
  final int? badge;
  final VoidCallback onTap;
  const Box({super.key, required this.icon, required this.title, required this.sub, required this.color, required this.boxed, required this.onTap, this.menu, this.badge});

  @override
  Widget build(BuildContext c) {
    final cs = Theme.of(c).colorScheme;
    final bg = Color.alphaBlend(color.withAlpha(30), cs.surfaceContainerLow);
    final av0 = CircleAvatar(radius: 24, backgroundColor: color.withAlpha(55), child: Icon(icon, color: color, size: 26));
    final Widget av = badge == null ? av0 : Badge(label: Text('$badge'), alignment: Alignment.topLeft, child: av0);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(22));
    if (!boxed) {
      return Press(
          child: Card(
              elevation: 0,
              color: bg,
              shape: shape,
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                  leading: av,
                  title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17)),
                  subtitle: Text(sub),
                  trailing: menu,
                  onTap: onTap)));
    }
    return Press(
        child: Card(
            elevation: 0,
            color: bg,
            shape: shape,
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
                onTap: onTap,
                child: Stack(children: [
                  Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        av,
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                          Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                        ]),
                      ])),
                  if (menu != null) Positioned(right: 0, top: 0, child: menu!),
                ]))));
  }
}

const kImg = ['.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp', '.wbmp', '.heic', '.heif', '.ico'];
const kVid = ['.mp4', '.mkv', '.mov', '.webm', '.avi', '.3gp', '.m4v', '.flv', '.wmv', '.ts', '.mpg', '.mpeg'];
const kDoc = ['.doc', '.docx', '.xls', '.xlsx', '.xlsm', '.ppt', '.pptx', '.txt', '.csv', '.rtf', '.odt', '.ods', '.md'];
const kTxt = ['.txt', '.csv', '.md', '.json', '.log', '.xml', '.html', '.ini'];

void toast(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

String dupMsg(List<String> d) => d.length == 1
    ? 'A file named "${d.first}" already exists here. Rename it and try again.'
    : '${d.length} files were skipped because those names already exist: ${d.join(', ')}';

/// Copies (or moves) files into [dir]. Files whose name already exists are skipped and returned.
Future<List<String>> copyAll(List<String> srcs, Directory dir, {bool move = false}) async {
  await dir.create(recursive: true);
  final dups = <String>[];
  for (final s in srcs) {
    final t = p.join(dir.path, p.basename(s));
    if (File(t).existsSync()) {
      dups.add(p.basename(s));
      continue;
    }
    await File(s).copy(t);
    if (move) {
      await File(s).delete();
      Store.prune(File(s).parent);
    }
  }
  return dups;
}
