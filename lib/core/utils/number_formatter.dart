extension WesternDigits on String {
  /// Convertit tous les chiffres arabes orientaux (٠-٩) en chiffres standards (0-9)
  String toWesternDigits() {
    const eastern = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    const western = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    var result = this;
    for (int i = 0; i < eastern.length; i++) {
      result = result.replaceAll(eastern[i], western[i]);
    }
    return result;
  }
}
