abstract final class EquipmentAccess {
  static Set<String> expand(Iterable<String> choices) {
    final available = <String>{'bodyweight'};
    for (final choice in choices) {
      switch (choice) {
        case 'full_gym':
          available.addAll({
            'barbell',
            'dumbbell',
            'cable',
            'machine',
            'bench',
            'pullup_bar',
            'bands',
            'kettlebells',
            'e-z curl bar',
            'exercise ball',
            'medicine ball',
            'foam roll',
          });
        case 'home_dumbbells':
          available.add('dumbbell');
        default:
          available.add(choice);
      }
    }
    return available;
  }

  static bool permits(Iterable<String> choices, Iterable<String> required) =>
      required.every(expand(choices).contains);
}
