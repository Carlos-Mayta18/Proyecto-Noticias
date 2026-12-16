import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/news_article.dart';
import '../models/news_category.dart';

class NewsPageResult {
  const NewsPageResult({
    required this.articles,
    required this.lastDocument,
    required this.hasMore,
  });

  final List<NewsArticle> articles;
  final DocumentSnapshot<Map<String, dynamic>>? lastDocument;
  final bool hasMore;
}

abstract class NewsRepository {
  Future<NewsPageResult> fetchPage({
    NewsCategory category = NewsCategory.all,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int pageSize = 15,
  });
}

class FirestoreNewsRepository implements NewsRepository {
  FirestoreNewsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  static const String _collectionName = 'news';

  @override
  Future<NewsPageResult> fetchPage({
    NewsCategory category = NewsCategory.all,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int pageSize = 15,
  }) async {
    // Respeta el límite máximo (50) impuesto por firebase/firestore.rules
    final boundedPageSize = pageSize.clamp(1, 50);

    Query<Map<String, dynamic>> query = _firestore
        .collection(_collectionName)
        .where('is_active', isEqualTo: true);

    if (category.slug != null) {
      query = query.where('category', isEqualTo: category.slug);
    }

    query = query
        .orderBy('published_at', descending: true)
        .limit(boundedPageSize);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;
    final articles = docs
        .map(NewsArticle.fromFirestore)
        .where((article) => article.headline.isNotEmpty)
        .toList(growable: false);

    return NewsPageResult(
      articles: articles,
      lastDocument: docs.isNotEmpty ? docs.last : startAfter,
      hasMore: docs.length == boundedPageSize,
    );
  }
}
