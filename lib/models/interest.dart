import 'package:json_annotation/json_annotation.dart';

part 'interest.g.dart';

/// Portfolio interest synchronized with the Django REST Framework API.
@JsonSerializable(fieldRename: FieldRename.snake)
class Interest {
  const Interest({
    required this.title,
    required this.skill,
    this.image = '',
    this.id,
    this.starCount = 0,
    this.isStarred = false,
  });

  factory Interest.fromJson(Map<String, dynamic> json) =>
      _$InterestFromJson(json);

  @JsonKey(includeToJson: false)
  final String? id;
  final String title;
  final String skill;
  @JsonKey(defaultValue: '')
  final String image;
  @JsonKey(includeToJson: false, defaultValue: 0)
  final int starCount;
  @JsonKey(includeToJson: false, defaultValue: false)
  final bool isStarred;

  Map<String, dynamic> toJson() => _$InterestToJson(this);
}
