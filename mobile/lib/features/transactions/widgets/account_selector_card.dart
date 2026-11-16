import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../data/models/compte.dart';

class AccountSelectorCard extends StatelessWidget {
  final Compte? account;
  final bool showArrow;
  final bool isLoading;
  final VoidCallback? onTap;

  const AccountSelectorCard({
    super.key,
    required this.account,
    required this.showArrow,
    required this.isLoading,
    required this.onTap,
  });

  String _maskedNumber(String number) {
    final visibleDigits =
        number.length <= 4 ? number : number.substring(number.length - 4);
    return '•• $visibleDigits';
  }

  @override
  Widget build(BuildContext context) {
    final current = account;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 1.5,
      shadowColor: AppColors.cardShadowStrong,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.account_balance_outlined,
                  color: AppColors.darkGreen,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      current?.typeCompte ?? (isLoading ? 'Loading account' : 'Account'),
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      current == null
                          ? (isLoading ? 'Please wait' : 'No accounts found')
                          : _maskedNumber(current.nCompte),
                      style: const TextStyle(
                        color: AppColors.greyText,
                        fontSize: 13,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
              if (current != null) ...[
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Available',
                      style: TextStyle(
                        color: AppColors.greyText,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${current.solde.toStringAsFixed(2)} TND',
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
              if (showArrow) ...[
                const SizedBox(width: 8),
                const Icon(Icons.expand_more, color: AppColors.greyText),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
