import 'package:flutter/material.dart';
import '../models/moment.dart';
import '../services/moments_api_service.dart';

enum FeedStatus { initialLoading, ready, error }

class MomentsFeedProvider extends ChangeNotifier {
  final MomentsApiService _api;

  MomentsFeedProvider({MomentsApiService? api})
      : _api = api ?? MomentsApiService() {
    _loadInitial();
  }

  final List<Moment> _moments = [];
  List<Moment> get moments => List.unmodifiable(_moments);

  FeedStatus _status = FeedStatus.initialLoading;
  FeedStatus get status => _status;

  String? _nextTag;

  bool _isLoadingMore = false;
  bool get isLoadingMore => _isLoadingMore;

  bool _hasReachedEnd = false;
  bool get hasReachedEnd => _hasReachedEnd;

  String? errorMessage;

  bool _preloadTriggeredForCurrentPage = false;

  Future<void> _loadInitial() async {
    _status = FeedStatus.initialLoading;
    errorMessage = null;
    notifyListeners();

    try {
      final page = await _api.fetchPage(tag: null);
      _moments.addAll(page.moments);
      _nextTag = page.nextTag;
      _hasReachedEnd = page.nextTag == null;
      _status = FeedStatus.ready;
      _preloadTriggeredForCurrentPage = false;
    } catch (e) {
      _status = FeedStatus.error;
      errorMessage = _friendlyError(e);
    }
    notifyListeners();
  }

  Future<void> retry() => _loadInitial();

  Future<void> refresh() async {
    _moments.clear();
    _nextTag = null;
    _hasReachedEnd = false;
    await _loadInitial();
  }

  void maybePreloadNextPage(int visibleIndex) {
    const preloadTriggerIndex = 4;

    if (_preloadTriggeredForCurrentPage) return;
    if (_hasReachedEnd) return;
    if (_status != FeedStatus.ready) return;
    if (visibleIndex < preloadTriggerIndex) return;

    _preloadTriggeredForCurrentPage = true;
    _loadMore();
  }

  void onScrolledToEnd() {
    if (_hasReachedEnd) return;
    if (_isLoadingMore) return;
    if (_status != FeedStatus.ready) return;
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || _hasReachedEnd) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      final page = await _api.fetchPage(tag: _nextTag);

      final existingIds = _moments.map((m) => m.id).toSet();
      final newOnes =
          page.moments.where((m) => !existingIds.contains(m.id)).toList();

      _moments.addAll(newOnes);
      _nextTag = page.nextTag;
      _hasReachedEnd = page.nextTag == null;
      _preloadTriggeredForCurrentPage = false;
    } catch (e) {
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> retryLoadMore() => _loadMore();

  String _friendlyError(Object e) {
    if (e is MomentsApiException) {
      return 'Couldn\'t load posts (${e.statusCode ?? 'network error'}).';
    }
    return 'Something went wrong. Check your connection.';
  }

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }
}
