class Project {
  const Project({
    required this.id,
    required this.name,
    this.description,
    this.isArchived = false,
  });

  final String id;
  final String name;
  final String? description;
  final bool isArchived;

  factory Project.fromJson(Map<String, dynamic> json) {
    return Project(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      isArchived: json['isArchived'] as bool? ?? false,
    );
  }
}
