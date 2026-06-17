import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/moments_feed_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/moment_card.dart';

class MomentsFeedScreen extends StatelessWidget {
  const MomentsFeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => MomentsFeedProvider(),
      child: const _FeedBody(),
    );
  }
}

class _FeedBody extends StatefulWidget {
  const _FeedBody();

  @override
  State<_FeedBody> createState() => _FeedBodyState();
}

class _FeedBodyState extends State<_FeedBody> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      context.read<MomentsFeedProvider>().onScrolledToEnd();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceMuted,
      appBar: AppBar(title: const Text('Moments')),
      body: Consumer<MomentsFeedProvider>(
        builder: (context, feed, _) {
          if (feed.status == FeedStatus.initialLoading) {
            return const _InitialLoader();
          }

          if (feed.status == FeedStatus.error && feed.moments.isEmpty) {
            return _FullScreenError(
              message: feed.errorMessage ?? 'Something went wrong.',
              onRetry: feed.retry,
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: feed.refresh,
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(vertical: 12),
              itemCount: feed.moments.length + (_needsFooter(feed) ? 1 : 0),
              itemBuilder: (context, index) {
                if (index < feed.moments.length) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    feed.maybePreloadNextPage(index);
                  });
                  return MomentCard(moment: feed.moments[index]);
                }
                return _Footer(feed: feed);
              },
            ),
          );
        },
      ),
    );
  }

  bool _needsFooter(MomentsFeedProvider feed) =>
      feed.isLoadingMore || feed.hasReachedEnd || feed.errorMessage != null;
}

class _Footer extends StatelessWidget {
  final MomentsFeedProvider feed;
  const _Footer({required this.feed});

  @override
  Widget build(BuildContext context) {
    if (feed.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(
                strokeWidth: 2.6, color: AppColors.primary),
          ),
        ),
      );
    }

    if (feed.hasReachedEnd) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text('You\'re all caught up',
              style: TextStyle(color: AppColors.textTertiary, fontSize: 12.5)),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: TextButton(
          onPressed: feed.retryLoadMore,
          child: const Text('Check for new posts',
              style: TextStyle(color: AppColors.primaryDark, fontSize: 13)),
        ),
      ),
    );
  }
}

class _InitialLoader extends StatelessWidget {
  const _InitialLoader();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: 4,
      itemBuilder: (_, __) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        height: 280,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
                strokeWidth: 2.4, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}

class _FullScreenError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _FullScreenError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 48, color: AppColors.textTertiary),
            const SizedBox(height: 16),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 14)),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
