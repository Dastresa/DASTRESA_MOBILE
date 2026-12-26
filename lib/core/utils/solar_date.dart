import 'package:shamsi_date/shamsi_date.dart';

const _months = [
  'فروردین',
  'اردیبهشت',
  'خرداد',
  'تیر',
  'مرداد',
  'شهریور',
  'مهر',
  'آبان',
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
];
const _weekdays = [
  'دوشنبه',
  'سه‌شنبه',
  'چهارشنبه',
  'پنجشنبه',
  'جمعه',
  'شنبه',
  'یکشنبه',
];

String _digits(String value) {
  const digits = '۰۱۲۳۴۵۶۷۸۹';
  return value.replaceAllMapped(
    RegExp(r'[0-9]'),
    (m) => digits[int.parse(m.group(0)!)],
  );
}

String formatSolarDate(
  DateTime date, {
  bool compact = false,
  bool weekday = false,
}) {
  final local = date.toLocal();
  final j = Jalali.fromDateTime(local);
  if (compact) {
    return _digits(
      '${j.year}/${j.month.toString().padLeft(2, '0')}/${j.day.toString().padLeft(2, '0')}',
    );
  }
  final day =
      '${_digits('${j.day}')} ${_months[j.month - 1]} ${_digits('${j.year}')}';
  return weekday ? '${_weekdays[local.weekday - 1]}، $day' : day;
}
