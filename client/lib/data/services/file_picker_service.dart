import 'dart:developer';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

/// Simple file data wrapper
class PickedFile {
  final String name;
  final Uint8List bytes;
  final int size;

  PickedFile({
    required this.name,
    required this.bytes,
    required this.size,
  });
}

/// Service for file picking operations (Cross-platform)
class FilePickerService {
  /// Pick a PDF file
  /// Returns null if user cancels or no file is selected
  Future<PickedFile?> pickPDF() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true, // Required to get file bytes
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        
        // Validate PDF
        if (!file.name.toLowerCase().endsWith('.pdf')) {
          log('[FilePickerService] Selected file is not a PDF');
          return null;
        }
        
        // Check if bytes are available
        if (file.bytes == null) {
          log('[FilePickerService] File bytes not available');
          return null;
        }
        
        return PickedFile(
          name: file.name,
          bytes: file.bytes!,
          size: file.size,
        );
      }
      
      return null;
    } catch (e) {
      log('[FilePickerService] Error picking file: $e');
      return null;
    }
  }

  /// Get file bytes from PickedFile
  Uint8List? getFileBytes(PickedFile file) {
    return file.bytes;
  }

  /// Get file name from PickedFile
  String getFileName(PickedFile file) {
    return file.name;
  }

  /// Get file size in MB
  double getFileSizeMB(PickedFile file) {
    return file.size / (1024 * 1024);
  }

  /// Validate file size (max 5MB)
  bool isFileSizeValid(PickedFile file, {double maxMB = 5.0}) {
    return getFileSizeMB(file) <= maxMB;
  }
}
