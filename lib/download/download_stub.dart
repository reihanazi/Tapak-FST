import 'dart:typed_data';

/// Di luar web (Android/iOS) unduhan tidak tersedia.
bool downloadBytes(Uint8List bytes, String filename, String mime) => false;
