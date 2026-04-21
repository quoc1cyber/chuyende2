class VsmovPagination {
  const VsmovPagination({
    required this.totalItems,
    required this.currentPage,
    required this.totalPages,
    required this.itemsPerPage,
  });

  final int totalItems;
  final int currentPage;
  final int totalPages;
  final int itemsPerPage;

  static VsmovPagination? tryParse(Map<String, dynamic>? json) {
    if (json == null) return null;
    return VsmovPagination(
      totalItems: _asInt(json['totalItems']),
      currentPage: _asInt(json['currentPage']),
      totalPages: _asInt(json['totalPages']),
      itemsPerPage: _asInt(json['totalItemsPerPage']),
    );
  }

  static int _asInt(Object? v) {
    if (v is int) return v;
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }
}
