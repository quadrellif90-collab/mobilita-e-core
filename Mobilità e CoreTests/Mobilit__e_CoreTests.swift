//
//  Mobilit__e_CoreTests.swift
//  Mobilità e CoreTests
//

import Foundation
import Testing
@testable import MobilitaECore

// MARK: - Aiuti

private func makeExercise(
    _ name: String,
    district: MuscleDistrict,
    category: ExerciseCategory
) -> Exercise {
    Exercise(
        uid: name,
        name: name,
        district: district,
        category: category,
        goals: [.mobilita],
        instructions: "",
        symbol: "figure.flexibility",
        mode: .durata,
        seconds: 30,
        reps: 10,
        rest: 20
    )
}

private func makeBlock(_ name: String, district: MuscleDistrict) -> BlockPlan {
    BlockPlan(
        phase: .lavoro,
        exerciseID: name,
        name: name,
        symbol: "figure.flexibility",
        district: district,
        mode: .durata,
        sets: 2,
        reps: 0,
        workSeconds: 30,
        restSeconds: 20
    )
}

private func makeSession(pain district: MuscleDistrict, level: Int) -> WorkoutSession {
    WorkoutSession(
        workoutID: UUID(),
        workoutTitle: "Prova",
        goal: .mobilita,
        startedAt: Date().addingTimeInterval(-3600),
        endedAt: Date().addingTimeInterval(-3000),
        durationSeconds: 600,
        completedSets: 3,
        completedReps: 0,
        skippedSteps: 0,
        entries: [],
        pain: [PainEntry(district: district, level: level)]
    )
}

private func makeWorkouts() -> [Workout] {
    [
        Workout(
            title: "Recupero",
            subtitle: "",
            focus: "",
            goal: .recuperoInfortuni,
            isPreset: true,
            blocks: [makeBlock("Ginocchia", district: .ginocchia)]
        ),
        Workout(
            title: "Mobilità",
            subtitle: "",
            focus: "",
            goal: .mobilita,
            isPreset: true,
            blocks: [makeBlock("Anche", district: .anche)]
        )
    ]
}

private func makeWorkout(goal: TrainingGoal, district: MuscleDistrict, sets: Int) -> Workout {
    Workout(
        title: "Prova",
        subtitle: "",
        focus: "",
        goal: goal,
        isPreset: true,
        blocks: [
            BlockPlan(
                phase: .lavoro,
                exerciseID: district.rawValue,
                name: "Prova",
                symbol: "figure.flexibility",
                district: district,
                mode: .durata,
                sets: sets,
                reps: 0,
                workSeconds: 30,
                restSeconds: 20
            )
        ]
    )
}

// MARK: - Profilo

struct ProfileTests {
    @Test func profileSurvivesJSON() throws {
        var profile = Profile.standard
        profile.age = 41
        profile.limitations = [.ginocchia, .spalle]

        let data = try JSONEncoder().encode(profile)
        let restored = try JSONDecoder().decode(Profile.self, from: data)

        #expect(restored == profile)
        #expect(restored.limitationsText.contains("Ginocchia"))
    }

    @Test func limitationsFindWorkoutBlocks() {
        var profile = Profile.standard
        profile.limitations = [.ginocchia]

        let workout = Workout(
            title: "Prova",
            subtitle: "",
            focus: "",
            goal: .mobilita,
            isPreset: true,
            blocks: [makeBlock("Squat", district: .ginocchia)]
        )

        #expect(profile.loadsLimitations(workout))
    }

    @Test func minutesAreClampedToTheGenerator() {
        #expect(Profile.clampedMinutes(1) == 15)
        #expect(Profile.clampedMinutes(18) == 20)
        #expect(Profile.clampedMinutes(60) == 40)
    }
}

// MARK: - Generatore e piano

struct GeneratorTests {
    @Test func protectedDistrictsStayOutOfTheWeek() {
        let exercises = [
            makeExercise("anca", district: .anche, category: .mobilita),
            makeExercise("ginocchia", district: .ginocchia, category: .stabilita),
            makeExercise("core", district: .core, category: .core)
        ]

        let days = ProgramGenerator.generate(
            goal: .mobilita,
            days: 2,
            minutes: 15,
            exercises: exercises,
            ownedMask: OwnedEquipment.allMask,
            avoiding: [.ginocchia]
        )

        #expect(!days.isEmpty)

        let names = days.flatMap { $0.workout.blocks.map(\.name) }
        #expect(!names.contains("ginocchia"))
    }

