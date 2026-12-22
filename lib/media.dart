part of 'main.dart';

class CropPage extends StatefulWidget {
  final Uint8List data;
  const CropPage(this.data, {super.key});
  @override
  State<CropPage> createState() => _CropState();
}

double clampD(double v, double lo, double hi) => hi < lo ? lo : (v < lo ? lo : (v > hi ? hi : v));

class _CropState extends State<CropPage> with SingleTickerProviderStateMixin {
  ui.Image? img;
  double s = 1;
  Offset t = Offset.zero;
  Rect box = Rect.zero;
  Size vp = Size.zero;
  bool ready = false, dragging = false;
  String? hit;
  Offset f0 = Offset.zero, t0 = Offset.zero;
  double s0 = 1;
  Rect box0 = Rect.zero, bnd = Rect.zero;
  late final AnimationController ac = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  double sa = 1, sb = 1;
  Offset ta = Offset.zero, tb = Offset.zero;
  Rect ba = Rect.zero, bb = Rect.zero;

  @override
  void initState() {
    super.initState();
    ac.addListener(() {
      final k = Curves.easeOutCubic.transform(ac.value);
      setState(() {
        s = sa + (sb - sa) * k;
        t = Offset.lerp(ta, tb, k)!;
        box = Rect.lerp(ba, bb, k)!;
      });
    });
    load();
  }

  @override
  void dispose() {
    ac.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final codec = await ui.instantiateImageCodec(widget.data);
    final fr = await codec.getNextFrame();
    img = fr.image;
    ready = false;
    if (mounted) setState(() {});
  }

  Rect get imgRect => Rect.fromLTWH(t.dx, t.dy, img!.width * s, img!.height * s);

  void fit() {
    final iw = img!.width.toDouble(), ih = img!.height.toDouble();
    s = math.min(vp.width / iw, vp.height / ih);
    t = Offset((vp.width - iw * s) / 2, (vp.height - ih * s) / 2);
    final side = math.min(iw * s, ih * s) * .9;
    box = Rect.fromCenter(center: Offset(vp.width / 2, vp.height / 2), width: side, height: side);
    ready = true;
  }

  /// Scale and position that keep the picture covering the crop box.
  (double, Offset) cover(Rect b, double cs, Offset ct) {
    final iw = img!.width.toDouble(), ih = img!.height.toDouble();
    final ns = math.max(cs, math.max(b.width / iw, b.height / ih));
    final moved = ns == cs ? ct : b.center - (b.center - ct) * (ns / cs);
    return (ns, Offset(clampD(moved.dx, b.right - iw * ns, b.left), clampD(moved.dy, b.bottom - ih * ns, b.top)));
  }

  void animateTo(double ns, Offset nt, Rect nb) {
    sa = s;
    ta = t;
    ba = box;
    sb = ns;
    tb = nt;
    bb = nb;
    ac.forward(from: 0);
  }

  void squareBox() {
    final ir = imgRect.intersect(Offset.zero & vp);
    final side = math.min(ir.width, ir.height) * .9;
    final nb = Rect.fromCenter(center: ir.center, width: side, height: side);
    final (ns, nt) = cover(nb, s, t);
    animateTo(ns, nt, nb);
  }

  String? hitTest(Offset q) {
    const cr = 34.0, ed = 26.0;
    final b = box;
    if ((q - b.topLeft).distance < cr) return 'tl';
    if ((q - b.topRight).distance < cr) return 'tr';
    if ((q - b.bottomLeft).distance < cr) return 'bl';
    if ((q - b.bottomRight).distance < cr) return 'br';
    if ((q.dy - b.top).abs() < ed && q.dx > b.left && q.dx < b.right) return 't';
    if ((q.dy - b.bottom).abs() < ed && q.dx > b.left && q.dx < b.right) return 'b';
    if ((q.dx - b.left).abs() < ed && q.dy > b.top && q.dy < b.bottom) return 'l';
    if ((q.dx - b.right).abs() < ed && q.dy > b.top && q.dy < b.bottom) return 'r';
    return null;
  }

  void onStart(ScaleStartDetails d) {
    ac.stop();
    hit = d.pointerCount == 1 ? hitTest(d.localFocalPoint) : null;
    f0 = d.localFocalPoint;
    s0 = s;
    t0 = t;
    box0 = box;
    bnd = imgRect.intersect(Offset.zero & vp);
    setState(() => dragging = true);
  }

  void onUpdate(ScaleUpdateDetails d) {
    final h = hit;
    if (h != null) {
      final dx = d.localFocalPoint.dx - f0.dx, dy = d.localFocalPoint.dy - f0.dy;
      var l = box0.left, tp = box0.top, r = box0.right, b = box0.bottom;
      if (h.contains('l')) l = clampD(box0.left + dx, bnd.left, box0.right - 60);
      if (h.contains('r')) r = clampD(box0.right + dx, box0.left + 60, bnd.right);
      if (h.contains('t')) tp = clampD(box0.top + dy, bnd.top, box0.bottom - 60);
      if (h.contains('b')) b = clampD(box0.bottom + dy, box0.top + 60, bnd.bottom);
      setState(() => box = Rect.fromLTRB(l, tp, r, b));
    } else {
      final ns = clampD(s0 * d.scale, 0.02, 40);
      final fi = (f0 - t0) / s0;
      setState(() {
        s = ns;
        t = d.localFocalPoint - fi * ns;
      });
    }
  }

