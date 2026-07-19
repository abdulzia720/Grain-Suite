// lib/screens/dashboard/widgets/bank_cash_card.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../config/app_colors.dart';
import '../../../models/dashboard_model.dart';

class BankCashCard extends StatelessWidget {
  final bool isMobile;
  final List<BankAccount> accounts;

  const BankCashCard({
    super.key,
    this.isMobile = false,
    this.accounts = const [],
  });

  @override
  Widget build(BuildContext context) {
    double totalBank = 0;
    double totalCash = 0;

    final bankAccounts = accounts.where((a) => !a.isCash).toList();
    final cashAccounts = accounts.where((a) => a.isCash).toList();

    for (var account in bankAccounts) {
      totalBank += account.balanceValue;
    }
    for (var account in cashAccounts) {
      totalCash += account.balanceValue;
    }

    final totalBalance = totalBank + totalCash;

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 16),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.06),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(Icons.account_balance, color: AppColors.primary, size: isMobile ? 16 : 20),
              const SizedBox(width: 6),
              Text(
                isMobile ? 'Bank Balances' : 'Bank & Cash Balances',
                style: GoogleFonts.inter(
                  fontSize: isMobile ? 13 : 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Total: ${totalBalance.toStringAsFixed(0)}',
                  style: GoogleFonts.inter(
                    fontSize: isMobile ? 10 : 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Banking Accounts
          if (bankAccounts.isNotEmpty) ...[
            Text(
              'Banking Accounts',
              style: GoogleFonts.inter(
                fontSize: isMobile ? 11 : 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textGrey,
              ),
            ),
            const SizedBox(height: 6),
            ...bankAccounts.map((account) => _buildBankItem(account)),
            const SizedBox(height: 10),
          ],

          // Cash Accounts
          if (cashAccounts.isNotEmpty) ...[
            Text(
              'Cash Accounts',
              style: GoogleFonts.inter(
                fontSize: isMobile ? 11 : 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textGrey,
              ),
            ),
            const SizedBox(height: 6),
            ...cashAccounts.map((account) => _buildBankItem(account)),
            const SizedBox(height: 10),
          ],

          // Summary
          if (accounts.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildSummaryItem('Banks', totalBank, AppColors.primary),
                  Container(width: 1, height: 30, color: AppColors.textGrey.withOpacity(0.2)),
                  _buildSummaryItem('Cash', totalCash, AppColors.warning),
                  Container(width: 1, height: 30, color: AppColors.textGrey.withOpacity(0.2)),
                  _buildSummaryItem('Total', totalBalance, AppColors.success),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, double value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: isMobile ? 10 : 11,
            color: AppColors.textGrey,
          ),
        ),
        Text(
          value.toStringAsFixed(0),
          style: GoogleFonts.inter(
            fontSize: isMobile ? 12 : 14,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildBankItem(BankAccount account) {
    final isNegative = account.balance.startsWith('-');
    final color = isNegative ? AppColors.danger : AppColors.textDark;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: isMobile ? 2 : 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Icon(
                  account.isCash ? Icons.money : Icons.account_balance,
                  size: isMobile ? 12 : 14,
                  color: AppColors.textGrey,
                ),
                const SizedBox(width: 6),
                Text(
                  account.accountName,
                  style: GoogleFonts.inter(
                    fontSize: isMobile ? 11 : 12,
                    color: AppColors.textDark,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Text(
            account.balance,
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