    @Test func advancedGetsMoreSets() {
        let exercises = [
            makeExercise("anca", district: .anche, category: .mobilita),
            makeExercise("core", district: .core, category: .core),
            makeExercise("spalle", district: .spalle, category: .mobilita)
        ]

        let beginner = ProgramGenerator.generate(
            goal: .mobilita,
            days: 1,
            minutes: 30,
            exercises: exercises,
            ownedMask: OwnedEquipment.allMask,
            level: .principiante
        )
        let advanced = ProgramGenerator.generate(
            goal: .mobilita,
            days: 1,
            minutes: 30,
            exercises: exercises,
            ownedMask: OwnedEquipment.allMask,
            level: .avanzato
        )

        let beginnerSets = beginner.first?.workout.blocks.first?.sets ?? 0
        let advancedSets = advanced.first?.workout.blocks.first?.sets ?? 0

        #expect(advancedSets > beginnerSets)
    }

    @Test func fourWeeksEndWithDeload() {
        let exercises = [
            makeExercise("anca", district: .anche, category: .mobilita),
            makeExercise("core", district: .core, category: .core),
            makeExercise("spalle", district: .spalle, category: .mobilita)
        ]

        let weeks = ProgramPlanner.plan(
            goal: .mobilita,
            days: 2,
            minutes: 20,
            exercises: exercises,
            ownedMask: OwnedEquipment.allMask,
            level: .intermedio
        )

        #expect(weeks.count == 4)
        #expect(weeks.last?.isDeload == true)
        #expect(weeks.last?.days.first?.workout.blocks.first?.sets == 1)
    }
}

struct MonthlyPlanTests {
    @Test func planAdvancesAndStops() {
        let weeks = (1...4).map { _ in ["0": UUID().uuidString] }
        let plan = MonthlyPlan(startDate: Date(), currentWeek: 1, weeks: weeks)

        #expect(plan.weekNumber == 1)
        #expect(!plan.isLastWeek)
        #expect(plan.advanced().weekNumber == 2)
        #expect(plan.advanced().advanced().advanced().isLastWeek)
        #expect(plan.advanced().advanced().advanced().advanced().weekNumber == 4)
        #expect(plan.rewound().weekNumber == 1)
        #expect(plan.program(forWeek: 1).count == 1)
    }
}

// MARK: - Consigli

struct AdviceTests {
    @Test func readinessStaysInRange() {
        let advice = ReadinessPlanner.advice(sessions: [], health: HealthMetrics())

        #expect(advice.score >= 0)
        #expect(advice.score <= 100)
        #expect(!advice.explanation.isEmpty)
        #expect(!advice.usesHealth)
    }

    @Test func painAsksForRecovery() {
        let sessions = [
            makeSession(pain: .ginocchia, level: 7),
            makeSession(pain: .ginocchia, level: 8)
        ]

        let advice = RecoveryAdvisor.advice(sessions: sessions, workouts: makeWorkouts())

        #expect(advice != nil)
        #expect(advice?.district == .ginocchia)
    }

    @Test func lowPainStaysQuiet() {
        let sessions = [makeSession(pain: .ginocchia, level: 2)]

        #expect(RecoveryAdvisor.advice(sessions: sessions, workouts: makeWorkouts()) == nil)
    }
}

// MARK: - Routine di oggi

struct RoutineTests {
    @Test func routineFollowsWeakZonesAndTime() {
        let exercises = [
            makeExercise("anca", district: .anche, category: .mobilita),
            makeExercise("core", district: .core, category: .core),
            makeExercise("ginocchia", district: .ginocchia, category: .stabilita)
        ]

        let routine = TodayRoutinePlanner.suggestion(
            profile: .standard,
            exercises: exercises,
            minutes: 5,
            pain: [:],
            weak: [.ginocchia],
            ownedMask: OwnedEquipment.allMask,
            dayIndex: 0
        )

        #expect(routine.isAvailable)
        #expect(routine.minutes == 5)
        #expect(routine.exercises.count <= 3)
        #expect(routine.exercises.contains { $0.district == .ginocchia })
    }
}

