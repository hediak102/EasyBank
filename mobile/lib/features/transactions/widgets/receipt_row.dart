import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasized;
  final bool singleLine;
  final Widget? trailing;

  const ReceiptRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasized = false,
    this.singleLine = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final weight = emphasized ? FontWeight.w700 : FontWeight.w500;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: emphasized ? AppColors.text : AppColors.greyText,
                    fontWeight: weight,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                flex: 2,
                child: Text(
                  value,
                  maxLines: singleLine ? 1 : null,
                  softWrap: !singleLine,
                  overflow: singleLine ? TextOverflow.ellipsis : null,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: emphasized ? AppColors.darkGreen : AppColors.text,
                    fontWeight: weight,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.background),
      ],
    );
  }
}
