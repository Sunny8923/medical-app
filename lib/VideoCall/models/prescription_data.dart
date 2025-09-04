class PrescriptionData {
  final String drugName;
  final String dosage;
  final String unit;
  final String frequency;
  final String duration;
  final String? instruction;
  final String? notes;

  PrescriptionData({
    required this.drugName,
    required this.dosage,
    required this.unit,
    required this.frequency,
    required this.duration,
    this.instruction,
    this.notes,
  });

  factory PrescriptionData.fromJson(Map<String, dynamic> json) {
    return PrescriptionData(
      drugName: json['drug_name']?.toString() ?? 'Unknown Medication',
      dosage: json['dosage']?.toString() ?? '',
      unit: json['unit']?.toString() ?? '',
      frequency: json['frequency']?.toString() ?? '',
      duration: json['duration']?.toString() ?? '0',
      instruction: json['instruction']?.toString(),
      notes: json['notes']?.toString(),
    );
  }

  String get frequencyPattern {
    final Map<String, String> frequencyMapping = {
      '1': '0-0-1',
      '2': '0-1-0',
      '3': '0-1-1',
      '4': '1-0-0',
      '5': '1-0-1',
      '6': '1-1-0',
      '7': '1-1-1',
    };
    return frequencyMapping[frequency] ?? 'Unknown Frequency';
  }
}
