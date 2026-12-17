import 'package:freezed_annotation/freezed_annotation.dart';

import 'contact_dto.dart';

part 'users_page_dto.freezed.dart';
part 'users_page_dto.g.dart';

@freezed
abstract class UsersPageDto with _$UsersPageDto {
  const factory UsersPageDto({
    @Default(<ContactDto>[]) List<ContactDto> users,
    @Default(0) int total,
    @Default(0) int skip,
    @Default(0) int limit,
  }) = _UsersPageDto;

  factory UsersPageDto.fromJson(Map<String, dynamic> json) =>
      _$UsersPageDtoFromJson(json);
}
