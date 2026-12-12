import 'package:drift/drift.dart';

import '../db/app_database.dart';
import 'read_models.dart';

class ProfileRepository {
  ProfileRepository(this._db);

  final AppDatabase _db;

  Stream<ProfileRow?> watchProfile() => watchDatabase(_db, _db.profileDao.profile);

  Future<void> save({
    required String name,
    required String major,
    required String faculty,
    String? studentId,
    String? photoPath,
  }) =>
      _db.profileDao.saveProfile(ProfileTableCompanion(
        name: Value(name),
        major: Value(major),
        faculty: Value(faculty),
        studentId: Value(studentId),
        photoPath: Value(photoPath),
      ));

  /// Used by onboarding: only changes the name, keeps everything else.
  Future<void> saveName(String name) async {
    final current = await _db.profileDao.profile();
    await _db.profileDao.saveProfile(ProfileTableCompanion(
      name: Value(name),
      major: Value(current?.major ?? ''),
      faculty: Value(current?.faculty ?? ''),
      studentId: Value(current?.studentId),
      photoPath: Value(current?.photoPath),
    ));
  }
}
