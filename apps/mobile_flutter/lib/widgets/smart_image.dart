import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

class SmartImage extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const SmartImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final src = url?.trim() ?? '';

    Widget content;
    if (src.isEmpty) {
      content = _placeholder(scheme);
    } else if (src.startsWith('data:image')) {
      final commaIdx = src.indexOf(',');
      if (commaIdx != -1) {
        try {
          final Uint8List bytes = base64Decode(src.substring(commaIdx + 1));
          content = Image.memory(
            bytes,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, _, _) => _placeholder(scheme),
          );
        } catch (_) {
          content = _placeholder(scheme);
        }
      } else {
        content = _placeholder(scheme);
      }
    } else {
      content = Image.network(
        src,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _placeholder(scheme),
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: scheme.surfaceContainerHighest,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
      );
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: content);
    }
    return content;
  }

  Widget _placeholder(ColorScheme scheme) {
    return Container(
      width: width,
      height: height,
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.card_giftcard_rounded,
        color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
        size: 32,
      ),
    );
  }
}
