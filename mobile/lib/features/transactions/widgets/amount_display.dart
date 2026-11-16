import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';

class AmountDisplay extends StatelessWidget {
  final TextEditingController controller;
  final String? Function(String?) validator;
  final ValueChanged<String> onChanged;

  const AmountDisplay({
    super.key,
    required this.controller,
    required this.validator,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
        ],
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: AppColors.text,
          fontSize: 44,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.5,
        ),
        decoration: InputDecoration(
          hintText: '0.00',
          hintStyle: const TextStyle(color: AppColors.greyText),
          suffix: const Padding(
            padding: EdgeInsets.only(left: 8),
            child: Text(
              'TND',
              style: TextStyle(
                color: AppColors.greyText,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          contentPadding: EdgeInsets.zero,
          errorStyle: const TextStyle(color: AppColors.error),
        ),
        validator: validator,
        onChanged: onChanged,
      ),
    );
  }
}