// MARK: - Settimana alleggerita

struct WeekAdapterTests {
    @Test func lightenCopiesRemainingDays() {
        let first = makeWorkout(goal: .mobilita, district: .anche, sets: 3)
        let second = makeWorkout(goal: .core, district: .core, sets: 2)

        let result = WeekAdapter.lighten(
            program: [2: first.uid, 4: second.uid],
            workouts: [first, second],
            from: 2
        )

        #expect(result.workouts.count == 2)
        #expect(result.program[2] != first.uid)
        #expect(result.program[4] != second.uid)
        #expect(result.workouts.first?.blocks.first?.sets == 2)
        #expect(result.workouts.first?.title.contains("leggera") == true)
    }

    @Test func lightenSkipsDaysWithoutWorkout() {
        let workout = makeWorkout(goal: .mobilita, district: .anche, sets: 2)

        let result = WeekAdapter.lighten(
            program: [2: workout.uid],
            workouts: [workout],
            from: 5
        )

        #expect(result.workouts.isEmpty)
        #expect(result.program[2] == workout.uid)
    }
}

// MARK: - La settimana

struct WeekRecapTests {
    @Test func recapCountsTheWeek() {
        let session = WorkoutSession(
            workoutID: UUID(),
            workoutTitle: "Prova",
            goal: .mobilita,
            startedAt: Date(),
            endedAt: Date(),
            durationSeconds: 1800,
            completedSets: 9,
            completedReps: 0,
            skippedSteps: 0,
            entries: []
        )

        let recap = WeekRecapPlanner.recap(
            sessions: [session],
            exercises: [],
            sessionGoal: 3,
            minuteGoal: 60
        )

        #expect(recap.sessions.count == 1)
        #expect(recap.minutes == 30)
        #expect(recap.sets == 9)
        #expect(recap.activeDayCount == 1)
        #expect(recap.minuteProgress == 0.5)
        #expect(recap.changeText == "30 min in più della settimana prima")
        #expect(recap.verdict == "Una sola seduta")
        #expect(recap.advice.contains("Mancano 30 minuti"))
        #expect(recap.shareText.contains("30 minuti · 9 serie"))
    }

    @Test func anEmptyWeekAsksToRestart() {
        let recap = WeekRecapPlanner.recap(
            sessions: [],
            exercises: [],
            sessionGoal: 3,
            minuteGoal: 60
        )

        #expect(recap.verdict == "Settimana di riposo")
        #expect(recap.advice.contains("dieci minuti"))
        #expect(recap.minutesChange == 0)
    }
}

// MARK: - Progressione

struct ProgressionTests {
    @Test func applyWritesSetsTargetAndRest() {
        let block = makeBlock("Anca", district: .anche)
        let advice = ProgressionAdvice(
            kind: .increase,
            title: "Prova",
            detail: "",
            symbol: "arrow.up.right",
            sets: 3,
            target: 40,
            rest: 25
        )

        let updated = ProgressionPlanner.apply(advice, to: block)

        #expect(updated.sets == 3)
        #expect(updated.workSeconds == 40)
        #expect(updated.restSeconds == 25)
    }

    @Test func applyKeepsTheRepsMode() {
        let block = BlockPlan(
            phase: .lavoro,
            exerciseID: "anca",
            name: "Anca",
            symbol: "figure.flexibility",
            district: .anche,
            mode: .reps,
            sets: 2,
            reps: 10,
            workSeconds: 0,
            restSeconds: 20
        )
        let advice = ProgressionAdvice(
            kind: .increase,
            title: "Prova",
            detail: "",
            symbol: "arrow.up.right",
            sets: 3,
            target: 12,
            rest: 20
        )

        let updated = ProgressionPlanner.apply(advice, to: block)

        #expect(updated.reps == 12)
        #expect(updated.workSeconds == 0)
    }

    @Test func loadComesFromTheOneMaxAndTheTarget() {
        #expect(ProgressionPlanner.load(for: 116.5, reps: 8)?.weightKg == 86)
        #expect(ProgressionPlanner.load(for: 116.5, reps: 8)?.plates == [25, 5, 2.5, 0.5])
        #expect(ProgressionPlanner.load(for: 10, reps: 8) == nil)
    }

