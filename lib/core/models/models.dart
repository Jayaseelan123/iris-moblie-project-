import 'json_values.dart';

enum UserRole {
  organizationAdmin,
  projectManager,
  siteManager,
  financeManager,
  storeManager,
  teamMember;

  String get displayName {
    switch (this) {
      case UserRole.organizationAdmin:
        return 'Organization Admin';
      case UserRole.projectManager:
        return 'Project Manager';
      case UserRole.siteManager:
        return 'Site Manager';
      case UserRole.financeManager:
        return 'Finance Manager';
      case UserRole.storeManager:
        return 'Store Manager';
      case UserRole.teamMember:
        return 'Team Member';
    }
  }

  String get shortCode {
    switch (this) {
      case UserRole.organizationAdmin:
        return 'OA';
      case UserRole.projectManager:
        return 'PM';
      case UserRole.siteManager:
        return 'SM';
      case UserRole.financeManager:
        return 'FM';
      case UserRole.storeManager:
        return 'STM';
      case UserRole.teamMember:
        return 'TM';
    }
  }

  bool get isOrgAdmin => this == UserRole.organizationAdmin;
  bool get isTeamMember => this != UserRole.organizationAdmin;
}

class UserProfile {
  final String id;
  final String email;
  final String fullName;
  final UserRole role;
  final String organizationName;
  final String? organizationId;
  final String? avatarUrl;

  UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.organizationName,
    this.organizationId,
    this.avatarUrl,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    UserRole parsedRole = UserRole.teamMember;
    final roleStr = (json['role'] ?? '').toString().toLowerCase();

    // Roles are never inferred from the email address.
    if (roleStr.contains('org_admin') ||
        roleStr.contains('organisation admin') ||
        roleStr.contains('organization admin') ||
        roleStr.contains('owner')) {
      parsedRole = UserRole.organizationAdmin;
    } else if (roleStr.contains('site') || roleStr.contains('field')) {
      parsedRole = UserRole.siteManager;
    } else if (roleStr.contains('finance')) {
      parsedRole = UserRole.financeManager;
    } else if (roleStr.contains('store') ||
        roleStr.contains('inventory') ||
        roleStr.contains('procurement')) {
      parsedRole = UserRole.storeManager;
    } else if (roleStr.contains('Project') ||
        roleStr.contains('pm') ||
        roleStr.contains('main engineer')) {
      parsedRole = UserRole.projectManager;
    } else {
      parsedRole = UserRole.teamMember;
    }

    return UserProfile(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      fullName: json['fullName'] ?? json['full_name'] ?? 'User',
      role: parsedRole,
      organizationName:
          json['organizationName'] ?? json['organization_name'] ?? '',
      organizationId: json['organizationId'] ?? json['organization_id'],
      avatarUrl: json['avatarUrl'] ?? json['avatar_url'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'fullName': fullName,
    'role': role.displayName,
    'organizationName': organizationName,
    'organizationId': organizationId,
    'avatarUrl': avatarUrl,
  };
}

class Project {
  final String id;
  final String name;
  final String location;
  final double progress; // 0.0 to 1.0, meaningful only when progressTracked
  final bool progressTracked;
  final String status; // Active, Ongoing, Delayed, Completed
  final String startDate;
  final String endDate;
  final String value; // formatted contract value
  final double? contractValue;
  final String clientName;
  final String organizationId;
  final String manager;
  final String description;
  final int totalTasks;
  final int completedTasks;
  final String syncStatus; // 'synced', 'pending', 'failed'

  Project({
    required this.id,
    required this.name,
    required this.location,
    required this.progress,
    required this.status,
    required this.startDate,
    required this.endDate,
    required this.value,
    required this.manager,
    required this.description,
    this.progressTracked = true,
    this.contractValue,
    this.clientName = '',
    this.organizationId = '',
    this.totalTasks = 0,
    this.completedTasks = 0,
    this.syncStatus = 'synced',
  });

  int get progressPercent => (progress * 100).round();

  /// Progress text for the UI; never shows a number that was not recorded.
  String get progressLabel =>
      progressTracked ? '$progressPercent%' : 'Not tracked';

