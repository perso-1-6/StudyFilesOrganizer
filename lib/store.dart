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