    @Test func adviceHasTheLoadFromTheHistory() {
        let progress = ExerciseProgress(
            exerciseID: "ton-squat",
            isDuration: false,
            attempts: [
                ExerciseAttempt(date: Date(), sets: 3, reps: 5, seconds: 0, weight: 100)
            ],
            best: 5,
            totalReps: 15,
            totalSeconds: 0,
            totalSets: 3,
            count: 1
        )

        let advice = ProgressionPlanner.advice(
            for: makeExercise("ton-squat", district: .ginocchia, category: .mobilita),
            progress: progress,
            effort: 8
        )

        #expect(advice?.weightKg == 81)
        #expect(advice?.loadText?.contains("81 kg") == true)
    }

    @Test func adviceWithoutWeightHasNoLoad() {
        let progress = ExerciseProgress(
            exerciseID: "anca",
            isDuration: false,
            attempts: [
                ExerciseAttempt(date: Date(), sets: 3, reps: 8, seconds: 0, weight: nil)
            ],
            best: 8,
            totalReps: 24,
            totalSeconds: 0,
            totalSets: 3,
            count: 1
        )

        let advice = ProgressionPlanner.advice(
            for: makeExercise("anca", district: .anche, category: .mobilita),
            progress: progress,
            effort: 6
        )

        #expect(advice?.weightKg == nil)
        #expect(advice?.loadText == nil)
    }
}

// MARK: - Sforzo per esercizio

struct ExerciseLogTests {
    @Test func oldLogsWithoutEffortStillDecode() throws {
        let json = """
        {"exerciseID":"anca","name":"Anca","symbol":"figure","sets":2,"reps":0,"seconds":60,"setLogs":[]}
        """

        let log = try JSONDecoder().decode(ExerciseLog.self, from: Data(json.utf8))

        #expect(log.effort == nil)
        #expect(log.sets == 2)
    }

    @Test func effortSurvivesJSON() throws {
        let log = ExerciseLog(
            exerciseID: "anca",
            name: "Anca",
            symbol: "figure",
            sets: 2,
            reps: 0,
            seconds: 60,
            effort: 7
        )

        let data = try JSONEncoder().encode(log)
        let restored = try JSONDecoder().decode(ExerciseLog.self, from: data)

        #expect(restored.effort == 7)
    }

    @Test func oneMaxUsesTheBestWeight() {
        let log = ExerciseLog(
            exerciseID: "ton-squat",
            name: "Squat",
            symbol: "figure",
            sets: 3,
            reps: 5,
            seconds: 0,
            setLogs: [SetLog(equipment: .manubri, weightKg: 100)]
        )

        #expect(log.bestWeightKg == 100)
        #expect(log.oneMaxText == "massimo stimato · 116,5 kg")
    }

    @Test func noWeightMeansNoOneMax() {
        let log = ExerciseLog(
            exerciseID: "anca",
            name: "Anca",
            symbol: "figure",
            sets: 2,
            reps: 0,
            seconds: 60,
            setLogs: [SetLog(equipment: .corpoLibero, weightKg: 0)]
        )

        #expect(log.oneMaxText == nil)
    }
}

// MARK: - CSV

struct ExportTests {
    @Test func csvHasHeaderAndQuotesSeparators() {
        let session = WorkoutSession(
            workoutID: UUID(),
            workoutTitle: "Prova; seria",
            goal: .mobilita,
            startedAt: Date(),
            endedAt: Date(),
            durationSeconds: 600,
            completedSets: 2,
            completedReps: 0,
            skippedSteps: 0,
            entries: []
        )

        let csv = TrainingStatistics.exportCSV(sessions: [session])
        let lines = csv.split(separator: "\n")

        #expect(lines.count == 2)
        #expect(lines[0].hasPrefix("Data;Scheda"))
        #expect(csv.contains("\"Prova; seria\""))
    }
}

// MARK: - Movimenti e fisioterapista

private func makeMovementExercise(_ uid: String, district: MuscleDistrict) -> Exercise {
    Exercise(
        uid: uid,
        name: uid,
        district: district,
        category: .mobilita,
        goals: [.mobilita],
        instructions: "",
        symbol: "figure.flexibility",
        mode: .durata,
        seconds: 30,
        reps: 10,
        rest: 20
    )
}

