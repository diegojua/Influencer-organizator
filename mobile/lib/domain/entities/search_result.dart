class AssetSearchResult {
  const AssetSearchResult({
    required this.assetId,
    required this.score,
    required this.title,
  });

  final String assetId;
  final double score;
  final String title;

  factory AssetSearchResult.fromJson(Map<String, dynamic> json) {
    return AssetSearchResult(
      assetId: json['assetId'] as String,
      score: (json['score'] as num).toDouble(),
      title: json['title'] as String,
    );
  }
}
