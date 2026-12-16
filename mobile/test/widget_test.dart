import 'package:al_grano_peru/core/utils/time_ago.dart';
import 'package:al_grano_peru/data/models/news_article.dart';
import 'package:al_grano_peru/data/models/news_category.dart';
import 'package:al_grano_peru/data/repositories/news_repository.dart';
import 'package:al_grano_peru/main.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeNewsRepository implements NewsRepository {
  _FakeNewsRepository(this._allArticles);

  final List<NewsArticle> _allArticles;

  @override
  Future<NewsPageResult> fetchPage({
    NewsCategory category = NewsCategory.all,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int pageSize = 15,
  }) async {
    final filtered = category == NewsCategory.all
        ? _allArticles
        : _allArticles.where((a) => a.category == category).toList();
    return NewsPageResult(
      articles: filtered,
      lastDocument: null,
      hasMore: false,
    );
  }
}

void main() {
  test('formatTimeAgo formats minutes, hours, and yesterday in Spanish', () {
    final now = DateTime.utc(2026, 12, 16, 12, 0);
    expect(formatTimeAgo(now.subtract(const Duration(minutes: 10)), now: now), 'Hace 10 min');
    expect(formatTimeAgo(now.subtract(const Duration(hours: 3)), now: now), 'Hace 3 h');
    expect(formatTimeAgo(now.subtract(const Duration(days: 1)), now: now), 'Ayer');
  });

  testWidgets('Feed renders news cards and filters by category', (tester) async {
    final sampleArticles = <NewsArticle>[
      NewsArticle.fromMap({
        'url_hash': 'hash1',
        'original_url': 'https://gestion.pe/economia/ejemplo',
        'source_name': 'Gestión',
        'category': 'economia',
        'headline': 'SBS publica cronograma de retiro AFP',
        'bullet_points': [
          'El trámite inicia el próximo lunes.',
          'El desembolso será en hasta cuatro armadas.',
          'El proceso es 100% digital y gratuito.',
        ],
        'published_at': DateTime.now().toUtc(),
        'created_at': DateTime.now().toUtc(),
        'is_active': true,
      }),
      NewsArticle.fromMap({
        'url_hash': 'hash2',
        'original_url': 'https://depor.com/futbol-peruano/ejemplo',
        'source_name': 'Depor',
        'category': 'deportes',
        'headline': 'Selección Peruana anuncia lista de convocados',
        'bullet_points': [
          'Se convocó a 26 jugadores para la fecha doble.',
          'Los entrenamientos inician en la Videna.',
          'El primer encuentro se jugará en Lima.',
        ],
        'published_at': DateTime.now().toUtc(),
        'created_at': DateTime.now().toUtc(),
        'is_active': true,
      }),
    ];

    await tester.pumpWidget(
      AlGranoApp(
        repository: _FakeNewsRepository(sampleArticles),
        enableAds: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Al Grano Perú'), findsOneWidget);
    expect(find.text('SBS publica cronograma de retiro AFP'), findsOneWidget);
    expect(find.text('Fuente: Gestión'), findsOneWidget);
    expect(find.byType(Image), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('Selección Peruana anuncia lista de convocados'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Selección Peruana anuncia lista de convocados'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Economía'));
    await tester.pumpAndSettle();

    expect(find.text('SBS publica cronograma de retiro AFP'), findsOneWidget);
    expect(find.text('Selección Peruana anuncia lista de convocados'), findsNothing);
  });
}
