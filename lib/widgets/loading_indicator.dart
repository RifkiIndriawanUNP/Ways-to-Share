import 'package:flutter/material.dart';

/// [compact] untuk di dalam baris teks; default untuk satu area kosong.
class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({super.key, this.label, this.compact = false});

  final String? label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 14.0 : 28.0;
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: size,
          child: CircularProgressIndicator(strokeWidth: compact ? 2 : 3),
        ),
        if (label != null) ...[
          const SizedBox(width: 8),
          Flexible(
            child: Text(label!, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ],
    );
    return compact
        ? row
        : Center(
            child: Padding(padding: const EdgeInsets.all(24), child: row),
          );
  }
}
