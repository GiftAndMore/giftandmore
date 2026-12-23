import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class PackageDetailsScreen extends StatelessWidget {
  final String? id;
  final String? title;

  const PackageDetailsScreen({super.key, this.id, this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text(title?.isNotEmpty == true ? title! : 'Gift Package'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title?.isNotEmpty == true ? title! : 'Gift Package',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text('Details for package ID: ${id ?? ''}'),
            ],
          ),
        ),
      ),
    );
  }
}
