class MedicineTemplate {
  final String condition;
  final List<String> medicines;
  final bool isSerious;

  MedicineTemplate({
    required this.condition,
    required this.medicines,
    required this.isSerious,
  });
}

final List<MedicineTemplate> seriousMedicineTemplates = [
  MedicineTemplate(
    condition: "High Blood Pressure (Hypertension)",
    medicines: ["Amlodipine", "Losartan", "Lisinopril"],
    isSerious: true,
  ),
  MedicineTemplate(
    condition: "Panic Attacks / Anxiety",
    medicines: ["Alprazolam (short-term)", "Sertraline", "Escitalopram"],
    isSerious: true,
  ),
  MedicineTemplate(
    condition: "Diabetes (Type 2)",
    medicines: ["Metformin", "Glipizide", "Insulin"],
    isSerious: true,
  ),
  MedicineTemplate(
    condition: "Heart Disease",
    medicines: ["Aspirin", "Atorvastatin", "Metoprolol"],
    isSerious: true,
  ),
  MedicineTemplate(
    condition: "Depression",
    medicines: ["Fluoxetine", "Sertraline", "Escitalopram"],
    isSerious: true,
  ),
  MedicineTemplate(
    condition: "Asthma",
    medicines: ["Albuterol", "Fluticasone", "Montelukast"],
    isSerious: true,
  ),
];
