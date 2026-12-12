import 'package:drift/drift.dart';

import '../app_database.dart';

part 'profile_dao.g.dart';

@DriftAccessor(tables: [ProfileTable])
class ProfileDao extends DatabaseAccessor<AppDatabase> with _$ProfileDaoMixin {
  ProfileDao(super.db);

  static const int rowId = 1;

  Future<ProfileRow?> profile() =>
      (select(profileTable)..where((p) => p.id.equals(rowId))).getSingleOrNull();

  /// Inserts or replaces the single profile row.
  Future<void> saveProfile(ProfileTableCompanion entry) =>
      into(profileTable).insertOnConflictUpdate(entry.copyWith(id: const Value(rowId)));
}
