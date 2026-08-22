class AppVersion implements Comparable<AppVersion> {
  AppVersion._(this.numbers, this.preRelease);

  factory AppVersion.parse(String input) {
    final withoutBuild = input.trim().split('+').first;
    final separator = withoutBuild.indexOf('-');
    final core = separator < 0 ? withoutBuild : withoutBuild.substring(0, separator);
    final preRelease = separator < 0 ? const <String>[] : withoutBuild.substring(separator + 1).split('.');
    final numbers = core.split('.').map(int.parse).toList();
    if (numbers.length != 3) throw FormatException('Versão inválida: $input');
    return AppVersion._(numbers, preRelease);
  }

  final List<int> numbers;
  final List<String> preRelease;

  @override
  int compareTo(AppVersion other) {
    for (var index = 0; index < 3; index++) {
      final comparison = numbers[index].compareTo(other.numbers[index]);
      if (comparison != 0) return comparison;
    }
    if (preRelease.isEmpty && other.preRelease.isEmpty) return 0;
    if (preRelease.isEmpty) return 1;
    if (other.preRelease.isEmpty) return -1;
    final length = preRelease.length > other.preRelease.length ? preRelease.length : other.preRelease.length;
    for (var index = 0; index < length; index++) {
      if (index >= preRelease.length) return -1;
      if (index >= other.preRelease.length) return 1;
      final leftNumber = int.tryParse(preRelease[index]);
      final rightNumber = int.tryParse(other.preRelease[index]);
      int comparison;
      if (leftNumber != null && rightNumber != null) {
        comparison = leftNumber.compareTo(rightNumber);
      } else if (leftNumber != null) {
        comparison = -1;
      } else if (rightNumber != null) {
        comparison = 1;
      } else {
        comparison = preRelease[index].compareTo(other.preRelease[index]);
      }
      if (comparison != 0) return comparison;
    }
    return 0;
  }
}