struct MovementTests {
    @Test func poolPrefersTheWantedMovement() {
        let push = makeMovementExercise("ton-squat", district: .spalle)
        let traction = makeMovementExercise("ton-rematore-elastico", district: .schiena)

        let pool = ProgramGenerator.pool(
            for: .mobilita,
            exercises: [push, traction],
            ownedMask: OwnedEquipment.allMask,
            wanted: [.trazione]
        )

        #expect(pool.first?.uid == "ton-rematore-elastico")
    }

    @Test func poolSkipsOnlyAvoidedMovements() {
        let onlyPush = makeMovementExercise("ton-squat", district: .spalle)
        let mixed = makeMovementExercise("mob-anca-airplane", district: .anche)

        let pool = ProgramGenerator.pool(
            for: .mobilita,
            exercises: [onlyPush, mixed],
            ownedMask: OwnedEquipment.allMask,
            avoidedMovements: [.spinta]
        )

        #expect(pool.count == 1)
        #expect(pool.first?.uid == "mob-anca-airplane")
    }
}

struct ClinicalPlanTests {
    @Test func summarySaysWhatTheDoctorAsked() {
        let plan = ClinicalPlan(
            districtRaw: "ginocchia",
            painLevel: 6,
            doRaws: ["trazione"],
            avoidRaws: ["spinta"],
            note: "Tre volte al giorno"
        )

        #expect(plan.isActive)
        #expect(plan.protectedDistricts == [.ginocchia])
        #expect(plan.wanted == [.trazione])
        #expect(plan.summary.contains("Ginocchia"))
        #expect(plan.summary.contains("fastidio 6"))
    }

    @Test func profileProtectsTheClinicalDistrict() {
        ClinicalPlan(districtRaw: "ginocchia", painLevel: 0).save()
        defer { ClinicalPlan.clear() }

        var profile = Profile.standard
        profile.limitations = []

        #expect(profile.protectedDistricts == [.ginocchia])
    }

    @Test func emptyPlanIsNotSaved() {
        ClinicalPlan().save()

        #expect(ClinicalPlan.load() == nil)
    }

    @Test func protectedDistrictLeavesTheWeek() {
        let plan = ClinicalPlan(districtRaw: "ginocchia", painLevel: 5)
        let knees = makeBlock("Squat", district: .ginocchia)
        let hip = makeBlock("Anca", district: .anche)

        #expect(plan.conflicts(with: [knees, hip]))

        let adapted = plan.adapting([knees, hip])

        #expect(adapted.count == 1)
        #expect(adapted.first?.district == .anche)
    }

    @Test func avoidedMovementsLeaveTheWeek() {
        let plan = ClinicalPlan(avoidRaws: ["spinta"])
        let push = makeBlock("ton-squat", district: .spalle)
        let traction = makeBlock("ton-rematore-elastico", district: .schiena)

        #expect(plan.conflicts(with: [push]))
        #expect(!plan.conflicts(with: [traction]))
        #expect(plan.adapting([push, traction]).map(\.exerciseID) == ["ton-rematore-elastico"])
    }

    @Test func weekStaysWholeWhenNothingIsLeft() {
        let plan = ClinicalPlan(avoidRaws: ["spinta"])

        #expect(plan.adapting([makeBlock("ton-squat", district: .spalle)]).count == 1)
    }
}

// MARK: - Come stai oggi

struct DailyCheckinTests {
    @Test func hardDayTakesASetOff() {
        let checkin = DailyCheckin(feeling: 2, painLevel: 5)
        let workout = makeWorkout(goal: .mobilita, district: .anche, sets: 3)

        let session = checkin.session(for: workout, exercises: [])

        #expect(!checkin.needsRest)
        #expect(checkin.setReduction == 1)
        #expect(session.workout.blocks.first?.sets == 2)
        #expect(!session.isRecovery)
    }

