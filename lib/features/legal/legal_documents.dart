/// Structured legal content for IRIS (Intelligent Construction Management ERP).
/// Used natively across mobile and web Flutter views so both legal pages share
/// a single source of truth without duplicating copy.
class LegalSection {
  const LegalSection({
    required this.number,
    required this.title,
    required this.paragraphs,
  });

  final int number;
  final String title;
  final List<String> paragraphs;
}

class LegalDocumentData {
  const LegalDocumentData({
    required this.title,
    required this.subtitle,
    required this.version,
    required this.effectiveDate,
    required this.lastUpdated,
    required this.contactEmail,
    required this.sections,
  });

  final String title;
  final String subtitle;
  final String version;
  final String effectiveDate;
  final String lastUpdated;
  final String contactEmail;
  final List<LegalSection> sections;
}

const String irisLegalContactEmail = 'info@infrys.com';
const String irisLegalEffectiveDate = 'December 1, 2026';
const String irisLegalLastUpdated = 'December 1, 2026';
const String irisLegalVersion = 'v1.0';

const LegalDocumentData irisTermsAndConditions = LegalDocumentData(
  title: 'Terms & Conditions',
  subtitle:
      'Governing your access to and use of the IRIS Intelligent Construction Management ERP platform across web and mobile applications.',
  version: irisLegalVersion,
  effectiveDate: irisLegalEffectiveDate,
  lastUpdated: irisLegalLastUpdated,
  contactEmail: irisLegalContactEmail,
  sections: [
    LegalSection(
      number: 1,
      title: 'Introduction',
      paragraphs: [
        'These Terms & Conditions ("Terms") govern your access to and use of the IRIS Intelligent Construction Management ERP platform, including its web application, mobile applications, APIs, and related services (collectively, the "Platform" or "Service").',
        'By registering for an account, accessing an organization workspace, or using any feature of the Platform, you agree to be bound by these Terms on behalf of yourself and, where applicable, the construction organization you represent.',
      ],
    ),
    LegalSection(
      number: 2,
      title: 'About IRIS',
      paragraphs: [
        'IRIS is an enterprise construction management ERP platform designed to help construction companies, Zone managers, site engineers, finance teams, and procurement teams coordinate zones, sites, drawings, attendance, workforce payroll, procurement, subcontractor claims, and financial workflows.',
        'The Platform is operated by INFRYS ("we", "us", or "our"). You may contact us regarding these Terms at info@infrys.com.',
      ],
    ),
    LegalSection(
      number: 3,
      title: 'Acceptance of Terms',
      paragraphs: [
        'You must accept these Terms and our Privacy Policy before creating an organization account or using the Platform. Your electronic acceptance during registration (including checking the consent box and submitting registration) constitutes a binding agreement.',
        'If you do not agree to these Terms, you must not register for, access, or use the Platform.',
      ],
    ),
    LegalSection(
      number: 4,
      title: 'Eligibility and User Registration',
      paragraphs: [
        'You must be at least 18 years old and legally capable of entering into a binding contract to register or use IRIS. If you register on behalf of a company or organization, you represent that you have authority to bind that organization.',
        'You agree to provide accurate, current, and complete registration details (including full name, work email address, and organization name) and to keep your profile information up to date.',
      ],
    ),
    LegalSection(
      number: 5,
      title: 'User Accounts and Account Security',
      paragraphs: [
        'Each user account is personal to the individual assigned to it. You are responsible for safeguarding your login credentials, access tokens, and devices used to access IRIS.',
        'You must notify your Organization Administrator and our support team immediately at info@infrys.com if you suspect unauthorized access to your account. We are not liable for losses resulting from your failure to safeguard your credentials.',
      ],
    ),
    LegalSection(
      number: 6,
      title: 'Organization and Zone Management',
      paragraphs: [
        'IRIS organizes workspaces around organizations, zones, and construction sites. An Organization Administrator is responsible for configuring organization details, inviting team members, assigning Zone access, and managing lifecycle status.',
        'Actions taken by authorized users within an organization workspace—such as creating zones, updating site statuses, or approving records—are the responsibility of that organization.',
      ],
    ),
    LegalSection(
      number: 7,
      title: 'User Roles and Permissions',
      paragraphs: [
        'Access within IRIS is governed by role-based access control (RBAC) permissions configured for roles such as Organization Administrator, Zone Manager, Site Engineer, Finance Manager, Procurement Officer, and Team Member.',
        'Users must only access data and perform actions permitted by their assigned role. Attempting to circumvent permission boundaries or access unauthorized records is strictly prohibited.',
      ],
    ),
    LegalSection(
      number: 8,
      title: 'Construction Zone Data Management',
      paragraphs: [
        'You retain ownership of all Zone schedules, estimates, BOQ items, daily reports, site updates, inspection records, RFIs, issues, and operational data uploaded or entered by your organization.',
        'You are solely responsible for verifying that Zone quantities, budgets, and site records entered into IRIS are accurate and appropriate for your construction operations.',
      ],
    ),
    LegalSection(
      number: 9,
      title: 'Document and Drawing Management',
      paragraphs: [
        'IRIS provides document storage and organization tools for construction drawings, specifications, and Zone artifacts. Uploading a file stores the document in your organization’s cloud storage bucket.',
        'You must ensure that you have the legal right and necessary licenses to upload, store, and share all architectural, structural, MEP, and engineering files on the Platform.',
      ],
    ),
    LegalSection(
      number: 10,
      title: 'Drawing Upload and Revision Management',
      paragraphs: [
        'When uploading drawings and revisions, users must specify accurate drawing titles, document numbers, revision codes, and site/zone associations. Revision tracking relies on the metadata and parent document links provided during upload.',
        'IRIS does not automatically approve, stamp, or certify engineering drawings for construction use. Qualified engineers and authorized reviewers must manually review and approve every drawing and revision before field execution.',
      ],
    ),
    LegalSection(
      number: 11,
      title: 'AI-Powered Features and AI-Generated Results',
      paragraphs: [
        'IRIS includes AI-assisted features (such as Ask IRIS conversational queries and drawing metadata verification) powered by third-party large language model providers configured on our backend.',
        'AI-generated outputs are provided strictly for informational and review assistance only. AI responses may contain inaccuracies, omissions, or misinterpretations and must never be relied upon as engineering advice, financial certification, legal advice, or automatic approval of drawings, claims, or payments.',
      ],
    ),
    LegalSection(
      number: 12,
      title: 'Attendance and Workforce Management',
      paragraphs: [
        'IRIS enables organizations to maintain a Worker Trade Roster, record site attendance, and generate wage payables. Organizations are solely responsible for complying with applicable labour laws, minimum wage regulations, workplace safety requirements, and statutory payroll obligations.',
        'Wage rates, attendance logs, and worker classifications entered into the Platform must be verified by authorized personnel prior to disbursement.',
      ],
    ),
    LegalSection(
      number: 13,
      title: 'Procurement and Vendor Management',
      paragraphs: [
        'Organizations may register vendors, create purchase orders, and track procurement statuses within IRIS. IRIS acts solely as a software workflow tool and is not a party to any purchase contract, supply agreement, or commercial transaction between your organization and its vendors.',
      ],
    ),
    LegalSection(
      number: 14,
      title: 'Subcontractor Management and Claims',
      paragraphs: [
        'IRIS supports tracking subcontractor valuation claims, retention amounts, and claim approval workflows. All measurement checks, valuation certifications, retention deductions, and payment approvals remain the sole responsibility of the organization and its authorized certifiers.',
      ],
    ),
    LegalSection(
      number: 15,
      title: 'Financial and Payment Information',
      paragraphs: [
        'Financial records in IRIS—including budgets, client invoices, purchase order commitments, wage payables, and claims—are workflow and reporting records maintained by your organization. IRIS is not a bank, payment processor, or licensed accounting firm, and does not execute direct bank transfers.',
      ],
    ),
    LegalSection(
      number: 16,
      title: 'Subscription Plans and Billing',
      paragraphs: [
        'Certain features or organizational capacities may be subject to subscription plans or commercial agreements entered into with INFRYS. Applicable fees, billing cycles, and renewal terms will be communicated in your order form or commercial agreement.',
        'Failure to pay applicable subscription fees when due may result in suspension of access until the account is brought current.',
      ],
    ),
    LegalSection(
      number: 17,
      title: 'User Responsibilities',
      paragraphs: [
        'You are responsible for: (a) maintaining accurate Zone, workforce, and financial records; (b) reviewing AI outputs and system calculations before acting on them; (c) managing user invitations and revoking access when personnel leave your organization; and (d) maintaining independent backups of critical compliance records where required by law.',
      ],
    ),
    LegalSection(
      number: 18,
      title: 'Acceptable Use Policy',
      paragraphs: [
        'You agree not to: (a) use the Platform for unlawful, fraudulent, or unauthorized purposes; (b) upload malware, malicious scripts, or harmful files; (c) probe, scan, or attempt to bypass authentication, rate limits, or access controls; (d) scrape or reverse-engineer the Platform; or (e) interfere with the availability or security of the Service for other users.',
      ],
    ),
    LegalSection(
      number: 19,
      title: 'Intellectual Property Rights',
      paragraphs: [
        'All rights, title, and interest in and to the IRIS Platform—including its software code, user interface, trademarks, logos, and documentation—remain the exclusive property of INFRYS and its licensors.',
        'Subject to your compliance with these Terms, we grant your organization a limited, non-exclusive, non-transferable, revocable license to access and use the Platform for your internal construction management operations.',
      ],
    ),
    LegalSection(
      number: 20,
      title: 'Confidentiality',
      paragraphs: [
        'Each party agrees to protect confidential business, technical, and Zone information disclosed through the Platform using reasonable care and to use such information only as necessary to perform under these Terms or operate the Service.',
      ],
    ),
    LegalSection(
      number: 21,
      title: 'Data Accuracy and User Responsibilities',
      paragraphs: [
        'IRIS processes and displays data supplied by your organization. We do not independently audit or verify the accuracy, legality, or engineering validity of user-entered data, drawings, rates, or claims.',
      ],
    ),
    LegalSection(
      number: 22,
      title: 'Third-Party Services and Integrations',
      paragraphs: [
        'IRIS relies on third-party infrastructure and service providers, including cloud hosting, PostgreSQL database and authentication services (Supabase), application hosting (Vercel), and AI model providers (OpenAI). Your use of features backed by third-party providers is subject to their availability and operational limits.',
      ],
    ),
    LegalSection(
      number: 23,
      title: 'Service Availability and Maintenance',
      paragraphs: [
        'We strive to keep the Platform reliable and accessible, but we do not guarantee uninterrupted, error-free, or continuous availability. Scheduled maintenance, emergency security patches, or upstream provider outages may temporarily affect access.',
      ],
    ),
    LegalSection(
      number: 24,
      title: 'Limitation of Liability',
      paragraphs: [
        'To the maximum extent permitted by applicable law, the Platform is provided on an "AS IS" and "AS AVAILABLE" basis without warranties of any kind, whether express or implied.',
        'To the fullest extent permitted by law, INFRYS and its affiliates will not be liable for any indirect, incidental, special, consequential, or punitive damages, or any loss of profits, revenue, construction schedules, or data arising out of or related to your use of the Platform.',
      ],
    ),
    LegalSection(
      number: 25,
      title: 'Indemnification',
      paragraphs: [
        'You agree to indemnify and hold harmless INFRYS, its officers, employees, and partners from any claims, damages, liabilities, and expenses arising out of: (a) your organization’s Zone, labour, or commercial activities; (b) content or drawings uploaded by your users; or (c) your breach of these Terms or applicable law.',
      ],
    ),
    LegalSection(
      number: 26,
      title: 'Suspension and Termination',
      paragraphs: [
        'We may suspend or terminate your access to the Platform immediately if you breach these Terms, compromise Platform security, or fail to resolve overdue commercial obligations. Organization Administrators may also deactivate or remove individual member accounts at any time.',
      ],
    ),
    LegalSection(
      number: 27,
      title: 'Data Retention and Account Closure',
      paragraphs: [
        'Upon account closure or organization termination, we retain or delete organizational records in accordance with our Privacy Policy, active commercial agreements, and applicable legal or audit retention requirements.',
      ],
    ),
    LegalSection(
      number: 28,
      title: 'Changes to Terms',
      paragraphs: [
        'We may update these Terms from time to time to reflect product improvements, legal changes, or operational updates. When we make material changes, we will update the "Last Updated" date and, where appropriate, notify users or require renewed acceptance.',
      ],
    ),
    LegalSection(
      number: 29,
      title: 'Governing Law and Dispute Resolution',
      paragraphs: [
        'These Terms are governed by and construed in accordance with the laws of India, without regard to conflict-of-law principles. Any disputes arising under these Terms shall first be attempted to be resolved amicably in good faith, and if unresolved, shall be subject to the competent courts in India.',
      ],
    ),
    LegalSection(
      number: 30,
      title: 'Contact Information',
      paragraphs: [
        'If you have questions, concerns, or notices regarding these Terms & Conditions, please contact us at:\n\nINFRYS — IRIS Construction Operating System\nEmail: info@infrys.com',
      ],
    ),
  ],
);

