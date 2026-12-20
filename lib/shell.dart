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

