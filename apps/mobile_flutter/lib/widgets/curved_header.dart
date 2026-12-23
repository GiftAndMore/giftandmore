import 'package:flutter/material.dart';

class CurvedHeader extends StatelessWidget {
  final Widget child;
  final bool useGradient;
  final double radius;
  final EdgeInsetsGeometry padding;

  const CurvedHeader({
    super.key,
    required this.child,
    this.useGradient = false,
    this.radius = 24,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 20),
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerColor = isDark ? const Color(0xFF4C1D95) : scheme.primary;
    final topPadding = MediaQuery.paddingOf(context).top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(top: topPadding).add(padding),
      decoration: BoxDecoration(
        color: useGradient ? null : headerColor,
        gradient: useGradient
            ? LinearGradient(
                colors: [headerColor, scheme.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(radius)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}
