import 'dart:typed_data';

const _headerBytes = 44;

/// Wraps mono 16-bit [samples] in a WAV header.
Uint8List encodeWav(Int16List samples, {required int sampleRate}) {
  final dataBytes = samples.length * 2;
  final bytes = ByteData(_headerBytes + dataBytes);
  void ascii(int offset, String text) {
    for (var i = 0; i < text.length; i++) {
      bytes.setUint8(offset + i, text.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  bytes.setUint32(4, 36 + dataBytes, Endian.little);
  ascii(8, 'WAVEfmt ');
  bytes
    ..setUint32(16, 16, Endian.little) // format chunk size
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, sampleRate, Endian.little)
    ..setUint32(28, sampleRate * 2, Endian.little) // bytes per second
    ..setUint16(32, 2, Endian.little) // bytes per frame
    ..setUint16(34, 16, Endian.little); // bits per sample
  ascii(36, 'data');
  bytes.setUint32(40, dataBytes, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    bytes.setInt16(_headerBytes + i * 2, samples[i], Endian.little);
  }
  return bytes.buffer.asUint8List();
}
