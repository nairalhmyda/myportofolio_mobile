import 'package:json_annotation/json_annotation.dart';

part 'experience.g.dart';

enum ExperienceCategory {
  internship('Magang'),
  research('Riset'),
  volunteer('Relawan'),
  @JsonValue('part-time')
  partTime('Paruh waktu'),
  @JsonValue('full-time')
  fullTime('Penuh waktu'),
  freelance('Freelance');

  const ExperienceCategory(this.label);

  final String label;
}

@JsonSerializable(fieldRename: FieldRename.snake)
class Experience {
  const Experience({
    this.id,
    required this.title,
    required this.description,
    required this.category,
    this.categoryDisplay = '',
    this.thumbnail,
    this.startedAt,
    this.endedAt,
    this.isOngoing = true,
    this.starCount = 0,
    this.isStarred = false,
    this.starredByNames = const [],
  });

  factory Experience.fromJson(Map<String, dynamic> json) =>
      _$ExperienceFromJson(json);

  Map<String, dynamic> toJson() => _$ExperienceToJson(this);

  @JsonKey(includeToJson: false)
  final String? id;
  final String title;
  final String description;
  final ExperienceCategory category;

  @JsonKey(includeToJson: false, defaultValue: '')
  final String categoryDisplay;
  final String? thumbnail;

  @JsonKey(includeToJson: false)
  final DateTime? startedAt;

  @JsonKey(toJson: _dateToJson, includeIfNull: true)
  final DateTime? endedAt;

  @JsonKey(includeToJson: false, defaultValue: true)
  final bool isOngoing;

  @JsonKey(includeToJson: false, defaultValue: 0)
  final int starCount;

  @JsonKey(includeToJson: false, defaultValue: false)
  final bool isStarred;

  @JsonKey(includeToJson: false)
  final List<String> starredByNames;

  static String? _dateToJson(DateTime? date) => date?.toUtc().toIso8601String();
}
