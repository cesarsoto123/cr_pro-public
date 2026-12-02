enum WeightUnit {
  kg,
  lb;

  static WeightUnit fromDb(String value) => value == 'kg' ? kg : lb;

  String get dbValue => name;

  String get label => name;
}
