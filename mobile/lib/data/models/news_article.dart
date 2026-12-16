import 'package:cloud_firestore/cloud_firestore.dart';

import 'news_category.dart';

class NewsArticle {
  const NewsArticle({
    required this.urlHash,
    required this.originalUrl,
    required this.sourceName,
    required this.category,
    required this.headline,
    required this.bulletPoints,
    required this.publishedAt,
    required this.createdAt,
    required this.isActive,
    this.imageUrl,
    this.alertTopics = const <String>[],
  });

  final String urlHash;
  final String originalUrl;
  final String sourceName;
  final NewsCategory category;
  final String headline;
  final List<String> bulletPoints;
  final DateTime publishedAt;
  final DateTime createdAt;
  final bool isActive;
  final String? imageUrl;
  final List<String> alertTopics;

  factory NewsArticle.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return NewsArticle.fromMap(data, fallbackId: doc.id);
  }

  factory NewsArticle.fromMap(
    Map<String, dynamic> data, {
    String fallbackId = '',
  }) {
    final rawBullets = data['bullet_points'];
    final bullets = rawBullets is Iterable
        ? rawBullets
            .map((item) => item.toString().trim())
            .where((item) => item.isNotEmpty)
            .toList(growable: false)
        : const <String>[];

    final rawTopics = data['alert_topics'];
    final topics = rawTopics is Iterable
        ? rawTopics
            .map((item) => item.toString().trim())
            .where((item) => item.isNotEmpty)
            .toList(growable: false)
        : const <String>[];

    final rawImage = (data['image_url'] as String?)?.trim();
    final imageUrl = rawImage != null &&
            (rawImage.startsWith('http://') || rawImage.startsWith('https://'))
        ? rawImage
        : null;

    return NewsArticle(
      urlHash: (data['url_hash'] as String?)?.trim().isNotEmpty == true
          ? (data['url_hash'] as String).trim()
          : fallbackId,
      originalUrl: (data['original_url'] as String? ?? '').trim(),
      sourceName: (data['source_name'] as String? ?? 'Medio peruano').trim(),
      category: NewsCategory.fromSlug(data['category'] as String?),
      headline: (data['headline'] as String? ?? '').trim(),
      bulletPoints: bullets,
      publishedAt: _parseTimestamp(data['published_at']),
      createdAt: _parseTimestamp(data['created_at']),
      isActive: data['is_active'] as bool? ?? true,
      imageUrl: imageUrl,
      alertTopics: topics,
    );
  }

  static DateTime _parseTimestamp(Object? value) {
    if (value is Timestamp) {
      return value.toDate().toUtc();
    }
    if (value is DateTime) {
      return value.toUtc();
    }
    if (value is String) {
      return DateTime.tryParse(value)?.toUtc() ?? DateTime.now().toUtc();
    }
    return DateTime.now().toUtc();
  }
}
