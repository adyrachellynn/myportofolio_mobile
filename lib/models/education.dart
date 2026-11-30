import 'package:json_annotation/json_annotation.dart';

part 'education.g.dart';

/// Education data returned by the Django REST Framework serializer.
@JsonSerializable(fieldRename: FieldRename.snake)
class Education {
  const Education({
    this.id,
    required this.title,
    required this.institution,
    required this.year,
    this.category = 'formal',
    this.description = '',
    this.imageUrl,
    this.categoryDisplay,
    this.starCount = 0,
    this.isStarred = false,
    this.starredByNames = '',
  });

  factory Education.fromJson(Map<String, dynamic> json) =>
      _$EducationFromJson(json);

  @JsonKey(includeToJson: false)
  final String? id;
  final String title;
  final String institution;
  final String year;
  final String category;

  /// Legacy GET responses may contain null; POST normalizes it to an empty string.
  @JsonKey(defaultValue: '')
  final String description;
  final String? imageUrl;

  @JsonKey(includeToJson: false)
  final String? categoryDisplay;
  @JsonKey(includeToJson: false)
  final int starCount;
  @JsonKey(includeToJson: false)
  final bool isStarred;
  @JsonKey(includeToJson: false)
  final String starredByNames;

  Map<String, dynamic> toJson() => _$EducationToJson(this);
}
