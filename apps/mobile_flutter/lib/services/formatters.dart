import 'package:intl/intl.dart';

final _nairaFormat = NumberFormat('#,##0', 'en_US');

String formatNaira(num amount) => '₦${_nairaFormat.format(amount.round())}';

String formatDateShort(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return iso;
  return DateFormat('d MMM yyyy').format(dt);
}

String formatDateTime(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return iso;
  return DateFormat('d MMM yyyy, HH:mm').format(dt);
}

String formatTime(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return '';
  return DateFormat('HH:mm').format(dt);
}

String formatTimeAgo(String? iso) {
  if (iso == null || iso.isEmpty) return 'Unknown';
  final dt = DateTime.tryParse(iso);
  if (dt == null) return 'Unknown';
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}
