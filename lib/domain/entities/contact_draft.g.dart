// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'contact_draft.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ContactDraft _$ContactDraftFromJson(Map<String, dynamic> json) =>
    _ContactDraft(
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      company: json['company'] as String?,
      jobTitle: json['jobTitle'] as String?,
      department: json['department'] as String?,
      addressLine: json['addressLine'] as String?,
      city: json['city'] as String?,
      state: json['state'] as String?,
      postalCode: json['postalCode'] as String?,
      country: json['country'] as String?,
    );

Map<String, dynamic> _$ContactDraftToJson(_ContactDraft instance) =>
    <String, dynamic>{
      'firstName': instance.firstName,
      'lastName': instance.lastName,
      'email': instance.email,
      'phone': instance.phone,
      'company': instance.company,
      'jobTitle': instance.jobTitle,
      'department': instance.department,
      'addressLine': instance.addressLine,
      'city': instance.city,
      'state': instance.state,
      'postalCode': instance.postalCode,
      'country': instance.country,
    };
