import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../controllers/menu_manager_controller.dart';
import '../core/app_colors.dart';
import '../core/app_text.dart';
import '../core/helpers.dart';
import 'net_image.dart';

/// A photo from the phone, or a link to one. [url] holds the result.
class PhotoField extends StatefulWidget {
  const PhotoField({super.key, required this.url, required this.onUploading});

  final TextEditingController url;

  /// Saving has to wait while a photo uploads.
  final ValueChanged<bool> onUploading;

  @override
  State<PhotoField> createState() => _PhotoFieldState();
}

class _PhotoFieldState extends State<PhotoField> {
  bool _uploading = false;
  bool _showLink = false;

  Future<void> _upload() async {
    try {
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (selected == null || !mounted) return;
      _setUploading(true);
      final url = await Get.find<MenuManagerController>().uploadImage(
        fileName: selected.name,
        bytes: await selected.readAsBytes(),
        contentType: selected.mimeType,
      );
      if (url != null && mounted) setState(() => widget.url.text = url);
    } catch (e) {
      showError(e);
    } finally {
      if (mounted) _setUploading(false);
    }
  }

  void _setUploading(bool value) {
    setState(() => _uploading = value);
    widget.onUploading(value);
  }

  @override
  Widget build(BuildContext context) {
    // The link can also be cleared by the page this field is on.
    return ListenableBuilder(
      listenable: widget.url,
      builder: (context, _) {
        final url = widget.url.text.trim();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              label: url.isEmpty ? 'Add a photo' : 'Change the photo',
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _uploading ? null : _upload,
                child: _uploading
                    ? const PulseBox(height: 160, radius: 16)
                    : url.isEmpty
                    ? _empty()
                    : NetImage(
                        url: url,
                        width: double.infinity,
                        height: 160,
                        radius: 16,
                      ),
              ),
            ),
            Wrap(
              children: [
                if (_uploading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text('Uploading…', style: AppText.detail),
                  )
                else ...[
                  if (url.isNotEmpty) ...[
                    TextButton(
                      onPressed: _upload,
                      child: const Text('Change photo'),
                    ),
                    TextButton(
                      onPressed: widget.url.clear,
                      child: const Text('Remove'),
                    ),
                  ],
                  if (!_showLink)
                    TextButton(
                      onPressed: () => setState(() => _showLink = true),
                      child: const Text('Use a link'),
                    ),
                ],
              ],
            ),
            if (_showLink)
              TextFormField(
                controller: widget.url,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: const InputDecoration(hintText: 'https://…'),
              ),
          ],
        );
      },
    );
  }

  Widget _empty() => Container(
    height: 140,
    decoration: BoxDecoration(
      color: AppColors.primarySoft,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_photo_alternate_outlined,
          size: 28,
          color: AppColors.primary,
        ),
        const SizedBox(height: 6),
        Text(
          'Add a photo',
          style: AppText.name.copyWith(color: AppColors.primaryDark),
        ),
      ],
    ),
  );
}