    @Test func illnessAsksForRecovery() {
        let checkin = DailyCheckin(feeling: 3, painLevel: 2, changeRaw: CheckinChange.malattia.rawValue)
        let workout = makeWorkout(goal: .mobilita, district: .anche, sets: 3)
        let exercises = [makeExercise("anca", district: .anche, category: .mobilita)]

        let session = checkin.session(for: workout, exercises: exercises)

        #expect(checkin.needsRest)
        #expect(session.isRecovery)
        #expect(session.workout.goal == .recuperoInfortuni)
    }

    @Test func fineDayKeepsTheWorkout() {
        let checkin = DailyCheckin(feeling: 5, painLevel: 0)
        let workout = makeWorkout(goal: .mobilita, district: .anche, sets: 3)

        let session = checkin.session(for: workout, exercises: [])

        #expect(checkin.setReduction == 0)
        #expect(session.title == "La scheda intera")
        #expect(session.workout.blocks.first?.sets == 3)
    }

    @Test func yesterdayIsNotToday() {
        var checkin = DailyCheckin(feeling: 4)
        checkin.day = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        defer { DailyCheckin.clear() }
        checkin.save()

        #expect(DailyCheckin.load() == nil)
    }

    @Test func smallMuscleShowsInTheSummary() {
        let checkin = DailyCheckin(
            feeling: 2,
            painLevel: 5,
            districtRaw: "ginocchia",
            spotRaws: ["vasto-mediale"]
        )

        #expect(checkin.spots == [.vastoMediale])
        #expect(checkin.summary.contains("vasto mediale"))
    }
}

// MARK: - Piccoli muscoli

struct MuscleSpotTests {
    @Test func everySmallMuscleStaysInADistrict() {
        for spot in MuscleSpot.allCases {
            #expect(spot.district != .fullBody)
            #expect(MuscleSpot.spots(for: spot.district).contains(spot))
        }
    }

    @Test func everySmallMuscleHasAPositionOnTheFigure() {
        for spot in MuscleSpot.allCases {
            let parts = BodyMap.spotParts(for: spot, back: false)
                + BodyMap.spotParts(for: spot, back: true)

            #expect(!parts.isEmpty)
        }
    }

    @Test func hiddenMusclesAreMarked() {
        #expect(MuscleSpot.allCases.contains { $0.isDeep })
        #expect(MuscleSpot.ischiocrurali.isDeep)
        #expect(MuscleSpot.ischiocrurali.label.contains("nascosto"))
        #expect(MuscleSpot.spots(for: .ginocchia).count >= 3)
        #expect(MuscleSpot.spots(for: .fullBody).isEmpty)
    }

    @Test func clinicalPlanNamesTheSmallMuscle() {
        let plan = ClinicalPlan(
            districtRaw: "ginocchia",
            painLevel: 4,
            spotRaws: ["vasto-mediale"]
        )

        #expect(plan.spots == [.vastoMediale])
        #expect(plan.isActive)
        #expect(plan.summary.contains("Ginocchia"))
        #expect(plan.summary.contains("vasto mediale"))
    }

    @Test func oldPlansStillDecodeWithoutTheSmallMuscles() throws {
        let json = """
        {"districtRaw":"ginocchia","painLevel":6,"doRaws":[],"avoidRaws":[],"note":"","createdAt":0}
        """

        let plan = try JSONDecoder().decode(ClinicalPlan.self, from: Data(json.utf8))

        #expect(plan.district == .ginocchia)
        #expect(plan.painLevel == 6)
        #expect(plan.spots.isEmpty)
    }
}

// MARK: - Calcolatore dischi

struct PlateCalculatorTests {
    @Test func hundredKilosAreAHundred() {
        let result = PlateCalculator.loads(for: 100, bar: .olimpico)

        #expect(result.plates == [25, 15])
        #expect(result.leftover == 0)
        #expect(PlateCalculator.total(result.plates, bar: .olimpico) == 100)
    }

    @Test func smallPlatesFillTheRest() {
        let result = PlateCalculator.loads(for: 22.5, bar: .olimpico)

        #expect(result.plates == [1.25])
        #expect(result.leftover == 0)
    }

    @Test func halfKilosCount() {
        let result = PlateCalculator.loads(for: 21, bar: .olimpico)

        #expect(result.plates == [0.5])
    }

    @Test func unreachableWeightSaysHowMuchIsLeft() {
        let result = PlateCalculator.loads(for: 20.5, bar: .olimpico)

        #expect(result.plates.isEmpty)
        #expect(result.leftover == 0.5)
    }

