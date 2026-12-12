class CampusItem {
  CampusItem({
    required this.id,
    required this.name,
    required this.category,
    required this.location,
    required this.date,
    required this.description,
    required this.type,
    this.userId,
    this.reporter = 'NUBB Student',
    this.images = const [],
    this.review = 'approved',
    this.reviewMessage = '',
    this.status = 'available',
    this.createdAt,
  });
  final String id,
      name,
      category,
      location,
      description,
      type,
      reporter,
      review,
      reviewMessage,
      status;
  final String? userId;
  final DateTime date;
  final DateTime? createdAt;
  final List<String> images;
}

class Claim {
  Claim({
    required this.id,
    required this.item,
    required this.date,
    required this.explanation,
    this.extra = '',
    this.evidence = const [],
    this.status = 'pending',
    this.reviewMessage = '',
  });
  final String id, explanation, extra, status, reviewMessage;
  final CampusItem item;
  final DateTime date;
  final List<String> evidence;
}

class AppNotice {
  AppNotice(this.key, this.time, {this.read = false, this.id});
  final String key, time;
  final String? id;
  bool read;
}
