part of 'main.dart';

Future<void> saveShared(BuildContext ctx, List<String> paths, List<String> sub) async {
  final m = ScaffoldMessenger.of(ctx);
  final nav = Navigator.of(ctx);
  try {
    if (!await Store.ensureStorage()) {
      m.showSnackBar(const SnackBar(content: Text('Storage permission is needed')));
      return;
    }
    final dir = Directory(p.joinAll([Store.root, ...sub]));
    await dir.create(recursive: true);
    final dups = await copyAll(paths, dir);
    if (dups.length == paths.length) {
      m.showSnackBar(SnackBar(content: Text(dupMsg(dups))));
      return;
    }
    nav.popUntil((r) => r.isFirst);
    m.showSnackBar(SnackBar(content: Text(dups.isEmpty ? 'Saved to ${sub.join(' / ')}' : 'Saved. ${dupMsg(dups)}')));
  } catch (e) {
    m.showSnackBar(SnackBar(content: Text('Error: $e')));
  }
}

class PickHeader extends StatelessWidget {
  final List<String> paths;
  const PickHeader(this.paths, {super.key});
  @override
  Widget build(BuildContext c) {
    final cs = Theme.of(c).colorScheme;
    return Container(
        margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          Icon(Thumb.ico(p.extension(paths.first).toLowerCase()), color: cs.onPrimaryContainer),
          const SizedBox(width: 12),
          Expanded(
              child: Text(paths.length == 1 ? p.basename(paths.first) : '${paths.length} files',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: cs.onPrimaryContainer, fontWeight: FontWeight.w600))),
        ]));
  }
}
