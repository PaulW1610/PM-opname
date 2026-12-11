import 'package:flutter_test/flutter_test.dart';
import 'package:photo_organizer_app/services/dossier_photo_store.dart';

/// De fotonummering moet dóórlopen als een dossier opnieuw wordt geopend;
/// daarvoor lezen we het volgnummer terug uit de bestandsnaam.
void main() {
  test('volgnummer wordt gelezen uit naam met label', () {
    expect(
      DossierPhotoStore.sequenceFromFilename(
          '/x/fotos_cache/1018TA_102/1018TA_102_0031_CVPLAATJE.jpg'),
      31,
    );
  });

  test('volgnummer wordt gelezen uit naam zonder label', () {
    expect(
      DossierPhotoStore.sequenceFromFilename('1018TA_102_0007.jpg'),
      7,
    );
  });

  test('prefix met vier cijfers in een ander segment leidt niet af', () {
    // "2101" is het postcode-cijferdeel, geen volgnummer: alleen het laatste
    // of één-na-laatste segment telt.
    expect(
      DossierPhotoStore.sequenceFromFilename('2101HL_53_0012_VOORGEVEL.jpeg'),
      12,
    );
  });

  test('geen volgnummer in de naam → null', () {
    expect(DossierPhotoStore.sequenceFromFilename('IMG_1234.HEIC'), 1234,
        reason: 'IMG_1234 heeft wél een 4-cijferig laatste segment');
    expect(DossierPhotoStore.sequenceFromFilename('losse_foto.jpg'), isNull);
    expect(DossierPhotoStore.sequenceFromFilename('0031.jpg'), 31);
  });
}
