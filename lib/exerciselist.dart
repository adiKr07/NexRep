enum MuscleGrps {
  chest,
  back,
  // cardio,
  legs,
  forearms,
  biceps,
  triceps,
  shoulders
}

class Exerciselist {
  final String label;
  final String imagePath;

  const Exerciselist({
    required this.label,
    required this.imagePath,
  });
}

final Map<MuscleGrps, List<Exerciselist>> eachMuscleExercises = {
  MuscleGrps.chest: [
    Exerciselist(label: 'Flat Barbell Bench Press', imagePath: 'assets/images/Barbell-Bench-Press_Chest.gif'),
    Exerciselist(label: 'Incline Barbell Bench Press', imagePath: 'assets/images/Barbell-Incline-Bench-Press_Chest.gif'),
    Exerciselist(label: 'Incline Dumbbell Bench Press', imagePath: 'assets/images/inclinedumbbellbenchpress.gif'),
    Exerciselist(label: 'High Cable Crossover', imagePath: 'assets/images/High_cable_crossovers.gif'),
    Exerciselist(label: 'Seated Machine Fly', imagePath: 'assets/images/seatedmachinefly.gif'),
  ],

  MuscleGrps.back: [
    Exerciselist(label: 'Wide Grip Pull Ups', imagePath: 'assets/images/Wide-Grip-Pull-Up.gif'),
    Exerciselist(label: 'Barbell Row', imagePath: 'assets/images/Barbell-Bent-Over-Row_Back.gif'),
    Exerciselist(label: 'Dumbbell Row', imagePath: 'assets/images/dumbbellrow.gif'),
    Exerciselist(label: 'Lat Pulldown', imagePath: 'assets/images/lat_pulldown.gif'),
    Exerciselist(label: 'T-Bar Row', imagePath: 'assets/images/tbarrow.gif'),
    Exerciselist(label: 'Assisted Pull Up', imagePath: 'assets/images/assistedpullup.gif'),
  ],

  MuscleGrps.biceps: [
    Exerciselist(label: 'EZ-Bar Curl', imagePath: 'assets/images/ez-bar-bicep-curl.gif'),
    Exerciselist(label: 'Seated Incline Dumbbell Curl', imagePath: 'assets/images/seatedinclinedumbellcurl.gif'),
    Exerciselist(label: 'Seated Dumbbell Hammer Curl', imagePath: 'assets/images/seated_dumbbell_hammer_curl.gif'),
    Exerciselist(label: 'Dumbbell Hammer Curl', imagePath: 'assets/images/hammercurl.gif'),
    Exerciselist(label: 'Dumbbell Curl', imagePath: 'assets/images/dumbbellcurl.gif'),
    Exerciselist(label: 'Machine Preacher Curl', imagePath: 'assets/images/machinepreachercurl.gif'),
  ],

  MuscleGrps.triceps: [
    Exerciselist(label: 'Rope Push Down', imagePath: 'assets/images/ropepushdown.gif'),
    Exerciselist(label: 'Bar Push Down', imagePath: 'assets/images/tricep_pushdown.gif'),
    Exerciselist(label: 'Barbell Skull Crushers', imagePath: 'assets/images/Barbell-Lying-Triceps-Extension_Upper-Arms.gif'),
    Exerciselist(label: 'Dumbbell Skull Crushers', imagePath: 'assets/images/dumbbellskullcrushers.gif'),
    Exerciselist(label: 'Dumbbell Overhead Triceps Extension', imagePath: 'assets/images/dumbelloverheadtricepextension.gif'),
    Exerciselist(label: 'Overhead Dumbbell Single Hand', imagePath: 'assets/images/singlehandoverheadextension.gif'),
  ],

  MuscleGrps.shoulders: [
    Exerciselist(label: 'Overhead Press', imagePath: 'assets/images/barbelloverheadpress.gif'),
    Exerciselist(label: 'Seated Dumbbell Press', imagePath: 'assets/images/Dumbbell-Shoulder-Press.gif'),
    Exerciselist(label: 'Cable Face Pull', imagePath: 'assets/images/cablefacepullgif.gif'),
    Exerciselist(label: 'Lateral Dumbbell Raise', imagePath: 'assets/images/lateral_raises.gif'),
    Exerciselist(label: 'Rear Delt Machine Fly', imagePath: 'assets/images/reardeltmachine.gif'),
    Exerciselist(label: 'Shrugs', imagePath: 'assets/images/shrugs.gif'),
  ],

  MuscleGrps.legs: [
    Exerciselist(label: 'Barbell Squat', imagePath: 'assets/images/squats.gif'),
    Exerciselist(label: 'Smith Machine Squat', imagePath: 'assets/images/smithmachinesquat.gif'),
    Exerciselist(label: 'Leg Press', imagePath: 'assets/images/leg_press.gif'),
    Exerciselist(label: 'Leg Extension Machine', imagePath: 'assets/images/legextensionmachine.gif'),
    Exerciselist(label: 'Lying Leg Curl Machine', imagePath: 'assets/images/lyinglegcurlmachine.gif'),
    Exerciselist(label: 'Standing Dumbbell Calf Raise', imagePath: 'assets/images/dumbellcalfraise.gif'),
  ],

  // MuscleGrps.cardio: [
  //   Exerciselist(label: 'Running'),
  //   Exerciselist(label: 'Cycling'),
  // ],

  MuscleGrps.forearms: [
    Exerciselist(label: 'One Arm Reverse Wrist Curls', imagePath: 'assets/images/singlearmreversewristcurls.gif'),
    Exerciselist(label: 'One Arm Wrist Curls', imagePath: 'assets/images/singlearmwristcurls.gif'),
    Exerciselist(label: 'Bar Reverse Wrist Curls', imagePath: 'assets/images/barreversewristcurl.gif'),
    Exerciselist(label: 'Bar Wrist Curls', imagePath: 'assets/images/barwristcurl.gif'),
    // Exerciselist(label: 'Farmers Walk'),
  ],
};