import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

@JS('AudioContext')
extension type _JsAudioContext._(JSObject _) implements JSObject {
  external factory _JsAudioContext();
  external String get state;
  external double get currentTime;
  external _JsAudioDestinationNode get destination;
  external JSPromise<JSAny?> resume();
  external _JsOscillatorNode createOscillator();
  external _JsGainNode createGain();
}

@JS('webkitAudioContext')
extension type _JsWebkitAudioContext._(JSObject _) implements JSObject {
  external factory _JsWebkitAudioContext();
  external String get state;
  external double get currentTime;
  external _JsAudioDestinationNode get destination;
  external JSPromise<JSAny?> resume();
  external _JsOscillatorNode createOscillator();
  external _JsGainNode createGain();
}

@JS()
extension type _JsAudioDestinationNode._(JSObject _) implements JSObject {}

@JS()
extension type _JsAudioParam._(JSObject _) implements JSObject {
  external void setValueAtTime(double value, double startTime);
  external void exponentialRampToValueAtTime(double value, double endTime);
}

@JS()
extension type _JsOscillatorNode._(JSObject _) implements JSObject {
  external set type(String value);
  external _JsAudioParam get frequency;
  external void connect(JSObject destination);
  external void start(double when);
  external void stop(double when);
  external void disconnect();
}

@JS()
extension type _JsGainNode._(JSObject _) implements JSObject {
  external _JsAudioParam get gain;
  external void connect(JSObject destination);
  external void disconnect();
}

@JS('navigator.vibrate')
external bool? _jsVibratePattern(JSArray<JSNumber> pattern);

void main() {
  runApp(const TrainingLogApp());
}

class TrainingLogApp extends StatelessWidget {
  const TrainingLogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'マイ・トレーニングログ',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const TrainingLogPage(),
    );
  }
}

class TrainingLog {
  TrainingLog({
    required this.id,
    required this.exercise,
    required this.weightKg,
    required this.reps,
    required this.date,
    this.memo = '',
  });

  final String id;
  final String exercise;
  final double weightKg;
  final int reps;
  final DateTime date;
  final String memo;

  double get volumeKg {
    if (weightKg <= 0 || reps <= 0) return 0;
    return weightKg * reps;
  }

  TrainingLog copyWith({
    String? id,
    String? exercise,
    double? weightKg,
    int? reps,
    DateTime? date,
    String? memo,
  }) {
    return TrainingLog(
      id: id ?? this.id,
      exercise: exercise ?? this.exercise,
      weightKg: weightKg ?? this.weightKg,
      reps: reps ?? this.reps,
      date: date ?? this.date,
      memo: memo ?? this.memo,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'exercise': exercise,
      'weightKg': weightKg,
      'reps': reps,
      'date': date.toIso8601String(),
      'memo': memo,
    };
  }

  factory TrainingLog.fromJson(Map<String, dynamic> json) {
    return TrainingLog(
      id: json['id'] as String,
      exercise: json['exercise'] as String,
      weightKg: (json['weightKg'] as num).toDouble(),
      reps: json['reps'] as int,
      date: DateTime.parse(json['date'] as String),
      memo: (json['memo'] as String?) ?? '',
    );
  }
}

class MuscleProfile {
  const MuscleProfile({
    required this.bodyPart,
    required this.primaryMuscle,
    required this.secondaryMuscles,
  });

  final String bodyPart;
  final String primaryMuscle;
  final List<String> secondaryMuscles;
}

class ExerciseSessionSnapshot {
  ExerciseSessionSnapshot({
    required this.dayDate,
    required this.weightKg,
    required this.reps,
    required this.setCount,
    required this.totalVolumeKg,
  });

  final DateTime dayDate;
  final double weightKg;
  final int reps;
  final int setCount;
  final double totalVolumeKg;
}

class ExerciseProgressSummary {
  ExerciseProgressSummary({
    required this.exercise,
    required this.bodyPart,
    required this.primaryMuscle,
    required this.routineNames,
    required this.latest,
    required this.previous,
    required this.maxWeightKg,
    required this.maxSessionVolumeKg,
    required this.recentChronological,
  });

  final String exercise;
  final String bodyPart;
  final String primaryMuscle;
  final List<String> routineNames;
  final ExerciseSessionSnapshot? latest;
  final ExerciseSessionSnapshot? previous;
  final double? maxWeightKg;
  final double maxSessionVolumeKg;
  final List<ExerciseSessionSnapshot> recentChronological;
}

class DaySessionSummary {
  DaySessionSummary({
    required this.dayDate,
    required this.logs,
    required this.exerciseSets,
    required this.bodyPartVolumes,
    required this.totalVolumeKg,
    this.isCompleted = false,
  });

  final DateTime dayDate;
  final List<TrainingLog> logs;
  final Map<String, int> exerciseSets;
  final Map<String, double> bodyPartVolumes;
  final double totalVolumeKg;
  final bool isCompleted;

  int get setCount => logs.length;
}

class GroupedSessionSet {
  GroupedSessionSet({
    required this.exercise,
    required this.weightKg,
    required this.reps,
    required this.logs,
  });

  final String exercise;
  final double weightKg;
  final int reps;
  final List<TrainingLog> logs;

  int get setCount => logs.length;

  DateTime get latestDate => logs.first.date;

  List<String> get distinctMemos {
    final seen = <String>{};
    final result = <String>[];
    for (final log in logs.reversed) {
      final m = log.memo.trim();
      if (m.isNotEmpty && seen.add(m)) {
        result.add(m);
      }
    }
    return result;
  }
}

class ExercisePrescription {
  ExercisePrescription({
    required this.weightKg,
    required this.reps,
    required this.targetSets,
  });

  final double weightKg;
  final int reps;
  final int targetSets;

  ExercisePrescription copyWith({
    double? weightKg,
    int? reps,
    int? targetSets,
  }) {
    return ExercisePrescription(
      weightKg: weightKg ?? this.weightKg,
      reps: reps ?? this.reps,
      targetSets: targetSets ?? this.targetSets,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'weightKg': weightKg,
      'reps': reps,
      'targetSets': targetSets,
    };
  }

  factory ExercisePrescription.fromJson(Map<String, dynamic> json) {
    return ExercisePrescription(
      weightKg: ((json['weightKg'] as num?) ?? 20.0).toDouble(),
      reps: (json['reps'] as int?) ?? 10,
      targetSets: (json['targetSets'] as int?) ?? 3,
    );
  }
}

class WorkoutRoutine {
  WorkoutRoutine({
    required this.id,
    required this.name,
    required this.exercises,
    this.restSeconds = 120,
    Map<String, ExercisePrescription>? prescriptions,
  }) : prescriptions = prescriptions ?? {};

  final String id;
  final String name;
  final List<String> exercises;
  final int restSeconds;
  final Map<String, ExercisePrescription> prescriptions;

  int get totalTargetSets {
    if (exercises.isEmpty) return 3;
    return exercises.fold(
      0,
      (sum, ex) => sum + (prescriptions[ex]?.targetSets ?? 3),
    );
  }

  ExercisePrescription prescriptionFor(
    String exercise, {
    double fallbackWeight = 20.0,
    int fallbackReps = 10,
    int fallbackSets = 3,
  }) {
    return prescriptions[exercise] ??
        ExercisePrescription(
          weightKg: fallbackWeight,
          reps: fallbackReps,
          targetSets: fallbackSets,
        );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'exercises': exercises,
      'restSeconds': restSeconds,
      'prescriptions': prescriptions.map(
        (key, value) => MapEntry(key, value.toJson()),
      ),
    };
  }

  factory WorkoutRoutine.fromJson(Map<String, dynamic> json) {
    final exercises = (json['exercises'] as List<dynamic>)
        .map((e) => e.toString())
        .toList();
    final legacySets = (json['targetSets'] as int?) ?? 3;
    final parsedPrescriptions = <String, ExercisePrescription>{};

    final rawPresc = json['prescriptions'];
    if (rawPresc is Map<String, dynamic>) {
      rawPresc.forEach((key, val) {
        if (val is Map<String, dynamic>) {
          parsedPrescriptions[key] = ExercisePrescription.fromJson(val);
        }
      });
    }

    for (final ex in exercises) {
      parsedPrescriptions.putIfAbsent(
        ex,
        () => ExercisePrescription(
          weightKg: 20.0,
          reps: 10,
          targetSets: legacySets,
        ),
      );
    }

    return WorkoutRoutine(
      id: json['id'] as String,
      name: json['name'] as String,
      exercises: exercises,
      restSeconds: (json['restSeconds'] as int?) ?? 120,
      prescriptions: parsedPrescriptions,
    );
  }
}

class TrainingLogPage extends StatefulWidget {
  const TrainingLogPage({super.key});

  @override
  State<TrainingLogPage> createState() => _TrainingLogPageState();
}

