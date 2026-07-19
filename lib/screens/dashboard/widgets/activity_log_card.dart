import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../config/app_colors.dart';
import '../../../models/dashboard_model.dart';

class ActivityLogCard extends StatelessWidget {
  final bool isMobile;
  final List<ActivityLog> logs;

  const ActivityLogCard({
    super.key,
    this.isMobile = false,
    this.logs = const [],
  });

  @override
  Widget build(BuildContext context) {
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
              Icon(Icons.history, color: AppColors.primary, size: isMobile ? 16 : 20),
              const SizedBox(width: 6),
              Text(
                isMobile ? 'Recent Activity' : 'Recent Activity Log',
                style: GoogleFonts.inter(
                  fontSize: isMobile ? 13 : 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const Spacer(),
              Text(
                'Last ${logs.length}',
                style: GoogleFonts.inter(
                  fontSize: isMobile ? 10 : 12,
                  color: AppColors.textGrey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (logs.isEmpty)
            _buildEmptyState()
          else
            SizedBox(
              height: isMobile ? 200 : 280,
              child: ListView(
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                children: logs.take(15).map((item) => _buildLogItem(item, isMobile)).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(20),
      alignment: Alignment.center,
      child: Text(
        'No recent activities',
        style: GoogleFonts.inter(
          fontSize: 14,
          color: AppColors.textGrey,
        ),
      ),
    );
  }

  Widget _buildLogItem(ActivityLog log, bool isMobile) {
    final isDebit = log.debit != '-' && log.debit.isNotEmpty && log.debit != '0';
    final amount = isDebit ? log.debit : log.credit;

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 12, vertical: isMobile ? 6 : 8),
      decoration: BoxDecoration(
        color: AppColors.background.withOpacity(0.5),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: isMobile ? 24 : 32,
            decoration: BoxDecoration(
              color: isDebit ? AppColors.success : AppColors.danger,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.description,
                  style: GoogleFonts.inter(
                    fontSize: isMobile ? 11 : 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textDark,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  children: [
                    Text(
                      log.type,
                      style: GoogleFonts.inter(
                        fontSize: isMobile ? 8 : 9,
                        color: AppColors.textGrey,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      log.activityDate,
                      style: GoogleFonts.inter(
                        fontSize: isMobile ? 8 : 9,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Text(
            isDebit ? '+$amount' : '-$amount',
            style: GoogleFonts.inter(
              fontSize: isMobile ? 10 : 12,
              fontWeight: FontWeight.w600,
              color: isDebit ? AppColors.success : AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }
}