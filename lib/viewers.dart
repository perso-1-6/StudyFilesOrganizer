part of 'main.dart';

String extOf(File f) => p.extension(f.path).toLowerCase();

List<Widget> viewerActions(File f) => [
      const HelpButton('viewer'),
      IconButton(icon: const Icon(Icons.share), onPressed: () => SharePlus.instance.share(ShareParams(files: [XFile(f.path)]))),
      IconButton(icon: const Icon(Icons.open_in_new), tooltip: 'Open with another app', onPressed: () => OpenFilex.open(f.path)),
    ];

Widget viewerError(File f, String m) => Center(
    child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline, size: 56, color: Colors.grey),
          const SizedBox(height: 12),
          Text(m, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton.icon(onPressed: () => OpenFilex.open(f.path), icon: const Icon(Icons.open_in_new), label: const Text('Open with another app')),
        ])));

Widget? viewerFor(File f, List<File>? sib) {
  final e = extOf(f);
  if (kImg.contains(e)) {
    final l = (sib ?? [f]).where((x) => kImg.contains(extOf(x))).toList();
    final i = l.indexWhere((x) => x.path == f.path);
    return i < 0 ? PhotoViewer([f], 0) : PhotoViewer(l, i);
  }
  if (kVid.contains(e)) return VideoPage(f);
  if (e == '.pdf') return PdfPage(f);
  if (e == '.xlsx' || e == '.xlsm') return SheetPage(f);
  if (e == '.docx') return DocPage(f);
  if (kTxt.contains(e)) return TextPage(f);
  return null;
}

void openFile(BuildContext c, File f, {List<File>? siblings}) {
  final page = viewerFor(f, siblings);
  if (page == null) {
    OpenFilex.open(f.path);
    return;
  }
  Navigator.push(c, fadeRoute(page));
}

PreferredSizeWidget bar(File f, {bool dark = false}) => AppBar(
    backgroundColor: dark ? Colors.black : null,
    foregroundColor: dark ? Colors.white : null,
    title: Text(p.basename(f.path), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16)),
    actions: viewerActions(f));

// ---------------- photos ----------------
class PhotoViewer extends StatefulWidget {
  final List<File> files;
  final int index;
  const PhotoViewer(this.files, this.index, {super.key});
  @override
  State<PhotoViewer> createState() => _PhotoState();
}

class _PhotoState extends State<PhotoViewer> {
  late final PageController pc = PageController(initialPage: widget.index);
  late int cur = widget.index;
  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        backgroundColor: Colors.black,
        appBar: bar(widget.files[cur], dark: true),
        body: PhotoViewGallery.builder(
            itemCount: widget.files.length,
            pageController: pc,
            onPageChanged: (i) => setState(() => cur = i),
            backgroundDecoration: const BoxDecoration(color: Colors.black),
            scrollPhysics: const BouncingScrollPhysics(),
            builder: (_, i) => PhotoViewGalleryPageOptions(
                imageProvider: FileImage(widget.files[i]),
                minScale: PhotoViewComputedScale.contained,
                maxScale: PhotoViewComputedScale.covered * 8)),
      );
}

// ---------------- video ----------------
class VideoPage extends StatefulWidget {
  final File f;
  const VideoPage(this.f, {super.key});
  @override
  State<VideoPage> createState() => _VideoState();
}

class _VideoState extends State<VideoPage> {
  late final VideoPlayerController vc = VideoPlayerController.file(widget.f);
  bool ready = false, showBar = true;
  String? err;

  @override
  void initState() {
    super.initState();
    vc.addListener(() {
      if (mounted) setState(() {});
    });
    vc.initialize().then((_) {
      vc.play();
      if (mounted) setState(() => ready = true);
    }).catchError((e) {
      if (mounted) setState(() => err = '$e');
    });
  }

  @override
  void dispose() {
    vc.dispose();
    super.dispose();
  }

