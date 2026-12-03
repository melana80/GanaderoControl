import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class PhotoPicker {
  PhotoPicker._();

  static Future<String?> pickAnimalPhoto() async {
    final archivo = await FilePicker.pickFile(type: FileType.image);
    if (archivo == null) return null;

    final origen = archivo.path;
    if (origen == null || origen.isEmpty) return null;

    final directorio = await getTemporaryDirectory();
    final fotos = Directory(p.join(directorio.path, 'fotos'));
    if (!await fotos.exists()) {
      await fotos.create(recursive: true);
    }

    final extension = p.extension(origen);
    final destino = p.join(
      fotos.path,
      'animal_${DateTime.now().microsecondsSinceEpoch}$extension',
    );
    return (await File(origen).copy(destino)).path;
  }
}