    @Test func lighterThanTheBarHasNoPlates() {
        let result = PlateCalculator.loads(for: 17, bar: .olimpico)

        #expect(result.plates.isEmpty)
        #expect(result.leftover == 3)
    }

    @Test func onlyThePlatesYouHave() {
        let result = PlateCalculator.loads(for: 100, bar: .olimpico, available: [20, 10])

        #expect(result.plates == [20, 20])
        #expect(result.leftover == 0)
    }

    @Test func oneMaxUsesEpley() {
        #expect(PlateCalculator.oneMax(weight: 100, reps: 5) == 116.5)
        #expect(PlateCalculator.oneMax(weight: 100, reps: 5, rir: 2) == 123.5)
        #expect(PlateCalculator.oneMax(weight: 0, reps: 5) == 0)
    }

    @Test func percentagesFollowTheMax() {
        #expect(PlateCalculator.steps.count == 9)
        #expect(PlateCalculator.steps.first?.percent == 100)
        #expect(PlateCalculator.steps.first?.reps == 1)
    }

    @Test func barNamesAndWeights() {
        #expect(BarType.olimpico.kg == 20)
        #expect(BarType.tecnico.kg == 15)
        #expect(BarType.ez.kg == 10)
        #expect(BarType.nessuno.kg == 0)
    }
}

// MARK: - Traguardi

struct AchievementTests {
    @Test func firstSessionUnlocksTheFirstOne() {
        let items = Achievements.all(sessions: [makeSession(pain: .ginocchia, level: 0)])

        #expect(items.first?.isUnlocked == true)
        #expect(items.filter(\.isUnlocked).count == 1)
    }

    @Test func emptyHistoryStaysLocked() {
        let items = Achievements.all(sessions: [])

        #expect(items.allSatisfy { !$0.isUnlocked })
        #expect(items.first?.progress.contains("di") == true)
    }
}

// MARK: - Link di YouTube

struct YouTubeLinkTests {
    @Test func recognisesTheWaysOfWritingALink() {
        #expect(YouTubeLink.videoID(from: "dQw4w9WgXcQ") == "dQw4w9WgXcQ")
        #expect(YouTubeLink.videoID(from: "https://youtu.be/dQw4w9WgXcQ") == "dQw4w9WgXcQ")
        #expect(
            YouTubeLink.videoID(from: "https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=10")
                == "dQw4w9WgXcQ"
        )
        #expect(YouTubeLink.videoID(from: "https://www.youtube.com/shorts/dQw4w9WgXcQ") == "dQw4w9WgXcQ")
    }

    @Test func onlyElevenCleanCharactersMakeTheLink() {
        #expect(YouTubeLink.videoID(from: "https://www.youtube.com/watch?v=dQw4w9WgXcQx") == nil)
        #expect(YouTubeLink.videoID(from: "javascript:alert(1)") == nil)
        #expect(YouTubeLink.embedURL(for: "dQw4w9WgXcQ&autoplay=1") == nil)
        #expect(YouTubeLink.watchURL(for: "bravo") == nil)
        #expect(YouTubeLink.thumbnailURL(for: "dQw4w9WgXcQ") != nil)
    }
}

// MARK: - Ritorno al carico

struct ReturnToLoadTests {
    @Test func thePainChoosesTheStage() {
        #expect(ReturnToLoadPlanner.stage(for: 8) == .mobilita)
        #expect(ReturnToLoadPlanner.stage(for: 6) == .leggero)
        #expect(ReturnToLoadPlanner.stage(for: 3) == .pieno)
        #expect(ReturnToLoadPlanner.stage(for: 0) == .pieno)
    }

    @Test func thePlanSurvivesThePhone() {
        ReturnToLoad.clear()
        defer { ReturnToLoad.clear() }

        #expect(ReturnToLoad.load() == nil)

        let plan = ReturnToLoad(
            stageRaw: ReturnStage.leggero.rawValue,
            districtRaw: "ginocchia",
            startedAt: Date()
        )
        plan.save()

        #expect(ReturnToLoad.load()?.stage == .leggero)
        #expect(ReturnToLoad.load()?.district == .ginocchia)
        #expect(ReturnToLoad.load()?.summary.contains("Ginocchia") == true)
        #expect(ReturnToLoad.load()?.weeks == 0)

        ReturnToLoad.clear()
        #expect(ReturnToLoad.load() == nil)
    }

