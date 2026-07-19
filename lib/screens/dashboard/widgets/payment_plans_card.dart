// lib/screens/dashboard/widgets/payment_plans_card.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../config/app_colors.dart';
import '../../../models/dashboard_model.dart';

class PaymentPlansCard extends StatelessWidget {
  final List<PaymentPlan> plans;
  final bool isMobile;
  final VoidCallback onRefresh;

  const PaymentPlansCard({
    super.key,
    required this.plans,
    this.isMobile = false,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final activePlans = plans.where((p) => p.isActive).toList();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.05),
            spreadRadius: 0,
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
        child: Container(
          padding: EdgeInsets.all(isMobile ? 12 : 18),
          decoration: BoxDecoration(
            gradient: AppColors.cardGradient,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(activePlans.length),
              const SizedBox(height: 10),
              if (activePlans.isEmpty)
                _buildEmptyState()
              else
                ...activePlans.map((plan) => _buildPlanItem(plan)).toList(),
              const SizedBox(height: 8),
              Divider(color: AppColors.background, height: 0.5),
              const SizedBox(height: 8),
              _buildActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: EdgeInsets.all(isMobile ? 5 : 7),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                Icons.payment,
                color: Colors.white,
                size: isMobile ? 14 : 18,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              isMobile ? 'PAYMENTS' : 'PAYMENT PLANS',
              style: GoogleFonts.inter(
                fontSize: isMobile ? 13 : 16,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count active',
            style: GoogleFonts.inter(
              fontSize: isMobile ? 9 : 11,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(16),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(
            Icons.payment_outlined,
            size: 32,
            color: AppColors.textGrey.withOpacity(0.5),
          ),
          const SizedBox(height: 6),
          Text(
            'No active payment plans',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.textGrey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanItem(PaymentPlan plan) {
    final progress = plan.progressPercent > 100 ? 100 : plan.progressPercent;
    final isOverdue = plan.isOverdue;
    final statusColor = isOverdue ? Colors.red : Colors.green;
    final pendingNum = double.tryParse(plan.pendingAmount.replaceAll(',', '')) ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.all(isMobile ? 10 : 12),
      decoration: BoxDecoration(
        color: isOverdue ? Colors.red.withOpacity(0.04) : Colors.grey[50],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isOverdue ? Colors.red.withOpacity(0.15) : Colors.grey[200]!,
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          // ✅ Progress Circle
          SizedBox(
            width: 42,
            height: 42,
            child: Stack(
              children: [
                SizedBox(
                  width: 42,
                  height: 42,
                  child: CircularProgressIndicator(
                    value: progress / 100,
                    backgroundColor: Colors.grey[200],
                    color: isOverdue ? Colors.red : AppColors.primary,
                    strokeWidth: 3.5,
                  ),
                ),
                Center(
                  child: Text(
                    '${progress.toStringAsFixed(0)}%',
                    style: GoogleFonts.inter(
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      color: isOverdue ? Colors.red : AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // ✅ Plan Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        plan.planNumber,
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 10 : 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[700],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: plan.paymentColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            plan.paymentIcon,
                            size: 8,
                            color: plan.paymentColor,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            plan.paymentType,
                            style: GoogleFonts.inter(
                              fontSize: 7,
                              fontWeight: FontWeight.w600,
                              color: plan.paymentColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        plan.status,
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 8 : 9,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  plan.accountName,
                  style: GoogleFonts.inter(
                    fontSize: isMobile ? 13 : 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 10,
                  runSpacing: 2,
                  children: [
                    Text(
                      'Pending: ${plan.pendingAmount}',
                      style: GoogleFonts.inter(
                        fontSize: isMobile ? 10 : 11,
                        fontWeight: FontWeight.w600,
                        color: pendingNum < 0 ? Colors.red : Colors.red.shade700,
                      ),
                    ),
                    Text(
                      'Total: ${plan.totalAmount}',
                      style: GoogleFonts.inter(
                        fontSize: isMobile ? 9 : 10,
                        color: Colors.grey[600],
                      ),
                    ),
                    Text(
                      'Paid: ${plan.paidAmount}',
                      style: GoogleFonts.inter(
                        fontSize: isMobile ? 9 : 10,
                        color: AppColors.success,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(Icons.calendar_today, size: 10, color: Colors.grey[500]),
                    const SizedBox(width: 3),
                    Text(
                      plan.nextInstallmentDate,
                      style: GoogleFonts.inter(
                        fontSize: isMobile ? 9 : 10,
                        color: Colors.grey[600],
                      ),
                    ),
                    if (plan.installmentAmount != '—') ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${plan.installmentAmount}',
                          style: GoogleFonts.inter(
                            fontSize: isMobile ? 9 : 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        OutlinedButton.icon(
          onPressed: onRefresh,
          icon: Icon(Icons.refresh, size: isMobile ? 12 : 14),
          label: Text(isMobile ? '' : 'Refresh'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: BorderSide(color: AppColors.primary.withOpacity(0.3), width: 0.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 8 : 12,
              vertical: isMobile ? 6 : 8,
            ),
            minimumSize: const Size(0, 0),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
        const SizedBox(width: 6),
        ElevatedButton.icon(
          onPressed: () {},
          icon: Icon(Icons.add, size: isMobile ? 12 : 14),
          label: Text(isMobile ? '' : 'New Plan'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 8 : 12,
              vertical: isMobile ? 6 : 8,
            ),
            minimumSize: const Size(0, 0),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ],
    );
  }
}