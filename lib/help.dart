part of 'main.dart';

class HelpTopic {
  final String title;
  final List<String> lines;
  final String? example;
  final Widget Function()? diagram;
  HelpTopic(this.title, this.lines, {this.example, this.diagram});
}

// ---------- tiny picture helpers ----------
Widget tagD(String t, {Color? color, bool bold = true}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(color: (color ?? Colors.indigo).withAlpha(35), borderRadius: BorderRadius.circular(12)),
    child: Text(t, style: TextStyle(fontWeight: bold ? FontWeight.w600 : null, fontSize: 13)));

Widget flowD(List<String> steps) => Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, runSpacing: 8, children: [
      for (var i = 0; i < steps.length; i++) ...[if (i > 0) const Icon(Icons.arrow_forward, size: 16), tagD(steps[i])]
    ]);

Widget phoneD(String label, bool bottom) => Column(children: [
      Container(
          width: 74,
          height: 120,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(border: Border.all(width: 2, color: Colors.grey), borderRadius: BorderRadius.circular(14)),
          child: Column(mainAxisAlignment: bottom ? MainAxisAlignment.end : MainAxisAlignment.start, children: [
            for (var i = 0; i < 3; i++)
              Container(height: 14, margin: const EdgeInsets.only(top: 4), decoration: BoxDecoration(color: Colors.indigo.withAlpha(90), borderRadius: BorderRadius.circular(5)))
          ])),
      const SizedBox(height: 6),
      Text(label, style: const TextStyle(fontSize: 12)),
    ]);

Widget bottomD() => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      phoneD('Off', false),
      const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Icon(Icons.arrow_forward)),
      phoneD('On', true),
    ]);

Widget boxesD() => Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Column(children: [
        SizedBox(
            width: 84,
            child: Wrap(spacing: 6, runSpacing: 6, children: [
              for (final c in [Colors.indigo, Colors.teal, Colors.deepOrange, Colors.pink])
                Container(width: 36, height: 36, decoration: BoxDecoration(color: c.withAlpha(70), borderRadius: BorderRadius.circular(10)))
            ])),
        const SizedBox(height: 6),
        const Text('Boxes', style: TextStyle(fontSize: 12)),
      ]),
      Column(children: [
        for (final c in [Colors.indigo, Colors.teal, Colors.deepOrange])
          Container(width: 96, height: 16, margin: const EdgeInsets.only(bottom: 6), decoration: BoxDecoration(color: c.withAlpha(70), borderRadius: BorderRadius.circular(8))),
        const Text('Lines', style: TextStyle(fontSize: 12)),
      ]),
    ]);

Widget thumbD() => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Column(children: [
        Container(width: 64, height: 64, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.picture_as_pdf, size: 32)),
        const SizedBox(height: 6),
        const Text('Off: icon', style: TextStyle(fontSize: 12)),
      ]),
      const SizedBox(width: 24),
      Column(children: [
        Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.teal.shade200, Colors.indigo.shade200]), borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.image, size: 32, color: Colors.white)),
        const SizedBox(height: 6),
        const Text('On: picture', style: TextStyle(fontSize: 12)),
      ]),
    ]);

Widget sortD() => Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (final e in [('Notes', 2), ('Test', 1), ('Photo', 3)])
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Badge(
                  label: Text('${e.$2}'),
                  alignment: Alignment.topLeft,
                  child: Container(
                      width: 64,
                      height: 54,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: Colors.indigo.withAlpha(35), borderRadius: BorderRadius.circular(12)),
                      child: Text(e.$1, style: const TextStyle(fontSize: 12))))),
      ]),
      const SizedBox(height: 8),
      const Text('Numbers show the order you tapped', style: TextStyle(fontSize: 12)),
    ]);

Widget chipsD() => Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [
      tagD('All', color: Colors.green),
      for (final t in ['Photos', 'Videos', 'PDFs', 'Excel', 'Documents']) tagD(t, bold: false),
    ]);

class CropMockPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final img = Rect.fromLTWH(0, 0, s.width, s.height);
    c.drawRRect(RRect.fromRectAndRadius(img, const Radius.circular(10)), Paint()..color = Colors.blueGrey.shade200);
    final box = Rect.fromCenter(center: img.center, width: s.height * .62, height: s.height * .62);
    c.drawPath(Path()..fillType = PathFillType.evenOdd..addRect(img)..addRect(box), Paint()..color = Colors.black45);
    c.drawRect(box, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
    final w = Paint()..color = Colors.white;
    for (final o in [box.topLeft, box.topRight, box.bottomLeft, box.bottomRight]) {
      c.drawCircle(o, 6, w);
    }
    for (final r in [
      Rect.fromCenter(center: Offset(box.center.dx, box.top), width: 22, height: 5),
      Rect.fromCenter(center: Offset(box.center.dx, box.bottom), width: 22, height: 5),
      Rect.fromCenter(center: Offset(box.left, box.center.dy), width: 5, height: 22),
      Rect.fromCenter(center: Offset(box.right, box.center.dy), width: 5, height: 22),
    ]) {
      c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(3)), w);
    }
  }

  @override
  bool shouldRepaint(CropMockPainter o) => false;
}

