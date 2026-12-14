/// Lightweight bilingual (English / Tamil) header and label strings for IRIS.
/// Defaults to English (`en`) and supports Tamil (`ta`).
class IrisHeaderStrings {
  IrisHeaderStrings._();

  static const Map<String, Map<String, String>> _values = {
    'en': {
      'org_admin_console': 'Organization Admin Console',
      'project_manager_console': 'Main Engineer / Project Manager',
      'site_engineer_console': 'Site Engineer',
      'finance_manager_console': 'Finance Manager',
      'safety_officer_console': 'Safety Officer',
      'team_member_console': 'Team Member Console',
      'team_member': 'Team Member',
      'dashboard': 'Dashboard',
      'Projects': 'Projects',
      'sites': 'Sites & Locations',
      'workforce': 'Workforce & Payroll',
      'procurement': 'Procurement',
      'finances': 'Finances',
      'claims': 'Claims',
      'approvals': 'Approvals',
      'operations': 'Operations',
      'team_management': 'Team Management',
      'audit_logs': 'Audit Logs',
      'profile': 'My Profile',
      'ask_iris': 'Ask IRIS AI',
      'language': 'Language',
      'language_name': 'English',
      'select_language': 'Select Language',
    },
    'ta': {
      'org_admin_console': 'நிறுவன நிர்வாகப் பலகம்',
      'project_manager_console': 'முதன்மை பொறியாளர் / திட்ட மேலாளர்',
      'site_engineer_console': 'தளப் பொறியாளர்',
      'finance_manager_console': 'நிதி மேலாளர்',
      'safety_officer_console': 'பாதுகாப்பு அதிகாரி',
      'team_member_console': 'குழு உறுப்பினர் பலகம்',
      'team_member': 'குழு உறுப்பினர்',
      'dashboard': 'முகப்புப் பலகம்',
      'Projects': 'திட்டங்கள்',
      'sites': 'தளங்கள் மற்றும் இடங்கள்',
      'workforce': 'தொழிலாளர் மற்றும் ஊதியம்',
      'procurement': 'கொள்முதல்',
      'finances': 'நிதி',
      'claims': 'கோரிக்கைகள்',
      'approvals': 'ஒப்புதல்கள்',
      'operations': 'செயல்பாடுகள்',
      'team_management': 'குழு மேலாண்மை',
      'audit_logs': 'தணிக்கை பதிவுகள்',
      'profile': 'என் சுயவிவரம்',
      'ask_iris': 'IRIS AI உதவியாளர்',
      'language': 'மொழி',
      'language_name': 'தமிழ் (Tamil)',
      'select_language': 'மொழியைத் தேர்ந்தெடுக்கவும்',
    },
  };

  static String t(String languageCode, String key) {
    final lang = languageCode == 'ta' ? 'ta' : 'en';
    return _values[lang]?[key] ?? _values['en']![key] ?? key;
  }
}
