import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';

class ChatMediaAttachment extends StatefulWidget {
  final void Function(String url, String mimeType) onSend;

  const ChatMediaAttachment({super.key, required this.onSend});

  @override
  State<ChatMediaAttachment> createState() => _ChatMediaAttachmentState();
}

class _ChatMediaAttachmentState extends State<ChatMediaAttachment> {
  final ImagePicker _picker = ImagePicker();
  bool _uploading = false;

  Future<void> _pickAndSend() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked == null) return;

      setState(() => _uploading = true);
      final Uint8List bytes = await picked.readAsBytes();
      final client = SupabaseService.client;

      if (client != null) {
        final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
        await client.storage.from('chat-media').uploadBinary(fileName, bytes);
        final publicUrl =
            client.storage.from('chat-media').getPublicUrl(fileName);
        widget.onSend(publicUrl, 'image/jpeg');
      } else {
        final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        widget.onSend(dataUri, 'image/jpeg');
      }
    } catch (e) {
      if (mounted) {
        showFeedbackDialog(
          context,
          title: 'Upload failed',
          message: e.toString(),
          type: FeedbackType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: _uploading ? null : _pickAndSend,
      icon: _uploading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(Icons.add_photo_alternate_outlined, color: scheme.primary),
    );
  }
}