Widget cropD() => Column(children: [
      CustomPaint(size: const Size(210, 130), painter: CropMockPainter()),
      const SizedBox(height: 10),
      Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [tagD('● corner dots'), tagD('▬ edge bars'), tagD('pinch outside = zoom')]),
    ]);

Widget saveD(String path) => Column(children: [
      flowD(['Class', 'Subject', 'Lesson', 'Files']),
      const SizedBox(height: 10),
      Text(path, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
    ]);

// ---------- the help texts ----------
final helpTopics = <String, HelpTopic>{
  'home': HelpTopic('Home: search and filters', [
    'Home lists every file you saved in the app, newest first.',
    'Type in the search box. It looks at the file name and at the class, subject and lesson names.',
    'Tap a chip (Photos, Videos, PDFs, Excel, Documents, Audio) to see only that kind of file.',
    'The filter button adds size, date and sort choices. Tap Clear to start again.',
  ], example: 'Type "Maths" to see every file inside any Maths folder.', diagram: chipsD),
  'structure': HelpTopic('Classes, subjects and lessons', [
    'Your files are kept in three steps: Class, then Subject, then Lesson.',
    'Tap a box to open it. Tap + to add a new one. Use the ⋮ button on a box to rename or remove it.',
    'A real folder is created on your phone only when you add the first file to a lesson.',
    'Removing a box never deletes your files.',
    'When you add a subject, you can add it to this class only or to all classes.',
  ], example: 'P1 → Maths → 1 is saved in Download/StudyFilesOrganizer/P1/Maths/1', diagram: () => saveD('Download/StudyFilesOrganizer/P1/Maths/1')),
  'files': HelpTopic('Inside a lesson', [
    'Tap + to create a class, subject or lesson, take a photo, or add files from your phone.',
    'Tap a file to open it inside the app.',
    'Hold a file for 1.5 seconds to select it, then tap more files to select more.',
    'With files selected you can share, save to Downloads, delete, or use ⋮ for copy, move and rename.',
    'The sort button (☰) changes the order. If a name already exists you get an error message and nothing is overwritten.',
  ], example: 'Hold "Test.pdf" for 1.5 seconds, tap two more files, then tap the share button.'),
  'sorting': HelpTopic('Sorting your way', [
    'Ready-made: name, newest, oldest, largest, smallest.',
    'Tap one by one: tap files in the order you want. Numbers appear. Press ✓.',
    'Drag: hold a file and move it to a new place. Press ✓.',
  ], diagram: sortD),
  'sharing': HelpTopic('Share files into the app', [
    'In Gallery, WhatsApp, Chrome and other apps, tap Share and choose Study Files Organizer.',
    'Then tap a class, a subject and a lesson. The file is saved there.',
    'Tap Documents (top right) to save it as an important document instead.',
  ], example: 'Share a photo from Gallery → P2 → Physics → 3.'),
  'docs': HelpTopic('Documents and certificates', [
    'Keep important papers here, sorted into categories such as Certificates.',
    'Photos show as a gallery with their names underneath.',
    'Settings → Certificate thumbnails turns the previews on or off.',
  ]),
  'browse': HelpTopic('Browse phone storage', [
    'Open any folder on your phone, like a normal Files app.',
    'Search looks inside the current folder and all folders below it. Type, then press enter.',
    'The filter button shows only one type. The sort button changes the order.',
    'Hold an item to select it. Then copy, move, rename, share or delete. In a folder, use ⋮ → Paste here or New folder.',
    'Android keeps some system folders private, so a few cannot be opened.',
  ]),
  'crop': HelpTopic('Cropping a photo', [
    'The box starts as a square.',
    'Drag a corner dot or an edge bar to change the box.',
    'Pinch, or drag, anywhere else to zoom and move the picture. The box stays where it is.',
    'Let go and the picture settles so it always fills the box.',
    'Square resets the box. Rotate turns the photo. ✓ saves it.',
  ], diagram: cropD),
  'viewer': HelpTopic('Opening files in the app', [
    'Photos: pinch to zoom, swipe left or right for the next photo.',
    'Videos: tap the screen to show or hide the controls.',
    'PDF: pinch to zoom. Excel (.xlsx): tap a sheet name to switch. Word (.docx): shows text only.',
    'Other types, or files the app cannot show, open in another app with the open-with button (top right).',
  ]),
  'boxes': HelpTopic('Boxes or lines', [
    'Classes are always boxes.',
    'This switch decides if subjects and lessons are boxes or simple lines.',
  ], diagram: boxesD),
  'bottom': HelpTopic('Start lists from the bottom', [
    'On: a short list sits at the bottom, close to your thumb.',
    'When the list fills the screen it works normally: the first item is at the top and new ones are added below.',
  ], diagram: bottomD),
  'thumbs': HelpTopic('Thumbnails', [
    'On: small pictures for photos, the first page of PDFs and the first frame of videos.',
    'Off: simple icons. This can be faster on a slow phone.',
  ], diagram: thumbD),
  'certthumbs': HelpTopic('Certificate thumbnails', [
    'Controls the previews in the Documents tab only.',
    'Your normal file thumbnails use the separate "Show thumbnails" switch.',
  ]),
  'storage': HelpTopic('Storage folder', [
    'This is where your files are saved. The default is Download/StudyFilesOrganizer.',
    'Changing it does not move files you already saved.',
  ]),
  'update': HelpTopic('Updates and backup', [
    'Every new version is signed with the same key and the same app id, so it installs over the old one.',
    'Your classes, subjects, lessons and settings are backed up automatically in Download/StudyFilesOrganizer, so they come back after a reinstall.',
    'If Android says the app cannot be installed because of a conflict, the installed copy was signed with a different key. Uninstall it once and install the new one. Your files stay safe in the Download folder.',
  ]),
  'limits': HelpTopic('Good to know', [
    'Word viewer shows text only: no pictures or page layout.',
    'Old .doc and .xls files, PowerPoint files and a few rare photo or video formats open in another app.',
    'The app needs "All files access" to save into the Download folder.',
  ]),
};

Widget topicView(BuildContext c, HelpTopic t, {bool title = true, VoidCallback? onGuide}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (title) Padding(padding: const EdgeInsets.only(top: 4, bottom: 10), child: Text(t.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))),
      for (final l in t.lines)
        Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(padding: EdgeInsets.only(top: 7, right: 10), child: Icon(Icons.circle, size: 6)),
              Expanded(child: Text(l, style: const TextStyle(fontSize: 15, height: 1.35))),
            ])),
      if (t.diagram != null) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Center(child: t.diagram!())),
      if (t.example != null)
        Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Theme.of(c).colorScheme.primaryContainer, borderRadius: BorderRadius.circular(14)),
            child: Text.rich(TextSpan(children: [const TextSpan(text: 'Example: ', style: TextStyle(fontWeight: FontWeight.w700)), TextSpan(text: t.example)]))),
      if (onGuide != null) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: onGuide, child: const Text('Open full guide'))),
    ]);

