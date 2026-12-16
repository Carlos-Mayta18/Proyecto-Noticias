import 'package:flutter/material.dart';

import '../../core/services/alert_subscription_service.dart';
import '../../core/widgets/peru_brand_widgets.dart';
import '../../data/models/alert_topic.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final AlertSubscriptionService _service = AlertSubscriptionService();
  Set<AlertTopic> _subscribed = <AlertTopic>{};
  final Set<AlertTopic> _busyTopics = <AlertTopic>{};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final loaded = await _service.loadSubscribedTopics();
    if (!mounted) return;
    setState(() {
      _subscribed = loaded;
      _isLoading = false;
    });
  }

  Future<void> _onToggle(AlertTopic topic, bool enable) async {
    setState(() => _busyTopics.add(topic));
    try {
      final allowed = await _service.toggleTopic(topic, enable: enable);
      if (!mounted) return;

      if (!allowed) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Activa el permiso de notificaciones en los ajustes de tu celular.',
            ),
          ),
        );
        return;
      }

      setState(() {
        if (enable) {
          _subscribed.add(topic);
        } else {
          _subscribed.remove(topic);
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            enable
                ? 'Alertas activadas para ${topic.title}'
                : 'Alertas desactivadas para ${topic.title}',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No pudimos actualizar tu suscripción. Intenta de nuevo.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _busyTopics.remove(topic));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Alertas por Sector',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isDark
                              ? [const Color(0xFF281A1B), const Color(0xFF1F1917)]
                              : [const Color(0xFFFFF4F0), const Color(0xFFFFFBF6)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF3E292A)
                              : PeruColors.crimson.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: PeruColors.crimson.withValues(
                                    alpha: isDark ? 0.25 : 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.notifications_active_rounded,
                                  color: PeruColors.crimson,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Cero spam, solo lo que te importa',
                                      style: theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${_subscribed.length} de ${AlertTopic.values.length} sectores activos',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Elige los temas puntuales del Perú sobre los que '
                            'quieres recibir avisos push. Solo enviamos alertas '
                            'cuando ocurre un hecho relevante en ese sector.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              height: 1.45,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (!_service.isNativePushSupported) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: PeruColors.intiGold.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.phone_android_rounded,
                                    size: 16,
                                    color: PeruColors.intiGold,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Vista Web: tus preferencias se guardan aquí, '
                                      'y las notificaciones push llegan al instalar el APK en Android.',
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final topic in AlertTopic.values) ...[
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: SwitchListTile.adaptive(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          value: _subscribed.contains(topic),
                          onChanged: _busyTopics.contains(topic)
                              ? null
                              : (value) => _onToggle(topic, value),
                          activeThumbColor: topic.color,
                          secondary: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: topic.color.withValues(
                                alpha: isDark ? 0.24 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              topic.icon,
                              color: isDark ? Colors.white : topic.color,
                              size: 22,
                            ),
                          ),
                          title: Text(
                            topic.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              topic.description,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
