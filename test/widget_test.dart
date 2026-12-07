// Tes dasar EcoBank.

import 'package:flutter_test/flutter_test.dart';

import 'package:mobile_apps/data/app_state.dart';
import 'package:mobile_apps/data/models.dart';
import 'package:mobile_apps/main.dart';
import 'package:mobile_apps/utils.dart';

void main() {
  testWidgets('Tanpa konfigurasi Supabase muncul panduan setup', (tester) async {
    await tester.pumpWidget(EcoBankApp(state: AppState()));
    expect(find.text('Database belum tersambung'), findsOneWidget);
  });

  test('Format rupiah, kg, dan inisial', () {
    expect(rupiah(28020), 'Rp28.020');
    expect(kg(5.4), '5,4');
    expect(inisialDari('Budi Santoso'), 'BS');
    expect(AppState.emailDari('0812-3456-7890'), '081234567890@ecobank.app');
  });
}
