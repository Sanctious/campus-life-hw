import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../data/providers.dart';
import '../../services/image_store.dart';

final eventProvider = StreamProvider.family<CampusEvent?, int>(
  (ref, id) => ref.watch(eventRepositoryProvider).watchEvent(id),
);

final imageStoreProvider = Provider<ImageStore>((ref) => ImageStore());
