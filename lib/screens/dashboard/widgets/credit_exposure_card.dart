import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../config/app_colors.dart';
import '../../../models/dashboard_model.dart';

class CreditExposureCard extends StatelessWidget {
  final bool isMobile;
  final List<CreditExposure> exposures;

  const CreditExposureCard({
    super.key,
    this.isMobile = false,
    this.exposures = const [],
  });

  @override
  Widget build(BuildContext context) {
    // ✅ Sort by outstanding (highest first)
    final sortedExposures = List<CreditExposure>.from(exposures)
      ..sort((a, b) {
        final aVal = double.tryParse(a.outstanding.replaceAll(',', '')) ?? 0;
        final bVal = double.tryParse(b.outstanding.replaceAll(',', '')) ?? 0;
        return bVal.compareTo(aVal);
      });

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 16),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.06),
            spreadRadius: 0,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.business_center, color: AppColors.primary, size: isMobile ? 16 : 20),
              const SizedBox(width: 6),
              Text(
                isMobile ? 'Top Credit Exposure Areas' : 'Top Credit Exposure Areas',
                style: GoogleFonts.inter(
                  fontSize: isMobile ? 13 : 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Highest outstanding area-wise credit balances',
            style: GoogleFonts.inter(
              fontSize: isMobile ? 9 : 10,
              color: AppColors.textGrey,
            ),
          ),
          const SizedBox(height: 10),
          if (sortedExposures.isEmpty)
            _buildEmptyState()
          else
            Column(
              children: List.generate(
                sortedExposures.length > 5 ? 5 : sortedExposures.length,
                    (index) => _buildCreditRow(
                    index + 1,
                    sortedExposures[index],
                    isMobile
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(16),
      alignment: Alignment.center,
      child: Text(
        'No credit exposure data',
        style: GoogleFonts.inter(
          fontSize: 14,
          color: AppColors.textGrey,
        ),
      ),
    );
  }

  Widget _buildCreditRow(int index, CreditExposure exposure, bool isMobile) {
    final isNegative = exposure.outstanding.startsWith('-');
    final color = isNegative ? AppColors.danger : AppColors.success;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: isMobile ? 2 : 3),
      child: Row(
        children: [
          // ✅ Index
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                '$index',
                style: GoogleFonts.inter(
                  fontSize: isMobile ? 10 : 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // ✅ Area Name
          Expanded(
            flex: 2,
            child: Text(
              exposure.areaName,
              style: GoogleFonts.inter(
                fontSize: isMobile ? 11 : 12,
                color: AppColors.textDark,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // ✅ Outstanding Amount
          Text(
            exposure.outstanding,
            style: GoogleFonts.inter(
              fontSize: isMobile ? 11 : 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}