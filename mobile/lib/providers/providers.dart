import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/auth/token_store.dart';
import '../core/config/app_config.dart';
import '../core/utils/json.dart';
import '../repositories/auth_repository.dart';
import 'auth_provider.dart';

final apiProvider = Provider<ApiClient>((ref) => ApiClient(AppConfig.apiBaseUrl));
final tokenStoreProvider = Provider<TokenStore>((ref) => const TokenStore());

final authRepositoryProvider = Provider((ref) => AuthRepository(ref.watch(apiProvider)));

/// Data of a GET address. Belongs to the signed-in user: another user never sees what was loaded before.
final recordProvider = FutureProvider.autoDispose.family<Json, String>((ref, path) {
  ref.watch(authProvider.select((s) => s.session?.userId));
  return ref.watch(apiProvider).get(path);
});

const latestNotificationsPath = 'notifications/latest';

/// Changes after every change on the server; the open pages listen to it and read their data again.
class DataVersion extends Notifier<int> {
  @override
  int build() => 0;
  void changed() => state++;
}

final dataVersionProvider = NotifierProvider<DataVersion, int>(DataVersion.new);
