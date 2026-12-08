import 'package:flutter/material.dart';

import '../../../core/widgets/app_page_bar.dart';
import '../../auth/data/repositories/AuthRepo.dart';
import '../data/admin_repository.dart';

/// Admin dashboard placeholder page wired by `AppRoutes.adminDashboard`.
class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({
    required this.repository,
    required this.authRepo,
    super.key,
  });

  final AdminRepository repository;
  final AuthRepo authRepo;

  @override
  Widget build(BuildContext context) {
    return const AppPageScaffold(
      body: Column(
        children: [
          AppPageBar(title: 'Quản trị hệ thống'),
          Expanded(
            child: Center(
              child: Text('Bảng điều khiển quản trị viên'),
            ),
          ),
        ],
      ),
    );
  }
}
