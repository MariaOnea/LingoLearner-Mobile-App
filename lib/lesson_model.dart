class Lesson {
  final String id;
  final String category;
  final String title;
  final List vocabulary;
  final List activities;

  Lesson({
    required this.id,
    required this.category,
    required this.title,
    required this.vocabulary,
    required this.activities,
  });

  factory Lesson.fromJson(Map<String, dynamic> json) {
    return Lesson(
      id: json['_id'],
      category: json['category'],
      title: json['title'],
      vocabulary: json['vocabulary'] ?? [],
      activities: json['activities'] ?? [],
    );
  }
}
