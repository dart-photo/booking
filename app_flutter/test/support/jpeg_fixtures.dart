import 'dart:convert';
import 'dart:typed_data';

/// Marker the scan data of [jpegWith] starts with (SOS) and ends before (EOI).
const _sos = 0xDA;

List<int> _segment(int marker, List<int> payload) {
  final len = payload.length + 2;
  return [0xFF, marker, len >> 8, len & 0xFF, ...payload];
}

/// A JPEG built segment by segment, no pixels: SOI, the chosen segments, DQT,
/// SOF0/SOF2 with the given size, DHT, SOS, a few entropy bytes (with `FF 00`
/// stuffing and an `FF D0` restart marker) and EOI. The Exif payload contains
/// the ASCII `GPSLatitude` so a test can search for it.
Uint8List jpegWith({
  bool app0 = true,
  bool exif = false,
  bool xmp = false,
  bool icc = false,
  bool flashPixApp2 = false,
  bool comment = false,
  bool app13 = false,
  int width = 1600,
  int height = 1200,
  bool progressive = false,
  bool secondScan = false,
  bool exifBetweenScans = false,
  List<int> trailer = const [],
}) {
  final out = <int>[0xFF, 0xD8];
  if (app0) {
    out.addAll(
      _segment(0xE0, [...ascii.encode('JFIF'), 0, 1, 1, 0, 0, 1, 0, 1, 0, 0]),
    );
  }
  if (exif) {
    out.addAll(
      _segment(0xE1, [
        ...ascii.encode('Exif'),
        0,
        0,
        ...ascii.encode('MM'),
        ...ascii.encode('GPSLatitude'),
        0x10,
        0x20,
      ]),
    );
  }
  if (xmp) {
    out.addAll(
      _segment(0xE1, [
        ...ascii.encode('http://ns.adobe.com/xap/1.0/'),
        0,
        ...ascii.encode('<x:xmpmeta/>'),
      ]),
    );
  }
  if (icc) {
    out.addAll(
      _segment(0xE2, [
        ...ascii.encode('ICC_PROFILE'),
        0,
        1,
        1,
        ...List<int>.generate(24, (i) => i),
      ]),
    );
  }
  if (flashPixApp2) {
    out.addAll(_segment(0xE2, [...ascii.encode('FPXR'), 0, 1, 2, 3]));
  }
  if (app13) {
    out.addAll(_segment(0xED, [...ascii.encode('Photoshop 3.0'), 0, 8, 9]));
  }
  if (comment) {
    out.addAll(_segment(0xFE, ascii.encode('made by a test')));
  }
  out.addAll(_segment(0xDB, [0, ...List<int>.filled(64, 16)]));
  out.addAll(
    _segment(progressive ? 0xC2 : 0xC0, [
      8,
      height >> 8,
      height & 0xFF,
      width >> 8,
      width & 0xFF,
      1,
      1,
      0x11,
      0,
    ]),
  );
  out.addAll(_segment(0xC4, [0, ...List<int>.filled(16, 0), 0]));
  out.addAll(_segment(_sos, [1, 1, 0, 0, 63, 0]));
  out.addAll([0x12, 0xFF, 0x00, 0x34, 0xFF, 0xD0, 0x56, 0xFF, 0x00, 0x78]);
  if (secondScan) {
    if (exifBetweenScans) {
      out.addAll(
        _segment(0xE1, [
          ...ascii.encode('Exif'),
          0,
          0,
          ...ascii.encode('GPSLatitude'),
        ]),
      );
    }
    out.addAll(_segment(_sos, [1, 1, 0, 0, 63, 0]));
    out.addAll([0x9A, 0xFF, 0x00, 0xBC, 0xFF, 0xD1, 0xDE]);
  }
  out.addAll([0xFF, 0xD9]);
  out.addAll(trailer);
  return Uint8List.fromList(out);
}

/// An APP1 segment with a GPS marker, for trailing data after EOI.
List<int> exifSegment() => _segment(0xE1, [
  ...ascii.encode('Exif'),
  0,
  0,
  ...ascii.encode('GPSLatitude'),
]);

/// Index of the SOS marker in [bytes] (for comparing scan data).
int sosOffset(Uint8List bytes) {
  for (var i = 2; i + 1 < bytes.length;) {
    if (bytes[i] != 0xFF) throw StateError('not at a marker');
    if (bytes[i + 1] == _sos) return i;
    i += 2 + ((bytes[i + 2] << 8) | bytes[i + 3]);
  }
  throw StateError('no SOS');
}

/// True if [bytes] contains the ASCII [text].
bool containsAscii(Uint8List bytes, String text) =>
    latin1.decode(bytes, allowInvalid: true).contains(text);

/// A minimal JPEG (SOI, APP1 Exif with a GPS IFD, EOI) for the position
/// ([lat], [lng]) in degrees; the sign picks the N/S and E/W refs. With
/// [bigEndian] the TIFF header is `MM`. No pixels: only `jpegGps` reads it.
Uint8List jpegWithGps(double lat, double lng, {bool bigEndian = false}) {
  final tiff = BytesBuilder();
  Endian e = bigEndian ? Endian.big : Endian.little;
  void u16(int v) =>
      tiff.add((ByteData(2)..setUint16(0, v, e)).buffer.asUint8List());
  void u32(int v) =>
      tiff.add((ByteData(4)..setUint32(0, v, e)).buffer.asUint8List());
  List<int> dms(double v) {
    final a = v.abs();
    final d = a.floor();
    final m = ((a - d) * 60).floor();
    final s = ((a - d) * 60 - m) * 60;
    return [d, 1, m, 1, (s * 10000).round(), 10000];
  }

  tiff.add(bigEndian ? [0x4D, 0x4D] : [0x49, 0x49]);
  u16(42);
  u32(8);
  // IFD0 at 8: one entry (GPSInfo pointer to 26).
  u16(1);
  u16(0x8825);
  u16(4);
  u32(1);
  u32(26);
  u32(0);
  // GPS IFD at 26: four entries; rationals follow at 26 + 2 + 48 + 4 = 80.
  u16(4);
  void ref(int tag, String c) {
    u16(tag);
    u16(2);
    u32(2);
    tiff.add([c.codeUnitAt(0), 0, 0, 0]);
  }

  ref(1, lat < 0 ? 'S' : 'N');
  u16(2);
  u16(5);
  u32(3);
  u32(80);
  ref(3, lng < 0 ? 'W' : 'E');
  u16(4);
  u16(5);
  u32(3);
  u32(104);
  u32(0);
  for (final v in [...dms(lat), ...dms(lng)]) {
    u32(v);
  }
  final payload = [0x45, 0x78, 0x69, 0x66, 0, 0, ...tiff.toBytes()];
  final len = payload.length + 2;
  return Uint8List.fromList([
    0xFF, 0xD8, //
    0xFF, 0xE1, len >> 8, len & 0xFF, ...payload,
    0xFF, 0xD9,
  ]);
}
