import 'package:json_annotation/json_annotation.dart';

part 'project.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Project {
  const Project({
    this.id,
    required this.title,
    required this.description,
    required this.techStack,
    required this.year,
    required this.projectUrl,
    this.projectImageUrl = '',
  });

  @JsonKey(includeToJson: false)
  final int? id;

  final String title;
  final String description;
  final String techStack;
  final int year;
  final String projectUrl;

  @JsonKey(defaultValue: '')
  final String projectImageUrl;

  factory Project.fromJson(Map<String, dynamic> json) =>
      _$ProjectFromJson(json);

  Map<String, dynamic> toJson() => _$ProjectToJson(this);
}
