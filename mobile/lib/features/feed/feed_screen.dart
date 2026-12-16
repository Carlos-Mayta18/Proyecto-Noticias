import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/constants/ad_config.dart';
import '../../core/widgets/peru_brand_widgets.dart';
import '../../data/models/news_article.dart';
import '../../data/models/news_category.dart';
import '../../data/repositories/news_repository.dart';
import '../alerts/alerts_screen.dart';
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
      return 'Firestore está preparando el índice para esta categoría. '
          'Espera un momento e intenta de nuevo.';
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
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight + 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SafeArea(
              bottom: false,
              child: PeruFlagRibbon(height: 3.5),
            ),
            Expanded(
              child: AppBar(
                primary: false,
                title: Row(
                  children: [
                    const PeruBrandMark(size: 36),
                    const SizedBox(width: 11),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Al Grano Perú',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18.5,
                            letterSpacing: -0.3,
                            height: 1.05,
                          ),
                        ),
                        Text(
                          'Noticias en 3 puntos, sin clickbait',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    tooltip: 'Alertas por sector',
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AlertsScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.notifications_active_outlined),
                  ),
                  IconButton(
                    tooltip: 'Actualizar noticias',
                    onPressed: _loadInitial,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  IconButton(
                    tooltip: widget.isDarkMode ? 'Modo claro' : 'Modo oscuro',
                    onPressed: widget.onToggleTheme,
                    icon: Icon(
                      widget.isDarkMode
                          ? Icons.wb_sunny_rounded
                          : Icons.nightlight_round,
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
            ),
          ],
        ),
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
                  color: PeruColors.crimson,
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

  Widget _buildGreetingHeader(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      buildPeruGreeting(),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${buildSpanishTodayLabel()} · ${_selectedCategory.subtitle}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: PeruColors.crimson.withValues(
                    alpha: isDark ? 0.28 : 0.1,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${_articles.length} ${_articles.length == 1 ? 'nota' : 'notas'}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isDark ? Colors.white : PeruColors.crimson,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const AndeanAccentStrip(height: 7),
        ],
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
          const SizedBox(height: 44),
          Center(
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: PeruColors.crimson.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                size: 44,
                color: PeruColors.crimson,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Ups, no pudimos cargar el resumen',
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
          const SizedBox(height: 52),
          Center(
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _selectedCategory.color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _selectedCategory.icon,
                size: 44,
                color: _selectedCategory.color,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Aún no hay notas en ${_selectedCategory.label}',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Desliza hacia abajo para actualizar o explora otra sección del Perú.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    final feedItems = _buildFeedItems();
    // +1 para el banner de saludo arriba, +1 opcional para spinner de carga
    final totalCount = 1 + feedItems.length + (_isLoadingMore ? 1 : 0);

    return ListView.separated(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      itemCount: totalCount,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == 0) {
          return _buildGreetingHeader(theme);
        }

        final itemIndex = index - 1;
        if (itemIndex >= feedItems.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final item = feedItems[itemIndex];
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