void showHelp(BuildContext c, String key) {
  final t = helpTopics[key];
  if (t == null) return;
  showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
          child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .8),
              child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: topicView(ctx, t, onGuide: () {
                    Navigator.pop(ctx);
                    Navigator.push(c, MaterialPageRoute(builder: (_) => const HelpPage()));
                  })))));
}

class HelpButton extends StatelessWidget {
  final String topic;
  const HelpButton(this.topic, {super.key});
  @override
  Widget build(BuildContext c) => IconButton(tooltip: 'Help', icon: const Icon(Icons.info_outline), onPressed: () => showHelp(c, topic));
}

class InfoTitle extends StatelessWidget {
  final String text, topic;
  const InfoTitle(this.text, this.topic, {super.key});
  @override
  Widget build(BuildContext c) => Row(children: [
        Flexible(child: Text(text)),
        IconButton(visualDensity: VisualDensity.compact, iconSize: 18, tooltip: 'What is this?', icon: const Icon(Icons.info_outline), onPressed: () => showHelp(c, topic)),
      ]);
}

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});
  @override
  Widget build(BuildContext c) {
    final cs = Theme.of(c).colorScheme;
    return Scaffold(
        appBar: AppBar(title: const Text('Help & guide', style: TextStyle(fontWeight: FontWeight.w700))),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(20)),
              child: const Text('Short answers with pictures. Tap a topic to open it. You can also tap the ⓘ button on any screen.')),
          for (final e in helpTopics.entries)
            Card(
                elevation: 0,
                color: cs.surfaceContainerLow,
                margin: const EdgeInsets.symmetric(vertical: 4),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    title: Text(e.value.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [topicView(c, e.value, title: false)])),
        ]));
  }
}
