part of 'main.dart';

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
    Navigator.push(context, MaterialPageRoute(builder: (_) => LevelPage(const [], pick: ps)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: [const HomeTab(), const LevelPage([]), const DocsTab()][i],
        bottomNavigationBar: NavigationBar(
            selectedIndex: i,
            onDestinationSelected: (v) => setState(() => i = v),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.folder_outlined), selectedIcon: Icon(Icons.folder), label: 'Files'),
              NavigationDestination(icon: Icon(Icons.badge_outlined), selectedIcon: Icon(Icons.badge), label: 'Documents'),
            ]),
      );
}

Widget gear(BuildContext c) => IconButton(
    icon: const Icon(Icons.settings_outlined),
    onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => const SettingsPage())));

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});
  @override
  State<HomeTab> createState() => _HomeState();
}

class _HomeState extends State<HomeTab> {
  List<File> recent = [];
  int total = 0;
  @override
  void initState() {
    super.initState();
    scan();
  }

  void scan() {
    try {
      final d = Directory(Store.root);
      if (!d.existsSync()) {
        recent = [];
        total = 0;
        return;
      }
      final l = d.listSync(recursive: true).whereType<File>().where((f) => !p.basename(f.path).startsWith('.')).toList();
      l.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      total = l.length;
      recent = l.take(20).toList();
    } catch (_) {
      recent = [];
      total = 0;
    }
  }

  @override
  Widget build(BuildContext c) {
    final cs = Theme.of(c).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Study Files', style: TextStyle(fontWeight: FontWeight.w700)), actions: [gear(c)]),
      body: RefreshIndicator(
        onRefresh: () async => setState(scan),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: LinearGradient(colors: [cs.primary, Color.lerp(cs.primary, Colors.black, .4)!], begin: Alignment.topLeft, end: Alignment.bottomRight)),
              child: Row(children: [
                Icon(Icons.auto_stories, size: 46, color: cs.onPrimary),
                const SizedBox(width: 16),
                Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$total files organised', style: TextStyle(color: cs.onPrimary, fontSize: 21, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('Share any file to this app to save it by class, subject and lesson.', style: TextStyle(color: cs.onPrimary.withAlpha(220))),
                ])),
              ])),
          const SizedBox(height: 22),
          const Text('Recent files', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            Padding(padding: const EdgeInsets.only(top: 40), child: emptyState(Icons.inbox_outlined, 'Nothing here yet.\nAdd files in Files, or share them to this app.'))
          else
            for (final f in recent)
              Card(
                  elevation: 0,
                  color: cs.surfaceContainerLow,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  child: ListTile(
                      leading: CircleAvatar(backgroundColor: cs.primaryContainer, child: Icon(Thumb.ico(p.extension(f.path).toLowerCase()), color: cs.onPrimaryContainer)),
                      title: Text(p.basename(f.path), maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(p.relative(f.parent.path, from: Store.root)),
                      onTap: () => OpenFilex.open(f.path))),
        ]),
      ),
    );
  }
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

  void flag(String k, dynamic v) {
    Store.d[k] = v;
    Store.save();
    setState(() {});
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w700))),
        body: ListView(children: [
          SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined),
              title: const Text('Dark theme'),
              value: Store.d['dark'],
              onChanged: (v) {
                Store.theme.value = v;
                flag('dark', v);
              }),
          SwitchListTile(
              secondary: const Icon(Icons.grid_view),
              title: const Text('Subjects & lessons as boxes'),
              subtitle: const Text('Off = simple lines. Classes are always boxes.'),
              value: Store.d['grid'] == true,
              onChanged: (v) => flag('grid', v)),
          SwitchListTile(
              secondary: const Icon(Icons.vertical_align_bottom),
              title: const Text('Start lists from the bottom'),
              subtitle: const Text('Short lists sit at the bottom. Long lists scroll normally from the top.'),
              value: Store.d['bottom'] != false,
              onChanged: (v) => flag('bottom', v)),
          SwitchListTile(
              secondary: const Icon(Icons.image_outlined),
              title: const Text('Show thumbnails'),
              subtitle: const Text('Images, PDF first page, video first frame'),
              value: Store.d['thumbs'],
              onChanged: (v) => flag('thumbs', v)),
          ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: const Text('Theme colour'),
              subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(spacing: 12, children: [
                    for (var k = 0; k < Store.seeds.length; k++)
                      GestureDetector(
                          onTap: () {
                            Store.seed.value = k;
                            flag('seed', k);
                          },
                          child: CircleAvatar(
                              backgroundColor: Store.seeds[k],
                              radius: 16,
                              child: Store.d['seed'] == k ? const Icon(Icons.check, color: Colors.white, size: 16) : null))
                  ]))),
          ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: const Text('Storage folder (tap to choose)'),
              subtitle: Text(Store.root),
              trailing: IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => ask(c, 'Storage folder', put, Store.root)),
              onTap: () async {
                if (!await Store.ensureStorage()) return;
                final r = await FilePicker.platform.getDirectoryPath();
                if (r != null) put(p.join(r, 'StudyFilesOrganizer'));
              }),
        ]),
      );
}
