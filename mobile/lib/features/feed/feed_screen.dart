import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/constants/ad_config.dart';
import '../../data/models/news_article.dart';
import '../../data/models/news_category.dart';
import '../../data/repositories/news_repository.dart';
import '../categories/category_filter_bar.dart';
import '../settings/legal_screen.dart';
import 'widgets/inline_banner_ad.dart';
import 'widgets/news_card.dart';
import 'widgets/news_skeleton_card.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({
    super.key,
    required this.repository,
    required this.isDarkMode,
    required this.onToggleTheme,
    this.enableAds = true,
  });

  final NewsRepository repository;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  final bool enableAds;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final ScrollController _scrollController = ScrollController();

  NewsCategory _selectedCategory = NewsCategory.all;
  final List<NewsArticle> _articles = <NewsArticle>[];
  DocumentSnapshot<Map<String, dynamic>>? _lastDocument;
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _isLoadingMore || !_hasMore) {
      return;
    }
    final threshold = _scrollController.position.maxScrollExtent - 280;
    if (_scrollController.position.pixels >= threshold) {
      _loadMore();
    }
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isInitialLoading = true;
      _errorMessage = null;
      _lastDocument = null;
      _hasMore = true;
    });

    try {
      final result = await widget.repository.fetchPage(
        category: _selectedCategory,
      );
      if (!mounted) return;
      setState(() {
        _articles
          ..clear()
          ..addAll(result.articles);
        _lastDocument = result.lastDocument;
        _hasMore = result.hasMore;
        _isInitialLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isInitialLoading = false;
        _errorMessage = _formatFriendlyError(error);
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);

    try {
      final result = await widget.repository.fetchPage(
        category: _selectedCategory,
        startAfter: _lastDocument,
      );
      if (!mounted) return;
      setState(() {
        _articles.addAll(result.articles);
        _lastDocument = result.lastDocument;
        _hasMore = result.hasMore;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
    }
  }

  void _onCategoryChanged(NewsCategory category) {
    if (category == _selectedCategory) return;
    setState(() => _selectedCategory = category);
    _loadInitial();
  }

  String _formatFriendlyError(Object error) {
    final text = error.toString();
    if (text.contains('failed-precondition') || text.contains('index')) {
      return 'Firestore está creando el índice para esta consulta. '
          'Asegúrate de crear los índices de firebase/firestore.indexes.json '
          'e intenta de nuevo en unos momentos.';
    }
    if (text.contains('permission-denied')) {
      return 'Permiso denegado por Firestore. Verifica que las reglas de '
          'firebase/firestore.rules estén publicadas en Firebase Console.';
    }
    return 'No pudimos cargar las noticias en este momento. '
        'Revisa tu conexión a internet e intenta nuevamente.';
  }

  List<_FeedItem> _buildFeedItems() {
    final items = <_FeedItem>[];
    for (var i = 0; i < _articles.length; i++) {
      items.add(_FeedItem.article(_articles[i]));
      final isAdSlot =
          widget.enableAds &&
          AdConfig.isSupportedPlatform &&
          (i + 1) % AdConfig.adIntervalCards == 0;
      if (isAdSlot) {
        items.add(const _FeedItem.ad());
      }
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.bolt_rounded,
                color: Colors.white,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Al Grano Perú',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    height: 1.1,
                  ),
                ),
                Text(
                  'Noticias sin clickbait',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: widget.isDarkMode ? 'Modo claro' : 'Modo oscuro',
            onPressed: widget.onToggleTheme,
            icon: Icon(
              widget.isDarkMode
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Acerca de y Legal',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LegalScreen(),
                ),
              );
            },
            icon: const Icon(Icons.info_outline_rounded),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            children: [
              CategoryFilterBar(
                selected: _selectedCategory,
                onSelected: _onCategoryChanged,
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadInitial,
                  child: _buildBody(theme),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_isInitialLoading) {
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => const NewsSkeletonCard(),
      );
    }

    if (_errorMessage != null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 48),
          Icon(
            Icons.cloud_off_rounded,
            size: 56,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'Ups, algo salió mal',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: FilledButton.icon(
              onPressed: _loadInitial,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ),
        ],
      );
    }

    if (_articles.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 56),
          Icon(
            Icons.article_outlined,
            size: 56,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'Aún no hay noticias en ${_selectedCategory.label}',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Desliza hacia abajo para actualizar o prueba con otra categoría.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    final feedItems = _buildFeedItems();
    final extraFooter = _isLoadingMore ? 1 : 0;

    return ListView.separated(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      itemCount: feedItems.length + extraFooter,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index >= feedItems.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final item = feedItems[index];
        if (item.isAd) {
          return const InlineBannerAd();
        }
        return NewsCard(article: item.article!);
      },
    );
  }
}

class _FeedItem {
  const _FeedItem.article(this.article) : isAd = false;
  const _FeedItem.ad()
      : article = null,
        isAd = true;

  final NewsArticle? article;
  final bool isAd;
}
