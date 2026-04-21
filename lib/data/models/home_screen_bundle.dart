import 'vsmov_movie_item.dart';
import 'vsmov_pagination.dart';

/// Kết quả gom một lần cho màn Trang chủ (latest + trending song song).
class HomeScreenBundle {
  const HomeScreenBundle({
    required this.latest,
    this.trendingItems,
    this.trendingPagination,
  });

  final List<VsmovMovieItem> latest;
  final List<VsmovMovieItem>? trendingItems;
  final VsmovPagination? trendingPagination;
}
