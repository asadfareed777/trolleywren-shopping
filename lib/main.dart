import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/local_store.dart';
import 'state/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      overrides: [localStoreProvider.overrideWithValue(await _openStore())],
      child: const TrolleywrenApp(),
    ),
  );
}

/// Opens saved data. If the platform plugin fails or hangs, the app still starts with an
/// in-memory store (the bag just won't survive a restart) instead of a blank screen.
Future<LocalStore> _openStore() async {
  try {
    final prefs = await SharedPreferences.getInstance().timeout(const Duration(seconds: 3));
    return PrefsStore(prefs);
  } catch (error) {
    debugPrint('Trolleywren: saved data unavailable, using memory only ($error)');
    return InMemoryStore();
  }
}
