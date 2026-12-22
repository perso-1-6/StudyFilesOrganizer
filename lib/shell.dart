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
        body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (w, a) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .985, end: 1.0).animate(a), child: w)),
            child: KeyedSubtree(key: ValueKey(i), child: [const HomeTab(), const LevelPage([]), const DocsTab()][i])),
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
  Map<String, FileStat> st = {};
  String cat = 'All', q = '', size = 'any', when = 'any', sortBy = 'new';
  final qc = TextEditingController();
  static const xls = ['.xls', '.xlsx', '.xlsm', '.csv', '.ods'];
  static const docs = ['.doc', '.docx', '.txt', '.rtf', '.odt', '.ppt', '.pptx', '.md'];
  static const audio = ['.mp3', '.m4a', '.wav', '.aac', '.ogg', '.flac'];
  static const cats = <String, List<String>>{'All': [], 'Photos': kImg, 'Videos': kVid, 'PDFs': ['.pdf'], 'Excel': xls, 'Documents': docs, 'Audio': audio};
  static const icons = <String, IconData>{
    'All': Icons.apps,
    'Photos': Icons.image,
    'Videos': Icons.videocam,
    'PDFs': Icons.picture_as_pdf,
    'Excel': Icons.grid_on,
    'Documents': Icons.description,
    'Audio': Icons.audiotrack
  };

  @override
  void initState() {
    super.initState();
    scan();
  }

  @override
  void dispose() {
    qc.dispose();
    super.dispose();
  }

  void scan() {
    try {
      final d = Directory(Store.root);
      if (!d.existsSync()) {
        all = [];
        st = {};
        return;
      }
      final l = d.listSync(recursive: true).whereType<File>().where((f) => !p.basename(f.path).startsWith('.')).toList();
      final m = {for (final f in l) f.path: f.statSync()};
      l.sort((a, b) => m[b.path]!.modified.compareTo(m[a.path]!.modified));
      all = l;
      st = m;
    } catch (_) {
      all = [];
      st = {};
    }
  }

  int get nf => (size != 'any' ? 1 : 0) + (when != 'any' ? 1 : 0) + (sortBy != 'new' ? 1 : 0);

  List<File> get shown {
    final ex = cats[cat] ?? const <String>[];
    final ql = q.trim().toLowerCase();
    final now = DateTime.now();
    final l = all.where((f) {
      final rel = p.relative(f.path, from: Store.root).toLowerCase();
      if (ql.isNotEmpty && !rel.contains(ql)) return false;
      if (ex.isNotEmpty && !ex.contains(p.extension(rel))) return false;
      final s = st[f.path];
      if (s == null) return true;
      if (size == 's' && s.size >= 1048576) return false;
      if (size == 'm' && (s.size < 1048576 || s.size > 10485760)) return false;
      if (size == 'l' && s.size <= 10485760) return false;
      if (when != 'any') {
        final days = when == 'd1' ? 1 : (when == 'd7' ? 7 : 30);
        if (now.difference(s.modified).inHours > days * 24) return false;
      }
      return true;
    }).toList();
    switch (sortBy) {
      case 'old':
        l.sort((a, b) => st[a.path]!.modified.compareTo(st[b.path]!.modified));
      case 'az':
        l.sort((a, b) => p.basename(a.path).toLowerCase().compareTo(p.basename(b.path).toLowerCase()));
      case 'big':
        l.sort((a, b) => st[b.path]!.size.compareTo(st[a.path]!.size));
      default:
        break;
    }
    return l.take(300).toList();
  }

  void resetAll() {
    qc.clear();
    setState(() {
      q = '';
      cat = 'All';
      size = 'any';
      when = 'any';
      sortBy = 'new';
    });
  }

  void filterSheet() {
    showModalBottomSheet(
        context: context,
        builder: (_) => StatefulBuilder(builder: (ctx, set) {
              Widget group(String title, Map<String, String> opts, String cur, void Function(String) on) => Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 4, children: [
                      for (final e in opts.entries)
                        ChoiceChip(
                            label: Text(e.value),
                            selected: cur == e.key,
                            onSelected: (_) {
                              on(e.key);
                              set(() {});
                              setState(() {});
                            })
                    ]),
                  ]));
              return SafeArea(
                  child: ListView(shrinkWrap: true, children: [
                group('Size', {'any': 'Any', 's': 'Under 1 MB', 'm': '1 – 10 MB', 'l': 'Over 10 MB'}, size, (v) => size = v),
                group('Modified', {'any': 'Any time', 'd1': 'Last 24 hours', 'd7': 'Last 7 days', 'd30': 'Last 30 days'}, when, (v) => when = v),
                group('Sort by', {'new': 'Newest', 'old': 'Oldest', 'az': 'Name A – Z', 'big': 'Largest'}, sortBy, (v) => sortBy = v),
                Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                            onPressed: () {
                              set(() {});
                              setState(() {
                                size = 'any';
                                when = 'any';
                                sortBy = 'new';
                              });
                            },
                            child: const Text('Reset filters')))),
              ]));
            }));
  }

  @override
  Widget build(BuildContext c) {
    final cs = Theme.of(c).colorScheme;
    final list = shown;
    final thumbs = Store.d['thumbs'] == true;
    final filtered = nf > 0 || q.isNotEmpty || cat != 'All';
    return Scaffold(
      appBar: AppBar(title: const Text('Study Files', style: TextStyle(fontWeight: FontWeight.w700)), actions: [const HelpButton('home'), gear(c)]),
      body: RefreshIndicator(
        onRefresh: () async => setState(scan),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          TextField(
              controller: qc,
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(
                  hintText: 'Search name, class, subject or lesson',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (q.isNotEmpty)
                      IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            qc.clear();
                            setState(() => q = '');
                          }),
                    IconButton(icon: Badge(isLabelVisible: nf > 0, label: Text('$nf'), child: const Icon(Icons.tune)), onPressed: filterSheet),
                  ]),
                  filled: true,
                  fillColor: cs.surfaceContainerHigh,
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none))),
          const SizedBox(height: 12),
          SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final k in cats.keys)
                  Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(avatar: Icon(icons[k], size: 18), label: Text(k), selected: cat == k, onSelected: (_) => setState(() => cat = k)))
              ])),
          const SizedBox(height: 12),
          Press(
              child: Card(
                  elevation: 0,
                  color: cs.primaryContainer,
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: ListTile(
                      leading: Icon(Icons.sd_storage, color: cs.onPrimaryContainer),
                      title: Text('Browse phone storage', style: TextStyle(fontWeight: FontWeight.w600, color: cs.onPrimaryContainer)),
                      subtitle: Text('All folders, search, copy, move, rename…', style: TextStyle(color: cs.onPrimaryContainer)),
                      trailing: Icon(Icons.chevron_right, color: cs.onPrimaryContainer),
                      onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => BrowsePage(Directory('/storage/emulated/0'))))))),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
                child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(filtered ? '${list.length} result${list.length == 1 ? '' : 's'}' : 'Recent files (${all.length})',
                        key: ValueKey('${list.length}|$filtered'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)))),
            if (filtered) TextButton(onPressed: resetAll, child: const Text('Clear')),
          ]),
          const SizedBox(height: 8),
          if (list.isEmpty)
            Padding(padding: const EdgeInsets.only(top: 40), child: emptyState(Icons.search_off, 'No files found.\nAdd files in Files, or share them to this app.'))
          else
            for (var i = 0; i < list.length; i++)
              Appear(
                  key: ValueKey(list[i].path),
                  index: i,
                  child: Press(
                      child: Card(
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
                                      child: Thumb(list[i], 42, thumbs, key: ValueKey(list[i].path)))),
                              title: Text(p.basename(list[i].path), maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text('${p.relative(list[i].parent.path, from: Store.root)}  •  ${sz(list[i])}', maxLines: 1, overflow: TextOverflow.ellipsis),
                              onTap: () => openFile(c, list[i], siblings: list))))),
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
          ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text('Help & guide'),
              subtitle: const Text('Short answers with pictures'),
              onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => const HelpPage()))),
          ListTile(
              leading: const Icon(Icons.system_update_alt),
              title: const Text('Updates & backup'),
              subtitle: const Text('How new versions install over the old one'),
              onTap: () => showHelp(c, 'update')),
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
              title: const InfoTitle('Subjects & lessons as boxes', 'boxes'),
              subtitle: const Text('Off = simple lines. Classes are always boxes.'),
              value: Store.d['grid'] == true,
              onChanged: (v) => flag('grid', v)),
          SwitchListTile(
              secondary: const Icon(Icons.vertical_align_bottom),
              title: const InfoTitle('Start lists from the bottom', 'bottom'),
              subtitle: const Text('Short lists sit at the bottom. Long lists scroll normally from the top.'),
              value: Store.d['bottom'] != false,
              onChanged: (v) => flag('bottom', v)),
          SwitchListTile(
              secondary: const Icon(Icons.image_outlined),
              title: const InfoTitle('Show thumbnails', 'thumbs'),
              subtitle: const Text('Images, PDF first page, video first frame'),
              value: Store.d['thumbs'],
              onChanged: (v) => flag('thumbs', v)),
          SwitchListTile(
              secondary: const Icon(Icons.badge_outlined),
              title: const InfoTitle('Certificate thumbnails', 'certthumbs'),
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
              title: const InfoTitle('Storage folder (tap to choose)', 'storage'),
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
    if (ok) await Store.restoreIfFresh();
    busy = false;
    if (!mounted) return;
    if (ok) {
      Navigator.pushReplacement(context, fadeRoute(const Shell()));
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
                  TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, w) => Opacity(opacity: v, child: Transform.scale(scale: .7 + .3 * v, child: w)),
                      child: const AppLogo()),
                  const SizedBox(height: 24),
                  TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 1200),
                      curve: const Interval(.45, 1, curve: Curves.easeOutCubic),
                      builder: (_, v, w) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 14 * (1 - v)), child: w)),
                      child: const Text('Study Files Organizer', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700))),
                  const SizedBox(height: 28),
                  AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      child: denied
                          ? Column(key: const ValueKey('denied'), children: [
                              const Text('Storage access is needed to organise your files.', textAlign: TextAlign.center),
                              const SizedBox(height: 16),
                              ElevatedButton(onPressed: () => go(), child: const Text('Allow access')),
                              TextButton(onPressed: () => openAppSettings(), child: const Text('Open settings')),
                            ])
                          : const SizedBox(key: ValueKey('loading'), width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3))),
                ]))),
      );
}
