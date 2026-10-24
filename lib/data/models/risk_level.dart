import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';

enum RiskCategory {
  malicious,
  suspicious,
  caution,
  noThreatDetected,
  notScanned,
  scanError;

  /// User-facing short label (Safe / Caution / Suspicious / Malicious).
  String get label {
    switch (this) {
      case RiskCategory.malicious:
        return AppStrings.labelMalicious;
      case RiskCategory.suspicious:
        return AppStrings.labelSuspicious;
      case RiskCategory.caution:
        return AppStrings.labelCaution;
      case RiskCategory.noThreatDetected:
        return AppStrings.labelSafe;
      case RiskCategory.notScanned:
        return AppStrings.labelNotScanned;
      case RiskCategory.scanError:
        return AppStrings.labelScanError;
    }
  }

  Color get textColor {
    switch (this) {
      case RiskCategory.malicious:
        return AppColors.alertRed;
      case RiskCategory.suspicious:
        return AppColors.alertRed;
      case RiskCategory.caution:
        return AppColors.warningAmber;
      case RiskCategory.noThreatDetected:
        return AppColors.safeGreen;
      case RiskCategory.notScanned:
      case RiskCategory.scanError:
        return AppColors.neutralGray;
    }
  }

  Color get backgroundColor {
    switch (this) {
      case RiskCategory.malicious:
      case RiskCategory.suspicious:
        return AppColors.alertRedBg;
      case RiskCategory.caution:
        return AppColors.warningAmberBg;
      case RiskCategory.noThreatDetected:
        return AppColors.safeGreenBg;
      case RiskCategory.notScanned:
      case RiskCategory.scanError:
        return AppColors.neutralGrayBg;
    }
  }

  Color get borderColor {
    switch (this) {
      case RiskCategory.malicious:
      case RiskCategory.suspicious:
        return AppColors.alertRedBorder;
      case RiskCategory.caution:
        return AppColors.warningAmberBorder;
      case RiskCategory.noThreatDetected:
        return AppColors.safeGreenBorder;
      case RiskCategory.notScanned:
      case RiskCategory.scanError:
        return AppColors.neutralGrayBorder;
    }
  }

  IconData get icon {
    switch (this) {
      case RiskCategory.malicious:
        return Icons.dangerous_outlined;
      case RiskCategory.suspicious:
        return Icons.report_problem_outlined;
      case RiskCategory.caution:
        return Icons.warning_amber_rounded;
      case RiskCategory.noThreatDetected:
        return Icons.check_circle_outline_rounded;
      case RiskCategory.notScanned:
        return Icons.visibility_off_outlined;
      case RiskCategory.scanError:
        return Icons.error_outline_rounded;
    }
  }

  String get preDownloadAlert {
    switch (this) {
      case RiskCategory.noThreatDetected:
        return 'This file appears Safe';
      case RiskCategory.caution:
        return 'This file needs Caution – review findings before opening';
      case RiskCategory.suspicious:
        return 'This file is Suspicious – Proceed with caution';
      case RiskCategory.malicious:
        return 'Malicious file detected – Download blocked';
      case RiskCategory.notScanned:
        return 'File has not been scanned yet';
      case RiskCategory.scanError:
        return 'Scan error – cannot verify this file';
    }
  }

  bool get shouldBlockOpen =>
      this == RiskCategory.malicious || this == RiskCategory.scanError;

  bool get shouldWarnBeforeOpen =>
      this == RiskCategory.suspicious || this == RiskCategory.caution;

  static RiskCategory fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'malicious':
      case 'harmful':
        return RiskCategory.malicious;
      case 'suspicious':
        return RiskCategory.suspicious;
      case 'caution':
        return RiskCategory.caution;
      case 'nothreatdetected':
      case 'no_threat_detected':
      case 'no known threat detected':
      case 'safe':
        return RiskCategory.noThreatDetected;
      case 'notscanned':
      case 'not_scanned':
      case 'not scanned':
      case 'scanning':
      case 'pending':
        return RiskCategory.notScanned;
      case 'scanerror':
      case 'scan_error':
      case 'scan error':
        return RiskCategory.scanError;
      default:
        return RiskCategory.notScanned;
    }
  }
}
