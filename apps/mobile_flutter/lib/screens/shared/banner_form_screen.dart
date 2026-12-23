import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';
import 'package:gifts_and_more/widgets/smart_image.dart';

class BannerFormScreen extends StatefulWidget {
  final String? bannerId; // null => create new

  const BannerFormScreen({super.key, this.bannerId});

  @override
  State<BannerFormScreen> createState() => _BannerFormScreenState();
}

class _BannerFormScreenState extends State<BannerFormScreen> {
  final _titleCtrl = TextEditingController();
  final _subtitleCtrl = TextEditingController();
  final _linkCtrl = TextEditingController();
  final _picker = ImagePicker();

  String _image = 'https://picsum.photos/400/200';
  bool _isActive = true;
  bool _loading = false;
  bool _saving = false;
  BannerModel? _existing;

  bool get _isEdit => widget.bannerId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _loadBanner();
    } else {
      _image = '';
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    _linkCtrl.dispose();
    super.dispose();
  }

  bool get _useLive =>
      SupabaseService.isReady && !context.read<AuthProvider>().isDemoSession;

  Future<void> _loadBanner() async {
    setState(() => _loading = true);
    final found = _useLive
        ? await SupabaseService.fetchBannerById(widget.bannerId!)
        : await MockStore.instance.getBanner(widget.bannerId!);
    if (!mounted) return;
    if (found == null) {
      setState(() => _loading = false);
      await showFeedbackDialog(
        context,
        title: 'Error',
        message: 'Banner not found',
        type: FeedbackType.error,
        actions: [FeedbackAction(text: 'OK', onPressed: () => context.pop())],
      );
      return;
    }

    setState(() {
      _existing = found;
      _titleCtrl.text = found.title;
      _subtitleCtrl.text = found.subtitle;
      _image = found.image;
      _linkCtrl.text = found.linkTarget ?? found.ctaLink ?? '';
      _isActive = found.isActive;
      _loading = false;
    });
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (_useLive) {
      final url = await SupabaseService.uploadStoreImage(
        bytes,
        folder: 'banners',
        ext: picked.name.split('.').lastOrNull ?? 'jpg',
        contentType: picked.mimeType ?? 'image/jpeg',
      );
      if (!mounted) return;
      if (url == null) {
        await showFeedbackDialog(
          context,
          title: 'Upload Failed',
          message: 'Could not upload image.',
          type: FeedbackType.error,
        );
        return;
      }
      setState(() => _image = url);
      return;
    }
    final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    if (!mounted) return;
    setState(() => _image = dataUri);
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (_image.isEmpty) {
      await showFeedbackDialog(
        context,
        title: 'Error',
        message: 'Please select an image',
        type: FeedbackType.error,
      );
      return;
    }
    if (title.isEmpty) {
      await showFeedbackDialog(
        context,
        title: 'Error',
        message: 'Title is required',
        type: FeedbackType.error,
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final link = _linkCtrl.text.trim();
      if (_useLive) {
        final payload = BannerModel(
          id: _existing?.id ?? '',
          title: title,
          subtitle: _subtitleCtrl.text.trim(),
          image: _image,
          ctaLink: link,
          linkTarget: link,
          isActive: _isActive,
          sortOrder: _existing?.sortOrder ?? 0,
        );
        if (_isEdit && _existing != null) {
          await SupabaseService.updateBanner(payload);
        } else {
          await SupabaseService.createBanner(payload);
        }
        if (!mounted) return;
        await showFeedbackDialog(
          context,
          title: 'Success',
          message: _isEdit ? 'Banner updated' : 'Banner created',
          type: FeedbackType.success,
          actions: _isEdit
              ? null
              : [FeedbackAction(text: 'OK', onPressed: () => context.pop())],
        );
        return;
      }
      if (_isEdit && _existing != null) {
        await MockStore.instance.updateBanner(
          _existing!.id,
          (b) => b.copyWith(
            title: title,
            subtitle: _subtitleCtrl.text.trim(),
            image: _image,
            ctaLink: link,
            linkTarget: link,
            isActive: _isActive,
          ),
        );
        if (!mounted) return;
        await showFeedbackDialog(
          context,
          title: 'Success',
          message: 'Banner updated',
          type: FeedbackType.success,
        );
      } else {
        await MockStore.instance.createBanner(
          BannerModel(
            id: '',
            title: title,
            subtitle: _subtitleCtrl.text.trim(),
            image: _image,
            ctaLink: link,
            linkTarget: link,
            isActive: _isActive,
          ),
        );
        if (!mounted) return;
        await showFeedbackDialog(
          context,
          title: 'Success',
          message: 'Banner created',
          type: FeedbackType.success,
          actions: [FeedbackAction(text: 'OK', onPressed: () => context.pop())],
        );
      }
    } catch (_) {
      if (mounted) {
        await showFeedbackDialog(
          context,
          title: 'Error',
          message: _isEdit
              ? 'Failed to update banner'
              : 'Failed to create banner',
          type: FeedbackType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (_existing == null) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Banner',
      message: 'Delete this banner?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      if (_useLive) {
        await SupabaseService.deleteBanner(_existing!.id);
      } else {
        await MockStore.instance.deleteBanner(_existing!.id);
      }
      if (mounted) context.pop();
    } catch (_) {
      if (mounted) {
        await showFeedbackDialog(
          context,
          title: 'Error',
          message: 'Failed to delete banner',
          type: FeedbackType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text(
          _isEdit ? 'Edit Banner' : 'New Banner',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (_isEdit)
            IconButton(
              icon: Icon(Icons.delete_outline, color: scheme.error),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _pickImage,
            child: Container(
              height: 180,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: scheme.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: _image.isNotEmpty
                  ? SmartImage(url: _image, width: double.infinity, height: 180)
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate_outlined,
                            size: 40, color: scheme.primary),
                        const SizedBox(height: 8),
                        const Text('Tap to select image'),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _subtitleCtrl,
            decoration: const InputDecoration(labelText: 'Subtitle'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _linkCtrl,
            decoration: const InputDecoration(
              labelText: 'CTA / Link Target',
              hintText: 'e.g. /products/1',
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Active'),
            value: _isActive,
            onChanged: (v) => setState(() => _isActive = v),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(_isEdit ? 'Save Changes' : 'Create Banner'),
          ),
        ],
      ),
    );
  }
}
