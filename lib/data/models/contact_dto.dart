import 'package:freezed_annotation/freezed_annotation.dart';

part 'contact_dto.freezed.dart';
part 'contact_dto.g.dart';

@freezed
abstract class ContactDto with _$ContactDto {
  const factory ContactDto({
    int? id,
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
    String? image,
    int? age,
    String? gender,
    String? birthDate,
    CompanyDto? company,
    AddressDto? address,
  }) = _ContactDto;

  factory ContactDto.fromJson(Map<String, dynamic> json) =>
      _$ContactDtoFromJson(json);
}

@freezed
abstract class CompanyDto with _$CompanyDto {
  const factory CompanyDto({
    String? name,
    String? department,
    String? title,
  }) = _CompanyDto;

  factory CompanyDto.fromJson(Map<String, dynamic> json) =>
      _$CompanyDtoFromJson(json);
}

@freezed
abstract class AddressDto with _$AddressDto {
  const factory AddressDto({
    String? address,
    String? city,
    String? state,
    String? postalCode,
    String? country,
  }) = _AddressDto;

  factory AddressDto.fromJson(Map<String, dynamic> json) =>
      _$AddressDtoFromJson(json);
}
