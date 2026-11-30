import 'package:flutter_test/flutter_test.dart';
import 'package:myportofolio_mobile/models/education.dart';

void main() {
  const requiredFields = {
    'title': 'S1 Sistem Informasi',
    'institution': 'Universitas Indonesia',
    'year': '2025 - Sekarang',
  };

  test(
    'Education parses server fields but sends only writable POST fields',
    () {
      final education = Education.fromJson({
        ...requiredFields,
        'id': 'server-uuid',
        'category': 'cert',
        'category_display': 'Certification',
        'description': 'Description',
        'image_url': 'https://example.com/logo.png',
        'star_count': 2,
        'is_starred': true,
        'starred_by_names': 'Example User',
      });
      expect(education.id, 'server-uuid');
      expect(education.categoryDisplay, 'Certification');
      expect(education.starCount, 2);
      expect(education.isStarred, isTrue);
      expect(education.starredByNames, 'Example User');
      expect(education.toJson(), {
        ...requiredFields,
        'category': 'cert',
        'description': 'Description',
        'image_url': 'https://example.com/logo.png',
      });
    },
  );

  test(
    'Education uses serializer defaults and accepts nullable legacy fields',
    () {
      final omitted = Education.fromJson(requiredFields);
      expect(omitted.id, isNull);
      expect(omitted.category, 'formal');
      expect(omitted.description, '');
      expect(omitted.imageUrl, isNull);
      expect(omitted.starCount, 0);
      expect(omitted.isStarred, isFalse);
      expect(omitted.starredByNames, '');
      final legacy = Education.fromJson({
        ...requiredFields,
        'description': null,
        'image_url': null,
      });
      expect(legacy.description, '');
      expect(legacy.imageUrl, isNull);
      expect(legacy.toJson()['image_url'], isNull);
      expect(
        Education.fromJson({...requiredFields, 'image_url': ''}).imageUrl,
        '',
      );
    },
  );
}