class _TrainingLogPageState extends State<TrainingLogPage>
    with WidgetsBindingObserver {
  static const String _newRoutineValue = '__NEW__';
  static const String _logsStorageKey = 'training_logs_v2';
  static const String _favoritesStorageKey = 'favorite_exercises_v2';
  static const String _routinesStorageKey = 'workout_routines_v3';
  static const String _exerciseWeightsStorageKey = 'exercise_weights_v2';
  static const String _exerciseRepsStorageKey = 'exercise_reps_v2';
  static const String _completedDaysStorageKey = 'completed_session_days_v1';

  static const String _filterAll = '__ALL__';
  static const String _filterOther = '__OTHER__';

  static const int _defaultTargetSets = 3;
  static const int _defaultRestSeconds = 120;

  static const List<String> _bodyPartOrder = ['胸', '肩', '腕', '背中', '脚'];

  static const Map<String, MuscleProfile> _muscleProfiles = {
    'ベンチプレス': MuscleProfile(
      bodyPart: '胸',
      primaryMuscle: '大胸筋中部',
      secondaryMuscles: ['三角筋前部', '上腕三頭筋'],
    ),
    'ダンベルプレス': MuscleProfile(
      bodyPart: '胸',
      primaryMuscle: '大胸筋中部',
      secondaryMuscles: ['三角筋前部', '上腕三頭筋'],
    ),
    'インクラインダンベルプレス': MuscleProfile(
      bodyPart: '胸',
      primaryMuscle: '大胸筋上部',
      secondaryMuscles: ['三角筋前部', '上腕三頭筋'],
    ),
    'ダンベルフライ': MuscleProfile(
      bodyPart: '胸',
      primaryMuscle: '大胸筋内側・中部',
      secondaryMuscles: ['三角筋前部'],
    ),
    'ペックフライ': MuscleProfile(
      bodyPart: '胸',
      primaryMuscle: '大胸筋中部',
      secondaryMuscles: ['三角筋前部'],
    ),
    'ケーブルクロスオーバー': MuscleProfile(
      bodyPart: '胸',
      primaryMuscle: '大胸筋下部・内側',
      secondaryMuscles: ['三角筋前部'],
    ),
    'ディップス（胸）': MuscleProfile(
      bodyPart: '胸',
      primaryMuscle: '大胸筋下部',
      secondaryMuscles: ['上腕三頭筋', '三角筋前部'],
    ),
    'ショルダープレス': MuscleProfile(
      bodyPart: '肩',
      primaryMuscle: '三角筋前部・側部',
      secondaryMuscles: ['上腕三頭筋', '僧帽筋上部'],
    ),
    'ミリタリープレス': MuscleProfile(
      bodyPart: '肩',
      primaryMuscle: '三角筋前部',
      secondaryMuscles: ['上腕三頭筋', '大胸筋上部'],
    ),
    'サイドレイズ': MuscleProfile(
      bodyPart: '肩',
      primaryMuscle: '三角筋側部',
      secondaryMuscles: ['僧帽筋上部'],
    ),
    'リアレイズ': MuscleProfile(
      bodyPart: '肩',
      primaryMuscle: '三角筋後部',
      secondaryMuscles: ['菱形筋', '僧帽筋中部'],
    ),
    'フロントレイズ': MuscleProfile(
      bodyPart: '肩',
      primaryMuscle: '三角筋前部',
      secondaryMuscles: ['大胸筋上部'],
    ),
    'アップライトロウ': MuscleProfile(
      bodyPart: '肩',
      primaryMuscle: '三角筋側部',
      secondaryMuscles: ['僧帽筋上部', '上腕二頭筋'],
    ),
    'フェイスプル': MuscleProfile(
      bodyPart: '肩',
      primaryMuscle: '三角筋後部',
      secondaryMuscles: ['僧帽筋中部・下部', '棘下筋'],
    ),
    'バーベルカール': MuscleProfile(
      bodyPart: '腕',
      primaryMuscle: '上腕二頭筋',
      secondaryMuscles: ['腕橈骨筋', '前腕屈筋群'],
    ),
    'ダンベルカール': MuscleProfile(
      bodyPart: '腕',
      primaryMuscle: '上腕二頭筋',
      secondaryMuscles: ['腕橈骨筋'],
    ),
    'インクラインダンベルカール': MuscleProfile(
      bodyPart: '腕',
      primaryMuscle: '上腕二頭筋長頭',
      secondaryMuscles: ['腕橈骨筋'],
    ),
    'ハンマーカール': MuscleProfile(
      bodyPart: '腕',
      primaryMuscle: '腕橈骨筋・上腕筋',
      secondaryMuscles: ['上腕二頭筋'],
    ),
    'ケーブルトライセプスプッシュダウン': MuscleProfile(
      bodyPart: '腕',
      primaryMuscle: '上腕三頭筋外側頭',
      secondaryMuscles: ['上腕三頭筋長頭'],
    ),
    'フレンチプレス': MuscleProfile(
      bodyPart: '腕',
      primaryMuscle: '上腕三頭筋長頭',
      secondaryMuscles: ['上腕三頭筋内側頭'],
    ),
    'スカルクラッシャー': MuscleProfile(
      bodyPart: '腕',
      primaryMuscle: '上腕三頭筋長頭・外側頭',
      secondaryMuscles: ['上腕三頭筋内側頭'],
    ),
    'ラットプルダウン': MuscleProfile(
      bodyPart: '背中',
      primaryMuscle: '広背筋',
      secondaryMuscles: ['大円筋', '上腕二頭筋', '僧帽筋下部'],
    ),
    'デッドリフト': MuscleProfile(
      bodyPart: '背中',
      primaryMuscle: '脊柱起立筋・広背筋',
      secondaryMuscles: ['ハムストリングス', '大臀筋', '僧帽筋'],
    ),
    'ベントオーバーロウ': MuscleProfile(
      bodyPart: '背中',
      primaryMuscle: '広背筋・僧帽筋中部',
      secondaryMuscles: ['菱形筋', '三角筋後部', '上腕二頭筋'],
    ),
    'シーテッドロウ': MuscleProfile(
      bodyPart: '背中',
      primaryMuscle: '僧帽筋中部・菱形筋',
      secondaryMuscles: ['広背筋', '三角筋後部', '上腕二頭筋'],
    ),
    'ワンハンドロウ': MuscleProfile(
      bodyPart: '背中',
      primaryMuscle: '広背筋',
      secondaryMuscles: ['菱形筋', '三角筋後部', '上腕二頭筋'],
    ),
    'アイソラテラルロウ': MuscleProfile(
      bodyPart: '背中',
      primaryMuscle: '広背筋・僧帽筋中部',
      secondaryMuscles: ['菱形筋', '上腕二頭筋'],
    ),
    'アシストチンニング': MuscleProfile(
      bodyPart: '背中',
      primaryMuscle: '広背筋',
      secondaryMuscles: ['大円筋', '上腕二頭筋'],
    ),
    'バーベルスクワット': MuscleProfile(
      bodyPart: '脚',
      primaryMuscle: '大腿四頭筋・大臀筋',
      secondaryMuscles: ['ハムストリングス', '内転筋群'],
    ),
    'レッグプレス': MuscleProfile(
      bodyPart: '脚',
      primaryMuscle: '大腿四頭筋',
      secondaryMuscles: ['大臀筋', 'ハムストリングス'],
    ),
    'レッグエクステンション': MuscleProfile(
      bodyPart: '脚',
      primaryMuscle: '大腿四頭筋',
      secondaryMuscles: [],
    ),
    'レッグカール': MuscleProfile(
      bodyPart: '脚',
      primaryMuscle: 'ハムストリングス',
      secondaryMuscles: ['腓腹筋'],
    ),
    'ブルガリアンスクワット': MuscleProfile(
      bodyPart: '脚',
      primaryMuscle: '大腿四頭筋・大臀筋',
      secondaryMuscles: ['ハムストリングス', '中臀筋'],
    ),
    'ルーマニアンデッドリフト': MuscleProfile(
      bodyPart: '脚',
      primaryMuscle: 'ハムストリングス・大臀筋',
      secondaryMuscles: ['脊柱起立筋'],
    ),
    'カーフレイズ': MuscleProfile(
      bodyPart: '脚',
      primaryMuscle: '下腿三頭筋（腓腹筋・ヒラメ筋）',
      secondaryMuscles: [],
    ),
  };

  static const Map<String, List<String>> _bodyPartExercises = {
    '胸': [
      'ベンチプレス',
      'ダンベルプレス',
      'インクラインダンベルプレス',
      'ダンベルフライ',
      'ペックフライ',
      'ケーブルクロスオーバー',
      'ディップス（胸）',
    ],
    '肩': [
      'ショルダープレス',
      'ミリタリープレス',
      'サイドレイズ',
      'リアレイズ',
      'フロントレイズ',
      'アップライトロウ',
      'フェイスプル',
    ],
    '腕': [
      'バーベルカール',
      'ダンベルカール',
      'インクラインダンベルカール',
      'ハンマーカール',
      'ケーブルトライセプスプッシュダウン',
      'フレンチプレス',
      'スカルクラッシャー',
    ],
    '背中': [
      'ラットプルダウン',
      'デッドリフト',
      'ベントオーバーロウ',
      'シーテッドロウ',
      'ワンハンドロウ',
      'アイソラテラルロウ',
      'アシストチンニング',
    ],
    '脚': [
      'バーベルスクワット',
      'レッグプレス',
      'レッグエクステンション',
      'レッグカール',
      'ブルガリアンスクワット',
      'ルーマニアンデッドリフト',
      'カーフレイズ',
    ],
  };

  static const List<String> _defaultFavorites = [
    'ベンチプレス',
    'インクラインダンベルプレス',
    'ミリタリープレス',
    'ラットプルダウン',
    'アイソラテラルロウ',
    'アシストチンニング',
    'サイドレイズ',
    'フェイスプル',
    'インクラインダンベルカール',
    'フレンチプレス',
    'ブルガリアンスクワット',
  ];

  static const Map<String, double> _defaultExerciseWeights = {
    'ベンチプレス': 60.0,
    'ダンベルプレス': 22.5,
    'インクラインダンベルプレス': 22.5,
    'ダンベルフライ': 14.0,
    'ペックフライ': 40.0,
    'ケーブルクロスオーバー': 15.0,
    'ディップス（胸）': 0.0,
    'ショルダープレス': 20.0,
    'ミリタリープレス': 40.0,
    'サイドレイズ': 12.5,
    'リアレイズ': 10.0,
    'フロントレイズ': 10.0,
    'アップライトロウ': 30.0,
    'フェイスプル': 45.0,
    'バーベルカール': 25.0,
    'ダンベルカール': 12.0,
    'インクラインダンベルカール': 10.0,
    'ハンマーカール': 12.0,
    'ケーブルトライセプスプッシュダウン': 25.0,
    'フレンチプレス': 22.5,
    'スカルクラッシャー': 25.0,
    'ラットプルダウン': 40.0,
    'デッドリフト': 80.0,
    'ベントオーバーロウ': 50.0,
    'シーテッドロウ': 40.0,
    'ワンハンドロウ': 22.5,
    'アイソラテラルロウ': 20.0,
    'アシストチンニング': -20.0,
    'バーベルスクワット': 70.0,
    'レッグプレス': 100.0,
    'レッグエクステンション': 45.0,
    'レッグカール': 35.0,
    'ブルガリアンスクワット': 20.0,
    'ルーマニアンデッドリフト': 60.0,
    'カーフレイズ': 50.0,
  };

  static const Map<String, int> _defaultExerciseReps = {
    'ベンチプレス': 10,
    'ダンベルプレス': 10,
    'インクラインダンベルプレス': 10,
    'ダンベルフライ': 12,
    'ペックフライ': 12,
    'ケーブルクロスオーバー': 12,
    'ディップス（胸）': 10,
    'ショルダープレス': 10,
    'ミリタリープレス': 10,
    'サイドレイズ': 15,
    'リアレイズ': 15,
    'フロントレイズ': 12,
    'アップライトロウ': 12,
    'フェイスプル': 15,
    'バーベルカール': 10,
    'ダンベルカール': 12,
    'インクラインダンベルカール': 12,
    'ハンマーカール': 12,
    'ケーブルトライセプスプッシュダウン': 12,
    'フレンチプレス': 12,
    'スカルクラッシャー': 10,
    'ラットプルダウン': 12,
    'デッドリフト': 8,
    'ベントオーバーロウ': 10,
    'シーテッドロウ': 12,
    'ワンハンドロウ': 10,
    'アイソラテラルロウ': 12,
    'アシストチンニング': 10,
    'バーベルスクワット': 10,
    'レッグプレス': 12,
    'レッグエクステンション': 12,
    'レッグカール': 12,
    'ブルガリアンスクワット': 10,
    'ルーマニアンデッドリフト': 10,
    'カーフレイズ': 15,
  };

  static const Map<String, int> _defaultExerciseSets = {
    'ベンチプレス': _defaultTargetSets,
    'ダンベルプレス': _defaultTargetSets,
    'インクラインダンベルプレス': _defaultTargetSets,
    'ダンベルフライ': _defaultTargetSets,
    'ペックフライ': _defaultTargetSets,
    'ケーブルクロスオーバー': _defaultTargetSets,
    'ディップス（胸）': _defaultTargetSets,
    'ショルダープレス': _defaultTargetSets,
    'ミリタリープレス': _defaultTargetSets,
    'サイドレイズ': _defaultTargetSets,
    'リアレイズ': _defaultTargetSets,
    'フロントレイズ': _defaultTargetSets,
    'アップライトロウ': _defaultTargetSets,
    'フェイスプル': _defaultTargetSets,
    'バーベルカール': _defaultTargetSets,
    'ダンベルカール': _defaultTargetSets,
    'インクラインダンベルカール': _defaultTargetSets,
    'ハンマーカール': _defaultTargetSets,
    'ケーブルトライセプスプッシュダウン': _defaultTargetSets,
    'フレンチプレス': _defaultTargetSets,
    'スカルクラッシャー': _defaultTargetSets,
    'ラットプルダウン': _defaultTargetSets,
    'デッドリフト': _defaultTargetSets,
    'ベントオーバーロウ': _defaultTargetSets,
    'シーテッドロウ': _defaultTargetSets,
    'ワンハンドロウ': _defaultTargetSets,
    'アイソラテラルロウ': _defaultTargetSets,
    'アシストチンニング': _defaultTargetSets,
    'バーベルスクワット': _defaultTargetSets,
    'レッグプレス': _defaultTargetSets,
    'レッグエクステンション': _defaultTargetSets,
    'レッグカール': _defaultTargetSets,
    'ブルガリアンスクワット': _defaultTargetSets,
    'ルーマニアンデッドリフト': _defaultTargetSets,
    'カーフレイズ': _defaultTargetSets,
  };

  static final List<WorkoutRoutine> _defaultRoutines = [
    WorkoutRoutine(
      id: 'routine_push',
      name: 'プッシュ（胸・肩・三頭）',
      exercises: [
        'ベンチプレス',
        'インクラインダンベルプレス',
        'ミリタリープレス',
        'サイドレイズ',
        'フレンチプレス',
      ],
      restSeconds: _defaultRestSeconds,
      prescriptions: {
        'ベンチプレス': ExercisePrescription(
          weightKg: 60.0,
          reps: 10,
          targetSets: _defaultTargetSets,
        ),
        'インクラインダンベルプレス': ExercisePrescription(
          weightKg: 22.5,
          reps: 10,
          targetSets: _defaultTargetSets,
        ),
        'ミリタリープレス': ExercisePrescription(
          weightKg: 40.0,
          reps: 10,
          targetSets: _defaultTargetSets,
        ),
        'サイドレイズ': ExercisePrescription(
          weightKg: 12.5,
          reps: 15,
          targetSets: _defaultTargetSets,
        ),
        'フレンチプレス': ExercisePrescription(
          weightKg: 22.5,
          reps: 12,
          targetSets: _defaultTargetSets,
        ),
      },
    ),
    WorkoutRoutine(
      id: 'routine_pull',
      name: 'プル（背中・リア・二頭）',
      exercises: [
        'ラットプルダウン',
        'アイソラテラルロウ',
        'アシストチンニング',
        'フェイスプル',
        'インクラインダンベルカール',
      ],
      restSeconds: _defaultRestSeconds,
      prescriptions: {
        'ラットプルダウン': ExercisePrescription(
          weightKg: 40.0,
          reps: 12,
          targetSets: _defaultTargetSets,
        ),
        'アイソラテラルロウ': ExercisePrescription(
          weightKg: 20.0,
          reps: 12,
          targetSets: _defaultTargetSets,
        ),
        'アシストチンニング': ExercisePrescription(
          weightKg: -20.0,
          reps: 10,
          targetSets: _defaultTargetSets,
        ),
        'フェイスプル': ExercisePrescription(
          weightKg: 45.0,
          reps: 15,
          targetSets: _defaultTargetSets,
        ),
        'インクラインダンベルカール': ExercisePrescription(
          weightKg: 10.0,
          reps: 12,
          targetSets: _defaultTargetSets,
        ),
      },
    ),
    WorkoutRoutine(
      id: 'routine_legs',
      name: 'レッグ（下半身）',
      exercises: [
        'ブルガリアンスクワット',
      ],
      restSeconds: _defaultRestSeconds,
      prescriptions: {
        'ブルガリアンスクワット': ExercisePrescription(
          weightKg: 20.0,
          reps: 10,
          targetSets: _defaultTargetSets,
        ),
      },
    ),
  ];

  final List<String> _favoriteExercises = List<String>.from(_defaultFavorites);
  final List<WorkoutRoutine> _routines = _defaultRoutines
      .map(
        (r) => WorkoutRoutine(
          id: r.id,
          name: r.name,
          exercises: List<String>.from(r.exercises),
          restSeconds: r.restSeconds,
          prescriptions: r.prescriptions.map(
            (k, v) => MapEntry(k, v.copyWith()),
          ),
        ),
      )
      .toList();

  final Map<String, double> _exerciseWeights =
      Map<String, double>.from(_defaultExerciseWeights);
  final Map<String, int> _exerciseReps =
      Map<String, int>.from(_defaultExerciseReps);
  final Set<String> _completedDayKeys = <String>{};

  final TextEditingController _exerciseController =
      TextEditingController(text: 'ベンチプレス');
  final TextEditingController _weightController =
      TextEditingController(text: '60');
  final TextEditingController _repsController =
      TextEditingController(text: '10');
  final TextEditingController _memoController = TextEditingController();

  final List<TrainingLog> _logs = [];
  String? _selectedRoutineId;
  int _navIndex = 0;
  int _sessionIndex = 0;
  String _selectedRoutineFilter = _filterAll;
  bool _isLoading = true;
  bool _isMemoExpanded = false;

  Timer? _restTimer;
  int _restDurationSec = _defaultRestSeconds;
  int _remainingSec = 0;
  bool _isTimerRunning = false;
  DateTime? _timerEndsAt;

  _JsAudioContext? _audioCtx;
  final List<_JsOscillatorNode> _activeOscillators = [];
  final List<_JsGainNode> _activeGains = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSavedData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopTimerAudio();
    _restTimer?.cancel();
    _exerciseController.dispose();
    _weightController.dispose();
    _repsController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isTimerRunning) {
      _syncRestTimerFromClock();
    }
  }

  String _dayKeyForDate(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  bool get _isTodayCompleted =>
      _completedDayKeys.contains(_dayKeyForDate(DateTime.now()));

  void _completeTodaySession() {
    _stopTimerAudio();
    _restTimer?.cancel();
    final key = _dayKeyForDate(DateTime.now());
    final alreadyCompleted = _completedDayKeys.contains(key);

    setState(() {
      _remainingSec = 0;
      _isTimerRunning = false;
      _timerEndsAt = null;
      if (alreadyCompleted) {
        _completedDayKeys.remove(key);
      } else {
        _completedDayKeys.add(key);
      }
    });
    _saveCompletedDays();

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          alreadyCompleted
              ? '今日のセット完了を取り消しました（記録は続行できます）'
              : '今日のセットを完了しました！お疲れさまでした',
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  _JsAudioContext? _ensureAudioContext() {
    try {
      if (_audioCtx != null) return _audioCtx;
      try {
        _audioCtx = _JsAudioContext();
      } catch (_) {
        final wk = _JsWebkitAudioContext();
        _audioCtx = wk as _JsAudioContext;
      }
      return _audioCtx;
    } catch (_) {
      return null;
    }
  }

  void _unlockOrResumeAudio() {
    try {
      final ctx = _ensureAudioContext();
      if (ctx == null) return;
      if (ctx.state == 'suspended') {
        ctx.resume();
      }
    } catch (_) {}
  }

  void _stopTimerAudio() {
    for (final osc in _activeOscillators) {
      try {
        osc.stop(0);
      } catch (_) {}
      try {
        osc.disconnect();
      } catch (_) {}
    }
    for (final gain in _activeGains) {
      try {
        gain.disconnect();
      } catch (_) {}
    }
    _activeOscillators.clear();
    _activeGains.clear();
  }

  void _vibrateOnTimerComplete() {
    try {
      final pattern = [400, 150, 400, 150, 600]
          .map((ms) => ms.toJS)
          .toList()
          .toJS;
      _jsVibratePattern(pattern);
    } catch (_) {}
  }

  void _playTimerFinishBeep() {
    _vibrateOnTimerComplete();
    try {
      _stopTimerAudio();
      _unlockOrResumeAudio();
      final ctx = _audioCtx;
      if (ctx == null) return;

      final now = ctx.currentTime;

      void toneAt(
        double startOffset,
        double freq,
        double duration,
        double peak,
      ) {
        final osc = ctx.createOscillator();
        final gain = ctx.createGain();

        osc.type = 'sine';
        osc.frequency.setValueAtTime(freq, now + startOffset);

        gain.gain.setValueAtTime(peak, now + startOffset);
        gain.gain.exponentialRampToValueAtTime(
          0.001,
          now + startOffset + duration,
        );

        osc.connect(gain);
        gain.connect(ctx.destination);

        osc.start(now + startOffset);
        osc.stop(now + startOffset + duration);

        _activeOscillators.add(osc);
        _activeGains.add(gain);
      }

      toneAt(0.0, 880.0, 0.35, 0.22);
      toneAt(1.2, 987.77, 0.35, 0.22);
      toneAt(2.4, 880.0, 0.35, 0.22);
      toneAt(3.6, 1174.66, 1.4, 0.25);
    } catch (_) {}
  }

  void _undoLogById(String logId) {
    final idx = _logs.indexWhere((item) => item.id == logId);
    if (idx < 0) return;
    final removed = _logs[idx];
    setState(() {
      _logs.removeAt(idx);
    });
    _saveLogs();
    _resetRestTimer();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '取り消しました: ${removed.exercise}（${_formatWeight(removed.weightKg)}kg × ${removed.reps}回）',
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showRecordedToast(TrainingLog recorded) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '記録: ${recorded.exercise}（${_formatWeight(recorded.weightKg)}kg × ${recorded.reps}回）',
        ),
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: '元に戻す',
          onPressed: () => _undoLogById(recorded.id),
        ),
      ),
    );
  }

  Future<void> _loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedFavorites = prefs.getStringList(_favoritesStorageKey);
    final savedCompletedDays = prefs.getStringList(_completedDaysStorageKey);
    final rawLogsJson = prefs.getString(_logsStorageKey);
    final rawRoutinesJson = prefs.getString(_routinesStorageKey);
    final rawExerciseWeightsJson = prefs.getString(_exerciseWeightsStorageKey);
    final rawExerciseRepsJson = prefs.getString(_exerciseRepsStorageKey);

    final loadedLogs = <TrainingLog>[];
    if (rawLogsJson != null && rawLogsJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawLogsJson) as List<dynamic>;
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            loadedLogs.add(TrainingLog.fromJson(item));
          }
        }
      } catch (_) {}
    }

    final hasSavedRoutines = prefs.containsKey(_routinesStorageKey);
    final loadedRoutines = <WorkoutRoutine>[];
    if (rawRoutinesJson != null && rawRoutinesJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawRoutinesJson) as List<dynamic>;
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            loadedRoutines.add(WorkoutRoutine.fromJson(item));
          }
        }
      } catch (_) {}
    }

    final loadedWeights = <String, double>{};
    if (rawExerciseWeightsJson != null && rawExerciseWeightsJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawExerciseWeightsJson) as Map<String, dynamic>;
        decoded.forEach((key, val) {
          if (val is num) {
            loadedWeights[key] = val.toDouble();
          }
        });
      } catch (_) {}
    }

    final loadedReps = <String, int>{};
    if (rawExerciseRepsJson != null && rawExerciseRepsJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawExerciseRepsJson) as Map<String, dynamic>;
        decoded.forEach((key, val) {
          if (val is int) {
            loadedReps[key] = val;
          } else if (val is num) {
            loadedReps[key] = val.toInt();
          }
        });
      } catch (_) {}
    }

    if (!mounted) return;

    setState(() {
      if (savedFavorites != null && savedFavorites.isNotEmpty) {
        _favoriteExercises
          ..clear()
          ..addAll(savedFavorites);
      }
      _completedDayKeys
        ..clear()
        ..addAll(savedCompletedDays ?? const []);
      if (hasSavedRoutines) {
        _routines
          ..clear()
          ..addAll(loadedRoutines);
      }
      _selectedRoutineId = _routines.isNotEmpty ? _routines.first.id : null;
      _restDurationSec = _routines.isNotEmpty
          ? _routines.first.restSeconds
          : _defaultRestSeconds;
      _logs
        ..clear()
        ..addAll(loadedLogs);

      _exerciseWeights
        ..clear()
        ..addAll(_defaultExerciseWeights)
        ..addAll(loadedWeights);
      _exerciseReps
        ..clear()
        ..addAll(_defaultExerciseReps)
        ..addAll(loadedReps);

      for (final r in _routines) {
        r.prescriptions.forEach((ex, presc) {
          _exerciseWeights.putIfAbsent(ex, () => presc.weightKg);
          _exerciseReps.putIfAbsent(ex, () => presc.reps);
        });
      }

      for (final log in _logs.reversed) {
        _exerciseWeights.putIfAbsent(log.exercise, () => log.weightKg);
        _exerciseReps.putIfAbsent(log.exercise, () => log.reps);
      }

      final initialExercise = _activeRoutineExercises.isNotEmpty
          ? _activeRoutineExercises.first
          : (_favoriteExercises.isNotEmpty
              ? _favoriteExercises.first
              : 'ベンチプレス');
      _exerciseController.text = initialExercise;
      _syncInputsForExercise(initialExercise);
      _isLoading = false;
    });
  }

  Future<void> _saveCompletedDays() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _completedDaysStorageKey,
      _completedDayKeys.toList(),
    );
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesStorageKey, _favoriteExercises);
  }

  Future<void> _saveLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_logs.map((e) => e.toJson()).toList());
    await prefs.setString(_logsStorageKey, encoded);
  }

  Future<void> _saveRoutines() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_routines.map((e) => e.toJson()).toList());
    await prefs.setString(_routinesStorageKey, encoded);
  }

  Future<void> _saveExerciseSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _exerciseWeightsStorageKey,
      jsonEncode(_exerciseWeights),
    );
    await prefs.setString(_exerciseRepsStorageKey, jsonEncode(_exerciseReps));
  }

  String _buildBackupJsonString() {
    final payload = {
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'logs': _logs.map((e) => e.toJson()).toList(),
      'routines': _routines.map((e) => e.toJson()).toList(),
      'favorites': _favoriteExercises,
      'exerciseWeights': _exerciseWeights,
      'exerciseReps': _exerciseReps,
      'completedDays': _completedDayKeys.toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> _restoreFromBackupJson(String rawJson) async {
    final decoded = jsonDecode(rawJson.trim());
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('JSONオブジェクト形式ではありません');
    }

    final parsedLogs = <TrainingLog>[];
    final rawLogs = decoded['logs'];
    if (rawLogs is List<dynamic>) {
      for (final item in rawLogs) {
        if (item is Map<String, dynamic>) {
          parsedLogs.add(TrainingLog.fromJson(item));
        }
      }
    }

    final parsedRoutines = <WorkoutRoutine>[];
    final rawRoutines = decoded['routines'];
    if (rawRoutines is List<dynamic>) {
      for (final item in rawRoutines) {
        if (item is Map<String, dynamic>) {
          parsedRoutines.add(WorkoutRoutine.fromJson(item));
        }
      }
    }

    final parsedFavorites = <String>[];
    final rawFavs = decoded['favorites'];
    if (rawFavs is List<dynamic>) {
      for (final item in rawFavs) {
        final s = item.toString().trim();
        if (s.isNotEmpty) parsedFavorites.add(s);
      }
    }

    final parsedWeights = <String, double>{};
    final rawWeights = decoded['exerciseWeights'];
    if (rawWeights is Map<String, dynamic>) {
      rawWeights.forEach((k, v) {
        if (v is num) parsedWeights[k] = v.toDouble();
      });
    }

    final parsedReps = <String, int>{};
    final rawReps = decoded['exerciseReps'];
    if (rawReps is Map<String, dynamic>) {
      rawReps.forEach((k, v) {
        if (v is num) parsedReps[k] = v.toInt();
      });
    }

    final parsedCompletedDays = <String>{};
    final rawDays = decoded['completedDays'];
    if (rawDays is List<dynamic>) {
      for (final d in rawDays) {
        final s = d.toString().trim();
        if (s.isNotEmpty) parsedCompletedDays.add(s);
      }
    }

    setState(() {
      _logs
        ..clear()
        ..addAll(parsedLogs);
      if (rawRoutines is List<dynamic>) {
        _routines
          ..clear()
          ..addAll(parsedRoutines);
      }
      if (parsedFavorites.isNotEmpty) {
        _favoriteExercises
          ..clear()
          ..addAll(parsedFavorites);
      }
      _exerciseWeights
        ..clear()
        ..addAll(_defaultExerciseWeights)
        ..addAll(parsedWeights);
      _exerciseReps
        ..clear()
        ..addAll(_defaultExerciseReps)
        ..addAll(parsedReps);
      _completedDayKeys
        ..clear()
        ..addAll(parsedCompletedDays);

      _selectedRoutineId = _routines.isNotEmpty ? _routines.first.id : null;
      _restDurationSec = _routines.isNotEmpty
          ? _routines.first.restSeconds
          : _defaultRestSeconds;
      _selectedRoutineFilter = _filterAll;
      _sessionIndex = 0;

      final nextEx = _activeRoutineExercises.isNotEmpty
          ? _activeRoutineExercises.first
          : (_favoriteExercises.isNotEmpty
              ? _favoriteExercises.first
              : 'ベンチプレス');
      _exerciseController.text = nextEx;
      _syncInputsForExercise(nextEx);
    });

    await Future.wait([
      _saveLogs(),
      _saveRoutines(),
      _saveFavorites(),
      _saveExerciseSettings(),
      _saveCompletedDays(),
    ]);
  }

  Future<void> _openBackupDialog() async {
    final backupText = _buildBackupJsonString();
    final importCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'データのバックアップ・復元',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '現在の記録 ${_logs.length}件・ルーティン ${_routines.length}件をバックアップできます。機種変更やキャッシュ削除に備えてメモアプリ等に保存してください。',
                    style: const TextStyle(fontSize: 12, height: 1.4),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: backupText));
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('バックアップデータをクリップボードにコピーしました'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('バックアップをコピーする'),
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  const Text(
                    'バックアップから復元（貼り付け）',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: importCtrl,
                    maxLines: 4,
                    style: const TextStyle(fontSize: 11),
                    decoration: const InputDecoration(
                      hintText: 'コピーしておいたバックアップJSONをここに貼り付け',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final raw = importCtrl.text.trim();
                      if (raw.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('復元データを貼り付けてください')),
                        );
                        return;
                      }
                      try {
                        await _restoreFromBackupJson(raw);
                        if (!dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('データを復元しました')),
                        );
                      } catch (_) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('形式が正しくないため復元できませんでした'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.restore, size: 18),
                    label: const Text('貼り付けたデータで復元する'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('閉じる'),
            ),
          ],
        );
      },
    );

    importCtrl.dispose();
  }

  List<String> get _allKnownExercises {
    return <String>{
      for (final part in _bodyPartOrder) ...(_bodyPartExercises[part] ?? const []),
      ..._defaultFavorites,
      ..._favoriteExercises,
      for (final r in _routines) ...r.exercises,
      for (final log in _logs) log.exercise,
    }.toList();
  }

  MuscleProfile _muscleProfileForExercise(String exercise) {
    final trimmed = exercise.trim();
    final known = _muscleProfiles[trimmed];
    if (known != null) return known;

    final bodyPart = _inferBodyPartForExercise(trimmed);
    switch (bodyPart) {
      case '肩':
        return const MuscleProfile(
          bodyPart: '肩',
          primaryMuscle: '三角筋',
          secondaryMuscles: ['僧帽筋'],
        );
      case '腕':
        return const MuscleProfile(
          bodyPart: '腕',
          primaryMuscle: '上腕二頭筋・上腕三頭筋',
          secondaryMuscles: ['前腕'],
        );
      case '背中':
        return const MuscleProfile(
          bodyPart: '背中',
          primaryMuscle: '広背筋・僧帽筋',
          secondaryMuscles: ['菱形筋', '上腕二頭筋'],
        );
      case '脚':
        return const MuscleProfile(
          bodyPart: '脚',
          primaryMuscle: '大腿四頭筋・ハムストリングス',
          secondaryMuscles: ['大臀筋'],
        );
      case '胸':
      default:
        return const MuscleProfile(
          bodyPart: '胸',
          primaryMuscle: '大胸筋',
          secondaryMuscles: ['三角筋前部', '上腕三頭筋'],
        );
    }
  }

  String _inferBodyPartForExercise(String exercise) {
    final mapped = _muscleProfiles[exercise]?.bodyPart;
    if (mapped != null) return mapped;

    for (final part in _bodyPartOrder) {
      final list = _bodyPartExercises[part] ?? const [];
      if (list.contains(exercise)) return part;
    }

    final lower = exercise.toLowerCase();
    if (exercise.contains('胸') ||
        exercise.contains('ベンチ') ||
        exercise.contains('フライ') ||
        exercise.contains('ペック') ||
        exercise.contains('クロスオーバー') ||
        exercise.contains('ディップス') ||
        lower.contains('chest')) {
      return '胸';
    }
    if (exercise.contains('肩') ||
        exercise.contains('ショルダー') ||
        exercise.contains('ミリタリー') ||
        exercise.contains('レイズ') ||
        exercise.contains('フェイスプル') ||
        exercise.contains('アップライト') ||
        lower.contains('shoulder')) {
      return '肩';
    }
    if (exercise.contains('腕') ||
        exercise.contains('カール') ||
        exercise.contains('フレンチ') ||
        exercise.contains('トライセプス') ||
        exercise.contains('スカルクラッシャー') ||
        lower.contains('curl') ||
        lower.contains('tricep') ||
        lower.contains('bicep')) {
      return '腕';
    }
    if (exercise.contains('背中') ||
        exercise.contains('ラット') ||
        exercise.contains('チンニング') ||
        exercise.contains('ロウ') ||
        exercise.contains('デッドリフト') ||
        lower.contains('row') ||
        lower.contains('lat') ||
        lower.contains('back')) {
      return '背中';
    }
    if (exercise.contains('脚') ||
        exercise.contains('スクワット') ||
        exercise.contains('レッグ') ||
        exercise.contains('カーフ') ||
        lower.contains('leg') ||
        lower.contains('squat')) {
      return '脚';
    }

    return '胸';
  }

  Map<String, List<String>> _buildExercisesByBodyPart(
    List<String> extraExercises,
  ) {
    final map = <String, List<String>>{
      for (final part in _bodyPartOrder)
        part: List<String>.from(_bodyPartExercises[part] ?? const []),
    };

    final seen = <String>{
      for (final list in map.values) ...list,
    };

    for (final ex in extraExercises) {
      final trimmed = ex.trim();
      if (trimmed.isEmpty || seen.contains(trimmed)) continue;
      final targetPart = _inferBodyPartForExercise(trimmed);
      map[targetPart]!.add(trimmed);
      seen.add(trimmed);
    }

    return map;
  }

  WorkoutRoutine? get _selectedRoutine {
    if (_routines.isEmpty) return null;
    if (_selectedRoutineId == null) return _routines.first;
    for (final r in _routines) {
      if (r.id == _selectedRoutineId) return r;
    }
    return _routines.first;
  }

  List<String> get _activeRoutineExercises {
    final routine = _selectedRoutine;
    if (routine != null && routine.exercises.isNotEmpty) {
      return routine.exercises;
    }
    return _favoriteExercises;
  }

  void _stepExercise(int delta) {
    final list = _activeRoutineExercises;
    if (list.isEmpty) return;
    final current = _exerciseController.text.trim();
    final currentIdx = list.indexOf(current);
    final nextIdx =
        currentIdx < 0 ? 0 : (currentIdx + delta) % list.length;
    final wrappedIdx = nextIdx < 0 ? nextIdx + list.length : nextIdx;
    _selectExercise(list[wrappedIdx]);
  }

  TrainingLog? _latestLogFor(String exercise) {
    final normalized = exercise.trim();
    if (normalized.isEmpty) return null;
    for (final log in _logs) {
      if (log.exercise == normalized) return log;
    }
    return null;
  }

  List<TrainingLog> _todayLogsFor(String exercise) {
    final normalized = exercise.trim();
    if (normalized.isEmpty) return const [];
    final now = DateTime.now();
    return _logs.where((log) {
      return log.exercise == normalized &&
          log.date.year == now.year &&
          log.date.month == now.month &&
          log.date.day == now.day;
    }).toList();
  }

  int _todaySetsFor(String exercise) => _todayLogsFor(exercise).length;

  int _targetSetsForExercise(String exercise) {
    final key = exercise.trim();
    final routine = _selectedRoutine;
    if (routine != null && routine.prescriptions.containsKey(key)) {
      return routine.prescriptions[key]!.targetSets;
    }
    if (_defaultExerciseSets.containsKey(key)) {
      return _defaultExerciseSets[key]!;
    }
    return _defaultTargetSets;
  }

  ExercisePrescription _defaultPrescriptionForNewExercise(String exercise) {
    final key = exercise.trim();
    final w = _exerciseWeights[key] ??
        _defaultExerciseWeights[key] ??
        _latestLogFor(key)?.weightKg ??
        20.0;
    final r = _exerciseReps[key] ??
        _defaultExerciseReps[key] ??
        _latestLogFor(key)?.reps ??
        10;
    final s = _defaultExerciseSets[key] ?? _defaultTargetSets;
    return ExercisePrescription(weightKg: w, reps: r, targetSets: s);
  }

  double _weightForExercise(String exercise) {
    final key = exercise.trim();
    if (key.isEmpty) return 60.0;
    if (_exerciseWeights.containsKey(key)) {
      return _exerciseWeights[key]!;
    }
    final routine = _selectedRoutine;
    if (routine != null && routine.prescriptions.containsKey(key)) {
      return routine.prescriptions[key]!.weightKg;
    }
    if (_defaultExerciseWeights.containsKey(key)) {
      return _defaultExerciseWeights[key]!;
    }
    final latest = _latestLogFor(key);
    return latest?.weightKg ?? 20.0;
  }

  int _repsForExercise(String exercise) {
    final key = exercise.trim();
    if (key.isEmpty) return 10;
    if (_exerciseReps.containsKey(key)) {
      return _exerciseReps[key]!;
    }
    final routine = _selectedRoutine;
    if (routine != null && routine.prescriptions.containsKey(key)) {
      return routine.prescriptions[key]!.reps;
    }
    if (_defaultExerciseReps.containsKey(key)) {
      return _defaultExerciseReps[key]!;
    }
    final latest = _latestLogFor(key);
    return latest?.reps ?? 10;
  }

  void _syncInputsForExercise(String exercise) {
    final key = exercise.trim();
    if (key.isEmpty) return;
    final w = _weightForExercise(key);
    final r = _repsForExercise(key);
    _exerciseWeights[key] = w;
    _exerciseReps[key] = r;
    _weightController.text = _formatWeight(w);
    _repsController.text = r.toString();
  }

  void _selectExercise(String exercise) {
    final trimmed = exercise.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      _exerciseController.text = trimmed;
      _syncInputsForExercise(trimmed);
    });
  }

  void _jumpToTopWithExercise(String exercise) {
    _selectExercise(exercise);
    setState(() {
      _navIndex = 0;
    });
  }

  Future<void> _openExercisePickerDialog() async {
    final inputCtrl = TextEditingController(text: _exerciseController.text);
    final suggestions = _allKnownExercises;

    final picked = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final q = inputCtrl.text.trim().toLowerCase();
            final filtered = q.isEmpty
                ? suggestions
                : suggestions
                    .where((ex) => ex.toLowerCase().contains(q))
                    .toList();

            return AlertDialog(
              title: const Text('種目を選択・入力'),
              content: SizedBox(
                width: 380,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: inputCtrl,
                      decoration: InputDecoration(
                        labelText: '種目名を入力または絞り込み',
                        border: const OutlineInputBorder(),
                        isDense: true,
                        suffixIcon: inputCtrl.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  inputCtrl.clear();
                                  setDialogState(() {});
                                },
                              ),
                      ),
                      onChanged: (_) => setDialogState(() {}),
                      onSubmitted: (val) {
                        if (val.trim().isNotEmpty) {
                          Navigator.pop(dialogContext, val.trim());
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 260),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const ClampingScrollPhysics(),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final ex = filtered[index];
                          return ListTile(
                            dense: true,
                            title: Text(ex),
                            onTap: () => Navigator.pop(dialogContext, ex),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, null),
                  child: const Text('キャンセル'),
                ),
                FilledButton(
                  onPressed: () {
                    final trimmed = inputCtrl.text.trim();
                    if (trimmed.isNotEmpty) {
                      Navigator.pop(dialogContext, trimmed);
                    }
                  },
                  child: const Text('決定'),
                ),
              ],
            );
          },
        );
      },
    );

    inputCtrl.dispose();
    if (picked != null && picked.trim().isNotEmpty) {
      _selectExercise(picked.trim());
    }
  }

  void _setCurrentExerciseWeight(double nextWeight) {
    final clamped = nextWeight.clamp(-500.0, 999.0);
    final key = _exerciseController.text.trim();
    setState(() {
      _weightController.text = _formatWeight(clamped);
      if (key.isNotEmpty) {
        _exerciseWeights[key] = clamped;
      }
    });
    _saveExerciseSettings();
  }

  void _setCurrentExerciseReps(int nextReps) {
    final clamped = nextReps.clamp(1, 200);
    final key = _exerciseController.text.trim();
    setState(() {
      _repsController.text = clamped.toString();
      if (key.isNotEmpty) {
        _exerciseReps[key] = clamped;
      }
    });
    _saveExerciseSettings();
  }

  String _formatWeight(double value) {
    if (value == 0.0) return '0';
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(1);
  }

  void _adjustWeight(double delta) {
    final current = double.tryParse(_weightController.text.trim()) ??
        _weightForExercise(_exerciseController.text);
    _setCurrentExerciseWeight(current + delta);
  }

  void _adjustReps(int delta) {
    final current = int.tryParse(_repsController.text.trim()) ??
        _repsForExercise(_exerciseController.text);
    _setCurrentExerciseReps(current + delta);
  }

  void _copyPreviousLog() {
    final exercise = _exerciseController.text.trim();
    final latest = _latestLogFor(exercise);
    if (latest == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('「$exercise」の過去記録がありません')),
      );
      return;
    }
    setState(() {
      _weightController.text = _formatWeight(latest.weightKg);
      _repsController.text = latest.reps.toString();
      if (exercise.isNotEmpty) {
        _exerciseWeights[exercise] = latest.weightKg;
        _exerciseReps[exercise] = latest.reps;
      }
      if (latest.memo.isNotEmpty) {
        _memoController.text = latest.memo;
      }
    });
    _saveExerciseSettings();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '「$exercise」の前回記録（${_formatWeight(latest.weightKg)}kg × ${latest.reps}回）を反映しました',
        ),
      ),
    );
  }

  void _logSameAsPrevious() {
    final exercise = _exerciseController.text.trim();
    final latest = _latestLogFor(exercise);
    if (latest == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('「$exercise」の過去記録がありません')),
      );
      return;
    }
    _unlockOrResumeAudio();
    final created = TrainingLog(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      exercise: exercise,
      weightKg: latest.weightKg,
      reps: latest.reps,
      date: DateTime.now(),
      memo: _memoController.text.trim(),
    );
    setState(() {
      _weightController.text = _formatWeight(latest.weightKg);
      _repsController.text = latest.reps.toString();
      _exerciseWeights[exercise] = latest.weightKg;
      _exerciseReps[exercise] = latest.reps;
      if (!_favoriteExercises.contains(exercise)) {
        _favoriteExercises.add(exercise);
      }
      _logs.insert(0, created);
      _memoController.clear();
    });
    _saveExerciseSettings();
    _saveFavorites();
    _saveLogs();
    _startRestTimer(_restDurationSec);
    _showRecordedToast(created);
  }

  void _syncRestTimerFromClock() {
    final endsAt = _timerEndsAt;
    if (endsAt == null) return;
    final diffMs = endsAt.difference(DateTime.now()).inMilliseconds;
    final nextSec = (diffMs / 1000).ceil();

    if (nextSec <= 0) {
      _restTimer?.cancel();
      _timerEndsAt = null;
      _playTimerFinishBeep();
      setState(() {
        _remainingSec = 0;
        _isTimerRunning = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('インターバル終了！次のセットへ行きましょう')),
        );
      }
    } else if (nextSec != _remainingSec) {
      setState(() {
        _remainingSec = nextSec;
      });
    }
  }

  void _startRestTimer([int? seconds]) {
    _stopTimerAudio();
    _unlockOrResumeAudio();
    _restTimer?.cancel();
    final target = (seconds ?? _restDurationSec).clamp(1, 3600);
    final endAt = DateTime.now().add(Duration(seconds: target));

    setState(() {
      if (seconds == null) {
        _restDurationSec = target;
      }
      _timerEndsAt = endAt;
      _remainingSec = target;
      _isTimerRunning = true;
    });

    _restTimer = Timer.periodic(const Duration(milliseconds: 250), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _syncRestTimerFromClock();
    });
  }

  void _toggleRestTimer() {
    _unlockOrResumeAudio();
    if (_isTimerRunning) {
      _syncRestTimerFromClock();
      _restTimer?.cancel();
      setState(() {
        _isTimerRunning = false;
        _timerEndsAt = null;
      });
    } else if (_remainingSec > 0) {
      _startRestTimer(_remainingSec);
    } else {
      _startRestTimer(_restDurationSec);
    }
  }

  void _resetRestTimer() {
    _stopTimerAudio();
    _restTimer?.cancel();
    setState(() {
      _remainingSec = 0;
      _isTimerRunning = false;
      _timerEndsAt = null;
    });
  }

  void _skipRestTimer() {
    _stopTimerAudio();
    _restTimer?.cancel();
    setState(() {
      _remainingSec = 0;
      _isTimerRunning = false;
      _timerEndsAt = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('休憩をスキップしました')),
    );
  }

  String _formatClock(int totalSeconds) {
    final min = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final sec = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$min:$sec';
  }

  Future<void> _openRoutineDeleteDialog() async {
    WorkoutRoutine? pendingConfirmRoutine;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('ルーティン削除'),
              content: SizedBox(
                width: 380,
                child: _routines.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('削除できるルーティンはありません。'),
                      )
                    : pendingConfirmRoutine != null
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '誤削除防止のため確認します。次のルーティンを削除しますか？',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .errorContainer
                                      .withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pendingConfirmRoutine!.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '種目: ${pendingConfirmRoutine!.exercises.join('、')}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 280),
                            child: ListView.separated(
                              shrinkWrap: true,
                              physics: const ClampingScrollPhysics(),
                              itemCount: _routines.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final r = _routines[index];
                                return ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    r.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    r.exercises.isEmpty
                                        ? '種目なし'
                                        : r.exercises.join('、'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  trailing: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor:
                                          Theme.of(context).colorScheme.error,
                                      side: BorderSide(
                                        color:
                                            Theme.of(context).colorScheme.error,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 16,
                                    ),
                                    label: const Text('選択'),
                                    onPressed: () {
                                      setDialogState(() {
                                        pendingConfirmRoutine = r;
                                      });
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
              ),
              actions: pendingConfirmRoutine != null
                  ? [
                      TextButton(
                        onPressed: () {
                          setDialogState(() {
                            pendingConfirmRoutine = null;
                          });
                        },
                        child: const Text('戻る'),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.error,
                          foregroundColor:
                              Theme.of(context).colorScheme.onError,
                        ),
                        onPressed: () {
                          final target = pendingConfirmRoutine!;
                          setState(() {
                            _routines
                                .removeWhere((item) => item.id == target.id);
                            if (_selectedRoutineId == target.id) {
                              _selectedRoutineId = _routines.isNotEmpty
                                  ? _routines.first.id
                                  : null;
                              _restDurationSec = _routines.isNotEmpty
                                  ? _routines.first.restSeconds
                                  : _defaultRestSeconds;
                            }
                            if (_selectedRoutineFilter == target.id) {
                              _selectedRoutineFilter = _filterAll;
                            }
                          });
                          _saveRoutines();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('ルーティン「${target.name}」を削除しました'),
                            ),
                          );
                          Navigator.pop(dialogContext);
                        },
                        child: const Text('削除する'),
                      ),
                    ]
                  : [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('閉じる'),
                      ),
                    ],
            );
          },
        );
      },
    );
  }

  Future<ExercisePrescription?> _showPrescriptionPopup(
    BuildContext parentContext,
    String exerciseName,
    ExercisePrescription initial,
  ) async {
    double weightKg = initial.weightKg;
    int reps = initial.reps;
    int targetSets = initial.targetSets;

    final weightCtrl = TextEditingController(text: _formatWeight(weightKg));
    final repsCtrl = TextEditingController(text: reps.toString());
    final setsCtrl = TextEditingController(text: targetSets.toString());

    final result = await showDialog<ExercisePrescription>(
      context: parentContext,
      builder: (popupContext) {
        return StatefulBuilder(
          builder: (context, setPopupState) {
            void updateWeight(double next) {
              final clamped = next.clamp(-500.0, 999.0);
              setPopupState(() {
                weightKg = clamped;
                weightCtrl.text = _formatWeight(clamped);
              });
            }

            void updateReps(int next) {
              final clamped = next.clamp(1, 200);
              setPopupState(() {
                reps = clamped;
                repsCtrl.text = clamped.toString();
              });
            }

            void updateSets(int next) {
              final clamped = next.clamp(1, 30);
              setPopupState(() {
                targetSets = clamped;
                setsCtrl.text = clamped.toString();
              });
            }

            return AlertDialog(
              title: Text(exerciseName),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '重量 × 回数 × セット数を設定（アシストは -20 など負数可）',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const SizedBox(width: 68, child: Text('重量 (kg)')),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => updateWeight(weightKg - 2.5),
                      ),
                      Expanded(
                        child: TextField(
                          controller: weightCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          textAlign: TextAlign.center,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onChanged: (v) {
                            final p = double.tryParse(v.trim());
                            if (p != null) {
                              weightKg = p.clamp(-500.0, 999.0);
                            }
                          },
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () => updateWeight(weightKg + 2.5),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const SizedBox(width: 68, child: Text('回数')),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => updateReps(reps - 1),
                      ),
                      Expanded(
                        child: TextField(
                          controller: repsCtrl,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onChanged: (v) {
                            final p = int.tryParse(v.trim());
                            if (p != null && p >= 1) {
                              reps = p.clamp(1, 200);
                            }
                          },
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () => updateReps(reps + 1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const SizedBox(width: 68, child: Text('セット数')),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => updateSets(targetSets - 1),
                      ),
                      Expanded(
                        child: TextField(
                          controller: setsCtrl,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onChanged: (v) {
                            final p = int.tryParse(v.trim());
                            if (p != null && p >= 1) {
                              targetSets = p.clamp(1, 30);
                            }
                          },
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () => updateSets(targetSets + 1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: Text(
                      '設定: ${_formatWeight(weightKg)}kg × $reps回 × $targetSetsセット',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(popupContext, null),
                  child: const Text('キャンセル'),
                ),
                FilledButton(
                  onPressed: () {
                    final finalW = (double.tryParse(weightCtrl.text.trim()) ??
                            weightKg)
                        .clamp(-500.0, 999.0);
                    final finalR =
                        (int.tryParse(repsCtrl.text.trim()) ?? reps)
                            .clamp(1, 200);
                    final finalS =
                        (int.tryParse(setsCtrl.text.trim()) ?? targetSets)
                            .clamp(1, 30);
                    Navigator.pop(
                      popupContext,
                      ExercisePrescription(
                        weightKg: finalW,
                        reps: finalR,
                        targetSets: finalS,
                      ),
                    );
                  },
                  child: const Text('確定'),
                ),
              ],
            );
          },
        );
      },
    );

    weightCtrl.dispose();
    repsCtrl.dispose();
    setsCtrl.dispose();
    return result;
  }

  Future<void> _openRoutineDialog({String? initialTargetId}) async {
    String editingId = initialTargetId ?? _selectedRoutineId ?? _newRoutineValue;
    if (editingId != _newRoutineValue &&
        !_routines.any((r) => r.id == editingId)) {
      editingId = _newRoutineValue;
    }

    WorkoutRoutine? initialRoutine;
    if (editingId != _newRoutineValue) {
      for (final r in _routines) {
        if (r.id == editingId) {
          initialRoutine = r;
          break;
        }
      }
    }

    final nameController = TextEditingController(
      text: initialRoutine?.name ?? '',
    );
    final customExerciseController = TextEditingController();
    final initialRestSec = initialRoutine?.restSeconds ?? _defaultRestSeconds;
    final restMinutesController = TextEditingController(
      text: (initialRestSec ~/ 60).toString(),
    );
    final restSecondsPartController = TextEditingController(
      text: (initialRestSec % 60).toString(),
    );

    final extraExercises = <String>[
      ..._favoriteExercises,
      for (final r in _routines) ...r.exercises,
      for (final log in _logs) log.exercise,
    ];

    final selectedExercises = <String>[
      if (initialRoutine != null) ...initialRoutine.exercises,
    ];

    final draftPrescriptions = <String, ExercisePrescription>{};
    if (initialRoutine != null) {
      for (final ex in initialRoutine.exercises) {
        draftPrescriptions[ex] = initialRoutine
            .prescriptionFor(
              ex,
              fallbackWeight: _weightForExercise(ex),
              fallbackReps: _repsForExercise(ex),
              fallbackSets: _defaultExerciseSets[ex] ?? _defaultTargetSets,
            )
            .copyWith();
      }
    }

    String activeBodyPart = _bodyPartOrder.first;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final groupedExercises = _buildExercisesByBodyPart(extraExercises);
            final currentPartExercises =
                groupedExercises[activeBodyPart] ?? const [];

            void setRestMinSecControllers(int totalSec) {
              final clamped = totalSec.clamp(1, 3600);
              restMinutesController.text = (clamped ~/ 60).toString();
              restSecondsPartController.text = (clamped % 60).toString();
              setDialogState(() {});
            }

            int computeDraftRestSeconds() {
              final minVal =
                  (int.tryParse(restMinutesController.text.trim()) ?? 0)
                      .clamp(0, 60);
              final secVal =
                  (int.tryParse(restSecondsPartController.text.trim()) ?? 0)
                      .clamp(0, 59);
              return (minVal * 60 + secVal).clamp(1, 3600);
            }

            void loadRoutineDraft(String nextId) {
              selectedExercises.clear();
              draftPrescriptions.clear();
              editingId = nextId;

              if (nextId == _newRoutineValue) {
                nameController.clear();
                setRestMinSecControllers(_defaultRestSeconds);
              } else {
                final target = _routines.firstWhere((r) => r.id == nextId);
                nameController.text = target.name;
                setRestMinSecControllers(target.restSeconds);
                selectedExercises.addAll(target.exercises);
                for (final ex in target.exercises) {
                  draftPrescriptions[ex] = target
                      .prescriptionFor(
                        ex,
                        fallbackWeight: _weightForExercise(ex),
                        fallbackReps: _repsForExercise(ex),
                        fallbackSets:
                            _defaultExerciseSets[ex] ?? _defaultTargetSets,
                      )
                      .copyWith();
                }
              }
              setDialogState(() {});
            }

            Future<void> onCheckboxToggled(String ex, bool checked) async {
              if (!checked) {
                setDialogState(() {
                  selectedExercises.remove(ex);
                });
                return;
              }

              final currentPresc = draftPrescriptions[ex] ??
                  _defaultPrescriptionForNewExercise(ex);
              final savedPresc = await _showPrescriptionPopup(
                context,
                ex,
                currentPresc,
              );
              if (savedPresc == null || !context.mounted) return;

              setDialogState(() {
                draftPrescriptions[ex] = savedPresc;
                if (!selectedExercises.contains(ex)) {
                  selectedExercises.add(ex);
                }
              });
            }

            Future<void> onEditSelectedPrescription(String ex) async {
              final currentPresc = draftPrescriptions[ex] ??
                  _defaultPrescriptionForNewExercise(ex);
              final savedPresc = await _showPrescriptionPopup(
                context,
                ex,
                currentPresc,
              );
              if (savedPresc == null || !context.mounted) return;

              setDialogState(() {
                draftPrescriptions[ex] = savedPresc;
              });
            }

            Future<void> addCustomExercise() async {
              final raw = customExerciseController.text.trim();
              if (raw.isEmpty) return;
              final parts = raw
                  .split(RegExp(r'[,、，\n]'))
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              if (parts.isEmpty) return;

              final firstEx = parts.first;
              final basePresc = draftPrescriptions[firstEx] ??
                  _defaultPrescriptionForNewExercise(firstEx);
              final savedPresc = await _showPrescriptionPopup(
                context,
                parts.length == 1 ? firstEx : parts.join(' / '),
                basePresc,
              );
              if (savedPresc == null || !context.mounted) return;

              setDialogState(() {
                for (final ex in parts) {
                  if (!extraExercises.contains(ex)) {
                    extraExercises.add(ex);
                  }
                  if (!selectedExercises.contains(ex)) {
                    selectedExercises.add(ex);
                  }
                  draftPrescriptions[ex] = savedPresc.copyWith();
                }
                customExerciseController.clear();
              });
            }

            return AlertDialog(
              titlePadding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              title: const Text(
                'ルーティン管理（作成・更新）',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_routines.isNotEmpty)
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: _routines.map((r) {
                            final selected = editingId == r.id;
                            return ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              label: Text(
                                r.name,
                                style: const TextStyle(fontSize: 11),
                              ),
                              selected: selected,
                              onSelected: (_) => loadRoutineDraft(r.id),
                            );
                          }).toList(),
                        ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: DropdownButtonFormField<String>(
                              value: editingId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'モード',
                                border: OutlineInputBorder(),
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 8,
                                ),
                              ),
                              items: [
                                const DropdownMenuItem<String>(
                                  value: _newRoutineValue,
                                  child: Text(
                                    '＋ 新規作成',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                ..._routines.map(
                                  (r) => DropdownMenuItem<String>(
                                    value: r.id,
                                    child: Text(
                                      '更新: ${r.name}',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  loadRoutineDraft(value);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            flex: 6,
                            child: TextField(
                              controller: nameController,
                              style: const TextStyle(fontSize: 12),
                              decoration: const InputDecoration(
                                labelText: 'ルーティン名',
                                hintText: '例: 上半身の日',
                                border: OutlineInputBorder(),
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: _bodyPartOrder.map((part) {
                          final isSelected = activeBodyPart == part;
                          final countInPart = (groupedExercises[part] ?? const [])
                              .where((ex) => selectedExercises.contains(ex))
                              .length;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: part == _bodyPartOrder.last ? 0 : 4,
                              ),
                              child: ChoiceChip(
                                labelPadding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                                selected: isSelected,
                                label: Center(
                                  child: Text(
                                    countInPart > 0 ? '$part($countInPart)' : part,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                onSelected: (_) {
                                  setDialogState(() {
                                    activeBodyPart = part;
                                  });
                                },
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: currentPartExercises.map((ex) {
                            final checked = selectedExercises.contains(ex);
                            final orderNumber =
                                checked ? selectedExercises.indexOf(ex) + 1 : 0;
                            final presc = draftPrescriptions[ex];
                            return CheckboxListTile(
                              dense: true,
                              visualDensity: VisualDensity.compact,
                              contentPadding: const EdgeInsets.only(
                                left: 10,
                                right: 6,
                              ),
                              controlAffinity: ListTileControlAffinity.leading,
                              value: checked,
                              title: Text(
                                checked ? '$orderNumber. $ex' : ex,
                                style: const TextStyle(fontSize: 12),
                              ),
                              subtitle: checked && presc != null
                                  ? Text(
                                      '${_formatWeight(presc.weightKg)}kg × ${presc.reps}回 × ${presc.targetSets}S',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                  : null,
                              secondary: checked
                                  ? IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.tune,
                                        size: 16,
                                      ),
                                      tooltip: '重量×回数×セットを変更',
                                      onPressed: () =>
                                          onEditSelectedPrescription(ex),
                                    )
                                  : null,
                              onChanged: (isChecked) => onCheckboxToggled(
                                ex,
                                isChecked == true,
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: customExerciseController,
                              style: const TextStyle(fontSize: 12),
                              decoration: const InputDecoration(
                                labelText: 'その他の種目（自由入力）',
                                border: OutlineInputBorder(),
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 8,
                                ),
                              ),
                              onSubmitted: (_) => addCustomExercise(),
                            ),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: addCustomExercise,
                            child: const Text('追加'),
                          ),
                        ],
                      ),
                      if (selectedExercises.length >= 2) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.drag_indicator, size: 16),
                            const SizedBox(width: 4),
                            const Text(
                              '実施順（ドラッグで並び替え）',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Container(
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                                .withValues(alpha: 0.35),
                            border: Border.all(
                              color: Theme.of(context)
                                  .colorScheme
                                  .outlineVariant,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: ReorderableListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            buildDefaultDragHandles: false,
                            itemCount: selectedExercises.length,
                            onReorder: (oldIndex, newIndex) {
                              setDialogState(() {
                                if (newIndex > oldIndex) {
                                  newIndex -= 1;
                                }
                                final item = selectedExercises.removeAt(oldIndex);
                                selectedExercises.insert(newIndex, item);
                              });
                            },
                            itemBuilder: (context, index) {
                              final ex = selectedExercises[index];
                              final presc = draftPrescriptions[ex];
                              return ListTile(
                                key: ValueKey('reorder_$ex'),
                                dense: true,
                                visualDensity: VisualDensity.compact,
                                contentPadding: const EdgeInsets.only(
                                  left: 10,
                                  right: 4,
                                ),
                                leading: CircleAvatar(
                                  radius: 11,
                                  child: Text(
                                    '${index + 1}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  ex,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: presc != null
                                    ? Text(
                                        '${_formatWeight(presc.weightKg)}kg × ${presc.reps}回 × ${presc.targetSets}S',
                                        style: const TextStyle(fontSize: 10),
                                      )
                                    : null,
                                trailing: ReorderableDragStartListener(
                                  index: index,
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 6,
                                    ),
                                    child: Icon(
                                      Icons.drag_handle,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Text(
                            '休憩時間',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 78,
                            child: TextField(
                              controller: restMinutesController,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(fontSize: 12),
                              decoration: const InputDecoration(
                                labelText: '分',
                                suffixText: '分',
                                border: OutlineInputBorder(),
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                              ),
                              onChanged: (_) => setDialogState(() {}),
                            ),
                          ),
                          const SizedBox(width: 6),
                          SizedBox(
                            width: 78,
                            child: TextField(
                              controller: restSecondsPartController,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(fontSize: 12),
                              decoration: const InputDecoration(
                                labelText: '秒',
                                suffixText: '秒',
                                border: OutlineInputBorder(),
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                              ),
                              onChanged: (_) => setDialogState(() {}),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '(${computeDraftRestSeconds()}秒)',
                            style: TextStyle(
                              fontSize: 11,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('閉じる'),
                ),
                FilledButton(
                  onPressed: () {
                    final rName = nameController.text.trim();
                    final pendingCustom = customExerciseController.text
                        .split(RegExp(r'[,、，\n]'))
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .toList();

                    final finalExercises = <String>[...selectedExercises];
                    for (final ex in pendingCustom) {
                      if (!finalExercises.contains(ex)) {
                        finalExercises.add(ex);
                      }
                      draftPrescriptions.putIfAbsent(
                        ex,
                        () => _defaultPrescriptionForNewExercise(ex),
                      );
                    }

                    final finalRestSec = computeDraftRestSeconds();

                    if (rName.isEmpty || finalExercises.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('ルーティン名と1つ以上の種目を選択または入力してください'),
                        ),
                      );
                      return;
                    }

                    final finalPrescriptions = <String, ExercisePrescription>{};
                    for (final ex in finalExercises) {
                      final p = draftPrescriptions[ex] ??
                          _defaultPrescriptionForNewExercise(ex);
                      finalPrescriptions[ex] = p.copyWith();
                    }

                    final isUpdatingExisting = editingId != _newRoutineValue &&
                        _routines.any((r) => r.id == editingId);

                    setState(() {
                      if (isUpdatingExisting) {
                        final idx =
                            _routines.indexWhere((r) => r.id == editingId);
                        final updatedRoutine = WorkoutRoutine(
                          id: editingId,
                          name: rName,
                          exercises: finalExercises,
                          restSeconds: finalRestSec,
                          prescriptions: finalPrescriptions,
                        );
                        _routines[idx] = updatedRoutine;
                        _selectedRoutineId = updatedRoutine.id;
                        _restDurationSec = updatedRoutine.restSeconds;
                      } else {
                        final newRoutine = WorkoutRoutine(
                          id: 'routine_${DateTime.now().microsecondsSinceEpoch}',
                          name: rName,
                          exercises: finalExercises,
                          restSeconds: finalRestSec,
                          prescriptions: finalPrescriptions,
                        );
                        _routines.add(newRoutine);
                        _selectedRoutineId = newRoutine.id;
                        _restDurationSec = newRoutine.restSeconds;
                      }

                      finalPrescriptions.forEach((ex, presc) {
                        _exerciseWeights[ex] = presc.weightKg;
                        _exerciseReps[ex] = presc.reps;
                        if (!_favoriteExercises.contains(ex)) {
                          _favoriteExercises.add(ex);
                        }
                      });

                      final currentEx = _exerciseController.text.trim();
                      final targetEx = finalExercises.contains(currentEx)
                          ? currentEx
                          : finalExercises.first;
                      _exerciseController.text = targetEx;
                      _syncInputsForExercise(targetEx);
                    });

                    _saveRoutines();
                    _saveExerciseSettings();
                    _saveFavorites();
                    Navigator.pop(dialogContext);
                  },
                  child: Text(editingId == _newRoutineValue ? '追加' : '更新'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    customExerciseController.dispose();
    restMinutesController.dispose();
    restSecondsPartController.dispose();
  }

  void _addLog() {
    _unlockOrResumeAudio();
    final exercise = _exerciseController.text.trim();
    final weight = double.tryParse(_weightController.text.trim());
    final reps = int.tryParse(_repsController.text.trim());
    final memo = _memoController.text.trim();

    if (exercise.isEmpty || weight == null || reps == null || reps <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('種目名・重量・回数（1以上）を正しく入力してください')),
      );
      return;
    }

    final created = TrainingLog(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      exercise: exercise,
      weightKg: weight,
      reps: reps,
      date: DateTime.now(),
      memo: memo,
    );

    setState(() {
      _exerciseWeights[exercise] = weight;
      _exerciseReps[exercise] = reps;
      if (!_favoriteExercises.contains(exercise)) {
        _favoriteExercises.add(exercise);
      }
      _logs.insert(0, created);
      _memoController.clear();
    });
    _saveExerciseSettings();
    _saveFavorites();
    _saveLogs();
    _startRestTimer(_restDurationSec);
    _showRecordedToast(created);
  }

  void _removeLog(String id) {
    setState(() {
      _logs.removeWhere((item) => item.id == id);
    });
    _saveLogs();
  }

  Future<void> _editGroupedSetDialog(GroupedSessionSet group) async {
    final targetLog = group.logs.first;
    final weightCtrl =
        TextEditingController(text: _formatWeight(group.weightKg));
    final repsCtrl = TextEditingController(text: group.reps.toString());
    final memoCtrl = TextEditingController(text: targetLog.memo);
    bool applyToAllInGroup = group.setCount > 1;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                '記録の編集: ${group.exercise}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: weightCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: '重量 (kg)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: repsCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: '回数',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: memoCtrl,
                    decoration: const InputDecoration(
                      labelText: 'メモ',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  if (group.setCount > 1) ...[
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: applyToAllInGroup,
                      title: Text(
                        '同じ内容の全${group.setCount}セットに反映する',
                        style: const TextStyle(fontSize: 12),
                      ),
                      onChanged: (v) {
                        setDialogState(() {
                          applyToAllInGroup = v == true;
                        });
                      },
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('キャンセル'),
                ),
                FilledButton(
                  onPressed: () {
                    final nextWeight = double.tryParse(weightCtrl.text.trim());
                    final nextReps = int.tryParse(repsCtrl.text.trim());
                    final nextMemo = memoCtrl.text.trim();

                    if (nextWeight == null ||
                        nextReps == null ||
                        nextReps <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('重量と回数（1以上）を正しく入力してください'),
                        ),
                      );
                      return;
                    }

                    final targetIds = applyToAllInGroup
                        ? group.logs.map((e) => e.id).toSet()
                        : {targetLog.id};

                    setState(() {
                      for (int i = 0; i < _logs.length; i++) {
                        if (targetIds.contains(_logs[i].id)) {
                          _logs[i] = _logs[i].copyWith(
                            weightKg: nextWeight.clamp(-500.0, 999.0),
                            reps: nextReps.clamp(1, 200),
                            memo: nextMemo,
                          );
                        }
                      }
                    });
                    _saveLogs();
                    Navigator.pop(dialogContext);
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(content: Text('記録を更新しました')),
                    );
                  },
                  child: const Text('保存'),
                ),
              ],
            );
          },
        );
      },
    );

    weightCtrl.dispose();
    repsCtrl.dispose();
    memoCtrl.dispose();
  }

  Future<void> _confirmAndRemoveGroupedSet(GroupedSessionSet group) async {
    final targetLog = group.logs.first;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('記録の削除'),
          content: Text(
            group.setCount > 1
                ? '「${group.exercise}（${_formatWeight(group.weightKg)}kg × ${group.reps}回）」の直近1セット分を削除しますか？（全${group.setCount}セット）'
                : '「${group.exercise}（${_formatWeight(group.weightKg)}kg × ${group.reps}回）」を削除しますか？',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('キャンセル'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('削除'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      _removeLog(targetLog.id);
    }
  }

  Widget _buildStableScrollView({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(12, 8, 12, 8),
    bool allowScroll = true,
  }) {
    final physics = allowScroll
        ? const ClampingScrollPhysics()
        : const NeverScrollableScrollPhysics();
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableHeight = constraints.maxHeight;
        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            overscroll: false,
          ),
          child: SingleChildScrollView(
            padding: padding,
            physics: physics,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (availableHeight - padding.vertical)
                    .clamp(0.0, double.infinity),
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }

  List<DaySessionSummary> _buildDaySessions(List<TrainingLog> logs) {
    final sessions = <DaySessionSummary>[];
    String? currentKey;
    List<TrainingLog> bucket = [];

    void flush() {
      if (bucket.isEmpty) return;
      final first = bucket.first;
      final dayOnly = DateTime(first.date.year, first.date.month, first.date.day);
      final exSets = <String, int>{};
      final partVols = <String, double>{};
      double vol = 0;
      for (final l in bucket) {
        exSets[l.exercise] = (exSets[l.exercise] ?? 0) + 1;
        final part = _inferBodyPartForExercise(l.exercise);
        partVols[part] = (partVols[part] ?? 0) + l.volumeKg;
        vol += l.volumeKg;
      }
      final orderedPartVols = <String, double>{
        for (final part in _bodyPartOrder)
          if (partVols.containsKey(part)) part: partVols[part]!,
      };
      partVols.forEach((part, v) {
        orderedPartVols.putIfAbsent(part, () => v);
      });

      sessions.add(
        DaySessionSummary(
          dayDate: dayOnly,
          logs: List<TrainingLog>.from(bucket),
          exerciseSets: exSets,
          bodyPartVolumes: orderedPartVols,
          totalVolumeKg: vol,
          isCompleted: _completedDayKeys.contains(_dayKeyForDate(dayOnly)),
        ),
      );
      bucket = [];
    }

    for (final log in logs) {
      final key = '${log.date.year}-${log.date.month}-${log.date.day}';
      if (currentKey != null && currentKey != key) {
        flush();
      }
      currentKey = key;
      bucket.add(log);
    }
    flush();

    return sessions;
  }

  List<GroupedSessionSet> _groupIdenticalSets(List<TrainingLog> sessionLogs) {
    final groups = <GroupedSessionSet>[];
    final keyToIndex = <String, int>{};

    for (final log in sessionLogs) {
      final normalizedWeight = _formatWeight(log.weightKg);
      final key = '${log.exercise}__${normalizedWeight}__${log.reps}';
      final existingIdx = keyToIndex[key];
      if (existingIdx != null) {
        groups[existingIdx].logs.add(log);
      } else {
        keyToIndex[key] = groups.length;
        groups.add(
          GroupedSessionSet(
            exercise: log.exercise,
            weightKg: log.weightKg,
            reps: log.reps,
            logs: [log],
          ),
        );
      }
    }

    return groups;
  }

  List<String> _routinesForExercise(String exercise) {
    final trimmed = exercise.trim();
    if (trimmed.isEmpty) return const [];
    final names = <String>[];
    for (final r in _routines) {
      if (r.exercises.contains(trimmed) && !names.contains(r.name)) {
        names.add(r.name);
      }
    }
    return names;
  }

  List<ExerciseProgressSummary> _buildExerciseProgressSummaries() {
    final allSessions = _buildDaySessions(_logs);
    final candidateExercises = <String>{
      for (final r in _routines) ...r.exercises,
      for (final log in _logs) log.exercise,
      ..._favoriteExercises,
    };

    final list = <ExerciseProgressSummary>[];
    for (final ex in candidateExercises) {
      final trimmed = ex.trim();
      if (trimmed.isEmpty) continue;

      final snapshotsNewestFirst = <ExerciseSessionSnapshot>[];
      double? maxWeight;
      double maxSessionVolume = 0;

      for (final session in allSessions) {
        final exLogs =
            session.logs.where((l) => l.exercise == trimmed).toList();
        if (exLogs.isEmpty) continue;

        double sessionVol = 0;
        double topWeight = exLogs.first.weightKg;
        int topReps = exLogs.first.reps;

        for (final l in exLogs) {
          sessionVol += l.volumeKg;
          if (maxWeight == null || l.weightKg > maxWeight) {
            maxWeight = l.weightKg;
          }
          if (l.weightKg > topWeight ||
              (l.weightKg == topWeight && l.reps > topReps)) {
            topWeight = l.weightKg;
            topReps = l.reps;
          }
        }

        if (sessionVol > maxSessionVolume) {
          maxSessionVolume = sessionVol;
        }

        snapshotsNewestFirst.add(
          ExerciseSessionSnapshot(
            dayDate: session.dayDate,
            weightKg: topWeight,
            reps: topReps,
            setCount: exLogs.length,
            totalVolumeKg: sessionVol,
          ),
        );
      }

      final profile = _muscleProfileForExercise(trimmed);
      final recentChrono =
          snapshotsNewestFirst.take(5).toList().reversed.toList();

      list.add(
        ExerciseProgressSummary(
          exercise: trimmed,
          bodyPart: profile.bodyPart,
          primaryMuscle: profile.primaryMuscle,
          routineNames: _routinesForExercise(trimmed),
          latest:
              snapshotsNewestFirst.isNotEmpty ? snapshotsNewestFirst[0] : null,
          previous: snapshotsNewestFirst.length > 1
              ? snapshotsNewestFirst[1]
              : null,
          maxWeightKg: maxWeight,
          maxSessionVolumeKg: maxSessionVolume,
          recentChronological: recentChrono,
        ),
      );
    }

    return list;
  }

  String _formatVolume(double kg) {
    if (kg >= 1000) {
      return '${(kg / 1000).toStringAsFixed(1)}t';
    }
    return '${_formatWeight(kg)}kg';
  }

  String _formatDate(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$m/$d $h:$min';
  }

  String _formatMonthDay(DateTime dt) {
    return '${dt.month}/${dt.day}';
  }

  String _formatDayHeading(DateTime dt) {
    const weekdays = ['月', '火', '水', '木', '金', '土', '日'];
    final wd = weekdays[(dt.weekday - 1).clamp(0, 6)];
    final now = DateTime.now();
    final isToday =
        dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final prefix = isToday ? '今日 ' : '';
    return '$prefix${dt.month}/${dt.day} ($wd)';
  }

  Widget _buildRestTimerBanner({double scale = 1.0}) {
    final hasActiveOrRemaining = _isTimerRunning || _remainingSec > 0;
    final displaySec = hasActiveOrRemaining ? _remainingSec : _restDurationSec;
    final iconBtnSize = (38.0 * scale).clamp(32.0, 42.0);

    return Card(
      margin: EdgeInsets.zero,
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 10,
          vertical: (3.0 * scale).clamp(1.0, 5.0),
        ),
        child: Row(
          children: [
            Icon(
              Icons.timer,
              size: (18.0 * scale).clamp(15.0, 20.0),
              color: Theme.of(context).colorScheme.onSecondaryContainer,
            ),
            const SizedBox(width: 6),
            Text(
              hasActiveOrRemaining
                  ? 'レスト ${_formatClock(displaySec)}'
                  : '休憩 ${_formatClock(displaySec)}',
              style: TextStyle(
                fontSize: (14.0 * scale).clamp(12.5, 16.0),
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            SizedBox(
              width: iconBtnSize,
              height: iconBtnSize,
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(
                  _isTimerRunning ? Icons.pause : Icons.play_arrow,
                  size: (20.0 * scale).clamp(17.0, 22.0),
                ),
                tooltip: _isTimerRunning ? '一時停止' : 'タイマー開始',
                onPressed: _toggleRestTimer,
              ),
            ),
            SizedBox(
              width: iconBtnSize,
              height: iconBtnSize,
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.skip_next,
                  size: (20.0 * scale).clamp(17.0, 22.0),
                ),
                tooltip: 'スキップ',
                onPressed: hasActiveOrRemaining ? _skipRestTimer : null,
              ),
            ),
            SizedBox(
              width: iconBtnSize,
              height: iconBtnSize,
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.refresh,
                  size: (20.0 * scale).clamp(17.0, 22.0),
                ),
                tooltip: 'リセット',
                onPressed: _resetRestTimer,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbStepButton({
    required String label,
    required VoidCallback onPressed,
    bool filled = false,
    double height = 42,
    double fontSize = 12.5,
  }) {
    final style = filled
        ? FilledButton.styleFrom(
            minimumSize: Size(0, height),
            padding: const EdgeInsets.symmetric(horizontal: 3),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          )
        : OutlinedButton.styleFrom(
            minimumSize: Size(0, height),
            padding: const EdgeInsets.symmetric(horizontal: 3),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          );

    final child = Text(
      label,
      maxLines: 1,
      softWrap: false,
      style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold),
    );

    if (filled) {
      return FilledButton.tonal(
        style: style,
        onPressed: onPressed,
        child: child,
      );
    }
    return OutlinedButton(
      style: style,
      onPressed: onPressed,
      child: child,
    );
  }

  Widget _buildTopHomeView() {
    final currentExercise = _exerciseController.text.trim();
    final routineExercises = _activeRoutineExercises;
    final activeRoutine = _selectedRoutine;
    final latestLog =
        currentExercise.isNotEmpty ? _latestLogFor(currentExercise) : null;
    final todayLogsChrono = _todayLogsFor(currentExercise).reversed.toList();
    final todaySets = todayLogsChrono.length;
    final targetSets = _targetSetsForExercise(currentExercise);
    final isTargetAchieved = todaySets >= targetSets && targetSets > 0;
    final isTodayDone = _isTodayCompleted;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final isNarrow = w < 370;
        final hScale = (h / 740.0).clamp(0.78, 1.0);

        final outerPadV = (6.0 * hScale).clamp(4.0, 8.0);
        final sectionGap = (6.0 * hScale).clamp(4.0, 8.0);
        final innerGap = (6.0 * hScale).clamp(4.0, 7.0);
        final cardPad = (8.0 * hScale).clamp(6.0, 10.0);
        final stepBtnHeight = (40.0 * hScale).clamp(34.0, 42.0);
        final primaryBtnHeight = (42.0 * hScale).clamp(36.0, 44.0);
        final completeBtnHeight = (36.0 * hScale).clamp(32.0, 38.0);
        final inputWidth = isNarrow ? 86.0 : 98.0;
        final stepFontSize = isNarrow ? 11.5 : 12.5;

        return Padding(
          padding: EdgeInsets.fromLTRB(10, outerPadV, 10, outerPadV),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: EdgeInsets.all(cardPad),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.fitness_center,
                            size: (16.0 * hScale).clamp(14.0, 17.0),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'ルーティン',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: (13.0 * hScale).clamp(12.0, 14.0),
                            ),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              minimumSize: const Size(0, 28),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () => _openRoutineDialog(
                              initialTargetId: _selectedRoutineId,
                            ),
                            icon: const Icon(Icons.edit, size: 14),
                            label: const Text(
                              '編集',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor:
                                  Theme.of(context).colorScheme.error,
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              minimumSize: const Size(0, 28),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: _openRoutineDeleteDialog,
                            icon: const Icon(Icons.delete_outline, size: 14),
                            label: const Text(
                              '削除',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                          SizedBox(
                            width: 30,
                            height: 30,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              tooltip: 'バックアップ・復元',
                              icon: const Icon(
                                Icons.cloud_sync_outlined,
                                size: 17,
                              ),
                              onPressed: _openBackupDialog,
                            ),
                          ),
                        ],
                      ),
                      if (_routines.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const ClampingScrollPhysics(),
                          child: Row(
                            children: _routines.map((routine) {
                              final selected = routine.id == activeRoutine?.id;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  labelPadding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  label: Text(
                                    routine.name,
                                    softWrap: false,
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                  selected: selected,
                                  onSelected: (_) {
                                    setState(() {
                                      _selectedRoutineId = routine.id;
                                      _restDurationSec = routine.restSeconds;
                                      if (routine.exercises.isNotEmpty) {
                                        _exerciseController.text =
                                            routine.exercises.first;
                                        _syncInputsForExercise(
                                          routine.exercises.first,
                                        );
                                      }
                                    });
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                      const SizedBox(height: 5),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const ClampingScrollPhysics(),
                        child: Row(
                          children: routineExercises.map((ex) {
                            final isSelected = ex == currentExercise;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ActionChip(
                                visualDensity: VisualDensity.compact,
                                labelPadding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                label: Text(
                                  ex,
                                  softWrap: false,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                                backgroundColor: isSelected
                                    ? Theme.of(context)
                                        .colorScheme
                                        .primaryContainer
                                    : null,
                                onPressed: () => _selectExercise(ex),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: sectionGap),
              _buildRestTimerBanner(scale: hScale),
              SizedBox(height: sectionGap),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: EdgeInsets.all(cardPad),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: (6.0 * hScale).clamp(5.0, 8.0),
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest
                              .withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Theme.of(context)
                                .colorScheme
                                .outlineVariant,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: _openExercisePickerDialog,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '現在の種目（タップで変更・手入力）',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      currentExercise.isEmpty
                                          ? '種目を選択してください'
                                          : currentExercise,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize:
                                            (15.0 * hScale).clamp(13.5, 16.0),
                                        fontWeight: FontWeight.bold,
                                        height: 1.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            SizedBox(
                              width: 36,
                              height: 36,
                              child: IconButton.filledTonal(
                                padding: EdgeInsets.zero,
                                tooltip: '種目を選択・検索',
                                icon: const Icon(Icons.search, size: 18),
                                onPressed: _openExercisePickerDialog,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: innerGap),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              latestLog != null
                                  ? '前回: ${_formatWeight(latestLog.weightKg)}kg × ${latestLog.reps}回（${_formatDate(latestLog.date)}）'
                                  : '過去記録なし',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: (11.5 * hScale).clamp(10.5, 12.0),
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isTargetAchieved
                                  ? Theme.of(context)
                                      .colorScheme
                                      .primaryContainer
                                  : Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              isTargetAchieved
                                  ? '本日 $todaySets/$targetSets 達成!'
                                  : '本日 $todaySets/$targetSetsセット',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: isTargetAchieved
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (todayLogsChrono.isNotEmpty) ...[
                        SizedBox(height: innerGap),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .primaryContainer
                                .withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '今日: ${List.generate(todayLogsChrono.length, (i) => '${i + 1}S:${_formatWeight(todayLogsChrono[i].weightKg)}kg×${todayLogsChrono[i].reps}').join(' / ')}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              InkWell(
                                borderRadius: BorderRadius.circular(6),
                                onTap: () =>
                                    _undoLogById(todayLogsChrono.last.id),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1,
                                  ),
                                  child: Text(
                                    '直近取消',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color:
                                          Theme.of(context).colorScheme.error,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      SizedBox(height: innerGap),
                      Row(
                        children: [
                          SizedBox(
                            width: inputWidth,
                            child: TextField(
                              controller: _weightController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                                signed: true,
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: (15.0 * hScale).clamp(13.5, 16.0),
                                fontWeight: FontWeight.bold,
                              ),
                              decoration: InputDecoration(
                                labelText: '重量 (kg)',
                                border: const OutlineInputBorder(),
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: (7.0 * hScale).clamp(5.0, 8.0),
                                ),
                              ),
                              onChanged: (value) {
                                final parsed = double.tryParse(value.trim());
                                final key = _exerciseController.text.trim();
                                if (parsed != null && key.isNotEmpty) {
                                  _exerciseWeights[key] =
                                      parsed.clamp(-500.0, 999.0);
                                  _saveExerciseSettings();
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _buildThumbStepButton(
                              label: '-5',
                              height: stepBtnHeight,
                              fontSize: stepFontSize,
                              onPressed: () => _adjustWeight(-5),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _buildThumbStepButton(
                              label: '-2.5',
                              height: stepBtnHeight,
                              fontSize: stepFontSize,
                              onPressed: () => _adjustWeight(-2.5),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _buildThumbStepButton(
                              label: '+2.5',
                              filled: true,
                              height: stepBtnHeight,
                              fontSize: stepFontSize,
                              onPressed: () => _adjustWeight(2.5),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _buildThumbStepButton(
                              label: '+5',
                              filled: true,
                              height: stepBtnHeight,
                              fontSize: stepFontSize,
                              onPressed: () => _adjustWeight(5),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: innerGap),
                      Row(
                        children: [
                          SizedBox(
                            width: inputWidth,
                            child: TextField(
                              controller: _repsController,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: (15.0 * hScale).clamp(13.5, 16.0),
                                fontWeight: FontWeight.bold,
                              ),
                              decoration: InputDecoration(
                                labelText: '回数',
                                border: const OutlineInputBorder(),
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: (7.0 * hScale).clamp(5.0, 8.0),
                                ),
                              ),
                              onChanged: (value) {
                                final parsed = int.tryParse(value.trim());
                                final key = _exerciseController.text.trim();
                                if (parsed != null &&
                                    parsed >= 1 &&
                                    key.isNotEmpty) {
                                  _exerciseReps[key] = parsed.clamp(1, 200);
                                  _saveExerciseSettings();
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _buildThumbStepButton(
                              label: '-1回',
                              height: stepBtnHeight,
                              fontSize: stepFontSize,
                              onPressed: () => _adjustReps(-1),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _buildThumbStepButton(
                              label: '+1回',
                              filled: true,
                              height: stepBtnHeight,
                              fontSize: stepFontSize,
                              onPressed: () => _adjustReps(1),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _buildThumbStepButton(
                              label: '前回反映',
                              height: stepBtnHeight,
                              fontSize: stepFontSize,
                              onPressed: _copyPreviousLog,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: (innerGap - 1).clamp(3.0, 6.0)),
                      Row(
                        children: [
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 26),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () {
                              setState(() {
                                _isMemoExpanded = !_isMemoExpanded;
                              });
                            },
                            icon: Icon(
                              _isMemoExpanded
                                  ? Icons.expand_less
                                  : Icons.note_add_outlined,
                              size: 14,
                            ),
                            label: Text(
                              _isMemoExpanded
                                  ? 'メモを閉じる'
                                  : (_memoController.text.trim().isEmpty
                                      ? 'メモ'
                                      : 'メモ: ${_memoController.text.trim()}'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 10.5),
                            ),
                          ),
                          const Spacer(),
                          if (latestLog != null)
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, 26),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: _logSameAsPrevious,
                              icon: const Icon(Icons.replay, size: 14),
                              label: Text(
                                '前回と同じで記録（${_formatWeight(latestLog.weightKg)}kg×${latestLog.reps}）',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (_isMemoExpanded) ...[
                        const SizedBox(height: 4),
                        TextField(
                          controller: _memoController,
                          style: const TextStyle(fontSize: 12),
                          decoration: const InputDecoration(
                            labelText: 'メモ（RPEやフォームなど）',
                            border: OutlineInputBorder(),
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                          ),
                        ),
                      ],
                      SizedBox(height: innerGap),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: Size(0, stepBtnHeight),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: routineExercises.isEmpty
                                  ? null
                                  : () => _stepExercise(-1),
                              icon: const Icon(Icons.chevron_left, size: 18),
                              label: const Text(
                                '前の種目',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: Size(0, stepBtnHeight),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: routineExercises.isEmpty
                                  ? null
                                  : () => _stepExercise(1),
                              icon: const Icon(Icons.chevron_right, size: 18),
                              label: const Text(
                                '次の種目',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: innerGap),
                      SizedBox(
                        height: primaryBtnHeight,
                        child: FilledButton.icon(
                          onPressed: _addLog,
                          icon: const Icon(
                            Icons.check_circle_outline,
                            size: 19,
                          ),
                          label: Text(
                            isTargetAchieved
                                ? '追加セットを記録（${todaySets + 1}セット目・タイマー）'
                                : 'セットを記録（${todaySets + 1}/$targetSetsセット・タイマー）',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: (13.0 * hScale).clamp(11.5, 13.5),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: innerGap),
                      SizedBox(
                        height: completeBtnHeight,
                        child: isTodayDone
                            ? OutlinedButton.icon(
                                onPressed: _completeTodaySession,
                                icon: const Icon(Icons.verified, size: 16),
                                label: const Text(
                                  '今日のセット完了済み（タップで解除）',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            : FilledButton.tonalIcon(
                                onPressed: _completeTodaySession,
                                icon: const Icon(
                                  Icons.flag_outlined,
                                  size: 16,
                                ),
                                label: const Text(
                                  '今日のセット完了',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHistoryView() {
    final sessions = _buildDaySessions(_logs);
    final safeIndex = sessions.isEmpty
        ? 0
        : _sessionIndex.clamp(0, sessions.length - 1);
    final currentSession = sessions.isEmpty ? null : sessions[safeIndex];
    final canGoOlder = safeIndex < sessions.length - 1;
    final canGoNewer = safeIndex > 0;
    final groupedSets = currentSession == null
        ? const <GroupedSessionSet>[]
        : _groupIdenticalSets(currentSession.logs);

    return _buildStableScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    tooltip: '前のセッション（日）へ',
                    onPressed: canGoOlder
                        ? () {
                            setState(() {
                              _sessionIndex = safeIndex + 1;
                            });
                          }
                        : null,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              currentSession != null
                                  ? _formatDayHeading(currentSession.dayDate)
                                  : '記録なし',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (currentSession?.isCompleted == true) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primaryContainer,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '完了済み',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (sessions.isNotEmpty)
                          Text(
                            'セッション ${safeIndex + 1} / ${sessions.length}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    tooltip: '次のセッション（日）へ',
                    onPressed: canGoNewer
                        ? () {
                            setState(() {
                              _sessionIndex = safeIndex - 1;
                            });
                          }
                        : null,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (currentSession == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(child: Text('該当するトレーニング記録がありません')),
            )
          else ...[
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: Theme.of(context).colorScheme.primary,
                  width: 1.5,
                ),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                title: Row(
                  children: [
                    Icon(
                      Icons.fitness_center,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'ボリューム',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    currentSession.bodyPartVolumes.isEmpty
                        ? '記録なし'
                        : currentSession.bodyPartVolumes.entries
                            .map((e) => '${e.key} ${_formatVolume(e.value)}')
                            .join(' / '),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      height: 1.35,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
            ...groupedSets.map((group) {
              final profile = _muscleProfileForExercise(group.exercise);
              final secondaryText = profile.secondaryMuscles.isEmpty
                  ? ''
                  : '（補助: ${profile.secondaryMuscles.join('・')}）';
              final memos = group.distinctMemos;

              return Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  contentPadding: const EdgeInsets.only(
                    left: 12,
                    right: 4,
                    top: 4,
                    bottom: 4,
                  ),
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor:
                        Theme.of(context).colorScheme.secondaryContainer,
                    child: Text(
                      '${group.setCount}S',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color:
                            Theme.of(context).colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                  title: Text(
                    '${group.exercise}\n${_formatWeight(group.weightKg)}kg × ${group.reps}回 × ${group.setCount}セット',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      height: 1.35,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 2),
                      Text(
                        '${profile.bodyPart} / 主働: ${profile.primaryMuscle}$secondaryText',
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (memos.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            memos.join(' / '),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.edit_outlined, size: 19),
                        tooltip: '重量・回数・メモを編集',
                        onPressed: () => _editGroupedSetDialog(group),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.delete_outline, size: 19),
                        tooltip: '1セット分を削除',
                        onPressed: () => _confirmAndRemoveGroupedSet(group),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  String _deltaBadgeForSummary(ExerciseProgressSummary item) {
    final latest = item.latest;
    final prev = item.previous;
    if (latest == null) return '未記録';
    if (prev == null) return '初回記録';

    final wDiff = latest.weightKg - prev.weightKg;
    final rDiff = latest.reps - prev.reps;
    final sDiff = latest.setCount - prev.setCount;

    if (wDiff > 0) {
      return '重量 +${_formatWeight(wDiff)}kg';
    }
    if (wDiff < 0) {
      return '重量 ${_formatWeight(wDiff)}kg';
    }
    if (rDiff > 0) {
      return '回数 +$rDiff回';
    }
    if (rDiff < 0) {
      return '回数 $rDiff回';
    }
    if (sDiff > 0) {
      return 'セット +${sDiff}S';
    }
    if (sDiff < 0) {
      return 'セット ${sDiff}S';
    }
    return '前回と同じ';
  }

  bool _isPositiveDelta(ExerciseProgressSummary item) {
    final latest = item.latest;
    final prev = item.previous;
    if (latest == null || prev == null) return false;
    return latest.weightKg > prev.weightKg ||
        (latest.weightKg == prev.weightKg && latest.reps > prev.reps) ||
        (latest.weightKg == prev.weightKg &&
            latest.reps == prev.reps &&
            latest.setCount > prev.setCount);
  }

  Widget _buildExerciseProgressView() {
    final summaries = _buildExerciseProgressSummaries();
    final activeFilter = (_selectedRoutineFilter != _filterAll &&
            _selectedRoutineFilter != _filterOther &&
            !_routines.any((r) => r.id == _selectedRoutineFilter))
        ? _filterAll
        : _selectedRoutineFilter;

    WorkoutRoutine? selectedRoutineFilterObj;
    if (activeFilter != _filterAll && activeFilter != _filterOther) {
      for (final r in _routines) {
        if (r.id == activeFilter) {
          selectedRoutineFilterObj = r;
          break;
        }
      }
    }

    final filtered = summaries.where((item) {
      if (activeFilter == _filterAll) return true;
      if (activeFilter == _filterOther) {
        return item.routineNames.isEmpty;
      }
      if (selectedRoutineFilterObj != null) {
        return selectedRoutineFilterObj.exercises.contains(item.exercise);
      }
      return true;
    }).toList();

    if (selectedRoutineFilterObj != null) {
      final order = selectedRoutineFilterObj.exercises;
      filtered.sort((a, b) {
        final idxA = order.indexOf(a.exercise);
        final idxB = order.indexOf(b.exercise);
        return (idxA < 0 ? 999 : idxA).compareTo(idxB < 0 ? 999 : idxB);
      });
    } else {
      filtered.sort((a, b) {
        final aHas = a.latest != null ? 0 : 1;
        final bHas = b.latest != null ? 0 : 1;
        if (aHas != bHas) return aHas.compareTo(bHas);
        if (a.latest != null && b.latest != null) {
          final dateCmp = b.latest!.dayDate.compareTo(a.latest!.dayDate);
          if (dateCmp != 0) return dateCmp;
        }
        return a.exercise.compareTo(b.exercise);
      });
    }

    return _buildStableScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.show_chart,
                        size: 18,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          '種目ごとの伸び（ルーティン別・その他）',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                        selected: activeFilter == _filterAll,
                        label: const Text(
                          'すべて',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onSelected: (_) {
                          setState(() {
                            _selectedRoutineFilter = _filterAll;
                          });
                        },
                      ),
                      ..._routines.map((routine) {
                        final selected = activeFilter == routine.id;
                        return ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          selected: selected,
                          label: Text(
                            routine.name,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onSelected: (_) {
                            setState(() {
                              _selectedRoutineFilter = routine.id;
                            });
                          },
                        );
                      }),
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                        selected: activeFilter == _filterOther,
                        label: const Text(
                          'その他',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onSelected: (_) {
                          setState(() {
                            _selectedRoutineFilter = _filterOther;
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: Text(
                  activeFilter == _filterOther
                      ? 'ルーティン外の種目はありません'
                      : '該当する種目がありません',
                ),
              ),
            )
          else
            ...filtered.map((item) {
              final latest = item.latest;
              final positive = _isPositiveDelta(item);
              final badgeText = _deltaBadgeForSummary(item);
              final routineTagText = item.routineNames.isEmpty
                  ? 'その他（ルーティン外）'
                  : item.routineNames.join(' / ');

              final trendText = item.recentChronological.isEmpty
                  ? 'まだ記録がありません'
                  : item.recentChronological
                      .map(
                        (s) =>
                            '${_formatMonthDay(s.dayDate)} ${_formatWeight(s.weightKg)}kg×${s.reps}(${s.setCount}S)',
                      )
                      .join(' → ');

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _jumpToTopWithExercise(item.exercise),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .secondaryContainer,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                item.bodyPart,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSecondaryContainer,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item.exercise,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: positive
                                    ? Theme.of(context)
                                        .colorScheme
                                        .primaryContainer
                                    : Theme.of(context)
                                        .colorScheme
                                        .surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                badgeText,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: positive
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          routineTagText,
                          style: TextStyle(
                            fontSize: 11,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '前回値',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    latest != null
                                        ? '${_formatWeight(latest.weightKg)}kg × ${latest.reps}回 × ${latest.setCount}S'
                                        : '記録なし',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'ベスト',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.maxWeightKg != null
                                        ? '最高 ${_formatWeight(item.maxWeightKg!)}kg / 最大 ${_formatVolume(item.maxSessionVolumeKg)}'
                                        : '記録なし',
                                    textAlign: TextAlign.end,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                                .withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '直近の推移: $trendText',
                            style: const TextStyle(
                              fontSize: 11,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final bodyWidget = switch (_navIndex) {
      1 => _buildHistoryView(),
      2 => _buildExerciseProgressView(),
      _ => _buildTopHomeView(),
    };

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: bodyWidget,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: (index) {
          setState(() {
            _navIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'トップ',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            selectedIcon: Icon(Icons.history),
            label: 'セッション履歴',
          ),
          NavigationDestination(
            icon: Icon(Icons.show_chart),
            selectedIcon: Icon(Icons.show_chart),
            label: '種目別',
          ),
        ],
      ),
    );
  }
}