  Project copyWith({
    String? id,
    String? name,
    String? location,
    double? progress,
    bool? progressTracked,
    String? status,
    String? startDate,
    String? endDate,
    String? value,
    double? contractValue,
    String? clientName,
    String? organizationId,
    String? manager,
    String? description,
    int? totalTasks,
    int? completedTasks,
    String? syncStatus,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      progress: progress ?? this.progress,
      progressTracked: progressTracked ?? this.progressTracked,
      status: status ?? this.status,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      value: value ?? this.value,
      contractValue: contractValue ?? this.contractValue,
      clientName: clientName ?? this.clientName,
      organizationId: organizationId ?? this.organizationId,
      manager: manager ?? this.manager,
      description: description ?? this.description,
      totalTasks: totalTasks ?? this.totalTasks,
      completedTasks: completedTasks ?? this.completedTasks,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  /// Maps a `Projects` row. Columns that the database does not hold
  /// (progress, manager, description) are reported as not recorded.
  factory Project.fromJson(Map<String, dynamic> json) {
    final rawProgress = jsonDouble(
      json['progress'] ?? json['progress_percent'],
    );
    final progress = rawProgress == null
        ? 0.0
        : (rawProgress > 1.0 ? rawProgress / 100.0 : rawProgress).clamp(
            0.0,
            1.0,
          );

    final contract = jsonDouble(json['contract_value']);

    String date(dynamic value) => jsonText(value, 'Not set').split('T').first;

    return Project(
      id: jsonText(json['id']),
      name: jsonText(json['name'], 'Unnamed Project'),
      location: jsonText(json['location'], 'Location not recorded'),
      progress: progress,
      progressTracked: rawProgress != null,
      status: jsonText(json['status'], 'unknown'),
      startDate: date(json['start_date'] ?? json['startDate']),
      endDate: date(json['target_end_date'] ?? json['endDate']),
      value: contract != null
          ? formatInr(contract)
          : jsonText(json['contract_value'] ?? json['value'], 'Not recorded'),
      contractValue: contract,
      clientName: jsonText(json['client_name']),
      organizationId: jsonText(json['organization_id']),
      manager: jsonText(json['manager'], 'Not assigned'),
      description: jsonText(json['description']),
      totalTasks: (jsonDouble(json['totalTasks']) ?? 0).round(),
      completedTasks: (jsonDouble(json['completedTasks']) ?? 0).round(),
      syncStatus: jsonText(json['syncStatus'], 'synced'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'location': location,
    if (progressTracked) 'progress': progress,
    'status': status,
    'startDate': startDate,
    'endDate': endDate,
    'value': value,
    'contract_value': contractValue,
    'client_name': clientName,
    'organization_id': organizationId,
    'manager': manager,
    'description': description,
    'totalTasks': totalTasks,
    'completedTasks': completedTasks,
    'syncStatus': syncStatus,
  };
}

class SiteItem {
  final String id;
  final String name;
  final String projectId;
  final String projectName;
  final String location;
  final String supervisor;
  final double progress;
  final int activeWorkers; // present on the latest attendance date
  final String status;
  final String gpsCoordinates;
  final String lastUpdated; // latest daily report, or 'No reports'
  final DateTime? lastReportDate;
  final String timezone;

  SiteItem({
    required this.id,
    required this.name,
    required this.projectId,
    required this.projectName,
    required this.location,
    required this.supervisor,
    required this.progress,
    required this.activeWorkers,
    required this.status,
    required this.gpsCoordinates,
    required this.lastUpdated,
    this.lastReportDate,
    this.timezone = 'UTC',
  });

  int get progressPercent => (progress * 100).round();

  SiteItem copyWith({
    int? activeWorkers,
    String? lastUpdated,
    DateTime? lastReportDate,
  }) {
    return SiteItem(
      id: id,
      name: name,
      projectId: projectId,
      projectName: projectName,
      location: location,
      supervisor: supervisor,
      progress: progress,
      activeWorkers: activeWorkers ?? this.activeWorkers,
      status: status,
      gpsCoordinates: gpsCoordinates,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      lastReportDate: lastReportDate ?? this.lastReportDate,
      timezone: timezone,
    );
  }

  /// Maps a `sites` row, optionally with the embedded `Projects` relation.
  factory SiteItem.fromJson(Map<String, dynamic> json) {
    final embedded = jsonNested(json, 'projects', 'name');
    return SiteItem(
      id: jsonText(json['id']),
      name: jsonText(json['name'], 'Unnamed site'),
      projectId: jsonText(json['project_id'] ?? json['projectId']),
      projectName: embedded.isNotEmpty
          ? embedded
          : jsonText(json['project_name'] ?? json['projectName']),
      location: jsonText(json['location'], 'Location not recorded'),
      supervisor: jsonText(json['supervisor']),
      progress: jsonDouble(json['progress']) ?? 0.0,
      activeWorkers: (jsonDouble(json['activeWorkers']) ?? 0).round(),
      status: jsonText(json['status'], 'unknown'),
      gpsCoordinates: jsonText(json['gps']),
      lastUpdated: jsonText(json['lastUpdated'], 'No reports'),
      timezone: jsonText(json['timezone'], 'UTC'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'project_id': projectId,
    'project_name': projectName,
    'location': location,
    'supervisor': supervisor,
    'progress': progress,
    'active_workers': activeWorkers,
    'status': status,
    'gps_coordinates': gpsCoordinates,
    'last_updated': lastUpdated,
    'timezone': timezone,
  };
}

class TaskItem {
  final String id;
  final String title;
  final String projectName;
  final String dueDate;
  final String status; // 'In Progress', 'Pending', 'Completed', 'Overdue'
  final String priority; // 'High', 'Medium', 'Low'
  final String assignedTo;
  bool isCompleted;

  TaskItem({
    required this.id,
    required this.title,
    required this.projectName,
    required this.dueDate,
    required this.status,
    required this.priority,
    required this.assignedTo,
    this.isCompleted = false,
  });
}

class MaterialItem {
  final String id;
  final String name;
  final String code;
  final String quantity;
  final String unit;
  final String status; // 'In Stock', 'Low Stock', 'On Order', 'Out of Stock'
  final String category;
  final String lastUpdated;

  MaterialItem({
    required this.id,
    required this.name,
    this.code = '',
    required this.quantity,
    required this.unit,
    required this.status,
    required this.category,
    required this.lastUpdated,
  });

  /// Maps a `materials` row. The table holds no quantity or stock status.
  factory MaterialItem.fromJson(Map<String, dynamic> json) {
    return MaterialItem(
      id: jsonText(json['id']),
      name: jsonText(json['name'], 'Unnamed material'),
      code: jsonText(json['code'] ?? json['material_code'] ?? json['sku']),
      quantity: jsonText(json['quantity']),
      unit: jsonText(json['unit']),
      status: jsonText(json['status']),
      category: jsonText(json['category']),
      lastUpdated: formatDate(jsonDate(json['updated_at']), 'Not recorded'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'unit': unit,
    'status': status,
  };
}

class Employee {
  final String id;
  final String name;
  final String role;
  final String department; // 'Site', 'Office', 'Other'
  final String status; // 'Active', 'On Leave'
  final String phone;
  final String email;
  final String organizationName;
  final String avatarUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  bool isPresentToday;

  Employee({
    required this.id,
    required this.name,
    required this.role,
    required this.department,
    required this.status,
    required this.phone,
    this.email = '',
    this.organizationName = '',
    this.avatarUrl = '',
    this.createdAt,
    this.updatedAt,
    this.isPresentToday = false,
  });

  /// Email when known, otherwise phone.
  String get contact => email.isNotEmpty ? email : phone;

  /// Maps a `users` row, or an `organization_members` row with an embedded
  /// `users` relation.
  factory Employee.fromJson(Map<String, dynamic> json) {
    final nested = json['users'];
    final user = nested is Map ? Map<String, dynamic>.from(nested) : json;
    final roleId = jsonText(json['roleId'] ?? json['role_id'] ?? json['role']);
    final email = jsonText(user['email'] ?? json['email']);
    return Employee(
      id: jsonText(
        json['user_id'] ?? json['userId'] ?? user['id'] ?? json['id'],
      ),
      name: jsonText(
        user['name'] ??
            user['full_name'] ??
            user['fullName'] ??
            user['displayName'] ??
            user['display_name'] ??
            json['fullName'] ??
            json['full_name'] ??
            json['name'],
        email.isNotEmpty ? email : 'Name not recorded',
      ),
      role: roleId.isEmpty ? 'Role not assigned' : titleCaseStatus(roleId),
      department: jsonText(json['department']),
      status: jsonText(user['status'] ?? json['status'], 'unknown'),
      phone: jsonText(user['phone'] ?? json['phone']),
      email: email,
      organizationName: jsonText(
        json['organization_name'] ?? json['organizationName'],
      ),
      avatarUrl: jsonText(user['avatar_url'] ?? user['avatarUrl']),
      createdAt: jsonDate(
        json['joinedAt'] ??
            json['joined_at'] ??
            json['createdAt'] ??
            json['created_at'] ??
            user['createdAt'] ??
            user['created_at'],
      ),
      updatedAt: jsonDate(
        json['updatedAt'] ??
            json['updated_at'] ??
            user['updatedAt'] ??
            user['updated_at'],
      ),
      isPresentToday: json['isPresentToday'] == true,
    );
  }

  Employee copyWith({
    String? id,
    String? name,
    String? role,
    String? department,
    String? status,
    String? phone,
    String? email,
    bool? isPresentToday,
  }) {
    return Employee(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      department: department ?? this.department,
      status: status ?? this.status,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      isPresentToday: isPresentToday ?? this.isPresentToday,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'role': role,
    'department': department,
    'status': status,
    'phone': phone,
    'email': email,
    'isPresentToday': isPresentToday,
  };
}

class TeamInvitation {
  final String id;
  final String email;
  final String targetRole;
  final String status; // 'pending', 'accepted', 'cancelled', 'expired'
  final String delivery; // 'sent', 'failed'
  final String expires;
  final String? deliveryError;
  final String? projectId;
  final String? projectName;

  TeamInvitation({
    required this.id,
    required this.email,
    required this.targetRole,
    required this.status,
    required this.delivery,
    required this.expires,
    this.deliveryError,
    this.projectId,
    this.projectName,
  });

  factory TeamInvitation.fromJson(Map<String, dynamic> json) {
    return TeamInvitation(
      id: (json['id'] ?? 'inv_${DateTime.now().millisecondsSinceEpoch}')
          .toString(),
      email: (json['email'] ?? '').toString(),
      targetRole: jsonText(
        json['targetRole'] ??
            json['target_role'] ??
            json['role'] ??
            json['roleId'] ??
            json['role_id'],
      ),
      status: (json['status'] ?? 'pending').toString(),
      delivery: (json['delivery'] ?? 'sent').toString(),
      expires:
          (json['expires'] ?? json['expiresAt'] ?? json['expires_at'] ?? '')
              .toString(),
      deliveryError: (json['deliveryError'] ?? json['delivery_error'])
          ?.toString(),
      projectId:
          json['projectId']?.toString() ?? json['project_id']?.toString(),
      projectName:
          json['projectName']?.toString() ?? json['project_name']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'targetRole': targetRole,
    'status': status,
    'delivery': delivery,
    'expires': expires,
    if (deliveryError != null) 'deliveryError': deliveryError,
    if (projectId != null) 'projectId': projectId,
    if (projectName != null) 'projectName': projectName,
  };
}

class TradeWorker {
  final String id;
  final String name;
  final String trade; // 'Mason', 'Bar Bender', 'Carpenter', 'Electrician', 'Plumber', 'Helper'
  final String siteName;
  final double dailyWage;
  final String phone;
  final String status; // 'Active', 'On Leave', 'Inactive'
  final int totalShifts;

  TradeWorker({
    required this.id,
    required this.name,
    required this.trade,
    required this.siteName,
    required this.dailyWage,
    required this.phone,
    this.status = 'Active',
    this.totalShifts = 0,
  });

  factory TradeWorker.fromJson(Map<String, dynamic> json) {
    return TradeWorker(
      id: (json['id'] ?? 'w_${DateTime.now().millisecondsSinceEpoch}')
          .toString(),
      name: (json['name'] ?? 'Worker').toString(),
      trade: (json['trade'] ?? 'Mason').toString(),
      siteName: (json['siteName'] ?? json['site_name'] ?? 'Site 1').toString(),
      dailyWage: (json['dailyWage'] ?? json['daily_wage'] ?? 750.0) is num
          ? (json['dailyWage'] ?? json['daily_wage'] as num).toDouble()
          : 750.0,
      phone: (json['phone'] ?? '').toString(),
      status: (json['status'] ?? 'Active').toString(),
      totalShifts: (json['totalShifts'] ?? 0) is int ? json['totalShifts'] : 0,
    );
  }
}

class WagePayable {
  final String id;
  final String payableNumber;
  final String workerOrTradeGroup;
  final String siteName;
  final String projectName;
  final String projectId;
  final String siteId;
  final double amount;
  final int totalDays;
  final String payPeriod;
  final String
  status; // 'Pending Verification', 'Approved', 'Disbursed', 'Cancelled'
  final String createdAt;

  /// Needed to create one: the worker and the period it covers.
  final String workerId;
  final String periodStart;
  final String periodEnd;
  final double ratePerDay;

  WagePayable({
    this.projectId = '',
    this.siteId = '',
    this.workerId = '',
    this.periodStart = '',
    this.periodEnd = '',
    this.ratePerDay = 0,
    required this.id,
    required this.payableNumber,
    required this.workerOrTradeGroup,
    required this.siteName,
    required this.projectName,
    required this.amount,
    required this.totalDays,
    required this.payPeriod,
    required this.status,
    required this.createdAt,
  });

  /// Maps a `wage_payables` row (amount lives in `net_amount`).
  factory WagePayable.fromJson(Map<String, dynamic> json) {
    final siteName = jsonNested(json, 'sites', 'name');
    final projectName = jsonNested(json, 'projects', 'name');
    return WagePayable(
      projectId: jsonText(json['project_id']),
      siteId: jsonText(json['site_id']),
      id: jsonText(json['id']),
      payableNumber: jsonText(json['payable_number'] ?? json['payableNumber']),
      workerOrTradeGroup: jsonText(
        json['worker_name'] ?? json['workerOrTradeGroup'],
        json['worker_id'] != null
            ? 'Worker ref ${json['worker_id'].toString().split('-').first}'
            : jsonText(json['notes'], 'Worker not recorded').split(' — ').first,
      ),
      siteName: siteName.isNotEmpty ? siteName : jsonText(json['site_name']),
      projectName: projectName.isNotEmpty
          ? projectName
          : jsonText(json['project_name']),
      amount: jsonDouble(json['net_amount'] ?? json['amount']) ?? 0.0,
      totalDays: (jsonDouble(json['totalDays']) ?? 0).round(),
      payPeriod: jsonText(json['payPeriod']),
      status: titleCaseStatus(jsonText(json['status'], 'unknown')),
      createdAt: formatDate(jsonDate(json['created_at']), ''),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'payable_number': payableNumber,
    'worker_or_trade_group': workerOrTradeGroup,
    'site_name': siteName,
    'project_name': projectName,
    'amount': amount,
    'total_days': totalDays,
    'pay_period': payPeriod,
    'status': status,
    'created_at': createdAt,
  };
}

class SiteReport {
  final String id;
  final String date;
  final String weather;
  final double progress;
  final String completedWork;
  final String labourOnsite;
  final String materialsConsumed;
  final String workDelays;
  final List<String> photoUrls;

  SiteReport({
    required this.id,
    required this.date,
    required this.weather,
    required this.progress,
    required this.completedWork,
    required this.labourOnsite,
    required this.materialsConsumed,
    required this.workDelays,
    required this.photoUrls,
  });
}

class RiskAlert {
  final String id;
  final String title;
  final String type; // 'Schedule', 'Material', 'Labour'
  final String severity; // 'High', 'Medium', 'Low'
  final String description;
  final String impact;
  final String recommendation;
  final String evidence;
  final String date;

  RiskAlert({
    required this.id,
    required this.title,
    required this.type,
    required this.severity,
    required this.description,
    required this.impact,
    required this.recommendation,
    required this.evidence,
    required this.date,
  });
}

class AiChatMessage {
  final String id;
  final bool isUser;
  final String text;
  final DateTime timestamp;
  final List<String>? recommendations;
  final String? source;

  AiChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.timestamp,
    this.recommendations,
    this.source,
  });
}

// ==========================================
// ORGANISATION ADMIN CORE MODELS (11 MODULES)
// ==========================================

class OperationActivity {
  final String id;
  final String title;
  final String siteName;
  final String projectName;
  final String status; // 'In Progress', 'Completed', 'Pending', 'Delayed'
  final String priority; // 'High', 'Medium', 'Low'
  final String assignedLead;
  final double progress;
  final String timeAgo;
  final String notes;

  OperationActivity({
    required this.id,
    required this.title,
    required this.siteName,
    required this.projectName,
    required this.status,
    required this.priority,
    required this.assignedLead,
    required this.progress,
    required this.timeAgo,
    this.notes = '',
  });

  int get progressPercent => (progress * 100).round();
}

class FinanceRecord {
  final String id;
  final String title;
  final String projectName;
  final String type; // 'Income' or 'Expense'
  final double amount;
  final String category; // 'Materials', 'Labor', 'Subcontractor', 'Client Billing', 'Equipment'
  final String date;
  final String paymentMethod;
  final String referenceNumber;
  final String status; // 'Settled', 'Pending', 'Cleared'

  FinanceRecord({
    required this.id,
    required this.title,
    required this.projectName,
    required this.type,
    required this.amount,
    required this.category,
    required this.date,
    required this.paymentMethod,
    required this.referenceNumber,
    this.status = 'Settled',
  });
}

class ClientInvoice {
  final String id;
  final String invoiceNumber;
  final String clientName;
  final String projectId;
  final String projectName;
  final double amount;
  final double amountPaid;
  final String status; // 'draft', 'sent', 'paid', 'partially paid', 'overdue'
  final String issueDate;
  final String dueDate;
  final String notes;

  ClientInvoice({
    required this.id,
    required this.invoiceNumber,
    required this.clientName,
    this.projectId = '',
    required this.projectName,
    required this.amount,
    this.amountPaid = 0.0,
    required this.status,
    required this.issueDate,
    required this.dueDate,
    this.notes = '',
  });

  double get outstandingBalance =>
      (amount - amountPaid).clamp(0.0, double.infinity);

  /// Maps a `client_invoices` row (`total_amount`, `paid_amount`, `sent_date`).
  factory ClientInvoice.fromJson(Map<String, dynamic> json) {
    final projectName = jsonNested(json, 'projects', 'name');
    return ClientInvoice(
      id: jsonText(json['id']),
      invoiceNumber: jsonText(json['invoice_number'] ?? json['invoiceNumber']),
      clientName: jsonText(
        json['client_name'] ?? json['clientName'],
        'Client not recorded',
      ),
      projectId: jsonText(json['project_id'] ?? json['projectId']),
      projectName: projectName.isNotEmpty
          ? projectName
          : jsonText(json['project_name']),
      amount: jsonDouble(json['total_amount'] ?? json['amount']) ?? 0.0,
      amountPaid: jsonDouble(json['paid_amount'] ?? json['amount_paid']) ?? 0.0,
      status: jsonText(
        json['status'],
        'draft',
      ).toLowerCase().replaceAll('_', ' '),
      issueDate: jsonText(
        json['sent_date'] ?? json['issue_date'] ?? json['created_at'],
      ).split('T').first,
      dueDate: jsonText(json['due_date'], 'Not set').split('T').first,
      notes: jsonText(json['title'] ?? json['notes']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'invoice_number': invoiceNumber,
    'client_name': clientName,
    'project_id': projectId,
    'project_name': projectName,
    'amount': amount,
    'total_amount': amount,
    'amount_paid': amountPaid,
    'paid_amount': amountPaid,
    'status': status,
    'issue_date': issueDate,
    'due_date': dueDate,
    'notes': notes,
  };
}

class PurchaseOrderLineItem {
  final String description;
  final double quantity;
  final String unit;
  final double unitPrice;

  const PurchaseOrderLineItem({
    required this.description,
    required this.quantity,
    this.unit = 'nos',
    required this.unitPrice,
  });

  double get lineTotal => quantity * unitPrice;
}

class ProcurementItem {
  final String id;
  final String poNumber;
  final String title;
  final String vendor;
  final String projectName;
  final String projectId;
  final String siteId;
  final String siteName;
  final double amount;
  final String
  status; // 'Pending Approval', 'Approved', 'In Transit', 'Delivered'
  final String requestDate;
  final String deliveryDate;
  final String itemsSummary;
  final String vendorId;
  final double taxRate;
  final double discountAmount;
  final List<PurchaseOrderLineItem> items;

  ProcurementItem({
    this.vendorId = '',
    this.projectId = '',
    this.siteId = '',
    this.taxRate = 0,
    this.discountAmount = 0,
    this.items = const [],
    required this.id,
    required this.poNumber,
    required this.title,
    required this.vendor,
    required this.projectName,
    required this.siteName,
    required this.amount,
    required this.status,
    required this.requestDate,
    required this.deliveryDate,
    required this.itemsSummary,
  });

  /// Maps a `purchase_orders` row (`total_amount`, `expected_delivery_date`).
  factory ProcurementItem.fromJson(Map<String, dynamic> json) {
    final projectName = jsonNested(json, 'projects', 'name');
    final siteName = jsonNested(json, 'sites', 'name');
    final vendorName = jsonNested(json, 'vendors', 'name');
    return ProcurementItem(
      projectId: jsonText(json['project_id']),
      siteId: jsonText(json['site_id']),
      id: jsonText(json['id']),
      poNumber: jsonText(json['po_number'] ?? json['poNumber']),
      title: jsonText(json['title'] ?? json['notes'], 'Purchase order'),
      vendor: vendorName.isNotEmpty
          ? vendorName
          : jsonText(json['vendor'], 'Vendor not available'),
      projectName: projectName.isNotEmpty
          ? projectName
          : jsonText(json['project_name']),
      siteName: siteName.isNotEmpty ? siteName : jsonText(json['site_name']),
      amount: jsonDouble(json['total_amount'] ?? json['amount']) ?? 0.0,
      status: titleCaseStatus(jsonText(json['status'], 'unknown')),
      requestDate: jsonText(json['created_at']).split('T').first,
      deliveryDate: jsonText(
        json['expected_delivery_date'] ?? json['delivery_date'],
        'Not set',
      ).split('T').first,
      itemsSummary: jsonText(json['items_summary']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'po_number': poNumber,
    'title': title,
    'vendor': vendor,
    'project_name': projectName,
    'site_name': siteName,
    'amount': amount,
    'status': status,
    'request_date': requestDate,
    'delivery_date': deliveryDate,
    'items_summary': itemsSummary,
  };
}

class VendorItem {
  final String id;
  final String name;
  final String category;
  final String contactPerson;
  final String email;
  final String phone;
  final String gstin;
  final String status; // 'Approved', 'Pending Verification', 'Inactive'
  final String rating;

  VendorItem({
    required this.id,
    required this.name,
    required this.category,
    required this.contactPerson,
    required this.email,
    required this.phone,
    this.gstin = '',
    this.status = '',
    this.rating = '',
  });

  factory VendorItem.fromJson(Map<String, dynamic> json) {
    return VendorItem(
      id: (json['id'] ?? 'v_${DateTime.now().millisecondsSinceEpoch}')
          .toString(),
      name: (json['name'] ?? 'Vendor').toString(),
      category: jsonText(json['category']),
      contactPerson: (json['contact_name'] ?? json['contactPerson'] ?? '')
          .toString(),
      email: jsonText(json['contact_email'] ?? json['email']),
      phone: jsonText(json['contact_phone'] ?? json['phone']),
      gstin: jsonText(json['tax_id'] ?? json['gstin']),
      status: jsonText(json['status']),
      rating: jsonText(json['rating']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'contact_person': contactPerson,
    'email': email,
    'phone': phone,
    'gstin': gstin,
    'status': status,
    'rating': rating,
  };
}

class ClaimWorkItem {
  final String description;
  final String unit;
  final double quantity;
  final double unitRate;
  final String wbsCode;

  const ClaimWorkItem({
    required this.description,
    this.unit = 'nos',
    required this.quantity,
    required this.unitRate,
    this.wbsCode = '',
  });

  double get workValue => quantity * unitRate;
}

class ClaimItem {
  final String id;
  final String claimNumber;
  final String title;
  final String submittedBy;
  final String role;
  final String projectName;
  final String projectId;
  final String siteId;
  final String siteName;
  final double amount;
  final double retentionPercentage;
  final String
  status; // 'Pending', 'Verified', 'Certified', 'Settled', 'Rejected'
  final String submissionDate;
  final String category; // 'Progress Valuation', 'Material Surcharge', 'Labour Overtime', 'Incident'
  final String description;
  final bool isTaxInvoice;
  final String vendorId;
  final String periodStart;
  final String periodEnd;
  final List<ClaimWorkItem> items;

  ClaimItem({
    this.vendorId = '',
    this.projectId = '',
    this.siteId = '',
    this.periodStart = '',
    this.periodEnd = '',
    this.items = const [],
    required this.id,
    required this.claimNumber,
    required this.title,
    required this.submittedBy,
    required this.role,
    required this.projectName,
    this.siteName = '',
    required this.amount,
    this.retentionPercentage = 0.0,
    required this.status,
    required this.submissionDate,
    required this.category,
    required this.description,
    this.isTaxInvoice = false,
  });

  double get netPayableAmount => amount * (1.0 - (retentionPercentage / 100.0));

  /// Maps a `subcontractor_claims` row (`total_amount`, `submitted_at`).
  /// The table holds no retention percentage.
  factory ClaimItem.fromJson(Map<String, dynamic> json) {
    final projectName = jsonNested(json, 'projects', 'name');
    final siteName = jsonNested(json, 'sites', 'name');
    final vendorName = jsonNested(json, 'vendors', 'name');
    final number = jsonText(json['claim_number'] ?? json['claimNumber']);
    return ClaimItem(
      projectId: jsonText(json['project_id']),
      siteId: jsonText(json['site_id']),
      id: jsonText(json['id']),
      claimNumber: number,
      title: jsonText(json['title'] ?? json['description'], number),
      submittedBy: vendorName.isNotEmpty
          ? vendorName
          : jsonText(json['submitter_name'], 'Submitter not available'),
      role: jsonText(json['role']),
      projectName: projectName.isNotEmpty
          ? projectName
          : jsonText(json['project_name']),
      siteName: siteName.isNotEmpty ? siteName : jsonText(json['site_name']),
      amount: jsonDouble(json['total_amount'] ?? json['amount']) ?? 0.0,
      retentionPercentage: jsonDouble(json['retention_percentage']) ?? 0.0,
      status: titleCaseStatus(jsonText(json['status'], 'unknown')),
      submissionDate: jsonText(json['submitted_at'] ?? json['created_at'])
          .split('T')
          .first,
      category: jsonText(json['category']),
      description: jsonText(json['description']),
      isTaxInvoice: json['is_tax_invoice'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'claim_number': claimNumber,
    'title': title,
    'submitted_by': submittedBy,
    'role': role,
    'project_name': projectName,
    'site_name': siteName,
    'amount': amount,
    'retention_percentage': retentionPercentage,
    'status': status,
    'submission_date': submissionDate,
    'category': category,
    'description': description,
    'is_tax_invoice': isTaxInvoice,
  };
}

class ApprovalItem {
  final String id;
  final String title;
  final String type; // 'Procurement PO', 'Budget Variance', 'Subcontractor Claim', 'Site Change Order'
  final String requestedBy;
  final String projectName;
  final double amount;
  final String date;
  String status; // 'Pending', 'Approved', 'Rejected'
  final String urgency; // 'Critical', 'High', 'Normal'
  final String remarks;

  ApprovalItem({
    required this.id,
    required this.title,
    required this.type,
    required this.requestedBy,
    required this.projectName,
    required this.amount,
    required this.date,
    required this.status,
    required this.urgency,
    this.remarks = '',
  });

  factory ApprovalItem.fromJson(Map<String, dynamic> json) {
    return ApprovalItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      type: (json['type'] ?? 'General').toString(),
      requestedBy: (json['requested_by'] ?? json['requestedBy'] ?? 'Admin')
          .toString(),
      projectName:
          (json['project_name'] ?? json['projectName'] ?? 'Main Project')
              .toString(),
      amount: (json['amount'] is num)
          ? (json['amount'] as num).toDouble()
          : double.tryParse((json['amount'] ?? '0').toString()) ?? 0.0,
      date: (json['date'] ?? json['created_at'] ?? 'Today').toString(),
      status: (json['status'] ?? 'pending').toString(),
      urgency: (json['urgency'] ?? 'Normal').toString(),
      remarks: (json['remarks'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'type': type,
    'requested_by': requestedBy,
    'project_name': projectName,
    'amount': amount,
    'date': date,
    'status': status,
    'urgency': urgency,
    'remarks': remarks,
  };
}

class AuditLogItem {
  final String id;
  final String action; // 'User Login', 'PO Approved', 'Project Created', 'Site Updated', 'Role Changed'
  final String userName;
  final String userEmail;
  final String role;
  final String
  module; // 'Auth', 'Projects', 'Finance', 'Procurement', 'Approvals', 'Team'
  final String recordType;
  final String recordId;
  final String timestamp;
  final DateTime? createdAt;
  final String ipAddress;
  final String details;

  AuditLogItem({
    required this.id,
    required this.action,
    required this.userName,
    required this.userEmail,
    required this.role,
    required this.module,
    this.recordType = 'System',
    this.recordId = '',
    required this.timestamp,
    this.createdAt,
    required this.ipAddress,
    required this.details,
  });

  /// Maps an `audit_logs` row. Actor name and email are resolved from
  /// `actor_user_id` by the caller; the table stores no IP address or role.
  factory AuditLogItem.fromJson(Map<String, dynamic> json) {
    final rawAction = jsonText(json['action'], 'System Event');
    final rawResourceType = jsonText(
      json['resource_type'] ??
          json['recordType'] ??
          json['record_type'] ??
          json['module'],
      'System',
    );

    // Map raw action e.g. Project.create -> Project Create, invitation.created -> Invitation Created
    String actionFormatted = rawAction;
    if (rawAction.contains('.')) {
      actionFormatted = titleCaseStatus(rawAction.replaceAll('.', ' '));
    }

    String mod = jsonText(json['module'], rawResourceType);
    if (mod.toLowerCase() == 'Project') {
      mod = 'Projects';
    } else if (mod.toLowerCase() == 'invitation') {
      mod = 'Team';
    } else if (mod.toLowerCase() == 'organization') {
      mod = 'Organization';
    } else if (mod.toLowerCase() == 'site') {
      mod = 'Operations';
    }

    final payload =
        json['details'] ?? json['after_json'] ?? json['before_json'];
    final detailsStr = payload is Map
        ? payload.entries.map((e) => '${e.key}: ${e.value}').join(', ')
        : jsonText(payload, rawAction);

    final createdAt = jsonDate(json['created_at'] ?? json['timestamp']);
    final source = jsonText(json['source']);

    return AuditLogItem(
      id: jsonText(json['id']),
      action: actionFormatted,
      userName: jsonText(
        json['actor_name'] ?? json['user_name'],
        'Unknown user',
      ),
      userEmail: jsonText(json['actor_email'] ?? json['user_email']),
      role: jsonText(json['role']),
      module: mod,
      recordType: rawResourceType,
      recordId: jsonText(
        json['resource_id'] ?? json['recordId'] ?? json['record_id'],
      ),
      timestamp: formatDateTime(createdAt, jsonText(json['timestamp'], '—')),
      createdAt: createdAt,
      ipAddress: jsonText(json['ip_address']),
      details: source.isEmpty ? detailsStr : '$detailsStr (source: $source)',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'action': action,
    'user_name': userName,
    'user_email': userEmail,
    'role': role,
    'module': module,
    'record_type': recordType,
    'record_id': recordId,
    'timestamp': timestamp,
    'ip_address': ipAddress,
    'details': details,
  };
}

/// A labour worker, as listed by `GET /organizations/{id}/workers`.
class WorkerOption {
  const WorkerOption({
    required this.id,
    required this.name,
    this.trade = '',
    this.category = '',
    this.paymentBasis = 'daily',
    this.dailyRate,
    this.status = 'active',
    this.projectId = '',
    this.projectName = '',
    this.siteId = '',
    this.siteName = '',
    this.phone = '',
    this.emergencyContactName = '',
    this.emergencyContactPhone = '',
    this.createdAt = '',
  });

  final String id;
  final String name;
  final String trade;
  final String category;
  final String paymentBasis;
  final double? dailyRate;
  final String status;
  final String projectId;
  final String projectName;
  final String siteId;
  final String siteName;
  final String phone;
  final String emergencyContactName;
  final String emergencyContactPhone;
  final String createdAt;

  bool get isActive {
    final s = status.trim().toLowerCase();
    return s.isEmpty || s == 'active';
  }

  factory WorkerOption.fromJson(Map<String, dynamic> json) {
    final project = json['Project'];
    final site = json['site'];
    final rawActive = json['is_active'];
    final statusStr = json['status'] != null
        ? jsonText(json['status'], 'active')
        : (rawActive is bool ? (rawActive ? 'active' : 'inactive') : 'active');

    return WorkerOption(
      id: jsonText(json['id']),
      name: jsonText(json['name'], 'Unnamed worker'),
      trade: jsonText(json['trade']),
      category: jsonText(json['category']),
      paymentBasis: jsonText(json['payment_basis'], 'daily'),
      dailyRate: jsonDouble(json['daily_rate'] ?? json['wage_rate']),
      status: statusStr,
      projectId: jsonText(
        json['project_id'] ?? (project is Map ? project['id'] : null),
      ),
      projectName: jsonText(
        json['project_name'] ?? (project is Map ? project['name'] : null),
      ),
      siteId: jsonText(json['site_id'] ?? (site is Map ? site['id'] : null)),
      siteName: jsonText(
        json['site_name'] ?? (site is Map ? site['name'] : null),
      ),
      phone: jsonText(json['phone']),
      emergencyContactName: jsonText(json['emergency_contact_name']),
      emergencyContactPhone: jsonText(json['emergency_contact_phone']),
      createdAt: jsonText(json['created_at']),
    );
  }
}
