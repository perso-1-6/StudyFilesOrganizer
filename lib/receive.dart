part of 'main.dart';

class ReceivePage extends StatefulWidget {
  final List<String> paths;
  const ReceivePage(this.paths, {super.key});
  @override
  State<ReceivePage> createState() => _ReceiveState();
}

class _ReceiveState extends State<ReceivePage> {
  bool docs = false;
  String? cls, sub, les, cat;
  Map<String, dynamic> get cl => Store.d['classes'];
  List<String> get subs => cls == null ? [] : (cl[cls] as Map<String, dynamic>).keys.toList();
  List<String> get lessons => (cls == null || sub == null) ? [] : List<String>.from((cl[cls] as Map<String, dynamic>)[sub] ?? <dynamic>[]);

  Widget dd(String label, String? v, List<String> items, ValueChanged<String?> f) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: DropdownButton<String>(
          isExpanded: true,
          hint: Text(label),
          value: v,
          items: [for (final i in items) DropdownMenuItem(value: i, child: Text(i))],
          onChanged: f));

  Future<void> save() async {
    final m = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      if (!await Store.ensureStorage()) {
        m.showSnackBar(const SnackBar(content: Text('Storage permission is needed')));
        return;
      }
      final dir = Directory(p.joinAll([Store.root, ...(docs ? ['Documents', cat!] : [cls!, sub!, les!])]));
      await dir.create(recursive: true);
      for (final s in widget.paths) {
        await File(s).copy(uniqIn(dir.path, p.basename(s)));
      }
      nav.pop();
      m.showSnackBar(SnackBar(content: Text('Saved to ${p.relative(dir.path, from: Store.root)}')));
    } catch (e) {
      m.showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext c) {
    final ok = docs ? cat != null : les != null;
    return Scaffold(
      appBar: AppBar(title: Text('Save ${widget.paths.length} file(s)')),
      body: ListView(children: [
        for (final s in widget.paths)
          ListTile(
              dense: true,
              leading: Icon(Thumb.ico(p.extension(s).toLowerCase())),
              title: Text(p.basename(s), maxLines: 1, overflow: TextOverflow.ellipsis)),
        const Divider(),
        SwitchListTile(title: const Text('Important document'), value: docs, onChanged: (v) => setState(() => docs = v)),
        if (docs)
          dd('Category', cat, List<String>.from(Store.d['cats']), (v) => setState(() => cat = v))
        else ...[
          dd('Class', cls, cl.keys.toList(), (v) => setState(() {
                cls = v;
                sub = null;
                les = null;
              })),
          dd('Subject', sub, subs, (v) => setState(() {
                sub = v;
                les = null;
              })),
          dd('Lesson', les, lessons, (v) => setState(() => les = v)),
        ],
        Padding(padding: const EdgeInsets.all(16), child: ElevatedButton(onPressed: ok ? save : null, child: const Text('Save here'))),
      ]),
    );
  }
}
