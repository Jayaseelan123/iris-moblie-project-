import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/constants/team_roles.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';

void main() {
  group('Team Roles & Role Assignment Verification', () {
    test('contains exact 13 canonical roles matching the specification', () {
      const expectedRoles = [
        'Organization Admin',
        'Management',
        'Promoter / Developer',
        'Main Engineer / Zone Manager',
        'Architect / Design Engineer',
        'Site Engineer',
        'Site Supervisor',
        'QA/QC Engineer',
        'Safety Officer',
        'Procurement Manager',
        'Finance/Admin',
        'Subcontractor',
        'Auditor / Client',
      ];

      expect(TeamRoles.all.length, 13);
      expect(TeamRoles.all, expectedRoles);
    });

    test('AppState updates employee role cleanly without breaking state', () {
      final state = AppState();
      state.seedForTest(
        members: [
          Employee(
            id: 'emp-1',
            name: 'Arun Kumar',
            role: 'Site Engineer',
            department: 'Site Execution',
            status: 'active',
            phone: '+91 98765 00000',
            isPresentToday: true,
          ),
        ],
      );
      expect(state.employees.isNotEmpty, true);

      final emp = state.employees.first;
      final originalId = emp.id;

      for (final role in TeamRoles.all) {
        state.updateEmployeeRole(originalId, role);
        final updated = state.employees.firstWhere((e) => e.id == originalId);
        expect(updated.role, role);
      }
    });

    test('Employee model copyWith correctly updates role while preserving other fields', () {
      final emp = Employee(
        id: 'test_emp_001',
        name: 'Arun Kumar',
        role: 'Site Engineer',
        department: 'Site Execution',
        status: 'active',
        phone: '+91 98765 00000',
        isPresentToday: true,
      );

      final updated = emp.copyWith(role: 'Site Supervisor');
      expect(updated.id, 'test_emp_001');
      expect(updated.name, 'Arun Kumar');
      expect(updated.role, 'Site Supervisor');
      expect(updated.phone, '+91 98765 00000');
      expect(updated.isPresentToday, true);
    });
  });
}