    @Test func adviceFollowsTheStage() {
        let high = ReturnToLoadPlanner.advice(.mobilita, district: .ginocchia)
        let low = ReturnToLoadPlanner.advice(.pieno, district: nil)

        #expect(high.contains("mobilità dolce"))
        #expect(high.contains("ginocchia"))
        #expect(low.contains("scheda come prima"))
    }
}

// MARK: - Ri-test del movimento

struct MovementScreenHistoryTests {
    @Test func aNewScreenKeepsTheOldOneForComparison() {
        MovementScreenHistory.clear()
        defer { MovementScreenHistory.clear() }

        MovementScreenHistory.record(
            [1, 1, 1, 1, 1],
            date: Date().addingTimeInterval(-30 * 24 * 3600)
        )
        MovementScreenHistory.record([5, 5, 5, 5, 5], date: Date())

        #expect(MovementScreenHistory.load().count == 2)

        let previous = MovementScreenHistory.previous()
        #expect(previous?.score == 20)
        #expect(
            MovementScreenHistory.changeText(from: previous!, to: [5, 5, 5, 5, 5])
                == "80 punti in più rispetto a quattro settimane fa"
        )
    }

    @Test func theSameDayReplacesTheScreen() {
        MovementScreenHistory.clear()
        defer { MovementScreenHistory.clear() }

        MovementScreenHistory.record([3, 3, 3, 3, 3], date: Date())
        MovementScreenHistory.record([4, 4, 4, 4, 4], date: Date())

        #expect(MovementScreenHistory.load().count == 1)
        #expect(MovementScreenHistory.load().last?.scores == [4, 4, 4, 4, 4])
    }

    @Test func onlyCompleteScreensAreKept() {
        MovementScreenHistory.clear()
        defer { MovementScreenHistory.clear() }

        MovementScreenHistory.record([3, 0, 0, 0, 0], date: Date())

        #expect(MovementScreenHistory.load().isEmpty)
        #expect(MovementScreenHistory.previous() == nil)
    }
}

// MARK: - Cache dei modelli

struct ModelCacheTests {
    @Test func blocksRoundTripThroughTheCache() {
        let workout = Workout(
            title: "Prova",
            subtitle: "",
            focus: "",
            goal: .mobilita,
            isPreset: false,
            blocks: [makeBlock("Anca", district: .anche)]
        )

        #expect(workout.blocks.count == 1)

        var updated = workout.blocks
        updated[0].sets = 4
        workout.blocks = updated

        #expect(workout.blocks.first?.sets == 4)
    }

    @Test func sessionEntriesRoundTripThroughTheCache() {
        let session = makeSession(pain: .ginocchia, level: 3)

        #expect(session.painEntries.first?.level == 3)

        session.painEntries = [PainEntry(district: .spalle, level: 5)]
        #expect(session.painEntries.first?.district == .spalle)

        session.entries = [
            ExerciseLog(exerciseID: "anca", name: "Anca", symbol: "figure", sets: 2, reps: 0, seconds: 60)
        ]
        #expect(session.entries.count == 1)
    }
}

// MARK: - Ripresa
struct CheckpointTests {
    @Test func checkpointSurvivesJSON() throws {
        let checkpoint = SessionCheckpoint(
            workoutID: UUID(),
            title: "Prova",
            goalRaw: TrainingGoal.mobilita.rawValue,
            circuitRounds: 0,
            circuitRest: 0,
            isDeload: false,
            blocks: [makeBlock("Anca", district: .anche)],
            stepIndex: 3,
            elapsedSeconds: 240,
            stats: SessionStats(workSeconds: 120, completedSets: 2, completedReps: 0, skippedSteps: 0),
            savedAt: Date()
        )

        let data = try JSONEncoder().encode(checkpoint)
        let restored = try JSONDecoder().decode(SessionCheckpoint.self, from: data)

        #expect(restored.title == "Prova")
        #expect(restored.stepIndex == 3)
        #expect(restored.blocks.count == 1)
        #expect(restored.goal == .mobilita)
    }
}