  String fmt(Duration d) => '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext c) {
    final v = vc.value;
    final e = err ?? (v.hasError ? (v.errorDescription ?? 'error') : null);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: bar(widget.f, dark: true),
      body: e != null
          ? viewerError(widget.f, 'This video format cannot be played inside the app.')
          : !ready
              ? const Center(child: CircularProgressIndicator())
              : GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => showBar = !showBar),
                  child: Stack(children: [
                    Center(child: AspectRatio(aspectRatio: v.aspectRatio == 0 ? 16 / 9 : v.aspectRatio, child: VideoPlayer(vc))),
                    Center(
                        child: IgnorePointer(
                            ignoring: v.isPlaying,
                            child: AnimatedScale(
                                scale: v.isPlaying ? 0 : 1,
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOutBack,
                                child: GestureDetector(
                                    onTap: () => vc.play(),
                                    child: Container(
                                        padding: const EdgeInsets.all(14),
                                        decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                        child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 54)))))),
                    Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: IgnorePointer(
                            ignoring: !showBar,
                            child: AnimatedOpacity(
                                opacity: showBar ? 1 : 0,
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOut,
                                child: Container(
                                    color: Colors.black54,
                                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                                      VideoProgressIndicator(vc, allowScrubbing: true, padding: const EdgeInsets.symmetric(vertical: 8)),
                                      Row(children: [
                                        Text(fmt(v.position), style: const TextStyle(color: Colors.white)),
                                        const Spacer(),
                                        IconButton(color: Colors.white, iconSize: 32, icon: const Icon(Icons.replay_10), onPressed: () => vc.seekTo(v.position - const Duration(seconds: 10))),
                                        IconButton(
                                            color: Colors.white,
                                            iconSize: 48,
                                            icon: AnimatedSwitcher(
                                                duration: const Duration(milliseconds: 180),
                                                transitionBuilder: (w, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: w)),
                                                child: Icon(v.isPlaying ? Icons.pause_circle : Icons.play_circle, key: ValueKey(v.isPlaying))),
                                            onPressed: () => v.isPlaying ? vc.pause() : vc.play()),
                                        IconButton(color: Colors.white, iconSize: 32, icon: const Icon(Icons.forward_10), onPressed: () => vc.seekTo(v.position + const Duration(seconds: 10))),
                                        const Spacer(),
                                        Text(fmt(v.duration), style: const TextStyle(color: Colors.white)),
                                      ]),
                                    ]))))),
                  ])),
    );
  }
}

// ---------------- pdf ----------------
class PdfPage extends StatefulWidget {
  final File f;
  const PdfPage(this.f, {super.key});
  @override
  State<PdfPage> createState() => _PdfState();
}

class _PdfState extends State<PdfPage> {
  late final pdfx.PdfControllerPinch pc = pdfx.PdfControllerPinch(document: pdfx.PdfDocument.openFile(widget.f.path));
  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(appBar: bar(widget.f), body: pdfx.PdfViewPinch(controller: pc));
}

// ---------------- text ----------------
class TextPage extends StatelessWidget {
  final File f;
  const TextPage(this.f, {super.key});
  @override
  Widget build(BuildContext c) {
    String text;
    try {
      final b = f.readAsBytesSync();
      text = utf8.decode(b.length > 500000 ? b.sublist(0, 500000) : b, allowMalformed: true);
    } catch (_) {
      text = 'Cannot read this file.';
    }
    return Scaffold(
        appBar: bar(f),
        body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: SelectableText(text, style: const TextStyle(fontFamily: 'monospace', fontSize: 14))));
  }
}

// ---------------- excel (.xlsx) ----------------
String colName(int i) {
  var s = '';
  var n = i + 1;
  while (n > 0) {
    s = String.fromCharCode(65 + (n - 1) % 26) + s;
    n = (n - 1) ~/ 26;
  }
  return s;
}

List<List<String>> parseSheet(String x, List<String> shared) {
  final rows = <List<String>>[];
  for (final r in xml.XmlDocument.parse(x).findAllElements('row')) {
    final cells = <String>[];
    for (final c in r.findElements('c')) {
      final ref = c.getAttribute('r') ?? '';
      var col = 0;
      for (final ch in ref.codeUnits) {
        if (ch >= 65 && ch <= 90) {
          col = col * 26 + (ch - 64);
        } else {
          break;
        }
      }
      final idx = col == 0 ? cells.length : col - 1;
      if (idx > 60) continue;
      while (cells.length < idx) {
        cells.add('');
      }
      final t = c.getAttribute('t');
      final v = c.getElement('v')?.innerText ?? '';
      String val;
      if (t == 's') {
        final k = int.tryParse(v);
        val = (k != null && k < shared.length) ? shared[k] : '';
      } else if (t == 'inlineStr') {
        val = c.findAllElements('t').map((e) => e.innerText).join();
      } else {
        val = v;
      }
      if (cells.length == idx) {
        cells.add(val);
      } else {
        cells[idx] = val;
      }
    }
    rows.add(cells);
    if (rows.length >= 3000) break;
  }
  return rows;
}

class SheetPage extends StatefulWidget {
  final File f;
  const SheetPage(this.f, {super.key});
  @override
  State<SheetPage> createState() => _SheetState();
}

class _SheetState extends State<SheetPage> {
  final sheets = <String, List<List<String>>>{};
  String? cur, err;
  bool loaded = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final z = ar.ZipDecoder().decodeBytes(await widget.f.readAsBytes());
      ar.ArchiveFile? find(String n) {
        for (final a in z) {
          if (a.name == n) return a;
        }
        return null;
      }

