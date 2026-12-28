import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _photosChannel = MethodChannel('recipe_project/photos');

/// Opens the photo source used by the current platform.
///
/// On macOS this opens the Photos app directly. On other platforms it uses
/// the platform image gallery provided by file_picker.
Future<String?> showRecipeImagePicker(BuildContext context) async {
  if (Platform.isMacOS) return _chooseFromMacPhotos(context);

  try {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      dialogTitle: 'Choose a recipe image',
    );
    return result?.files.single.path;
  } on MissingPluginException {
    _showPickerError(
      context,
      'The image picker is unavailable. Stop and run the app again.',
    );
  } on PlatformException catch (error) {
    _showPickerError(
      context,
      'Unable to open the image chooser: ${error.message}',
    );
  }
  return null;
}

Future<String?> _chooseFromMacPhotos(BuildContext context) async {
  try {
    final opened =
        await _photosChannel.invokeMethod<bool>('openPhotos') ?? false;
    if (!opened || !context.mounted) {
      _showPickerError(context, 'Unable to open the Photos app.');
      return null;
    }

    final import = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Select a photo in Photos'),
        content: const Text(
          'Select the desired photo in Photos, press Cmd+C, return here and click Import selected photo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Import selected photo'),
          ),
        ],
      ),
    );
    if (import != true || !context.mounted) return null;

    final path = await _photosChannel.invokeMethod<String>(
      'readClipboardImage',
    );
    if (path == null && context.mounted) {
      _showPickerError(
        context,
        'No image was found. Select a photo in Photos and press Cmd+C first.',
      );
    }
    return path;
  } on MissingPluginException {
    _showPickerError(
      context,
      'The macOS Photos integration is unavailable. Stop and run the app again.',
    );
  } on PlatformException catch (error) {
    _showPickerError(context, 'Unable to open Photos: ${error.message}');
  }
  return null;
}

void _showPickerError(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
