import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../errors/app_failure.dart';
import '../../features/lite/lite_persona.dart';

/// Centralized IRIS Lite message catalog — success, validation, errors,
/// loading, empty states, confirmations, and role-specific copy.
///
/// Screens should prefer these constants over ad-hoc strings so wording stays
/// consistent. Field-level validators may still add the field name.
class IrisMessages {
  IrisMessages._();

  // ── Success ──────────────────────────────────────────────────────────
  static const organisationSaved = 'Organisation details saved successfully.';
  static const projectCreated = 'Project created successfully.';
  static const siteUpdated = 'Site updated successfully.';
  static const dailyReportSubmitted = 'Daily report submitted successfully.';
  static const drawingUploaded = 'Drawing uploaded successfully.';
  static const headcountUpdated = 'Headcount updated successfully.';
  static const cementRegisterUpdated = 'Cement register updated successfully.';
  static const photoUploaded = 'Photo uploaded successfully.';
  static const weeklyReportSubmitted = 'Weekly report submitted successfully.';
  static const changesSaved = 'Changes saved successfully.';
  static const siteInspectionSaved = 'Site inspection details saved.';
  static const dailyLogSubmitted = 'Your daily log has been submitted.';
  static const billReviewSubmitted = 'Bill review submitted successfully.';
  static const paymentStatusUpdated = 'The payment status has been updated.';
  static const teamMemberAdded = 'A new team member has been added.';
  static const documentReviewSubmitted =
      'Your document review has been submitted.';

  // ── Validation ───────────────────────────────────────────────────────
  static const fieldRequired = 'This field is required.';
  static const invalidEmail = 'Please enter a valid email address.';
  static const invalidPhone = 'Please enter a valid phone number.';
  static const selectProject = 'Please select a project.';
  static const selectSite = 'Please select a site.';
  static const invalidQuantity = 'Please enter a valid quantity.';
  static const completeRequiredFields = 'Please complete all required fields.';
  static const uploadRequiredDocument = 'Please upload the required document.';
  static const negativeClosingStock =
      'Closing stock cannot be negative. Opening + Received − Used must be ≥ 0.';

  // ── Errors ───────────────────────────────────────────────────────────
  static const genericError = 'Something went wrong. Please try again.';
  static const unableToLoad = 'Unable to load the information.';
  static const sessionExpired =
      'Your session has expired. Please sign in again.';
  static const permissionDenied =
      'You do not have permission to perform this action.';
  static const projectUnavailable = 'The selected project is unavailable.';
  static const uploadFailed = 'The upload failed. Please retry.';
  static const unableToConnect = 'Unable to connect to the server.';
  static const moduleUnavailable =
      'This module is not available for your role.';
  static const financialBlocked =
      'Financial information is not available for your role.';
  static const webAccessBlocked =
      'Site Engineer access is available only through the IRIS mobile application. Please sign in using your registered mobile app account.';
  static const aiDisabledOnPlan =
      'AI features are disabled on the IRIS Lite plan.';

  // ── Loading ──────────────────────────────────────────────────────────
  static const loadingProjects = 'Loading projects...';
  static const loadingSiteDetails = 'Loading site details...';
  static const fetchingDrawings = 'Fetching drawings...';
  static const submittingReport = 'Submitting report...';
  static const uploadingPhoto = 'Uploading photo...';
  static const verifyingPayment = 'Verifying payment...';
  static const savingChanges = 'Saving changes...';
  static const loadingGeneric = 'Loading...';

  // ── Empty states ─────────────────────────────────────────────────────
  static const noProjects = 'No projects assigned yet.';
  static const noSites = 'No sites available.';
  static const noDrawings = 'No drawings uploaded yet.';
  static const noDailyReports = 'No daily reports found.';
  static const noNotifications = 'No notifications available.';
  static const noPendingApprovals = 'No pending approvals.';

  // ── Confirmations ────────────────────────────────────────────────────
  static const confirmDelete = 'Are you sure you want to delete this record?';
  static const confirmSubmitReport = 'Do you want to submit this report?';
  static const confirmUploadRevision =
      'Are you sure you want to upload this drawing revision?';
  static const confirmMarkComplete =
      'Do you want to mark this task as completed?';

  /// Maps [AppFailure] (and known codes) to a safe user-facing string.
  static String fromFailure(Object error) {
    if (error is WebAccessBlockedFailure) return webAccessBlocked;
    if (error is ForbiddenFinancialAccessFailure) return financialBlocked;
    if (error is AiDisabledOnPlanFailure) return aiDisabledOnPlan;
    if (error is UnauthorizedFailure) return sessionExpired;
    if (error is NetworkFailure) return unableToConnect;
    if (error is ForbiddenFailure) {
      final code = (error.code ?? '').toUpperCase();
      if (code == 'WEB_ACCESS_BLOCKED') return webAccessBlocked;
      if (code == 'FORBIDDEN_FINANCIAL_ACCESS') return financialBlocked;
      return error.message.trim().isNotEmpty ? error.message : permissionDenied;
    }
    if (error is AppFailure) {
      final msg = error.message.trim();
      return msg.isNotEmpty ? msg : genericError;
    }
    return genericError;
  }

  /// Role-appropriate success / ready copy. Never invents actions the role
  /// cannot perform.
  static String roleReady(LitePersona persona) => switch (persona) {
    LitePersona.organizationAdmin => 'Your organisation overview is ready.',
    LitePersona.designTeam => 'Your assigned drawings are ready.',
    LitePersona.projectManager => 'Your assigned project information is ready.',
    LitePersona.accountsManager => 'Trade bill details loaded successfully.',
    LitePersona.siteEngineer => 'Your assigned site is ready.',
  };

  static String roleSuccess(LitePersona persona, String actionKey) {
    final key = actionKey.trim().toLowerCase();
    return switch (persona) {
      LitePersona.organizationAdmin => switch (key) {
        'project_created' => 'Your project has been created.',
        'team_added' => teamMemberAdded,
        'subscription' => 'Your subscription status has been updated.',
        _ => changesSaved,
      },
      LitePersona.designTeam => switch (key) {
        'revision' => 'A new drawing revision is available.',
        'review' => documentReviewSubmitted,
        _ => changesSaved,
      },
      LitePersona.projectManager => switch (key) {
        'report' => 'Your project report has been submitted.',
        'site_activity' => 'Site activity has been updated.',
        _ => changesSaved,
      },
      LitePersona.accountsManager => switch (key) {
        'bill_review' => billReviewSubmitted,
        'payment' => paymentStatusUpdated,
        _ => changesSaved,
      },
      LitePersona.siteEngineer => switch (key) {
        'inspection' => siteInspectionSaved,
        'photo' => photoUploaded,
        'headcount' => 'Daily headcount updated.',
        'cement' => 'Cement register saved.',
        'daily_log' => dailyLogSubmitted,
        'weekly' => weeklyReportSubmitted,
        _ => changesSaved,
      },
    };
  }

  // ── Reusable UI Feedback Helpers ─────────────────────────────────────
  static void showSuccess(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.success),
    );
  }

  static void showError(BuildContext context, Object error) {
    if (!context.mounted) return;
    final msg = error is String ? error : fromFailure(error);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
    );
  }

  static void showInfo(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  static Future<bool> confirmAction(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: AppColors.danger)
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result == true;
  }
}
