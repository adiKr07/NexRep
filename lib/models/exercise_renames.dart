const Map<String, String> exerciseRenames = {
  'T-Bar Row': 'Chest Supported T Bar Row',
  'Assisted Pull Up': 'Pull Up Assisted',
  'Overhead Press': 'Overhead Press (Barbell)',
  'Seated Dumbbell Press': 'Seated Overhead Press (Dumbbell)',
};

String currentExerciseName(String name) => exerciseRenames[name] ?? name;