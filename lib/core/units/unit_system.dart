enum UnitSystem { metric, imperial }

class Units {
  static const kgPerPound = 0.45359237;
  static const cmPerInch = 2.54;
  static const kmPerMile = 1.609344;

  static double poundsToKg(double pounds) => pounds * kgPerPound;
  static double kgToPounds(double kg) => kg / kgPerPound;
  static double inchesToCm(double inches) => inches * cmPerInch;
  static double cmToInches(double cm) => cm / cmPerInch;
  static double milesToKm(double miles) => miles * kmPerMile;
  static double kmToMiles(double km) => km / kmPerMile;
}
