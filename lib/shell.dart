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
  List<File> all = [];
  String cat = 'All';
  String q = '';
  static const cats = <String, List<String>>{'All': [], 'Photos': kImg, 'Videos': kVid, 'PDFs': ['.pdf'], 'Documents': kDoc};
  static const icons = <String, IconData>{
    'All': Icons.apps,
    'Photos': Icons.image,
    'Videos': Icons.videocam,
    'PDFs': Icons.picture_as_pdf,
    'Documents': Icons.description
  };

  @override
  void initState() {
    super.initState();
    scan();
  }

  void scan() {
    try {
      final d = Directory(Store.root);
      if (!d.existsSync()) {
        all = [];
        return;
      }
      final l = d.listSync(recursive: true).whereType<File>().where((f) => !p.basename(f.path).startsWith('.')).toList();
      l.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      all = l;
    } catch (_) {
      all = [];
    }
  }

  List<File> get shown {
    final ex = cats[cat] ?? const <String>[];
    final ql = q.trim().toLowerCase();
    return all.where((f) {
      final n = p.basename(f.path).toLowerCase();
      if (ql.isNotEmpty && !n.contains(ql)) return false;
      return ex.isEmpty || ex.contains(p.extension(n));
    }).take(300).toList();
  }

  @override
  Widget build(BuildContext c) {
    final cs = Theme.of(c).colorScheme;
    final list = shown;
    final thumbs = Store.d['thumbs'] == true;
    return Scaffold(
      appBar: AppBar(title: const Text('Study Files', style: TextStyle(fontWeight: FontWeight.w700)), actions: [gear(c)]),
      body: RefreshIndicator(
        onRefresh: () async => setState(scan),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          TextField(
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(
                  hintText: 'Search files',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: cs.surfaceContainerHigh,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none))),
          const SizedBox(height: 12),
          SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final k in cats.keys)
                  Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                          avatar: Icon(icons[k], size: 18),
                          label: Text(k),
                          selected: cat == k,
                          onSelected: (_) => setState(() => cat = k)))
              ])),
          const SizedBox(height: 12),
          Card(
              elevation: 0,
              color: cs.primaryContainer,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: ListTile(
                  leading: Icon(Icons.sd_storage, color: cs.onPrimaryContainer),
                  title: Text('Browse phone storage', style: TextStyle(fontWeight: FontWeight.w600, color: cs.onPrimaryContainer)),
                  subtitle: Text('All folders, search, copy, move, rename…', style: TextStyle(color: cs.onPrimaryContainer)),
                  trailing: Icon(Icons.chevron_right, color: cs.onPrimaryContainer),
                  onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => BrowsePage(Directory('/storage/emulated/0')))))),
          const SizedBox(height: 16),
          Text(cat == 'All' && q.isEmpty ? 'Recent files (${all.length})' : '${list.length} result${list.length == 1 ? '' : 's'}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (list.isEmpty)
            Padding(padding: const EdgeInsets.only(top: 40), child: emptyState(Icons.search_off, 'No files found.\nAdd files in Files, or share them to this app.'))
          else
            for (final f in list)
              Card(
                  elevation: 0,
                  color: cs.surfaceContainerLow,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  child: ListTile(
                      leading: SizedBox(
                          width: 46,
                          height: 46,
                          child: Container(
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(color: cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
                              child: Thumb(f, 42, thumbs, key: ValueKey(f.path)))),
                      title: Text(p.basename(f.path), maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text('${p.relative(f.parent.path, from: Store.root)}  •  ${sz(f)}', maxLines: 1, overflow: TextOverflow.ellipsis),
                      onTap: () => openFile(c, f, siblings: list))),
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
          SwitchListTile(
              secondary: const Icon(Icons.badge_outlined),
              title: const Text('Certificate thumbnails'),
              subtitle: const Text('Previews in the Documents tab'),
              value: Store.d['certThumbs'] != false,
              onChanged: (v) => flag('certThumbs', v)),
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

class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({this.size = 120, super.key});
  @override
  Widget build(BuildContext c) {
    final cs = Theme.of(c).colorScheme;
    return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * .26),
            gradient: LinearGradient(colors: [cs.primary, Color.lerp(cs.primary, Colors.black, .45)!], begin: Alignment.topLeft, end: Alignment.bottomRight),
            boxShadow: [BoxShadow(color: cs.primary.withAlpha(90), blurRadius: 24, offset: const Offset(0, 10))]),
        child: Icon(Icons.auto_stories, size: size * .55, color: cs.onPrimary));
  }
}

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashState();
}

class _SplashState extends State<SplashPage> with WidgetsBindingObserver {
  bool denied = false, busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    go(delay: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.resumed && denied) go();
  }

  Future<void> go({bool delay = false}) async {
    if (busy) return;
    busy = true;
    if (delay) await Future.delayed(const Duration(milliseconds: 1600));
    final ok = await Store.ensureStorage();
    busy = false;
    if (!mounted) return;
    if (ok) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const Shell()));
    } else {
      setState(() => denied = true);
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        body: Center(
            child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const AppLogo(),
                  const SizedBox(height: 24),
                  const Text('Study Files Organizer', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 28),
                  if (!denied)
                    const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3))
                  else ...[
                    const Text('Storage access is needed to organise your files.', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(onPressed: () => go(), child: const Text('Allow access')),
                    TextButton(onPressed: () => openAppSettings(), child: const Text('Open settings')),
                  ]
                ]))),
      );
}
