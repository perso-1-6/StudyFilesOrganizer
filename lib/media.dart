part of 'main.dart';

class CropPage extends StatefulWidget {
  final Uint8List data;
  const CropPage(this.data, {super.key});
  @override
  State<CropPage> createState() => _CropState();
}

class _CropState extends State<CropPage> {
  late Uint8List data = widget.data;
  final ctl = CropController();
  int ver = 0;
  bool busy = false;

  Future<void> rotate() async {
    setState(() => busy = true);
    try {
      final img = await decodeImageFromList(data);
      final rec = ui.PictureRecorder();
      final cv = ui.Canvas(rec);
      cv.translate(img.height.toDouble(), 0);
      cv.rotate(math.pi / 2);
      cv.drawImage(img, ui.Offset.zero, ui.Paint());
      final out = await rec.endRecording().toImage(img.height, img.width);
      final bd = await out.toByteData(format: ui.ImageByteFormat.png);
      if (bd != null) data = bd.buffer.asUint8List();
      ver++;
    } catch (_) {}
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: const Text('Crop'), actions: [
          IconButton(icon: const Icon(Icons.rotate_right), onPressed: busy ? null : rotate),
          IconButton(icon: const Icon(Icons.check), onPressed: () => ctl.crop()),
        ]),
        body: busy
            ? const Center(child: CircularProgressIndicator())
            : Crop(
                key: ValueKey(ver),
                image: data,
                controller: ctl,
                onCropped: (r) {
                  if (r is CropSuccess) Navigator.pop(c, r.croppedImage);
                }),
      );
}

class Thumb extends StatefulWidget {
  final File f;
  final double s;
  final bool show;
  const Thumb(this.f, this.s, this.show, {super.key});
  static final cache = <String, Uint8List?>{};
  static const imgs = ['.png', '.jpg', '.jpeg', '.webp'];
  static const vids = ['.mp4', '.mkv', '.mov', '.webm', '.avi', '.3gp'];
  static const ch = MethodChannel('thumb');
  static IconData ico(String e) => e == '.pdf'
      ? Icons.picture_as_pdf
      : (imgs.contains(e) || e == '.gif')
          ? Icons.image
          : vids.contains(e)
              ? Icons.videocam
              : ['.doc', '.docx', '.txt', '.ppt', '.pptx'].contains(e)
                  ? Icons.description
                  : Icons.insert_drive_file;
  @override
  State<Thumb> createState() => _ThumbState();
}

class _ThumbState extends State<Thumb> {
  Future<Uint8List?>? fut;
  String get ext => p.extension(widget.f.path).toLowerCase();
  bool get vid => Thumb.vids.contains(ext);
  @override
  void initState() {
    super.initState();
    if (widget.show && (ext == '.pdf' || vid)) fut = load();
  }

  Future<Uint8List?> load() async {
    final k = '${widget.f.path}|${widget.f.lastModifiedSync().millisecondsSinceEpoch}';
    if (Thumb.cache.containsKey(k)) return Thumb.cache[k];
    Uint8List? r;
    try {
      if (vid) {
        r = await Thumb.ch.invokeMethod<Uint8List>('video', widget.f.path);
      } else {
        final d = await pdfx.PdfDocument.openFile(widget.f.path);
        final pg = await d.getPage(1);
        final im = await pg.render(width: 300, height: 300 * pg.height / pg.width, format: pdfx.PdfPageImageFormat.jpeg);
        r = im?.bytes;
        await pg.close();
        await d.close();
      }
    } catch (_) {}
    Thumb.cache[k] = r;
    return r;
  }

  @override
  Widget build(BuildContext c) {
    final icon = Icon(Thumb.ico(ext), size: widget.s * .8);
    if (!widget.show) return icon;
    if (Thumb.imgs.contains(ext)) {
      return Image.file(widget.f, fit: BoxFit.cover, width: widget.s, height: widget.s, cacheWidth: 300, errorBuilder: (_, __, ___) => icon);
    }
    if (ext == '.pdf' || vid) {
      return FutureBuilder<Uint8List?>(
          future: fut,
          builder: (_, snap) {
            if (snap.data == null) return icon;
            final img = Image.memory(snap.data!, fit: BoxFit.cover, width: widget.s, height: widget.s);
            return vid
                ? Stack(fit: StackFit.passthrough, children: [img, const Center(child: Icon(Icons.play_circle_fill, color: Colors.white70))])
                : img;
          });
    }
    return icon;
  }
}

