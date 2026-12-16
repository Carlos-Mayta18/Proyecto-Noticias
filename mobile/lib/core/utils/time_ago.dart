/// Formatea una fecha UTC en tiempo relativo corto en español.
String formatTimeAgo(DateTime dateTime, {DateTime? now}) {
  final current = (now ?? DateTime.now()).toUtc();
  final target = dateTime.toUtc();
  final diff = current.difference(target);

  if (diff.isNegative || diff.inMinutes < 1) {
    return 'Ahora';
  }
  if (diff.inMinutes < 60) {
    return 'Hace ${diff.inMinutes} min';
  }
  if (diff.inHours < 24) {
    return 'Hace ${diff.inHours} h';
  }
  if (diff.inDays == 1) {
    return 'Ayer';
  }
  if (diff.inDays < 7) {
    return 'Hace ${diff.inDays} d';
  }

  const months = <String>[
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  final local = dateTime.toLocal();
  return '${local.day} ${months[local.month - 1]}';
}
