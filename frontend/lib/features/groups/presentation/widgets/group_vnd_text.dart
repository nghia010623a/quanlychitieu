import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';

class GroupVndText extends StatelessWidget {
  const GroupVndText({
    super.key,
    required this.amount,
    this.fontSize = 16,
    this.fontWeight = FontWeight.w800,
    this.color = AppColors.navy,
    this.prefix = '',
  });

  final double amount;
  final double fontSize;
  final FontWeight fontWeight;
  final Color color;
  final String prefix;

  @override
  Widget build(BuildContext context) {
    final formattedNumber = CurrencyFormatter.formatVnd(amount, withSymbol: false);
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontFamily: 'BeVietnamPro',
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
        ),
        children: [
          TextSpan(text: '$prefix$formattedNumber '),
          TextSpan(
            text: 'đ',
            style: TextStyle(
              fontSize: fontSize * 0.85,
              fontWeight: fontWeight,
              decoration: TextDecoration.underline,
            ),
          ),
        ],
      ),
    );
  }
}