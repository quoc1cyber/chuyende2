/// Thể loại / quốc gia (API trả `data.items`).
class VsmovFilterOption {
  const VsmovFilterOption({
    required this.id,
    required this.name,
    required this.slug,
  });

  final int id;
  final String name;
  final String slug;

  factory VsmovFilterOption.fromJson(Map<String, dynamic> json) {
    return VsmovFilterOption(
      id: json['_id'] is int ? json['_id'] as int : int.tryParse('${json['_id']}') ?? 0,
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
    );
  }
}