const LegalDocumentData irisPrivacyPolicy = LegalDocumentData(
  title: 'Privacy Policy',
  subtitle:
      'Explaining how IRIS collects, uses, stores, processes, and protects personal and organizational data across our web and mobile applications.',
  version: irisLegalVersion,
  effectiveDate: irisLegalEffectiveDate,
  lastUpdated: irisLegalLastUpdated,
  contactEmail: irisLegalContactEmail,
  sections: [
    LegalSection(
      number: 1,
      title: 'Introduction',
      paragraphs: [
        'This Privacy Policy explains how INFRYS ("we", "us", or "our") collects, uses, stores, processes, and discloses information when you use the IRIS Intelligent Construction Management ERP platform ("IRIS" or the "Platform").',
        'We are committed to handling personal and organizational construction data transparently and responsibly.',
      ],
    ),
    LegalSection(
      number: 2,
      title: 'Scope of This Privacy Policy',
      paragraphs: [
        'This Privacy Policy applies to all users of the IRIS web application, Flutter mobile applications, and related APIs, including Organization Administrators, Zone Managers, Site Engineers, Finance and Procurement staff, and invited team members.',
      ],
    ),
    LegalSection(
      number: 3,
      title: 'Information We Collect',
      paragraphs: [
        'We collect information that you provide directly during registration and workspace use, information uploaded by your organization’s authorized users, and technical metadata generated when your device communicates with our APIs.',
      ],
    ),
    LegalSection(
      number: 4,
      title: 'Personal Information',
      paragraphs: [
        'Personal information we collect may include your full name, email address, phone number, assigned role, and emergency contact details (where entered for workforce or team records).',
      ],
    ),
    LegalSection(
      number: 5,
      title: 'Account and Authentication Information',
      paragraphs: [
        'When you register or sign in, we collect your email address, encrypted password credentials (managed via Supabase Auth), email verification status, session/refresh tokens, and records of your acceptance of our Terms & Conditions and Privacy Policy.',
      ],
    ),
    LegalSection(
      number: 6,
      title: 'Organization and Zone Information',
      paragraphs: [
        'We collect organization profile details (organization name, optional tax ID, country, address, website, phone) and Zone/site records including Zone names, locations, schedules, budgets, estimates, BOQ line items, daily reports, issues, RFIs, and inspection logs.',
      ],
    ),
    LegalSection(
      number: 7,
      title: 'Construction Documents and Drawing Files',
      paragraphs: [
        'When you upload drawings, plans, or Zone artifacts, we store the uploaded files along with associated metadata such as drawing title, document number, revision identifier, discipline/category, Zone/site link, and uploader identity.',
      ],
    ),
    LegalSection(
      number: 8,
      title: 'Workforce and Attendance Information',
      paragraphs: [
        'Organizations may record direct labour worker profiles in the Worker Trade Roster—including worker name, craft/trade, category, wage rate, payment basis, Zone/site assignment, contact phone, and emergency contact details—as well as daily attendance logs and wage payables.',
      ],
    ),
    LegalSection(
      number: 9,
      title: 'Financial and Procurement Information',
      paragraphs: [
        'We store operational financial and procurement records entered by your organization, including client invoices, purchase orders, site expenses, budgets, and approval audit trails.',
      ],
    ),
    LegalSection(
      number: 10,
      title: 'Subcontractor and Vendor Information',
      paragraphs: [
        'We store vendor and subcontractor records entered by your organization, such as company/vendor name, category, contact person, email, phone, GST/tax identifiers, valuation claims, and retention records.',
      ],
    ),
    LegalSection(
      number: 11,
      title: 'AI Queries and Uploaded Content',
      paragraphs: [
        'When you use Ask IRIS or trigger AI verification on an uploaded drawing, we process the prompt text, relevant Zone/site/module context identifiers, and drawing metadata needed to fulfill your request.',
      ],
    ),
    LegalSection(
      number: 12,
      title: 'How We Use Information',
      paragraphs: [
        'We use collected information to: (a) authenticate users and enforce organization role permissions; (b) provide Zone, drawing, workforce, procurement, claims, and financial workflows; (c) generate AI-assisted summaries and drawing metadata checks; (d) maintain audit logs and operational security; and (e) respond to support and legal requests.',
      ],
    ),
    LegalSection(
      number: 13,
      title: 'AI Processing and Third-Party AI Services',
      paragraphs: [
        'AI queries submitted through POST /api/v1/ai/query—including Ask IRIS prompts and uploaded drawing metadata sent for verification—are processed by our Next.js backend and transmitted to third-party AI model providers (such as OpenAI) to generate responses.',
        'AI responses are generated automatically for review only. Do not include unnecessary sensitive personal information inside free-text AI prompts.',
      ],
    ),
    LegalSection(
      number: 14,
      title: 'Data Storage and Security',
      paragraphs: [
        'Application data and files are stored in managed cloud infrastructure provided by Supabase (PostgreSQL database and cloud object storage) and served via our Next.js API hosted on Vercel. Communications between the mobile/web clients and backend services use HTTPS/TLS.',
        'Access tokens on mobile devices are stored using platform secure storage mechanisms. While we implement reasonable technical and organizational safeguards, no internet transmission or cloud storage system can be guaranteed 100% secure, and we do not claim end-to-end encryption.',
      ],
    ),
    LegalSection(
      number: 15,
      title: 'Access Control and User Permissions',
      paragraphs: [
        'Access to organizational records is restricted to authenticated members of that organization according to role-based access control (RBAC) rules and row-level database security policies.',
        'Organization Administrators control which team members are invited, what roles they hold, and when their access is deactivated.',
      ],
    ),
    LegalSection(
      number: 16,
      title: 'Data Sharing and Disclosure',
      paragraphs: [
        'We do not sell your personal or organizational data. We share data only: (a) with authorized members of your own organization workspace; (b) with third-party infrastructure and AI service providers strictly as needed to operate the Platform; or (c) when required by applicable law, court order, or valid legal process.',
      ],
    ),
    LegalSection(
      number: 17,
      title: 'Third-Party Service Providers',
      paragraphs: [
        'To deliver IRIS, we use trusted third-party service providers including:\n• Supabase (PostgreSQL database, user authentication, and file storage)\n• Vercel (Next.js web application and API hosting)\n• OpenAI (AI query and drawing metadata verification processing)',
      ],
    ),
    LegalSection(
      number: 18,
      title: 'Cookies and Similar Technologies',
      paragraphs: [
        'In the web application, essential cookies or browser storage may be used to maintain authenticated user sessions and security preferences. In the mobile application, secure local token storage is used to keep you signed in.',
      ],
    ),
    LegalSection(
      number: 19,
      title: 'Data Retention',
      paragraphs: [
        'We retain personal, zone, audit log, and financial workflow records for as long as your organization’s account remains active or as reasonably necessary to provide the Service, resolve disputes, maintain audit integrity, and comply with legal obligations.',
      ],
    ),
    LegalSection(
      number: 20,
      title: 'Data Deletion and Account Closure',
      paragraphs: [
        'Organization Administrators may deactivate team members or request closure of an organization workspace. Individual users may also request deletion or correction of their personal account information by contacting their Organization Administrator or emailing info@infrys.com.',
        'Certain audit logs or statutory records may be retained where required for legal compliance or organizational record integrity.',
      ],
    ),
    LegalSection(
      number: 21,
      title: 'User Privacy Rights',
      paragraphs: [
        'Depending on applicable law, you may have the right to request access to, correction of, or deletion of your personal information, or to withdraw optional consent. Requests can be submitted to info@infrys.com.',
      ],
    ),
    LegalSection(
      number: 22,
      title: 'Organization Administrator Responsibilities',
      paragraphs: [
        'For workforce, vendor, subcontractor, and Zone data entered into an organization workspace, the Organization Administrator acts as the primary controller of that business data and is responsible for ensuring an appropriate legal basis and notice to workers and personnel.',
      ],
    ),
    LegalSection(
      number: 23,
      title: 'Cross-Border Data Transfers',
      paragraphs: [
        'Because our cloud infrastructure and AI service providers (Supabase, Vercel, and OpenAI) operate globally, your information may be processed or stored on servers located outside your immediate region or country, subject to appropriate service provider safeguards.',
      ],
    ),
    LegalSection(
      number: 24,
      title: 'Children’s Privacy',
      paragraphs: [
        'IRIS is an enterprise construction management platform intended for business and professional use by individuals aged 18 and older. We do not knowingly collect personal information from children under 18.',
      ],
    ),
    LegalSection(
      number: 25,
      title: 'Changes to This Privacy Policy',
      paragraphs: [
        'We may revise this Privacy Policy periodically to reflect updates to our Platform, infrastructure, or legal requirements. Any updates will be posted on this page with an updated "Last Updated" date.',
      ],
    ),
    LegalSection(
      number: 26,
      title: 'Contact and Privacy Requests',
      paragraphs: [
        'If you have questions about this Privacy Policy or wish to exercise your privacy rights (access, correction, or deletion), please contact us at:\n\nINFRYS — Privacy & Support\nEmail: info@infrys.com',
      ],
    ),
  ],
);
