class AudioModel {
  final String id;
  final String title;
  final String? titleAr;
  final String? description;
  final String fileUrl;
  final String? duration;
  final String? fileSize;
  final int plays;
  final int downloads;
  final String? categoryId;
  final String? categoryName;

  AudioModel({
    required this.id,
    required this.title,
    this.titleAr,
    this.description,
    required this.fileUrl,
    this.duration,
    this.fileSize,
    this.plays = 0,
    this.downloads = 0,
    this.categoryId,
    this.categoryName,
  });

  factory AudioModel.fromJson(Map<String, dynamic> json) {
    return AudioModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      titleAr: json['title_ar'],
      description: json['description'],
      fileUrl: json['file_url'] ?? '',
      duration: json['duration'],
      fileSize: json['file_size'],
      plays: json['plays'] ?? 0,
      downloads: json['downloads'] ?? 0,
      categoryId: json['category_id'],
      categoryName: json['categories']?['name'],
    );
  }
}
