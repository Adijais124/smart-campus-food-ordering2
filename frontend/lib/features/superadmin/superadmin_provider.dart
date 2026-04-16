// lib/features/superadmin/superadmin_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import '../../core/models/admin_application_model.dart';
import '../../core/models/campus_model.dart';
import '../../core/models/outlet_model.dart';

// Fetches only PENDING applications (main review tab)
final pendingAdminAppsProvider = FutureProvider<List<AdminApplication>>((ref) async {
  final response = await ApiClient.dio.get('/api/admin-applications');
  return (response.data as List)
      .map((app) => AdminApplication.fromJson(app))
      .toList();
});

// Fetches ALL applications regardless of status (history tab)
final allAdminAppsProvider = FutureProvider<List<AdminApplication>>((ref) async {
  final response = await ApiClient.dio.get('/api/admin-applications/all');
  return (response.data as List)
      .map((app) => AdminApplication.fromJson(app))
      .toList();
});

// ---------------------------------------------------------------------------
// CAMPUS MANAGEMENT
// ---------------------------------------------------------------------------

final allCampusesProvider = FutureProvider<List<Campus>>((ref) async {
  final response = await ApiClient.dio.get('/api/campuses');
  return (response.data as List).map((c) => Campus.fromJson(c)).toList();
});

final campusDetailProvider =
    FutureProvider.family<Campus, int>((ref, id) async {
  final response = await ApiClient.dio.get('/api/campuses/$id');
  return Campus.fromJson(response.data);
});

final campusOutletsProvider =
    FutureProvider.family<List<Outlet>, int>((ref, campusId) async {
  final response = await ApiClient.dio.get('/api/campuses/$campusId/outlets');
  // The endpoint returns an object with an 'outlets' key
  final data = response.data;
  final outletList = data is Map ? (data['outlets'] ?? data) : data;
  return (outletList as List).map((o) => Outlet.fromJson(o)).toList();
});

final allOutletsProvider = FutureProvider<List<Outlet>>((ref) async {
  final response = await ApiClient.dio.get('/api/outlets/all');
  return (response.data as List).map((o) => Outlet.fromJson(o)).toList();
});

// Handles approve / reject actions + campus deactivate/reactivate
class SuperAdminNotifier extends Notifier<void> {
  @override
  void build() {}

  Future<void> approveApplication(int id, String tempPassword) async {
    await ApiClient.dio.patch(
      '/api/admin-applications/$id/approve',
      data: {'temporaryPassword': tempPassword},
    );
    ref.invalidate(pendingAdminAppsProvider);
    ref.invalidate(allAdminAppsProvider);
  }

  Future<void> rejectApplication(int id, String reason) async {
    await ApiClient.dio.patch(
      '/api/admin-applications/$id/reject',
      data: {'rejectionReason': reason},
    );
    ref.invalidate(pendingAdminAppsProvider);
    ref.invalidate(allAdminAppsProvider);
  }

  Future<void> deactivateCampus(int campusId) async {
    await ApiClient.dio.post('/api/campuses/$campusId/deactivate');
    ref.invalidate(allCampusesProvider);
    ref.invalidate(campusDetailProvider(campusId));
  }

  Future<void> reactivateCampus(int campusId) async {
    await ApiClient.dio.post('/api/campuses/$campusId/reactivate');
    ref.invalidate(allCampusesProvider);
    ref.invalidate(campusDetailProvider(campusId));
  }

  Future<void> deleteCampus(int campusId) async {
    await ApiClient.dio.delete('/api/campuses/$campusId');
    ref.invalidate(allCampusesProvider);
  }
}

final superAdminProvider = NotifierProvider<SuperAdminNotifier, void>(() {
  return SuperAdminNotifier();
});