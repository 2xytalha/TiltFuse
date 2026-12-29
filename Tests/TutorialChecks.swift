enum TutorialChecks {
    static func run() {
        for lesson in Lesson.allCases {
            precondition(!lesson.accepts(lesson.start))
            precondition(lesson.accepts(lesson.target))
            for language in GameLanguage.allCases {
                let instruction = language(lesson.message(solved: false, tilt: true))
                precondition(instruction != language(lesson.message(solved: true, tilt: true)))
            }
        }
        for (lesson, count) in [(Lesson.three, 3), (.four, 4), (.five, 5)] {
            let columns = (lesson.neighbors + [Int(lesson.target.x)]).sorted()
            precondition(columns.count == count && columns.last! - columns.first! == count - 1)
            precondition(Set(columns).count == count)
            precondition(!lesson.accepts(.init(x: 0, y: 5)))
            precondition(!lesson.accepts(.init(x: 3, y: 3)))
        }
        precondition(Lesson.steer.message(solved: false, tilt: false) == .dragOnly)
        precondition(!Lesson.steer.accepts(.init(x: 5, y: 1)))
        precondition(!Lesson.ceiling.accepts(.init(x: 3, y: 1)))
        precondition(Lesson.allCases.filter(\.isInteractive).count == 5)
        precondition(Lesson.allCases.filter { !$0.isInteractive } == [.stars, .missions, .collection])
        precondition(Lesson.steps(startingRound: true) == [.steer, .three, .four, .five, .ceiling])
        precondition(Lesson.steps(startingRound: false) == Lesson.allCases)
        print("PASS tutorial targets, match layouts, tilt fallback and progression guides")
    }
}
