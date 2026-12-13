import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../data/providers.dart';

final profileProvider = StreamProvider<ProfileRow?>(
  (ref) => ref.watch(profileRepositoryProvider).watchProfile(),
);
