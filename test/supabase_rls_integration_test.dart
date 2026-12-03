import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _url = String.fromEnvironment('SUPABASE_URL');
const _publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

void main() {
  final emailA = Platform.environment['RLS_USER_A_EMAIL'];
  final passwordA = Platform.environment['RLS_USER_A_PASSWORD'];
  final emailB = Platform.environment['RLS_USER_B_EMAIL'];
  final passwordB = Platform.environment['RLS_USER_B_PASSWORD'];
  final skipReason =
      _url.isEmpty ||
          _publishableKey.isEmpty ||
          emailA == null ||
          passwordA == null ||
          emailB == null ||
          passwordB == null
      ? 'Configura dos cuentas de prueba y supabase.local.json.'
      : null;

  test('dos usuarios no pueden leer ni escribir datos o fotos de otra finca', () async {
    final clientA = SupabaseClient(_url, _publishableKey);
    final clientB = SupabaseClient(_url, _publishableKey);
    String? animalId;
    String? animalBId;
    String? photoPath;
    final productionIds = <String>[];
    final vaccineIds = <String>[];
    final financeIds = <String>[];

    try {
      await clientA.auth.signInWithPassword(
        email: emailA!,
        password: passwordA!,
      );
      await clientB.auth.signInWithPassword(
        email: emailB!,
        password: passwordB!,
      );

      final farmA = await clientA.from('fincas').select('id').single();
      final farmB = await clientB.from('fincas').select('id').single();
      final fincaAId = farmA['id'] as String;
      final fincaBId = farmB['id'] as String;
      expect(fincaAId, isNot(fincaBId));

      final profileAId = clientA.auth.currentUser!.id;
      final hiddenProfile = await clientB
          .from('perfiles')
          .select('id')
          .eq('id', profileAId);
      final hiddenFarm = await clientB
          .from('fincas')
          .select('id')
          .eq('id', fincaAId);
      expect(hiddenProfile, isEmpty);
      expect(hiddenFarm, isEmpty);
      final changedProfile = await clientB
          .from('perfiles')
          .update({'nombre_completo': 'Changed by B'})
          .eq('id', profileAId)
          .select('id');
      final changedFarm = await clientB
          .from('fincas')
          .update({'nombre': 'Changed by B'})
          .eq('id', fincaAId)
          .select('id');
      expect(changedProfile, isEmpty);
      expect(changedFarm, isEmpty);

      await expectLater(
        clientB.from('perfiles').insert({
          'id': profileAId,
          'nombre_completo': 'Unauthorized',
        }),
        throwsA(isA<PostgrestException>()),
      );
      await expectLater(
        clientB.from('fincas').insert({
          'owner_user_id': profileAId,
          'nombre': 'Unauthorized',
        }),
        throwsA(isA<PostgrestException>()),
      );
      await expectLater(
        clientB.from('perfiles').delete().eq('id', profileAId),
        throwsA(isA<PostgrestException>()),
      );
      await expectLater(
        clientB.from('fincas').delete().eq('id', fincaAId),
        throwsA(isA<PostgrestException>()),
      );

      final code = 'RLS-${DateTime.now().microsecondsSinceEpoch}';
      final animal = await clientA
          .from('animales')
          .insert({
            'finca_id': fincaAId,
            'codigo': code,
            'nombre': 'RLS isolation test',
            'tipo': 'Leche',
            'raza': 'Prueba',
            'sexo': 'Hembra',
            'fecha_nacimiento': '2020-01-01',
          })
          .select('id')
          .single();
      animalId = animal['id'] as String;

      final animalB = await clientB
          .from('animales')
          .insert({
            'finca_id': fincaBId,
            'codigo': '$code-B',
            'nombre': 'RLS own-row test',
            'tipo': 'Leche',
            'raza': 'Prueba',
            'sexo': 'Hembra',
            'fecha_nacimiento': '2020-01-01',
          })
          .select('id')
          .single();
      animalBId = animalB['id'] as String;

      await expectLater(
        clientB
            .from('animales')
            .update({'finca_id': fincaAId})
            .eq('id', animalBId)
            .select('id'),
        throwsA(
          isA<PostgrestException>().having(
            (error) => error.code,
            'SQLSTATE',
            '42501',
          ),
        ),
      );
      final animalBAfterRejectedTransfer = await clientB
          .from('animales')
          .select('finca_id')
          .eq('id', animalBId)
          .single();
      expect(animalBAfterRejectedTransfer['finca_id'], fincaBId);

      final production = await clientA
          .from('producciones')
          .insert({
            'finca_id': fincaAId,
            'animal_id': animalId,
            'fecha': '2026-01-01',
            'turno': 'Mañana',
            'litros': 1,
          })
          .select('id')
          .single();
      productionIds.add(production['id'] as String);

      final vaccine = await clientA
          .from('vacunas')
          .insert({
            'finca_id': fincaAId,
            'animal_id': animalId,
            'tipo': 'RLS test',
            'fecha_aplicacion': '2026-01-01',
            'proxima_fecha': '2027-01-01',
          })
          .select('id')
          .single();
      vaccineIds.add(vaccine['id'] as String);

      final finance = await clientA
          .from('finanzas')
          .insert({
            'finca_id': fincaAId,
            'fecha': '2026-01-01',
            'tipo': 'Gasto',
            'categoria': 'RLS test',
            'monto': 1,
          })
          .select('id')
          .single();
      financeIds.add(finance['id'] as String);

      final hiddenAnimals = await clientB
          .from('animales')
          .select('id')
          .eq('id', animalId);
      expect(hiddenAnimals, isEmpty);

      final hiddenProduction = await clientB
          .from('producciones')
          .select('id')
          .eq('id', productionIds.single);
      final hiddenVaccine = await clientB
          .from('vacunas')
          .select('id')
          .eq('id', vaccineIds.single);
      final hiddenFinance = await clientB
          .from('finanzas')
          .select('id')
          .eq('id', financeIds.single);
      expect(hiddenProduction, isEmpty);
      expect(hiddenVaccine, isEmpty);
      expect(hiddenFinance, isEmpty);

      await expectLater(
        clientB.from('animales').insert({
          'finca_id': fincaAId,
          'codigo': '$code-B',
          'nombre': 'Unauthorized',
          'tipo': 'Leche',
          'raza': 'Prueba',
          'sexo': 'Hembra',
          'fecha_nacimiento': '2020-01-01',
        }),
        throwsA(isA<PostgrestException>()),
      );

      await expectLater(
        clientB.from('finanzas').insert({
          'finca_id': fincaAId,
          'fecha': '2026-01-01',
          'tipo': 'Gasto',
          'categoria': 'Unauthorized',
          'monto': 1,
        }),
        throwsA(isA<PostgrestException>()),
      );

      await expectLater(
        clientB.from('producciones').insert({
          'finca_id': fincaBId,
          'animal_id': animalId,
          'fecha': '2026-01-01',
          'turno': 'Mañana',
          'litros': 1,
        }),
        throwsA(isA<PostgrestException>()),
      );

      await expectLater(
        clientB.from('vacunas').insert({
          'finca_id': fincaBId,
          'animal_id': animalId,
          'tipo': 'Unauthorized',
          'fecha_aplicacion': '2026-01-01',
        }),
        throwsA(isA<PostgrestException>()),
      );

      final updatedByB = await clientB
          .from('animales')
          .update({'nombre': 'Changed by B'})
          .eq('id', animalId)
          .select('id');
      expect(updatedByB, isEmpty);

      final deletedByB = await clientB
          .from('animales')
          .delete()
          .eq('id', animalId)
          .select('id');
      expect(deletedByB, isEmpty);

      for (final entry in [
        ('producciones', productionIds.single),
        ('vacunas', vaccineIds.single),
        ('finanzas', financeIds.single),
      ]) {
        final updated = await clientB
            .from(entry.$1)
            .update({'updated_at': DateTime.now().toIso8601String()})
            .eq('id', entry.$2)
            .select('id');
        final deleted = await clientB
            .from(entry.$1)
            .delete()
            .eq('id', entry.$2)
            .select('id');
        expect(updated, isEmpty);
        expect(deleted, isEmpty);
      }

      photoPath =
          '$fincaAId/$animalId/${DateTime.now().microsecondsSinceEpoch}.png';
      final imageBytes = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
      await clientA.storage
          .from('animal-photos')
          .uploadBinary(
            photoPath,
            imageBytes,
            fileOptions: const FileOptions(
              contentType: 'image/png',
              upsert: false,
            ),
          );

      await expectLater(
        clientB.storage.from('animal-photos').download(photoPath),
        throwsA(anything),
      );
      try {
        await clientB.storage.from('animal-photos').remove([photoPath]);
      } on Exception {
        // A denied delete may be reported as an error or as zero deleted rows.
      }
      final photoStillExists = await clientA.storage
          .from('animal-photos')
          .download(photoPath);
      expect(photoStillExists, isNotEmpty);
      await expectLater(
        clientB.storage
            .from('animal-photos')
            .uploadBinary(
              '$fincaAId/$animalId/unauthorized.png',
              imageBytes,
              fileOptions: const FileOptions(
                contentType: 'image/png',
                upsert: false,
              ),
            ),
        throwsA(anything),
      );
    } finally {
      if (photoPath != null) {
        await clientA.storage.from('animal-photos').remove([photoPath]);
      }
      for (final id in productionIds) {
        await clientA.from('producciones').delete().eq('id', id);
      }
      for (final id in vaccineIds) {
        await clientA.from('vacunas').delete().eq('id', id);
      }
      for (final id in financeIds) {
        await clientA.from('finanzas').delete().eq('id', id);
      }
      if (animalBId != null) {
        await clientB.from('animales').delete().eq('id', animalBId);
      }
      if (animalId != null) {
        await clientA.from('animales').delete().eq('id', animalId);
      }
      await clientA.auth.signOut();
      await clientB.auth.signOut();
      clientA.dispose();
      clientB.dispose();
    }
  }, skip: skipReason);
}
