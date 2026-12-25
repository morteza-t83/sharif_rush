String persianDigits(num number) {
  const digits = '۰۱۲۳۴۵۶۷۸۹';
  return number
      .toString()
      .replaceAllMapped(
        RegExp(r'[0-9]'),
        (match) => digits[int.parse(match[0]!)],
      )
      .replaceAll('.', '٫');
}