  void onEnd(ScaleEndDetails d) {
    dragging = false;
    final (ns, nt) = cover(box, s, t);
    if ((ns - s).abs() > 1e-6 || (nt - t).distance > .5) {
      animateTo(ns, nt, box);
    } else {
      setState(() {});
    }
  }

  Future<void> rotate() async {
    final im = img!;
    final rec = ui.PictureRecorder();
    final cv = ui.Canvas(rec);
    cv.translate(im.height.toDouble(), 0);
    cv.rotate(math.pi / 2);
    cv.drawImage(im, Offset.zero, ui.Paint());
    img = await rec.endRecording().toImage(im.height, im.width);
    ready = false;
    if (mounted) setState(() {});
  }

  Future<void> done() async {
    final im = img!;
    var src = Rect.fromLTRB((box.left - t.dx) / s, (box.top - t.dy) / s, (box.right - t.dx) / s, (box.bottom - t.dy) / s);
    src = src.intersect(Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()));
    if (src.width < 2 || src.height < 2) {
      toast(context, 'Move the picture under the crop box first');
      return;
    }
    final k = math.min(1.0, 3000 / math.max(src.width, src.height));
    final ow = (src.width * k).round(), oh = (src.height * k).round();
    final rec = ui.PictureRecorder();
    ui.Canvas(rec).drawImageRect(im, src, Rect.fromLTWH(0, 0, ow.toDouble(), oh.toDouble()), ui.Paint()..filterQuality = FilterQuality.high);
    final out = await rec.endRecording().toImage(ow, oh);
    final bd = await out.toByteData(format: ui.ImageByteFormat.png);
    if (bd != null && mounted) Navigator.pop(context, bd.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: const Text('Crop'), actions: [
          const HelpButton('crop'),
          IconButton(tooltip: 'Square', icon: const Icon(Icons.crop_square), onPressed: img == null ? null : squareBox),
          IconButton(tooltip: 'Rotate', icon: const Icon(Icons.rotate_right), onPressed: img == null ? null : rotate),
          IconButton(tooltip: 'Done', icon: const Icon(Icons.check), onPressed: img == null ? null : done),
        ]),
        body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: img == null
                ? const Center(key: ValueKey('wait'), child: CircularProgressIndicator())
                : LayoutBuilder(key: const ValueKey('crop'), builder: (_, cs) {
                    final size = Size(cs.maxWidth, cs.maxHeight);
                    if (!ready || vp != size) {
                      vp = size;
                      fit();
                    }
                    return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onScaleStart: onStart,
                        onScaleUpdate: onUpdate,
                        onScaleEnd: onEnd,
                        child: RepaintBoundary(child: CustomPaint(size: size, painter: CropPainter(img!, s, t, box, hit, dragging))));
                  })),
      );
}

class CropPainter extends CustomPainter {
  final ui.Image img;
  final double s;
  final Offset t;
  final Rect box;
  final String? active;
  final bool dragging;
  CropPainter(this.img, this.s, this.t, this.box, this.active, this.dragging);

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.translate(t.dx, t.dy);
    c.scale(s);
    c.drawImage(img, Offset.zero, Paint()..filterQuality = dragging ? FilterQuality.low : FilterQuality.medium);
    c.restore();
    c.drawPath(Path()..fillType = PathFillType.evenOdd..addRect(Offset.zero & size)..addRect(box), Paint()..color = Colors.black54);
    c.drawRect(box, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
    if (dragging) {
      final g = Paint()..color = Colors.white54..strokeWidth = 1;
      for (var i = 1; i < 3; i++) {
        final x = box.left + box.width * i / 3, y = box.top + box.height * i / 3;
        c.drawLine(Offset(x, box.top), Offset(x, box.bottom), g);
        c.drawLine(Offset(box.left, y), Offset(box.right, y), g);
      }
    }
    final w = Paint()..color = Colors.white;
    final corners = {'tl': box.topLeft, 'tr': box.topRight, 'bl': box.bottomLeft, 'br': box.bottomRight};
    corners.forEach((k, o) => c.drawCircle(o, active == k ? 15 : 11, w));
    final bars = {
      't': Rect.fromCenter(center: Offset(box.center.dx, box.top), width: 40, height: 7),
      'b': Rect.fromCenter(center: Offset(box.center.dx, box.bottom), width: 40, height: 7),
      'l': Rect.fromCenter(center: Offset(box.left, box.center.dy), width: 7, height: 40),
      'r': Rect.fromCenter(center: Offset(box.right, box.center.dy), width: 7, height: 40),
    };
    bars.forEach((k, r) => c.drawRRect(RRect.fromRectAndRadius(active == k ? r.inflate(2) : r, const Radius.circular(4)), w));
  }

  @override
  bool shouldRepaint(CropPainter o) => true;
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

