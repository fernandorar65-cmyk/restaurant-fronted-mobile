import 'package:restaurant_fronted_mobile/modules/diners/diner_profile_controller.dart';
import 'package:restaurant_fronted_mobile/modules/diners/types.dart';
import 'package:restaurant_fronted_mobile/modules/orders/types.dart';
import 'package:restaurant_fronted_mobile/stores/diner_store.dart';

const savedProfile = CustomerProfile(
  id: 'c',
  name: 'Ana Ruiz',
  email: 'ana@example.com',
  dietaryPreferences: ['Vegano'],
  allergens: ['Soja', 'Kiwi'],
  marketingOptIn: false,
);

DinerStore signedInDiner() => DinerStore()
  ..startCustomerSession(
    const DinerCustomer(id: 'c', name: 'Ana Ruiz', email: 'ana@example.com'),
    accessToken: 'a',
    refreshToken: 'r',
  );

/// Perfil en memoria: guarda lo que recibe, sin espacios sobrantes.
class FakeDinerProfile {
  CustomerProfile profile = savedProfile;
  final List<CustomerProfileDraft> saved = [];
  Object? loadError;
  Object? visitsError;
  Object? saveError;

  DinerProfileApi get api => DinerProfileApi(
        fetchProfile: (_) async => loadError == null ? profile : throw loadError!,
        fetchVisits: (_) async => visitsError == null ? [_visit('1'), _visit('1'), _visit('2')] : throw visitsError!,
        updateProfile: (_, draft) async {
          if (saveError case final error?) throw error;
          saved.add(draft);
          return profile = profile.copyWith(
            name: draft.name.trim(),
            phone: draft.phone?.trim(),
            allergens: draft.allergens,
            dietaryPreferences: draft.dietaryPreferences,
            marketingOptIn: draft.marketingOptIn,
          );
        },
      );

  CustomerVisit _visit(String site) => CustomerVisit(
        restaurantId: site,
        restaurantName: 'Sede $site',
        currency: 'PEN',
        timezone: null,
        number: '1',
        status: AttentionStatus.closed,
        openedAt: '2026-01-01T12:00:00Z',
        total: 10,
      );
}