      String txt(ar.ArchiveFile a) => utf8.decode(a.content as List<int>, allowMalformed: true);
      final shared = <String>[];
      final ss = find('xl/sharedStrings.xml');
      if (ss != null) {
        for (final si in xml.XmlDocument.parse(txt(ss)).findAllElements('si')) {
          shared.add(si.findAllElements('t').map((e) => e.innerText).join());
        }
      }
      final wb = xml.XmlDocument.parse(txt(find('xl/workbook.xml')!));
      final rels = xml.XmlDocument.parse(txt(find('xl/_rels/workbook.xml.rels')!));
      final target = <String, String>{for (final r in rels.findAllElements('Relationship')) r.getAttribute('Id') ?? '': r.getAttribute('Target') ?? ''};
      for (final s in wb.findAllElements('sheet')) {
        final name = s.getAttribute('name') ?? 'Sheet';
        final rid = s.attributes.firstWhere((a) => a.name.local == 'id').value;
        var path = target[rid] ?? '';
        path = path.startsWith('/') ? path.substring(1) : 'xl/$path';
        final sf = find(path);
        if (sf == null) continue;
        sheets[name] = parseSheet(txt(sf), shared);
      }
      cur = sheets.keys.isEmpty ? null : sheets.keys.first;
      loaded = true;
    } catch (e) {
      err = '$e';
    }
    if (mounted) setState(() {});
  }

  Widget cell(String t, double w, {bool head = false}) => Container(
      width: w,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(color: head ? Theme.of(context).colorScheme.surfaceContainerHighest : null, border: Border.all(color: Colors.grey.shade300, width: .5)),
      child: Text(t, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: head ? FontWeight.w600 : null)));

  @override
  Widget build(BuildContext c) {
    final names = sheets.keys.toList();
    final rows = cur == null ? <List<String>>[] : sheets[cur]!;
    final nc = rows.fold<int>(0, (m, r) => math.max(m, r.length));
    return Scaffold(
      appBar: bar(widget.f),
      body: err != null
          ? viewerError(widget.f, 'This spreadsheet cannot be shown inside the app.')
          : !loaded
              ? const Center(child: CircularProgressIndicator())
              : Column(children: [
                  if (names.length > 1)
                    SizedBox(
                        height: 52,
                        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(8), children: [
                          for (final n in names)
                            Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(n), selected: n == cur, onSelected: (_) => setState(() => cur = n)))
                        ])),
                  Expanded(
                      child: rows.isEmpty
                          ? emptyState(Icons.grid_on, 'This sheet is empty')
                          : SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: SizedBox(
                                  width: 44.0 + nc * 130,
                                  child: ListView.builder(
                                      itemCount: rows.length + 1,
                                      itemBuilder: (_, i) {
                                        if (i == 0) {
                                          return Row(children: [cell('', 44, head: true), for (var j = 0; j < nc; j++) cell(colName(j), 130, head: true)]);
                                        }
                                        final r = rows[i - 1];
                                        return Row(children: [cell('$i', 44, head: true), for (var j = 0; j < nc; j++) cell(j < r.length ? r[j] : '', 130)]);
                                      })))),
                ]),
    );
  }
}

// ---------------- word (.docx) ----------------
class DocPage extends StatefulWidget {
  final File f;
  const DocPage(this.f, {super.key});
  @override
  State<DocPage> createState() => _DocState();
}

class _DocState extends State<DocPage> {
  final paras = <MapEntry<String, bool>>[];
  bool loaded = false;
  String? err;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final z = ar.ZipDecoder().decodeBytes(await widget.f.readAsBytes());
      ar.ArchiveFile? a;
      for (final x in z) {
        if (x.name == 'word/document.xml') a = x;
      }
      if (a == null) throw 'not a Word file';
      final doc = xml.XmlDocument.parse(utf8.decode(a.content as List<int>, allowMalformed: true));
      for (final para in doc.findAllElements('w:p')) {
        final sb = StringBuffer();
        for (final n in para.descendants) {
          if (n is xml.XmlElement) {
            final nm = n.name.qualified;
            if (nm == 'w:t') {
              sb.write(n.innerText);
            } else if (nm == 'w:tab') {
              sb.write('    ');
            } else if (nm == 'w:br') {
              sb.write('\n');
            }
          }
        }
        final st = para.findAllElements('w:pStyle').map((e) => e.getAttribute('w:val') ?? '').join().toLowerCase();
        paras.add(MapEntry(sb.toString(), st.startsWith('heading') || st == 'title'));
      }
      loaded = true;
    } catch (e) {
      err = '$e';
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: bar(widget.f),
        body: err != null
            ? viewerError(widget.f, 'This document cannot be shown inside the app.')
            : !loaded
                ? const Center(child: CircularProgressIndicator())
                : ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 40), children: [
                    for (final e in paras)
                      e.key.trim().isEmpty
                          ? const SizedBox(height: 10)
                          : Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: SelectableText(e.key, style: TextStyle(fontSize: e.value ? 20 : 16, height: 1.45, fontWeight: e.value ? FontWeight.w700 : null))),
                  ]),
      );
}
