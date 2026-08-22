enum UpdatePhase { idle, checking, downloading, ready, installing, error }

class AppRelease {
  const AppRelease({required this.version, required this.buildNumber, required this.artifactPath, required this.sha256, required this.mandatory, required this.releaseNotes, required this.minSupportedVersion});

  factory AppRelease.fromJson(Map<String, dynamic> json) => AppRelease(
        version: json['version'].toString(),
        buildNumber: json['build_number'] as int,
        artifactPath: json['artifact_path'].toString(),
        sha256: json['sha256'].toString().toLowerCase(),
        mandatory: json['mandatory'] == true,
        releaseNotes: json['release_notes']?.toString(),
        minSupportedVersion: json['min_supported_version']?.toString(),
      );

  final String version;
  final int buildNumber;
  final String artifactPath;
  final String sha256;
  final bool mandatory;
  final String? releaseNotes;
  final String? minSupportedVersion;

  Map<String, dynamic> toJson() => {'version': version, 'build_number': buildNumber, 'artifact_path': artifactPath, 'sha256': sha256, 'mandatory': mandatory, 'release_notes': releaseNotes, 'min_supported_version': minSupportedVersion};
}

class UpdateStatus {
  const UpdateStatus({this.phase = UpdatePhase.idle, this.release, this.required = false, this.error, this.installerPath});
  final UpdatePhase phase;
  final AppRelease? release;
  final bool required;
  final String? error;
  final String? installerPath;
}
