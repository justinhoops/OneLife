import Foundation

enum DomainActionRegistry {
    static let all: [DomainAction] = [
        action(.negotiateDebt, .cash, "Negotiate debt relief", "Review a five-year repayment plan before committing.",
            text: "A changed financial future is possible, with a real cost.",
            requirements: Requirement(minimumAge: 18, values: [.debtWorkoutEligible]),
            tags: ["5-year plan", "Review first"], category: .money, domainEffects: DomainActionEffects(finance: .openWorkout)),
        // High school — one defining commitment per year
        action(
            .focusGrades, .school, "Chase grades", "Make schoolwork the center of this year.",
            school: 4...6, health: -2 ... -1,
            influence: InfluenceVector(work: 2, stability: 1),
            text: "You decide the transcript will not happen by accident.",
            requirements: Requirement(requiresSchool: true, allowedStages: [.adolescence], values: [.schoolCommitmentOpen]),
            tags: ["Grades+", "Future+", "Health−"],
            beat: "The calendar fills. Your margin gets thinner.",
            npcRole: .teacher,
            category: .education,
            domainEffects: DomainActionEffects(education: .focusGrades)
        ),
        action(
            .findYourPeople, .school, "Find your people", "Risk being known instead of staying invisible.",
            love: 3...5, play: 2...4,
            influence: InfluenceVector(family: 2, risk: 1),
            text: "You stop waiting for the right people to discover you.",
            requirements: Requirement(requiresSchool: true, allowedStages: [.adolescence], values: [.schoolCommitmentOpen]),
            tags: ["Belonging+", "Social"],
            beat: "A seat opens. You take it.",
            npcRole: .friend,
            category: .education,
            domainEffects: DomainActionEffects(education: .findYourPeople)
        ),
        action(
            .commitActivity, .school, "Commit to an activity", "Let one thing after school become yours.",
            school: 1...2, love: 2...3, play: 2...4,
            influence: InfluenceVector(work: 1, family: 1),
            text: "The activity gives the week a place where your name means something.",
            requirements: Requirement(requiresSchool: true, allowedStages: [.adolescence], values: [.schoolCommitmentOpen, .schoolActivityOpen]),
            tags: ["Belonging+", "Future+"],
            beat: "Practice runs late. You stay anyway.",
            npcRole: .friend,
            category: .education,
            domainEffects: DomainActionEffects(education: .commitActivity)
        ),
        action(
            .helpAtHome, .school, "Help at home", "Carry what your household cannot ignore.",
            cash: EconomyPolicy.actionQuote(.helpAtHome), play: -3 ... -1, health: -2 ... -1,
            influence: InfluenceVector(family: 3, stability: 1),
            text: "You take on work nobody at school will put on your transcript.",
            requirements: Requirement(requiresSchool: true, allowedStages: [.adolescence], values: [.schoolCommitmentOpen]),
            tags: ["Cash+", "Family", "Grades−"],
            beat: "The house needs hours. You give it yours.",
            category: .education,
            domainEffects: DomainActionEffects(education: .helpAtHome)
        ),
        action(
            .chooseSchoolSport, .school, "Choose a sport", "Commit to one high-school team and see where the work leads.",
            influence: InfluenceVector(work: 1, risk: 1),
            text: "You put your name on a team and give the season a chance to shape you.",
            requirements: Requirement(
                requiresSchool: true,
                allowedStages: [.adolescence],
                values: [.schoolCommitmentOpen, .athleteParticipation(false)]
            ),
            tags: ["Sports", "Commitment"],
            beat: "Tryouts begin before anyone knows how far you can go.",
            category: .education,
            domainEffects: DomainActionEffects(athlete: .openSportPicker)
        ),
        action(
            .extraPractice, .school, "Extra practice", "Stay late for more reps; the body keeps the count.",
            health: -2 ... -1,
            influence: InfluenceVector(work: 2, risk: 1),
            text: "You took one more round of reps after the others left.",
            requirements: Requirement(requiresSchool: true, allowedStages: [.adolescence], values: [.athleteParticipation(true)]),
            tags: ["Skill+", "Injury risk"],
            beat: "The gym empties. You ask for one more set.",
            category: .education,
            domainEffects: DomainActionEffects(athlete: .extraPractice)
        ),
        action(
            .filmStudy, .school, "Study the film", "Learn to read the game without taking another hit.",
            school: 2...4,
            influence: InfluenceVector(work: 2, stability: 1),
            text: "You watched the play again until the next decision felt visible.",
            requirements: Requirement(requiresSchool: true, allowedStages: [.adolescence], values: [.athleteParticipation(true)]),
            tags: ["Skill+", "Coach trust"],
            beat: "The same clip looks different after the tenth replay.",
            category: .education,
            domainEffects: DomainActionEffects(athlete: .filmStudy)
        ),
        action(
            .strengthWork, .school, "Strength work", "Build capacity while accepting more strain risk.",
            health: -3 ... -1,
            influence: InfluenceVector(work: 2, risk: 2),
            text: "The extra work may help you hold your place. It also takes recovery time.",
            requirements: Requirement(requiresSchool: true, allowedStages: [.adolescence], values: [.athleteParticipation(true)]),
            tags: ["Skill+", "Injury risk"],
            beat: "Progress is quiet until the next hard season asks for it.",
            category: .education,
            domainEffects: DomainActionEffects(athlete: .strengthWork)
        ),
        action(
            .playForCoach, .school, "Play for the coach", "Take the role the team needs and build the staff's trust.",
            love: 1...2,
            influence: InfluenceVector(family: 1, stability: 1),
            text: "You make the difficult unglamorous play that the staff asked for.",
            requirements: Requirement(requiresSchool: true, allowedStages: [.adolescence], values: [.athleteParticipation(true)]),
            tags: ["Coach trust+", "Team role"],
            beat: "The box score missed it. The coach did not.",
            category: .education,
            domainEffects: DomainActionEffects(athlete: .playForCoach)
        ),
        action(
            .protectAthleteBody, .school, "Protect your body", "Recover now and lower the chance of a season setback.",
            health: 3...5,
            influence: InfluenceVector(stability: 2),
            text: "You gave your body the recovery it was asking for.",
            requirements: Requirement(requiresSchool: true, allowedStages: [.adolescence], values: [.athleteParticipation(true)]),
            tags: ["Health+", "Injury risk−"],
            beat: "Rest is part of the season, even when it feels like lost ground.",
            category: .education,
            domainEffects: DomainActionEffects(athlete: .protectBody)
        ),
        action(
            .balanceSportsAndSchool, .school, "Make room for school and friends", "Step back from extra sports work for a better balance.",
            school: 3...5, love: 2...4,
            influence: InfluenceVector(family: 2, stability: 1),
            text: "You did not let the season take every hour you had.",
            requirements: Requirement(requiresSchool: true, allowedStages: [.adolescence], values: [.athleteParticipation(true)]),
            tags: ["School+", "Connection+", "Form−"],
            beat: "The season stays important. It stops being the only thing.",
            category: .education,
            domainEffects: DomainActionEffects(athlete: .balanceSportsAndSchool)
        ),
        // School — static core
        action(
            .study, .school, "Study", "Build useful knowledge.",
            school: 5...8, health: -2 ... -1,
            influence: InfluenceVector(work: 2),
            text: "You made the hours count.",
            requirements: Requirement(requiresSchool: true, allowedStages: [.launch, .build, .pressure]),
            tags: ["Smart+", "Health−"],
            beat: "Pages stack. Something sticks.",
            npcRole: .teacher,
            npcBranches: [
                npcBranch("study-encouraging", .teacher, [.encouraging], school: 2, rapport: 1, headline: "Your Teacher Noticed The Work", narrative: "Their encouragement made the extra effort feel worth sustaining.", hint: "They reward visible effort."),
                npcBranch("study-critical", .teacher, [.critical], school: 1, rapport: -1, headline: "The Work Faced A Harder Eye", narrative: "They saw the effort, but held you to a sharper standard.", hint: "They expect precision.")
            ]
        ),
        action(
            .attendClass, .school, "Attend class", "Keep your footing at school.",
            school: 3...5, play: -1 ... 0, rep: 0...1,
            influence: InfluenceVector(work: 1, stability: 1),
            text: "You showed up and stayed engaged.",
            requirements: Requirement(requiresSchool: true, allowedStages: [.launch, .build, .pressure]),
            tags: ["Smart+", "Steady"],
            beat: "You were in the room when it mattered.",
            npcRole: .teacher,
            npcBranches: [
                npcBranch("class-fair", .teacher, [.fair], school: 1, rep: 1, rapport: 1, headline: "Your Teacher Saw You Show Up", narrative: "Consistency earned a little more trust in the room.", hint: "They value consistency."),
                npcBranch("class-critical", .teacher, [.critical], school: 1, rapport: -1, headline: "Attendance Was Only The Start", narrative: "Showing up counted, but they still expect you to do more with the hour.", hint: "They expect more than presence.")
            ]
        ),
        action(
            .joinClub, .school, "Join a club", "Meet people around an interest.",
            school: 1...3, love: 2...4, play: 2...4, rep: 1...2,
            text: "A shared interest made the week feel bigger.",
            requirements: Requirement(requiresSchool: true, allowedStages: [.launch, .build]),
            tags: ["Social", "Rep+"],
            beat: "Names stick. The hall feels less empty.",
            npcRole: .friend,
            npcBranches: [
                npcBranch("club-sociable", .friend, [.sociable], love: 2, play: 1, rapport: 1, headline: "Someone Made Room For You", narrative: "Their easy welcome turned an interest into a real opening.", hint: "They make connection easier."),
                npcBranch("club-dependable", .friend, [.dependable], rep: 1, rapport: 1, headline: "A Steady Connection Took Root", narrative: "They followed up after the meeting instead of letting the moment disappear.", hint: "They value follow-through.")
            ]
        ),
        // Skills track — after school (same tab; chapter swap)
        action(
            .networkContacts, .school, "Network", "Keep useful people in orbit.",
            school: 1...2, cash: EconomyPolicy.actionQuote(.networkContacts), love: 1...3, rep: 2...4,
            influence: InfluenceVector(work: 2, risk: 1),
            text: "You put your name in rooms that remember names.",
            requirements: Requirement(requiresLeftSchool: true, allowedStages: [.build, .pressure, .legacy]),
            tags: ["Rep+", "Career"],
            beat: "A coffee. A follow-up. A door that is not closed."
        ),
        action(
            .sideHustle, .school, "Side hustle", "Take paid work outside your main occupation; taxes are withheld.",
            cash: EconomyPolicy.actionQuote(.sideHustle), play: -2 ... -1, health: -3 ... -1, rep: 0...1,
            influence: InfluenceVector(work: 2, risk: 2),
            text: "You complete a paid commitment on your own time.",
            requirements: Requirement(minimumAge: 18, allowedStages: [.launch, .build, .pressure]),
            tags: ["Cash+", "Health−"],
            beat: "Invoice sent. Sleep postponed.",
            domainEffects: DomainActionEffects(finance: .creditSideHustle)
        ),
        action(
            .applyToCollege, .school, "Apply to college", "Turn your diploma into another opening.",
            cash: EconomyPolicy.actionQuote(.applyToCollege), health: -1 ... 0, rep: 0...1,
            influence: InfluenceVector(work: 1, risk: 1),
            text: "You send the record you have instead of waiting to become certain.",
            requirements: Requirement(
                minimumAge: 18,
                requiresLeftSchool: true,
                allowedStages: [.launch],
                values: [.collegeApplicationEligible]
            ),
            tags: ["College", "Choice"],
            beat: "Forms sent. The answer is no longer imaginary.",
            personalityImpulse: PersonalityImpulse(drive: 1, riskTolerance: 1, adaptability: 2),
            domainEffects: DomainActionEffects(education: .openCollegeOffers)
        ),
        action(
            .returnToEducation, .school, "Return to education", "Recover a credential or resume work already started.",
            cash: EconomyPolicy.actionQuote(.returnToEducation), health: -1 ... 0, rep: 0...1,
            influence: InfluenceVector(work: 1, stability: 2),
            text: "You reopen the part of your record that never felt finished.",
            requirements: Requirement(
                minimumAge: 18,
                requiresLeftSchool: true,
                allowedStages: [.launch, .build, .pressure],
                values: [.educationRecoveryEligible]
            ),
            tags: ["Second chance", "Choice"],
            beat: "The old record opens. This time the terms are clearer.",
            personalityImpulse: PersonalityImpulse(drive: 1, riskTolerance: -1, adaptability: 2),
            domainEffects: DomainActionEffects(education: .openRecoveryOffers)
        ),
        action(
            .skillCourse, .school, "Skill course", "Learn something the market pays for.",
            school: 4...7, cash: EconomyPolicy.actionQuote(.skillCourse), play: -1 ... 0, rep: 1...2,
            influence: InfluenceVector(work: 2, stability: 1),
            text: "You put new tools in your hands on purpose.",
            requirements: Requirement(minimumCash: 2500, requiresLeftSchool: true, allowedStages: [.build, .pressure, .legacy]),
            tags: ["Smart+", "Cash−"],
            beat: "A certificate is paper. The practice is not."
        ),
        // Cash — static core
        action(
            .workShift, .cash, "Work extra hours", "Commit extra hours for income based on annual pay and available time.",
            cash: EconomyPolicy.actionQuote(.workShift), health: -2 ... -1, rep: 0...1,
            influence: InfluenceVector(work: 3),
            text: "You sustained extra hours across the working year.",
            tags: ["Cash+", "Health−"],
            beat: "The extra hours add up across the year.",
            npcRole: .boss,
            npcBranches: [
                npcBranch("shift-fair", .boss, [.fair], cash: 200, rep: 1, rapport: 1, headline: "Your Boss Counted The Effort", narrative: "They noticed the shift was handled cleanly and gave you a little credit.", hint: "They reward reliable work."),
                npcBranch("shift-ambitious", .boss, [.ambitious], cash: 100, rapport: -1, headline: "The Shift Raised The Bar", narrative: "They saw what you could do and immediately expected more of it.", hint: "They reward results, then raise expectations.")
            ],
            domainEffects: DomainActionEffects(finance: .creditExtraWork)
        ),
        action(
            .budget, .cash, "Reduce spending", "Limit this year’s discretionary spending to $600.",
            influence: InfluenceVector(work: 1, stability: 2),
            text: "You made a plan and kept it.",
            tags: ["Lower spending", "Steady"],
            beat: "You say no to the easy spend.",
            category: .money,
            domainEffects: DomainActionEffects(finance: .budget)
        ),
        action(
            .applyForBetterWork, .cash, "Apply for better work", "Take a shot at more stability.",
            school: 1...2, cash: EconomyPolicy.actionQuote(.applyForBetterWork), rep: 1...2,
            influence: InfluenceVector(work: 3, risk: 1),
            text: "You sent out applications that could change your footing.",
            requirements: Requirement(minimumAge: 18, minimumStat: 55, statDomain: .school, requiresCredential: true, allowedStages: [.launch, .build, .pressure]),
            tags: ["Career", "Risk"],
            beat: "You put your name where better money lives.",
            npcRole: .boss,
            npcBranches: [
                npcBranch("apply-encouraging", .boss, [.encouraging], rep: 2, rapport: 1, headline: "Your Boss Backed The Move", narrative: "Their recommendation made your application carry more weight.", hint: "They will advocate for earned growth."),
                npcBranch("apply-critical", .boss, [.critical], rep: -1, rapport: -1, headline: "Your Boss Questioned The Leap", narrative: "They were not convinced you had proved enough yet.", hint: "They want a stronger record first.")
            ]
        ),
        // Love — static core
        action(
            .reachOut, .love, "Reach out", "Make time for your people.",
            love: 4...7, play: 1...2,
            influence: InfluenceVector(family: 2, stability: 1),
            partnerEffect: PartnerEffect(bond: 1, resentment: -1),
            text: "You made someone feel remembered.",
            tags: ["Happy+", "Bond"],
            beat: "A text lands. Someone answers.",
            personalityBranches: [
                branch("reach-reassurance", [.demanding, .cautious], bond: 2, resentment: -2, headline: "Reassurance Landed This Time", narrative: "Your concrete check-in gave them something dependable to hold onto.", hint: "Reassurance matters more to them."),
                branch("reach-space", [.independent, .supportive], bond: 1, resentment: -1, headline: "Space Did Not Mean Distance", narrative: "They read the message as care, not an attempt to manage them.", hint: "They value care without pressure."),
                branch("reach-steady", [.supportive, .loyal], bond: 1, resentment: -1, headline: "They Felt Remembered Again", narrative: "Your consistency mattered more than a grand gesture.", hint: "Steady contact builds trust."),
                learnedBranch("reach-secure", .secure, bond: 1, resentment: 0, headline: "Trust Made Contact Easier", narrative: "The security you built made the ordinary message land warmly.", hint: "Their trust amplifies care."),
                learnedBranch("reach-guarded", .guarded, bond: 0, resentment: -1, headline: "They Stayed Carefully Guarded", narrative: "They accepted the outreach, but are still waiting for a pattern.", hint: "Trust needs repeated proof.")
            ]
        ),
        action(
            .goOnDate, .love, "Go on a date", "See where a connection goes.",
            cash: EconomyPolicy.actionQuote(.goOnDate), love: 4...7, play: 2...4, looks: 0...1,
            influence: InfluenceVector(family: 3),
            partnerEffect: PartnerEffect(bond: 3, resentment: -1),
            text: "You gave the connection some room to grow.",
            tags: ["Happy+", "Cash−"],
            beat: "The table for two is not empty.",
            personalityBranches: [
                branch("date-novelty", [.adventurous, .loyal], bond: 2, resentment: -1, headline: "Shared Novelty Pulled You Closer", narrative: "A little spontaneity reminded them why the relationship still has momentum.", hint: "Shared novelty brings them closer."),
                branch("date-steady", [.cautious, .supportive], bond: 1, resentment: -1, headline: "A Quiet Date Felt Safe", narrative: "The care you put into the plan mattered more than spectacle.", hint: "Reliability makes dates land."),
                branch("date-reassurance", [.demanding, .cautious], bond: 1, resentment: -1, headline: "You Made Time Feel Real", narrative: "Showing up deliberately answered a question they had not stopped asking.", hint: "Visible effort reassures them."),
                learnedBranch("date-secure", .secure, bond: 1, resentment: 0, headline: "Trust Made The Date Easy", narrative: "They could relax into the time together because the relationship feels secure.", hint: "Their trust softens the moment."),
                learnedBranch("date-guarded", .guarded, bond: 0, resentment: 0, headline: "They Kept Some Distance", narrative: "The date was good, but they are not ready to treat one night as proof.", hint: "Trust needs repeated proof.")
            ]
        ),
        action(
            .repairConflict, .love, "Repair conflict", "Have the hard conversation.",
            love: 5...8, health: -1 ... 0,
            influence: InfluenceVector(family: 3, stability: 2),
            partnerEffect: PartnerEffect(bond: 4, resentment: -5),
            text: "You did not let the distance harden.",
            requirements: Requirement(requiresPartner: true),
            tags: ["Bond+", "Hard talk"],
            beat: "You stay in the room until it softens.",
            personalityBranches: [
                branch("repair-steady", [.supportive, .loyal], bond: 2, resentment: -2, headline: "The Hard Talk Held", narrative: "Their loyalty gave the conversation enough room to become repair.", hint: "They respond to honest repair."),
                branch("repair-proof", [.demanding, .cautious], bond: -1, resentment: 1, headline: "They Needed More Than Words", narrative: "The apology helped, but they need a concrete change before the tension lifts.", hint: "Promises need a visible plan."),
                branch("repair-practical", [.cautious, .supportive], bond: 1, resentment: -2, headline: "A Practical Repair Landed", narrative: "A clear plan made the conversation feel safer than a vague promise.", hint: "Specific plans build safety."),
                learnedBranch("repair-secure", .secure, bond: 1, resentment: -1, headline: "Trust Left Room For Repair", narrative: "The security between you kept the conflict from becoming a verdict.", hint: "Their trust helps repair land."),
                learnedBranch("repair-guarded", .guarded, bond: -2, resentment: 2, headline: "They Stayed Guarded Through It", narrative: "They heard you, but old distance made a quick repair feel unearned.", hint: "Trust needs repeated proof.")
            ]
        ),
        // Play — static core
        action(
            .seeFriends, .play, "See friends", "Make time for real company.",
            love: 2...4, play: 5...8, rep: 0...1,
            text: "You left with more energy than you brought.",
            tags: ["Fun+", "Happy+"],
            beat: "Laughter is not on the schedule — and that is the point.",
            npcRole: .friend,
            npcBranches: [
                npcBranch("friends-sociable", .friend, [.sociable], love: 2, play: 1, rapport: 1, headline: "Your Friend Pulled You Back In", narrative: "Their ease made the time together feel effortless.", hint: "They make social time restorative."),
                npcBranch("friends-dependable", .friend, [.dependable], love: 1, rapport: 2, headline: "A Reliable Friend Showed Up", narrative: "They made time because they said they would.", hint: "They value keeping plans.")
            ]
        ),
        action(
            .pursueHobby, .play, "Pursue a hobby", "Do something that is yours.",
            play: 5...8, health: 1...2, looks: 0...1,
            influence: InfluenceVector(stability: 1),
            text: "You made space for yourself.",
            tags: ["Fun+", "You"],
            beat: "An hour that belongs only to you."
        ),
        action(
            .quietNight, .play, "Quiet night", "Keep the evening small on purpose.",
            love: 0...2, play: 3...5, health: 1...3,
            influence: InfluenceVector(stability: 2),
            text: "You choose a soft night and mean it.",
            requirements: Requirement(allowedStages: [.pressure, .legacy]),
            tags: ["Steady", "Health+"],
            beat: "Lights low. Phone face-down."
        ),
        action(
            .familyDinner, .play, "Family dinner", "Put people around a table.",
            cash: EconomyPolicy.actionQuote(.familyDinner), love: 3...6, play: 2...4,
            influence: InfluenceVector(family: 3, stability: 1),
            partnerEffect: PartnerEffect(bond: 2, resentment: -2),
            text: "Food, noise, and the ordinary work of belonging.",
            requirements: Requirement(allowedStages: [.build, .pressure, .legacy]),
            tags: ["Happy+", "Bond"],
            beat: "Plates empty. Someone laughs too hard."
        ),
        action(
            .party, .play, "Party", "Take a loud night out.",
            cash: EconomyPolicy.actionQuote(.party), love: 1...4, play: 6...10, health: -5 ... -2, rep: 1...3,
            influence: InfluenceVector(risk: 3),
            partnerEffect: PartnerEffect(),
            text: "It was fun, and it cost you some recovery.",
            requirements: Requirement(allowedStages: [.launch, .build, .pressure]),
            tags: ["Fun++", "Health−", "Rep+"],
            beat: "The night is loud. Morning will be honest.",
            personalityBranches: [
                branch("party-novelty", [.adventurous, .loyal], bond: 2, resentment: -1, headline: "The Night Gave You Both Air", narrative: "They enjoyed the risk because it still felt shared.", hint: "They enjoy a little shared risk."),
                branch("party-caution", [.cautious, .supportive], bond: -2, resentment: 3, headline: "The Noise Cost More At Home", narrative: "They did not begrudge your fun, but the risk felt careless to them.", hint: "Risk can land badly with them."),
                branch("party-demand", [.demanding, .cautious], bond: -1, resentment: 2, headline: "They Felt Left Out Again", narrative: "The loud night looked like another choice made without them.", hint: "They need visible consideration."),
                learnedBranch("party-guarded", .guarded, bond: -1, resentment: 1, headline: "Distance Followed You Home", narrative: "They read the night through the distance that is already there.", hint: "Existing distance sharpens risk.")
            ],
            npcRole: .friend,
            npcBranches: [
                npcBranch("party-sociable", .friend, [.sociable], play: 2, rep: 1, rapport: 1, headline: "Your Friend Kept The Night Moving", narrative: "Their energy made the night feel shared instead of performative.", hint: "They thrive in a crowd."),
                npcBranch("party-dependable", .friend, [.dependable], health: 1, rapport: 1, headline: "Your Friend Got You Home", narrative: "They knew when the night had gone far enough and made sure you were safe.", hint: "They look out for people.")
            ]
        ),
        // Health — static core
        action(
            .exercise, .health, "Exercise", "Train your body.",
            play: 1...2, health: 5...8, looks: 1...3,
            influence: InfluenceVector(stability: 2),
            text: "You kept a promise to your body.",
            tags: ["Health+", "Looks+"],
            beat: "Breath hard. Legs honest."
        ),
        action(
            .rest, .health, "Rest", "Give yourself a quieter day.",
            play: 1...3, health: 4...7,
            influence: InfluenceVector(stability: 2),
            text: "You let your system settle.",
            tags: ["Health+", "Steady"],
            beat: "You stop performing recovery and actually recover."
        ),
        action(
            .seekCare, .health, "Seek care", "Get professional support.",
            influence: InfluenceVector(stability: 2),
            text: "You asked for help and followed through.",
            tags: ["Health++", "Cash−"],
            beat: "You pay the bill because the alternative costs more.",
            category: .health,
            domainEffects: DomainActionEffects(health: .seekCare)
        ),
        // Phase 1 — career paths and ordinary progression
        action(.chooseOffice, .cash, "Choose office work", "Build leverage inside organizations.", influence: InfluenceVector(work: 2), text: "You chose structured work and its quiet pressures.", requirements: Requirement(values: [.careerTrack(.undecided)]), tags: ["Career path"], category: .career, domainEffects: DomainActionEffects(career: .chooseOffice)),
        action(.chooseTrades, .cash, "Choose a trade", "Build security through practical skill.", influence: InfluenceVector(work: 2, stability: 1), text: "You chose work with visible results and physical cost.", requirements: Requirement(values: [.careerTrack(.undecided)]), tags: ["Career path"], category: .career, domainEffects: DomainActionEffects(career: .chooseTrades)),
        action(.chooseCareService, .cash, "Choose care work", "Earn modestly through human work.", influence: InfluenceVector(work: 1, family: 1), text: "You chose work that asks for emotional presence.", requirements: Requirement(values: [.careerTrack(.undecided)]), tags: ["Career path"], category: .career, domainEffects: DomainActionEffects(career: .chooseCareService)),
        action(.chooseFreelance, .cash, "Choose freelance", "Trade security for control of your time.", influence: InfluenceVector(work: 2, risk: 2), text: "You chose flexibility without a safety rail.", requirements: Requirement(values: [.careerTrack(.undecided)]), tags: ["Career path"], category: .career, domainEffects: DomainActionEffects(career: .chooseFreelance)),
        action(.chooseOfficeAdministrator, .cash, "Choose office administration", "Keep organizations moving from the inside.", influence: InfluenceVector(work: 2), text: "You chose the work that makes other work possible.", requirements: Requirement(values: [.careerTrack(.office), .careerOccupationNotChosen]), tags: ["Occupation", "Office"], category: .career, domainEffects: DomainActionEffects(career: .chooseOfficeAdministrator)),
        action(.chooseAccountant, .cash, "Choose accounting", "Build a career around precision, trust, and numbers.", influence: InfluenceVector(work: 2, stability: 1), text: "You chose a profession where small errors have long shadows.", requirements: Requirement(values: [.careerTrack(.office), .careerOccupationNotChosen]), tags: ["Occupation", "Office"], category: .career, domainEffects: DomainActionEffects(career: .chooseAccountant)),
        action(.chooseHumanResourcesSpecialist, .cash, "Choose human resources", "Manage the people inside the organization.", influence: InfluenceVector(work: 2, family: 1), text: "You chose work built around other people's working lives.", requirements: Requirement(values: [.careerTrack(.office), .careerOccupationNotChosen]), tags: ["Occupation", "Office"], category: .career, domainEffects: DomainActionEffects(career: .chooseHumanResourcesSpecialist)),
        action(.chooseEngineer, .cash, "Become an engineer", "Design and test systems for industry.", influence: InfluenceVector(work: 2), text: "You chose to pursue engineering.", requirements: Requirement(values: [.careerTrack(.office), .careerOccupationNotChosen]), tags: ["Occupation", "Office"], category: .career, domainEffects: DomainActionEffects(career: .chooseEngineer)),
        action(.chooseSalesRepresentative, .cash, "Choose sales", "Turn relationships and persuasion into a living.", influence: InfluenceVector(work: 2, risk: 1), text: "You chose a career where every month asks you to begin again.", requirements: Requirement(values: [.careerTrack(.office), .careerOccupationNotChosen]), tags: ["Occupation", "Office"], category: .career, domainEffects: DomainActionEffects(career: .chooseSalesRepresentative)),
        action(.chooseElectrician, .cash, "Become an electrician", "Build practical skill people need to trust.", influence: InfluenceVector(work: 2, stability: 1), text: "You chose work where the answer has to hold when the power comes back on.", requirements: Requirement(values: [.careerTrack(.trades), .careerOccupationNotChosen]), tags: ["Occupation", "Trades"], category: .career, domainEffects: DomainActionEffects(career: .chooseElectrician)),
        action(.choosePlumber, .cash, "Become a plumber", "Solve urgent problems with durable skill.", influence: InfluenceVector(work: 2, stability: 1), text: "You chose work that rarely waits for a convenient day.", requirements: Requirement(values: [.careerTrack(.trades), .careerOccupationNotChosen]), tags: ["Occupation", "Trades"], category: .career, domainEffects: DomainActionEffects(career: .choosePlumber)),
        action(.chooseMechanic, .cash, "Become an automotive mechanic", "Keep other people's lives moving.", influence: InfluenceVector(work: 2), text: "You chose a trade where every strange sound means something.", requirements: Requirement(values: [.careerTrack(.trades), .careerOccupationNotChosen]), tags: ["Occupation", "Trades"], category: .career, domainEffects: DomainActionEffects(career: .chooseMechanic)),
        action(.chooseConstructionWorker, .cash, "Choose construction work", "Build something real with your body and time.", influence: InfluenceVector(work: 2, risk: 1), text: "You chose work that leaves a mark on the landscape and on you.", requirements: Requirement(values: [.careerTrack(.trades), .careerOccupationNotChosen]), tags: ["Occupation", "Trades"], category: .career, domainEffects: DomainActionEffects(career: .chooseConstructionWorker)),
        action(.chooseTeacher, .cash, "Become a teacher", "Make a living by helping the next person grow.", influence: InfluenceVector(work: 1, family: 2), text: "You chose a profession that follows you home in other people's questions.", requirements: Requirement(values: [.careerTrack(.careService), .careerOccupationNotChosen]), tags: ["Occupation", "Care / Service"], category: .career, domainEffects: DomainActionEffects(career: .chooseTeacher)),
        action(.chooseNurse, .cash, "Become a nurse", "Carry skill and steadiness into difficult rooms.", influence: InfluenceVector(work: 2, family: 1), text: "You chose work that asks for competence and presence at the same time.", requirements: Requirement(values: [.careerTrack(.careService), .careerOccupationNotChosen]), tags: ["Occupation", "Care / Service"], category: .career, domainEffects: DomainActionEffects(career: .chooseNurse)),
        action(.chooseCaregiver, .cash, "Become a caregiver", "Make practical care the center of your work.", influence: InfluenceVector(work: 1, family: 2), text: "You chose work whose victories are often quiet and necessary.", requirements: Requirement(values: [.careerTrack(.careService), .careerOccupationNotChosen]), tags: ["Occupation", "Care / Service"], category: .career, domainEffects: DomainActionEffects(career: .chooseCaregiver)),
        action(.chooseRestaurantManager, .cash, "Manage a restaurant", "Keep a demanding room fed, staffed, and moving.", influence: InfluenceVector(work: 2, risk: 1), text: "You chose a job where someone else's bad day still needs a table cleared.", requirements: Requirement(values: [.careerTrack(.careService), .careerOccupationNotChosen]), tags: ["Occupation", "Care / Service"], category: .career, domainEffects: DomainActionEffects(career: .chooseRestaurantManager)),
        action(.chooseDesigner, .cash, "Become a freelance designer", "Sell taste, judgment, and a point of view.", influence: InfluenceVector(work: 2, risk: 1), text: "You chose to make a living by turning a blank page into a client decision.", requirements: Requirement(values: [.careerTrack(.freelance), .careerOccupationNotChosen]), tags: ["Occupation", "Freelance"], category: .career, domainEffects: DomainActionEffects(career: .chooseDesigner)),
        action(.chooseDeveloper, .cash, "Become a freelance developer", "Build useful systems without a permanent desk.", influence: InfluenceVector(work: 2, risk: 1), text: "You chose to make a living wherever the next problem could be solved.", requirements: Requirement(values: [.careerTrack(.freelance), .careerOccupationNotChosen]), tags: ["Occupation", "Freelance"], category: .career, domainEffects: DomainActionEffects(career: .chooseDeveloper)),
        action(.chooseConsultant, .cash, "Become an independent consultant", "Turn experience into advice people will pay for.", influence: InfluenceVector(work: 2, risk: 2), text: "You chose a career where the product is what you notice before everyone else does.", requirements: Requirement(values: [.careerTrack(.freelance), .careerOccupationNotChosen]), tags: ["Occupation", "Freelance"], category: .career, domainEffects: DomainActionEffects(career: .chooseConsultant)),
        action(.chooseActor, .cash, "Become an actor", "Audition for stage and screen roles.", influence: InfluenceVector(work: 2), text: "You chose to pursue acting.", requirements: Requirement(values: [.careerTrack(.freelance), .careerOccupationNotChosen]), tags: ["Occupation", "Freelance"], category: .career, domainEffects: DomainActionEffects(career: .chooseActor)),
        action(.chooseIndependentContractor, .cash, "Become an independent contractor", "Trade permanent structure for control over the next job.", influence: InfluenceVector(work: 2, risk: 2), text: "You chose independence with no promise that next month is booked.", requirements: Requirement(values: [.careerTrack(.freelance), .careerOccupationNotChosen]), tags: ["Occupation", "Freelance"], category: .career, domainEffects: DomainActionEffects(career: .chooseIndependentContractor)),
        action(.jobSearch, .cash, "Search for work", "Find a practical foothold.", influence: InfluenceVector(work: 2), text: "You made finding work the work.", requirements: Requirement(values: [.careerLevels([.unemployed]), .careerDirectionChosen]), tags: ["Career"], category: .career, personalityImpulse: PersonalityImpulse(drive: 2, adaptability: 2), domainEffects: DomainActionEffects(career: .search)),
        action(.changeCareer, .cash, "Change career", "Leave the known path and start again.", cash: EconomyPolicy.actionQuote(.changeCareer), influence: InfluenceVector(work: 2, risk: 2), text: "You traded seniority for another chance at fit.", requirements: Requirement(values: [.careerLevels([.entry, .established, .senior])]), tags: ["Pivot", "Risk"], category: .career, personalityImpulse: PersonalityImpulse(drive: 1, riskTolerance: 2, adaptability: 3), domainEffects: DomainActionEffects(career: .pivot)),
        action(.pursuePromotion, .cash, "Pursue promotion", "Ask your record to carry more weight.", influence: InfluenceVector(work: 3), text: "You made ambition visible.", requirements: Requirement(values: [.careerLevels([.entry, .established])]), tags: ["Performance+", "Burnout+"], category: .career, domainEffects: DomainActionEffects(career: .promote)),
        action(.developSkill, .cash, "Develop work skill", "Practice the part that raises your ceiling.", influence: InfluenceVector(work: 2, stability: 1), text: "You invested in competence nobody can fake for long.", requirements: Requirement(minimumCash: 2500, values: [.careerLevels([.entry, .established, .senior])]), tags: ["Skill+", "Cash−"], category: .career, domainEffects: DomainActionEffects(career: .skill)),
        action(.negotiateRaise, .cash, "Negotiate a raise", "Make your contribution and your next number explicit.", influence: InfluenceVector(work: 3, risk: 1), text: "You asked the job to admit what it was getting from you.", requirements: Requirement(values: [.employed, .careerClass(.normal)]), tags: ["Leverage+", "Burnout+"], category: .career, domainEffects: DomainActionEffects(career: .negotiateRaise)),
        action(.acceptOvertime, .cash, "Accept overtime", "Trade recovery time for immediate income and visible effort.", influence: InfluenceVector(work: 3, risk: 1), text: "You gave the job more of the week and took the money it offered back.", requirements: Requirement(values: [.employed]), tags: ["Cash+", "Burnout+", "Workload+"], category: .career, domainEffects: DomainActionEffects(career: .overtime)),
        action(.buildProfessionalNetwork, .cash, "Build your professional network", "Spend time and money making your next opportunity easier to see.", influence: InfluenceVector(work: 2, stability: 1), text: "You stayed after the formal conversation and learned who remembered names.", requirements: Requirement(minimumCash: 500, values: [.employed]), tags: ["Leverage+", "Reputation+", "Cash−"], category: .career, domainEffects: DomainActionEffects(career: .professionalNetwork)),
        action(.pursueCertification, .cash, "Pursue certification", "Turn focused study into a credential your career can use.", influence: InfluenceVector(work: 2, stability: 2), text: "You paid for proof that the next title could trust.", requirements: Requirement(minimumCash: 2500, values: [.employed]), tags: ["Skill+", "Credential+", "Cash−"], category: .career, domainEffects: DomainActionEffects(career: .certification)),
        action(.takeCareerLeave, .cash, "Take career leave", "Protect your capacity before work consumes it.", influence: InfluenceVector(family: 1, stability: 3), text: "You let the calendar stop asking for proof every day.", requirements: Requirement(values: [.employed, .careerClass(.normal)]), tags: ["Burnout−", "Workload−", "Performance−"], category: .career, domainEffects: DomainActionEffects(career: .careerLeave)),
        action(.changeEmployer, .cash, "Change employer", "Keep the occupation; change the workplace around it.", influence: InfluenceVector(work: 2, risk: 1), text: "The work stayed familiar. The manager, culture, and risks around it did not.", requirements: Requirement(values: [.employed]), tags: ["Workplace", "Reset tenure"], category: .career, domainEffects: DomainActionEffects(career: .changeEmployer)),
        action(.buildWorkplaceRelationship, .cash, "Build workplace relationships", "Become easier for managers and coworkers to trust.", influence: InfluenceVector(work: 2, family: 1), text: "You stayed after the formal conversation and learned who remembered names.", requirements: Requirement(values: [.employed]), tags: ["Manager+", "Coworkers+"], category: .career, domainEffects: DomainActionEffects(career: .workplaceRelationship)),
        action(.requestFlexibleSchedule, .cash, "Request flexible schedule", "Trade a little visibility for more room in the week.", influence: InfluenceVector(family: 1, risk: 0, stability: 2), text: "You negotiated a little more air into the workweek.", requirements: Requirement(values: [.employed]), tags: ["Flexibility+", "Workload−"], category: .career, domainEffects: DomainActionEffects(career: .flexibleSchedule)),
        action(.buildCareerPortfolio, .cash, "Build a career portfolio", "Make your best work visible beyond the current employer.", influence: InfluenceVector(work: 2, stability: 1), text: "You gathered proof that can travel with you.", requirements: Requirement(minimumCash: 250, values: [.employed]), tags: ["Reputation+", "Skill+", "Cash−"], category: .career, domainEffects: DomainActionEffects(career: .buildCareerPortfolio)),
        action(.requestReference, .cash, "Request a reference", "Turn a working relationship into future credibility.", influence: InfluenceVector(work: 2), text: "You asked someone to put their name behind your work.", requirements: Requirement(values: [.employed]), tags: ["References+", "Reputation+"], category: .career, domainEffects: DomainActionEffects(career: .requestReference)),
        action(.testJobMarket, .cash, "Test the job market", "Learn what your current experience is worth before you need to leave.", influence: InfluenceVector(work: 2, risk: 1), text: "You looked around without promising to walk away.", requirements: Requirement(values: [.employed]), tags: ["Leverage+", "Options+"], category: .career, domainEffects: DomainActionEffects(career: .testJobMarket)),
        action(.specializeTechnical, .cash, "Deepen technical expertise", "Become harder to replace through focused capability.", influence: InfluenceVector(work: 3, stability: 1), text: "You chose to go deeper instead of merely moving upward.", requirements: Requirement(values: [.employed]), tags: ["Skill+", "Focus"], category: .career, domainEffects: DomainActionEffects(career: .specializeTechnical)),
        action(.specializeLeadership, .cash, "Develop as a people leader", "Build influence by carrying more of the team.", influence: InfluenceVector(work: 3, family: 1), text: "You chose to make other people's work better too.", requirements: Requirement(values: [.careerLevels([.established, .senior])]), tags: ["Leadership+", "Workload+"], category: .career, domainEffects: DomainActionEffects(career: .specializeLeadership)),
        action(.specializeClientTrust, .cash, "Build client trust", "Make relationships and reliability part of your professional value.", influence: InfluenceVector(work: 2, risk: 1), text: "You made trust the product people remembered.", requirements: Requirement(values: [.employed]), tags: ["Reputation+", "Leverage+"], category: .career, domainEffects: DomainActionEffects(career: .specializeClientTrust)),
        action(.negotiateBenefits, .cash, "Negotiate benefits", "Improve the terms that protect your life outside the paycheck.", influence: InfluenceVector(stability: 3), text: "You negotiated the rest of the offer, not just the number on the check.", requirements: Requirement(values: [.employed]), tags: ["Benefits+", "Leave+", "Leverage−"], category: .career, domainEffects: DomainActionEffects(career: .negotiateBenefits)),
        action(.usePaidLeave, .cash, "Use paid leave", "Spend earned time before exhaustion spends it for you.", influence: InfluenceVector(family: 2, stability: 2), text: "You used the time you had earned.", requirements: Requirement(values: [.employed, .careerPaidLeave(5)]), tags: ["Burnout−", "Workload−", "Leave−"], category: .career, domainEffects: DomainActionEffects(career: .usePaidLeave)),
        action(.mentorCoworker, .cash, "Mentor a coworker", "Make your value visible through someone else's growth.", influence: InfluenceVector(work: 2, family: 1), text: "You left someone better equipped, even though it added to your week.", requirements: Requirement(values: [.careerLevels([.established, .senior])]), tags: ["Mentorship+", "Reputation+", "Workload+"], category: .career, domainEffects: DomainActionEffects(career: .mentorCoworker)),
        action(.prepareRetirement, .cash, "Prepare for retirement", "Lower the shock of eventually leaving full-time work.", influence: InfluenceVector(stability: 3), text: "Retirement became a transition to prepare for, not a cliff to fall off.", requirements: Requirement(minimumAge: 55, values: [.employed]), tags: ["Readiness+", "Workload−"], category: .career, domainEffects: DomainActionEffects(career: .prepareRetirement)),
        action(.retire, .cash, "Retire", "Stop working and claim your pension. Waiting until 70 raises it.", influence: InfluenceVector(family: 1, stability: 2), text: "You chose the day the work ended.", requirements: Requirement(minimumAge: RetirementRules.earliestAge, values: [.retirementEligible]), tags: ["Pension", "Income−", "Burnout−"], category: .career, domainEffects: DomainActionEffects(career: .retire)),
        action(.protectBoundaries, .cash, "Protect boundaries", "Keep the job from taking the whole week.", influence: InfluenceVector(stability: 3), text: "You let good-enough work remain good enough.", requirements: Requirement(values: [.careerLevels([.entry, .established, .senior])]), tags: ["Burnout−", "Performance−"], category: .career, domainEffects: DomainActionEffects(career: .boundaries)),
        action(.takePartTimeWork, .cash, "Move to part-time", "Trade income and progression speed for room elsewhere in life.", influence: InfluenceVector(family: 1, stability: 2), text: "You made work smaller on purpose.", requirements: Requirement(minimumAge: 18, values: [.careerLevels([.entry, .established, .senior]), .careerClass(.normal)]), tags: ["Part-time", "Income−", "Burnout−"], category: .career, domainEffects: DomainActionEffects(career: .partTime)),
        action(.pursueSpecialCareer, .cash, "Enter a Special career", "Turn a proven record or rare talent into a higher-variance career.", influence: InfluenceVector(work: 3, risk: 2), text: "The opening existed because your earlier work made it plausible.", requirements: Requirement(values: [.specialCareerEligible]), tags: ["Special", "Earned gate", "Risk"], category: .career, domainEffects: DomainActionEffects(career: .enterSpecial)),
        action(.pursuePerformanceCareer, .cash, "Enter performance", "Turn an arts record into a life on stage and screen.", influence: InfluenceVector(work: 3, risk: 2), text: "The arts record became the career.", requirements: Requirement(values: [.performanceCareerEligible]), tags: ["Special", "Performance"], category: .career, domainEffects: DomainActionEffects(career: .enterPerformance)),
        action(.pursuePoliticalCareer, .cash, "Run for city council", "Put your credentials, reputation, and campaign capital behind a local race.", cash: (-PoliticsSystem.entryCampaignCost)...(-PoliticsSystem.entryCampaignCost), influence: InfluenceVector(work: 3, risk: 3), text: "Your public record and campaign resources earned a place on the ballot.", requirements: Requirement(values: [.politicalCareerEligible]), tags: ["Politics", "Campaign", "Risk"], category: .career, domainEffects: DomainActionEffects(career: .enterPolitics), cashSettlement: .domainOwned),
        action(.workPoliticalDistrict, .cash, "Work the district", "Spend time with constituents and the people who can move a local vote.", influence: InfluenceVector(work: 2, stability: 1), text: "You walked the district and made the next vote easier to count.", requirements: Requirement(values: [.politicalOffice(.cityCouncil)]), tags: ["Politics", "Council"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .workPoliticalDistrict)),
        action(.holdCityBriefing, .cash, "Hold a city hall briefing", "Spend coalition support or cash to steady approval and cool a scandal.", influence: InfluenceVector(work: 2, stability: 2), text: "You used the room to steady the story coming out of city hall.", requirements: Requirement(values: [.politicalOffice(.mayor)]), tags: ["Politics", "Mayor"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .holdCityBriefing)),
        action(.statewideMediaTour, .cash, "Take a statewide media tour", "Build a national profile and donor network. The scrutiny comes with you.", influence: InfluenceVector(work: 3, risk: 2), text: "You took the record outside the capital and the cameras followed.", requirements: Requirement(values: [.politicalOffice(.governor)]), tags: ["Politics", "Governor"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .statewideMediaTour)),
        action(.switchPoliticalParty, .cash, "Switch political party", "Swap Democrat and Republican, or enter the Democratic lane from independent. Party standing resets to 30.", influence: InfluenceVector(work: 2, risk: 3), text: "You changed parties. Standing reset, and the switch added heat.", requirements: Requirement(values: [.holdingPoliticalOffice]), tags: ["Politics", "Party"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .switchPoliticalParty)),
        action(.pushPresidentialAgenda, .cash, "Push the presidential agenda", "Spend political capital. Congress and the chief of staff decide how far the agenda moves.", influence: InfluenceVector(work: 3, risk: 2), text: "You spent capital to move the agenda.", requirements: Requirement(values: [.politicalOffice(.president)]), tags: ["Politics", "President"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .pushPresidentialAgenda)),
        action(.reshuffleCabinet, .cash, "Reshuffle the cabinet", "Replace the weakest or least loyal cabinet member. It costs political capital and short-term heat.", influence: InfluenceVector(work: 2, risk: 3), text: "You changed the weak seat in the cabinet.", requirements: Requirement(values: [.politicalOffice(.president)]), tags: ["Politics", "President"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .reshuffleCabinet)),
        action(.addressNation, .cash, "Address the nation", "Trade burnout and political capital for approval and a cooler impeachment clock.", influence: InfluenceVector(work: 2, stability: 2), text: "You spoke to the country and spent the week doing it.", requirements: Requirement(values: [.politicalOffice(.president)]), tags: ["Politics", "President"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .addressNation)),
        action(.resignPoliticalOffice, .cash, "Resign the presidency", "Leave before a removal. Legacy score pays for a clean exit. Removal wins if impeachment pressure is already at 90.", influence: InfluenceVector(work: 1, risk: 2), text: "You left the office before it was taken.", requirements: Requirement(values: [.politicalOffice(.president)]), tags: ["Politics", "President"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .resignPoliticalOffice)),
        action(.presidentialBookAndSpeaking, .cash, "Sell the presidential book", "A clean, high-legacy ex-president collects a Diamond advance.", influence: InfluenceVector(work: 2, stability: 2), text: "The book tour paid for a clean record.", requirements: Requirement(values: [.formerPoliticalOffice(.president)]), tags: ["Politics", "Ex-president"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .presidentialBookAndSpeaking)),
        action(.launchPresidentialFoundation, .cash, "Launch a presidential foundation", "A clean, high-legacy ex-president banks permanent reputation and a life-review line.", influence: InfluenceVector(work: 2, stability: 3), text: "The foundation kept the presidency on the record.", requirements: Requirement(values: [.formerPoliticalOffice(.president)]), tags: ["Politics", "Ex-president"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .launchPresidentialFoundation)),
        action(.writeTellAllMemoir, .cash, "Write a tell-all memoir", "An impeached or low-legacy ex-president takes cash, a reputation hit, and ongoing legal bills.", influence: InfluenceVector(work: 2, risk: 4), text: "The memoir paid, and the lawyers stayed.", requirements: Requirement(values: [.formerPoliticalOffice(.president)]), tags: ["Politics", "Ex-president"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .writeTellAllMemoir)),
        action(.politicalConsulting, .cash, "Sell political advice", "A former council member, mayor, or governor consults. The payout follows the highest office and policy legacy.", influence: InfluenceVector(work: 2, stability: 1), text: "The old office still pays for advice.", requirements: Requirement(values: [.any([.formerPoliticalOffice(.cityCouncil), .formerPoliticalOffice(.mayor), .formerPoliticalOffice(.governor)])]), tags: ["Politics", "Consulting"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .politicalConsulting)),
        action(.runForPresident, .cash, "Run a grassroots campaign", "A stepped-down governor spends the banked record on a comeback. The bid still needs national profile 55, approval 45, $500,000, and no active felony.", influence: InfluenceVector(work: 3, risk: 3), text: "You took the governorship back onto a presidential ballot.", requirements: Requirement(values: [.formerPoliticalOffice(.governor)]), tags: ["Politics", "President"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .runForPresident)),
        action(.runForPresidentMedia, .cash, "Run a media campaign", "A stepped-down governor spends the banked record on a comeback. The bid still needs national profile 55, approval 45, $500,000, and no active felony.", influence: InfluenceVector(work: 3, risk: 3), text: "You took the governorship back onto a presidential ballot.", requirements: Requirement(values: [.formerPoliticalOffice(.governor)]), tags: ["Politics", "President"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .runForPresidentMedia)),
        action(.runForPresidentDonors, .cash, "Run a donor campaign", "A stepped-down governor spends the banked record on a comeback. The bid still needs national profile 55, approval 45, $500,000, and no active felony.", influence: InfluenceVector(work: 3, risk: 3), text: "You took the governorship back onto a presidential ballot.", requirements: Requirement(values: [.formerPoliticalOffice(.governor)]), tags: ["Politics", "President"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .runForPresidentDonors)),
        action(.buryPoliticalStory, .cash, "Bury a story", "Spend cash or donor standing to drop scandal heat. The file can come back as a whistleblower.", influence: InfluenceVector(work: 1, risk: 3), text: "You leaned on the press and planted a later whistleblower.", requirements: Requirement(values: [.all([.holdingPoliticalOffice, .corruptPoliticalPlay])]), tags: ["Politics", "Corruption"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .buryPoliticalStory)),
        action(.buildDarkMoneyChest, .cash, "Build a dark-money chest", "Move dirty money into the next campaign. Close races get an edge, and heat rises.", influence: InfluenceVector(work: 2, risk: 3), text: "You funded the next race with money that cannot be explained cleanly.", requirements: Requirement(values: [.all([.holdingPoliticalOffice, .corruptPoliticalPlay])]), tags: ["Politics", "Corruption"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .buildDarkMoneyChest)),
        action(.takeSyndicateBacking, .cash, "Take syndicate backing", "A mayor, governor, or president takes cartel money. The campaign fund jumps and federal heat comes with it.", influence: InfluenceVector(work: 2, risk: 4), text: "You took syndicate money and the federal exposure that pays for it.", requirements: Requirement(values: [.all([.any([.politicalOffice(.mayor), .politicalOffice(.governor), .politicalOffice(.president)]), .corruptPoliticalPlay])]), tags: ["Politics", "Crime"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .takeSyndicateBacking)),
        action(.tradePoliceCover, .cash, "Trade police cover", "Cool a scandal or sell a pardon. Drug pressure rises, and a whistleblower keeps the file.", influence: InfluenceVector(work: 1, risk: 4), text: "You traded the badge and the pardon power for room to breathe.", requirements: Requirement(values: [.all([.any([.politicalOffice(.mayor), .politicalOffice(.governor), .politicalOffice(.president)]), .corruptPoliticalPlay])]), tags: ["Politics", "Law"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .tradePoliceCover)),
        action(.appointLoyalistAttorneyGeneral, .cash, "Appoint a loyalist attorney general", "A high-loyalty, low-ethics attorney general sits on federal probes until the file leaks into an impeachment crisis.", influence: InfluenceVector(work: 2, risk: 4), text: "You put a loyalist between the presidency and a federal probe.", requirements: Requirement(values: [.all([.politicalOffice(.president), .corruptPoliticalPlay])]), tags: ["Politics", "President", "Corruption"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .appointLoyalistAttorneyGeneral)),
        action(.resignAndPleaDeal, .cash, "Resign and take a plea", "Flip on the donors and leave office without a cell. Reputation and legacy take the hit.", influence: InfluenceVector(work: 1, risk: 4), text: "You flipped, walked, and burned the record behind you.", requirements: Requirement(values: [.all([.holdingPoliticalOffice, .corruptPoliticalPlay])]), tags: ["Politics", "Corruption"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .resignAndPleaDeal)),
        action(.buildDiamondCareer, .cash, "Build a Diamond career", "Open the largest diamond company your capital or record can carry.", health: -4 ... -2, influence: InfluenceVector(work: 4, risk: 4), text: "You put your name and the life around the work behind an institution.", requirements: Requirement(values: [.diamondCareerEligible]), tags: ["Diamond", "Legacy"], category: .career, domainEffects: DomainActionEffects(career: .enterDiamond)),
        action(.foundVideoGameHouse, .cash, "Found a game house", "Open a video-game manufacturer. A light-venture sale can clear this gate.", health: -4 ... -2, influence: InfluenceVector(work: 4, risk: 3), text: "You started a game house.", requirements: Requirement(values: [.diamondSectorEligible(.videoGames)]), tags: ["Diamond", "Games"], category: .career, domainEffects: DomainActionEffects(career: .enterVideoGameHouse)),
        action(.foundElectronicsHouse, .cash, "Found an electronics house", "Open a consumer-electronics company.", health: -4 ... -2, influence: InfluenceVector(work: 4, risk: 4), text: "You started an electronics company.", requirements: Requirement(values: [.diamondSectorEligible(.consumerElectronics)]), tags: ["Diamond", "Electronics"], category: .career, domainEffects: DomainActionEffects(career: .enterElectronicsHouse)),
        action(.foundCarMaker, .cash, "Found a car maker", "Open a car manufacturer. A small exit does not clear this gate.", health: -4 ... -2, influence: InfluenceVector(work: 4, risk: 4), text: "You started a car company.", requirements: Requirement(values: [.diamondSectorEligible(.carManufacturing)]), tags: ["Diamond", "Cars"], category: .career, domainEffects: DomainActionEffects(career: .enterCarMaker)),
        action(.foundSportsTeam, .cash, "Found a sports team", "Open a team from an athlete career. Cash alone does not clear this gate.", health: -4 ... -2, influence: InfluenceVector(work: 4, risk: 4), text: "You put an athlete's name on a team.", requirements: Requirement(values: [.diamondSectorEligible(.teamOwnership)]), tags: ["Diamond", "Team"], category: .career, domainEffects: DomainActionEffects(career: .enterSportsTeam)),
        action(.foundProductionCompany, .cash, "Found a production company", "Open a studio from a performance career. Cash alone does not clear this gate.", health: -4 ... -2, influence: InfluenceVector(work: 4, risk: 3), text: "You opened a studio from a life on stage and screen.", requirements: Requirement(values: [.diamondSectorEligible(.productionCompany)]), tags: ["Diamond", "Studio"], category: .career, domainEffects: DomainActionEffects(career: .enterProductionCompany)),
        action(.acquireDiamondCompany, .cash, "Acquire a company", "Buy the largest diamond company your capital can carry.", health: -4 ... -2, influence: InfluenceVector(work: 4, risk: 3), text: "You bought a company that was already operating.", requirements: Requirement(values: [.diamondAcquireEligible]), tags: ["Diamond", "Acquire"], category: .career, domainEffects: DomainActionEffects(career: .acquireDiamondCompany)),
        action(.closeMajorDeal, .cash, "Close a major deal", "Turn a promising relationship into cash and a delivery obligation.", influence: InfluenceVector(work: 3, risk: 2), text: "You put the company's name behind a promise you have to keep.", requirements: Requirement(values: [.founderActive, .founderDecisionAvailable]), tags: ["Cash chance", "Pressure"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .founderCloseMajorDeal)),
        action(.aggressiveExpansion, .cash, "Expand aggressively", "Spend to reach a larger market before the company is ready.", influence: InfluenceVector(work: 4, risk: 4), text: "You chose scale while the outcome was still uncertain.", requirements: Requirement(values: [.founderActive, .founderDecisionAvailable]), tags: ["Growth", "Cash−", "Risk"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .founderAggressiveExpansion)),
        action(.keyHire, .cash, "Make a key hire", "Buy capacity and expertise at a cost to company cash.", influence: InfluenceVector(work: 3, stability: 2), text: "You gave the company another person who can carry real responsibility.", requirements: Requirement(values: [.founderActive, .founderDecisionAvailable]), tags: ["Execution+", "Cash−"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .founderKeyHire)),
        action(.cultureReset, .cash, "Reset the culture", "Repair trust by changing how the company treats its people.", influence: InfluenceVector(family: 2, stability: 2), text: "You changed the rules that had made the work harder to live with.", requirements: Requirement(values: [.founderActive, .founderDecisionAvailable]), tags: ["Team+", "Progress−"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .founderCultureReset)),
        action(.mediaSpotlight, .cash, "Take the media spotlight", "Build recognition and invite more scrutiny.", influence: InfluenceVector(work: 2, risk: 2), text: "You attached your name to the company in public.", requirements: Requirement(values: [.founderActive, .founderDecisionAvailable]), tags: ["Reputation+", "Load+"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .founderMediaSpotlight)),
        action(.pivotBusiness, .cash, "Pivot the business", "Change direction and ask the team to start over with you.", influence: InfluenceVector(work: 3, risk: 3), text: "You traded the current plan for a chance at a better one.", requirements: Requirement(values: [.founderActive, .founderDecisionAvailable]), tags: ["Vision+", "Team strain"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .founderPivotBusiness)),
        action(.recoverFounderCompany, .cash, "Try a smaller restart", "Rebuild after the company breaks down, with less capacity and some room to recover.", influence: InfluenceVector(stability: 2), text: "You decide the failure is not the end of your working life.", requirements: Requirement(values: [.founderCrisis]), tags: ["Recovery", "Smaller start"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .founderRecoverCompany)),
        action(.exitFounderCompany, .cash, "Leave the company", "End the founder chapter while you still control how it ends.", influence: InfluenceVector(stability: 2), text: "You chose what to carry forward from the company.", requirements: Requirement(values: [.founderCanExit]), tags: ["Exit", "Legacy"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .founderExitCompany)),
        action(.launchPhoneProduct, .cash, "Develop a smartphone", "Invest company capital in a high-stakes phone launch.", influence: InfluenceVector(work: 3, risk: 3), text: "You committed the company to a new phone line.", requirements: Requirement(values: [.electronicsProductEligible(.phone)]), tags: ["Product", "Capital stake"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .launchPhoneProduct)),
        action(.launchComputerProduct, .cash, "Develop a computer", "Fund a computer line and take on manufacturing costs.", influence: InfluenceVector(work: 3, risk: 2), text: "You committed the company to a computer line.", requirements: Requirement(values: [.electronicsProductEligible(.computer)]), tags: ["Product", "Capital stake"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .launchComputerProduct)),
        action(.launchTabletProduct, .cash, "Develop a tablet", "Test whether the company can earn room between phones and computers.", influence: InfluenceVector(work: 2, risk: 2), text: "You committed the company to a tablet line.", requirements: Requirement(values: [.electronicsProductEligible(.tablet)]), tags: ["Product", "Capital stake"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .launchTabletProduct)),
        action(.launchConsoleProduct, .cash, "Develop a console", "Build a console platform with high development and support costs.", influence: InfluenceVector(work: 4, risk: 4), text: "You committed the company to a console platform.", requirements: Requirement(values: [.electronicsProductEligible(.console)]), tags: ["Product", "High risk"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .launchConsoleProduct)),
        action(.launchWatchProduct, .cash, "Develop a smartwatch", "Enter wearable hardware with a smaller capital commitment.", influence: InfluenceVector(work: 2, risk: 2), text: "You committed the company to a wearable line.", requirements: Requirement(values: [.electronicsProductEligible(.watch)]), tags: ["Product", "Capital stake"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .launchWatchProduct)),
        action(.launchHeadsetProduct, .cash, "Develop a VR / AR headset", "Fund an expensive bet on a growing but uncertain market.", influence: InfluenceVector(work: 4, risk: 5), text: "You committed the company to an immersive hardware line.", requirements: Requirement(values: [.electronicsProductEligible(.headset)]), tags: ["Product", "High risk"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .launchHeadsetProduct)),
        action(.launchAudioProduct, .cash, "Develop headphones and earbuds", "Launch a focused audio product line.", influence: InfluenceVector(work: 2, risk: 1), text: "You committed the company to an audio line.", requirements: Requirement(values: [.electronicsProductEligible(.audio)]), tags: ["Product", "Capital stake"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .launchAudioProduct)),
        action(.startMovieProject, .cash, "Develop a movie", "Fund a film and keep developing until you choose to release it.", influence: InfluenceVector(work: 3, risk: 3), text: "You committed capital to a film production.", tags: ["Film", "Multi-year"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .startMovieProject)),
        action(.startTVSeasonProject, .cash, "Develop a TV season", "Fund a season, then release each season on its own schedule.", influence: InfluenceVector(work: 3, risk: 2), text: "A season entered production.", tags: ["TV", "Seasonal release"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .startTVSeasonProject)),
        action(.startSongProject, .cash, "Record a song", "Fund a single and release it after a year of work.", influence: InfluenceVector(work: 2), text: "You booked studio time and started a single.", tags: ["Music", "Single"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .startSongProject)),
        action(.startAlbumProject, .cash, "Develop an album", "Build an album over multiple years, then choose when it is ready.", influence: InfluenceVector(work: 3, risk: 2), text: "You committed to a full album cycle.", tags: ["Music", "Multi-year"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .startAlbumProject)),
        action(.startGameProject, .cash, "Develop a video game", "Fund a game production that takes several years to mature.", influence: InfluenceVector(work: 4, risk: 4), text: "A game entered development.", tags: ["Games", "Multi-year"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .startGameProject)),
        action(.releaseMovieProject, .cash, "Release a movie", "Release a completed film and resolve its audience and return.", influence: InfluenceVector(work: 3, risk: 3), text: "You put the film in front of an audience.", tags: ["Release"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .releaseMovieProject)),
        action(.releaseTVSeasonProject, .cash, "Release a TV season", "Release a completed season; begin another whenever you choose.", influence: InfluenceVector(work: 3, risk: 2), text: "You released a season of the series.", tags: ["Release", "Season"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .releaseTVSeasonProject)),
        action(.releaseSongProject, .cash, "Release a song", "Release a completed single and see how it finds an audience.", influence: InfluenceVector(work: 2), text: "You released the single.", tags: ["Release", "Music"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .releaseSongProject)),
        action(.releaseAlbumProject, .cash, "Release an album", "Release a completed album and resolve its audience and return.", influence: InfluenceVector(work: 3, risk: 2), text: "You released the album.", tags: ["Release", "Music"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .releaseAlbumProject)),
        action(.releaseGameProject, .cash, "Release a video game", "Release a completed game after its longer production cycle.", influence: InfluenceVector(work: 4, risk: 4), text: "You shipped the game.", tags: ["Release", "Games"], category: .career, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .releaseGameProject)),
        action(.joinPoliceForce, .cash, "Join the force", "Start as a police officer on a low-notoriety street case.", influence: InfluenceVector(work: 2, risk: 1), text: "You took the badge and the East Yard file.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.switchStreetCase, .cash, "Switch street case", "Move the active file to another frozen street crew.", influence: InfluenceVector(work: 1), text: "You set one file down and picked up the other.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.gatherStreetEvidence, .cash, "Gather evidence", "Study the active street crew.", influence: InfluenceVector(work: 2), text: "You spent the shift learning the crew.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police", "Study"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.setStreetSting, .cash, "Set a sting", "Use what you know to draw a hidden street contact out.", influence: InfluenceVector(work: 2, risk: 2), text: "You set a sting on the active crew.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police", "Study"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.makeStreetArrest, .cash, "Make an arrest", "Try to take a suspected or identified member into custody.", influence: InfluenceVector(work: 2, risk: 2), text: "You moved on someone the file could name.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.attemptStreetFlip, .cash, "Attempt a flip", "Ask an identified member to turn.", influence: InfluenceVector(work: 2, risk: 2), text: "You asked someone to break with the crew.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.requestRaidSupport, .cash, "Request raid support", "Bring one coworker into a street raid.", influence: InfluenceVector(work: 2, risk: 3), text: "You asked a specialist to go through the door with you.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.lookTheOtherWay, .cash, "Look the other way", "Let the active crew breathe. Internal heat rises.", influence: InfluenceVector(risk: 2), text: "You left the crew alone for a shift.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police", "Heat"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.openDrugCase, .cash, "Open a drug case", "Take the Harbor Step file after a street case has closed.", influence: InfluenceVector(work: 2, risk: 2), text: "You opened a drug crew file.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police", "Drug"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.runBuyBust, .cash, "Run the buy-bust", "Use a known supplier to hit the handoff.", influence: InfluenceVector(work: 2, risk: 3), text: "You ran a buy-bust on the drug crew.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police", "Drug"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.takeTheCut, .cash, "Take the cut", "Accept a payment from the active crew.", influence: InfluenceVector(risk: 3), text: "You took a cut from the crew.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police", "Dirty"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.tipTheTarget, .cash, "Tip the target", "Warn the active crew before anyone moves.", influence: InfluenceVector(risk: 3), text: "You tipped the crew off.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police", "Dirty"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.runProtection, .cash, "Run protection", "Stand for the active crew on a shift.", influence: InfluenceVector(risk: 3), text: "You ran protection for the crew.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police", "Dirty"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.openIntelligenceCase, .cash, "Open an intelligence case", "Take the Meridian file once the rank on the file allows it.", influence: InfluenceVector(work: 2, risk: 1), text: "You opened an intelligence file.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police", "Intelligence"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.openTacticalCase, .cash, "Open a tactical case", "Take the North stair file once the rank on the file allows it.", influence: InfluenceVector(work: 2, risk: 3), text: "You opened a tactical file.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police", "Tactical"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.runSurveillance, .cash, "Run surveillance", "Watch the intelligence file without a street bust.", influence: InfluenceVector(work: 2, risk: 1), text: "You watched the wire.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police", "Intelligence", "Study"], category: .career, isStaticCore: false, contextualOnly: true),
        action(.executeBreach, .cash, "Execute a breach", "Take a tactical entry with one coworker.", influence: InfluenceVector(work: 2, risk: 4), text: "You breached the stair.", requirements: Requirement(values: [.lawEnforcementCaseFile]), tags: ["Police", "Tactical"], category: .career, isStaticCore: false, contextualOnly: true),
        // Phase 2 — household finance and housing
        action(.payDebt, .cash, "Pay debt", "Move cash against the most urgent balance.", influence: InfluenceVector(stability: 3), text: "The balance got smaller; your margin did too.", requirements: Requirement(minimumCash: 1, values: [.hasDebt]), tags: ["Debt−"], category: .money, domainEffects: DomainActionEffects(finance: .payDebt)),
        action(.adjustRetirement, .cash, "Adjust retirement", "Cycle saving through 0%, 5%, 10%, and 15%.", influence: InfluenceVector(stability: 2), text: "You moved money from now toward later.", requirements: Requirement(values: [.employed]), tags: ["Retirement"], category: .money, domainEffects: DomainActionEffects(finance: .retirement)),
        action(.buyHome, .cash, "Buy a home", "Use a down payment for stable housing.", influence: InfluenceVector(risk: 2, stability: 3), text: "You bought a place and a long obligation.", requirements: Requirement(values: [.housing([.renting]), .careerLevels([.entry, .established, .senior])]), tags: ["Equity", "Mortgage"], category: .housing, domainEffects: DomainActionEffects(finance: .buyHome)),
        action(.sellOrDownsize, .cash, "Sell / downsize", "Trade space and equity for breathing room.", influence: InfluenceVector(stability: 3), text: "You chose margin over square footage.", requirements: Requirement(values: [.housing([.owning, .delinquent])]), tags: ["Housing"], category: .housing, personalityImpulse: PersonalityImpulse(riskTolerance: -1, adaptability: 2), domainEffects: DomainActionEffects(finance: .sellOrDownsize)),
        // Phase 3 — relationship and family lifecycle
        action(.deepenCommitment, .love, "Commit", "Name the relationship you are building.", influence: InfluenceVector(family: 3), text: "You made the future part of the conversation.", requirements: Requirement(values: [.partner, .relationshipStages([.dating])]), tags: ["Partner"], category: .relationship, domainEffects: DomainActionEffects(family: .commit)),
        action(.marry, .love, "Marry", "Make a durable public commitment.", influence: InfluenceVector(family: 3, stability: 2), text: "You joined two lives without pretending that makes them easy.", requirements: Requirement(minimumCash: 8000, values: [.partner, .relationshipStages([.committed])]), tags: ["Partner", "Cash−"], category: .relationship, domainEffects: DomainActionEffects(family: .marry)),
        action(.separate, .love, "Separate", "End a relationship that cannot keep holding.", influence: InfluenceVector(risk: 2), text: "You ended the shared version of the future.", requirements: Requirement(values: [.partner]), tags: ["Major"], category: .relationship, personalityImpulse: PersonalityImpulse(empathy: -1, riskTolerance: 2, adaptability: 3), domainEffects: DomainActionEffects(family: .separate)),
        action(.chooseChildfree, .love, "Choose childfree", "Build a full life without parenthood.", influence: InfluenceVector(family: 2, stability: 2), text: "You made the absence of parenthood an intentional future.", requirements: Requirement(values: [.partner, .relationshipStages([.committed, .married]), .familyIntention([.openToChildren, .buildingFamily]), .noChildren]), tags: ["Family path"], category: .family, domainEffects: DomainActionEffects(family: .chooseChildfree)),
        action(.familyPlanning, .love, "Family planning", "Choose or advance an inclusive family path.", influence: InfluenceVector(family: 3), text: "You made family intention explicit.", requirements: Requirement(values: [.partner, .relationshipStages([.committed, .married])]), tags: ["Family"], category: .family, domainEffects: DomainActionEffects(family: .planFamily)),
        action(.parentingPresence, .love, "Be present", "Give dependent children undivided time.", influence: InfluenceVector(family: 3), text: "You showed up in a way a child can remember.", requirements: Requirement(values: [.hasDependents]), tags: ["Bond+"], category: .family, domainEffects: DomainActionEffects(family: .parent)),
        action(.caregiving, .love, "Caregive", "Support family through a difficult season.", influence: InfluenceVector(family: 3, stability: 1), text: "You carried part of what someone else could not.", requirements: Requirement(allowedStages: [.build, .pressure, .legacy]), tags: ["Family", "Health−"], category: .family, domainEffects: DomainActionEffects(family: .caregive)),
        // Phase 4 — conditions and aging
        action(.therapySupport, .health, "Therapy / support", "Get help for the mind carrying the life.", influence: InfluenceVector(stability: 2), text: "You stopped treating support like a private failure.", tags: ["Mental+", "Cash−"], category: .health, domainEffects: DomainActionEffects(health: .therapy)),
        action(.manageCondition, .health, "Manage condition", "Follow through on active care.", influence: InfluenceVector(stability: 3), text: "Management did not erase the condition; it gave you room.", requirements: Requirement(values: [.hasCondition]), tags: ["Condition"], category: .health, domainEffects: DomainActionEffects(health: .manage)),
        action(.preventiveCare, .health, "Preventive care", "Spend before a problem becomes a crisis.", influence: InfluenceVector(stability: 2), text: "You paid attention before your body demanded it.", tags: ["Physical+"], category: .health, domainEffects: DomainActionEffects(health: .preventive)),
        action(.cutBack, .health, "Cut back", "Reduce the habits that keep raising pressure.", influence: InfluenceVector(stability: 3), text: "You made the next urge smaller than the last one.", requirements: Requirement(values: [.any([.hasCondition, .minimumStat(.health, 0)])]), tags: ["Pressure−"], category: .health, domainEffects: DomainActionEffects(health: .cutBack)),
        action(.buildHealthyRoutine, .health, "Build a healthy routine", "Make a few sustainable choices repeatable.", influence: InfluenceVector(stability: 2), text: "You made the routine small enough to survive an ordinary week.", tags: ["Body+", "Steady"], beat: "One choice becomes easier to repeat.", category: .health, domainEffects: DomainActionEffects(health: .buildHealthyRoutine)),
        action(.trainHard, .health, "Train hard", "Push through a demanding workout and leave room to recover.", influence: InfluenceVector(work: 1, risk: 1), text: "The session asked more from a body already keeping score.", tags: ["Conditioning", "Recovery cost"], beat: "You finish the last set. Your breathing takes longer to settle.", category: .health, domainEffects: DomainActionEffects(health: .trainHard)),
        action(.skipSleepForWork, .health, "Skip sleep for work", "Trade tonight's recovery for one more stretch of work.", influence: InfluenceVector(work: 2, risk: 2), text: "You made room for the deadline by borrowing from sleep.", requirements: Requirement(values: [.employed, .pressureAtLeast(.cash, "workload", .medium)]), tags: ["Workload", "Sleep−"], beat: "The screen stays bright after the rest of the house goes dark.", category: .health, isStaticCore: false, domainEffects: DomainActionEffects(health: .skipSleepForWork)),
        action(.mentalHealthDay, .health, "Take a mental health day", "Step back when the strain is no longer staying in the background.", influence: InfluenceVector(stability: 3), text: "You treated your capacity as something worth protecting.", requirements: Requirement(values: [.any([.pressureAtLeast(.health, "body", .medium), .pressureAtLeast(.cash, "workload", .medium)])]), tags: ["Mental+", "Load−"], beat: "You cancel what can wait and let the day stay quiet.", category: .health, isStaticCore: false, domainEffects: DomainActionEffects(health: .mentalHealthDay)),
        action(.bingeDrink, .health, "Binge drink", "Chase a fast escape and carry its cost into tomorrow.", cash: -120 ... -40, play: 3...5, influence: InfluenceVector(risk: 3), text: "The relief was brief. Your body and the next decision both carried the cost.", requirements: Requirement(minimumAge: 21), tags: ["Fun+", "Health−", "Pressure+"], beat: "One more round makes tomorrow feel farther away.", category: .health, domainEffects: DomainActionEffects(health: .bingeDrink)),
        action(.protectSleepTonight, .health, "Protect sleep tonight", "Keep one more night from becoming a recovery debt.", play: 1...2, health: 5...7, influence: InfluenceVector(stability: 2), text: "You let the night end before your body had to end it for you.", requirements: Requirement(values: [.pressureAtLeast(.health, "body", .medium)]), tags: ["Health+", "Pressure−"], beat: "You put the phone down before midnight.", category: .health, isStaticCore: false),
        action(.delegateOneThing, .cash, "Delegate one thing", "Give one piece of this workload to someone else.", influence: InfluenceVector(family: 1, stability: 2), text: "You stopped treating every task as proof that only you could do it.", requirements: Requirement(values: [.employed, .pressureAtLeast(.cash, "workload", .high)]), tags: ["Workload−", "Performance−"], beat: "One task leaves your list and lands with someone else.", category: .career, isStaticCore: false, domainEffects: DomainActionEffects(career: .delegateOneThing)),
        action(.takeSickDay, .cash, "Take a sick day", "Use earned leave before exhaustion makes the decision for you.", play: 1...2, health: 5...7, influence: InfluenceVector(family: 1, stability: 2), text: "You used one day you had earned to protect the rest of the year.", requirements: Requirement(values: [.employed, .careerPaidLeave(1), .pressureAtLeast(.cash, "workload", .medium)]), tags: ["Health+", "Leave−", "Workload−"], beat: "Your calendar stays empty long enough to recover.", category: .career, isStaticCore: false, domainEffects: DomainActionEffects(career: .takeSickDay)),
        action(.negotiateOnePayment, .cash, "Negotiate one payment", "Ask for breathing room on a payment you cannot carry cleanly.", influence: InfluenceVector(stability: 2), text: "The payment eased for now; the balance did not disappear.", requirements: Requirement(values: [.hasDebt, .pressureAtLeast(.cash, "burn", .high)]), tags: ["Short relief", "Debt fee"], beat: "You made the call before the missed payment did it for you.", category: .money, isStaticCore: false, domainEffects: DomainActionEffects(finance: .negotiateOnePayment)),
        action(.manageTheFlare, .health, "Manage the flare", "Follow the care plan while symptoms are asking for attention.", health: 2...4, influence: InfluenceVector(stability: 2), text: "You treated the flare as information, not a personal failure.", requirements: Requirement(values: [.hasCondition, .pressureAtLeast(.health, "body", .medium)]), tags: ["Condition", "Health+"], beat: "You made the small adjustment before the day got away from you.", category: .health, isStaticCore: false, domainEffects: DomainActionEffects(health: .manage)),
        action(.fightBackWithCare, .health, "Fight back with care", "Choose a harder recovery effort while your body still has room.", play: 2...3, health: 8...10, influence: InfluenceVector(risk: 1, stability: 3), text: "You made a deliberate effort to recover instead of waiting for the strain to choose for you.", requirements: Requirement(values: [.any([.pressureAtLeast(.health, "body", .high), .pressureAtLeast(.cash, "workload", .high)])]), tags: ["Health++", "Effort"], beat: "The effort is uncomfortable. So is staying stuck.", category: .health, isStaticCore: false),
        action(.pushThroughFaster, .health, "Push through faster", "Trade some recovery for momentum you can feel now.", school: 3...5, health: -5 ... -3, rep: 1...2, influence: InfluenceVector(work: 2, risk: 2), text: "You bought speed with energy your body still needed.", requirements: Requirement(values: [.any([.pressureAtLeast(.health, "body", .high), .pressureAtLeast(.cash, "workload", .high)])]), tags: ["Momentum+", "Health−"], beat: "Something moves. Your body keeps the receipt.", category: .health, isStaticCore: false),
        action(.planLowPressureNight, .love, "Plan a low-pressure night", "Make room to connect without demanding a big performance.", influence: InfluenceVector(family: 2, stability: 1), partnerEffect: PartnerEffect(bond: 3, resentment: -2), text: "You made time feel safe instead of making it impressive.", tags: ["Bond+", "Low pressure"], beat: "No grand plan. Just a little room together.", category: .relationship, isStaticCore: false, contextualOnly: true),
        action(.askPartnerForHelp, .love, "Ask them to take one thing off your plate", "Let a supportive partner carry one practical piece with you.", influence: InfluenceVector(family: 2, stability: 1), partnerEffect: PartnerEffect(bond: 2, resentment: -1), text: "You asked for help before exhaustion turned it into a fight.", tags: ["Bond+", "Workload−"], beat: "You hand over one thing you were trying to carry alone.", category: .relationship, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(career: .askPartnerForHelp)),
        action(.addressJealousy, .love, "Address the jealousy directly", "Name what happened without feeding another rumor.", influence: InfluenceVector(family: 1, risk: 1), text: "You made room for the actual conversation underneath the jealousy.", tags: ["Trust", "Direct"], beat: "You ask what they are afraid of losing.", category: .relationship, isStaticCore: false, contextualOnly: true),
        action(.askFamilyQuietly, .love, "Ask family for quiet help", "Ask someone who knows you to share part of the load.", influence: InfluenceVector(family: 2, stability: 1), text: "You asked for practical help without turning need into a spectacle.", tags: ["Care−", "Connection+"], beat: "You let someone close enough to help.", category: .family, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(family: .askFamilyQuietly)),
        action(.callChildWithoutAdvice, .love, "Call without advice", "Listen to an adult child who is finding their footing.", influence: InfluenceVector(family: 2), text: "You stayed curious long enough for them to tell you what they actually needed.", tags: ["Child bond+", "Listen"], beat: "You let the silence belong to them.", category: .family, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(family: .callChildWithoutAdvice)),
        action(.sendMoneyQuietly, .love, "Send money quietly", "Offer practical help without making their hard year public.", cash: (-500) ... (-500), influence: InfluenceVector(family: 2, stability: 1), text: "You helped without turning the transfer into a debt of gratitude.", tags: ["Cash−", "Child bond+"], beat: "The transfer arrives without a lecture.", category: .family, isStaticCore: false, contextualOnly: true, domainEffects: DomainActionEffects(family: .sendMoneyQuietly)),
        // Phase 6 — optional activity content; shared cadence owns the reward limits.
        action(.readForPleasure, .play, "Read for pleasure", "Spend some quiet time with a book.", school: 1...2, play: 2...4, text: "A good story made the room feel bigger.", category: .leisure, isStaticCore: false),
        action(.playVideoGames, .play, "Play video games", "Unwind with a few games.", play: 4...6, health: -1...0, text: "You got absorbed in a world that asked nothing of you.", category: .leisure, isStaticCore: false),
        action(.solvePuzzles, .play, "Solve puzzles", "Give your mind a small challenge.", school: 2...3, play: 1...3, text: "The last piece finally fit.", category: .leisure, isStaticCore: false),
        action(.watchMovieAtHome, .play, "Watch a movie at home", "Enjoy a low-cost evening in.", play: 3...5, health: 0...1, text: "For a while, the rest of the week could wait.", category: .leisure, isStaticCore: false),
        action(.attendSocialMeetup, .play, "Attend a social meetup", "Spend time around people with shared interests.", cash: -25 ... -10, love: 2...3, play: 2...4, text: "Conversation made an unfamiliar room feel less distant.", category: .leisure, isStaticCore: false),
        action(.playGroupGames, .play, "Play group games", "Enjoy a casual game with other people.", love: 1...3, play: 3...5, text: "The competition mattered less than the laughter.", category: .leisure, isStaticCore: false),
        action(.goWalking, .play, "Go for walks", "Make time for gentle movement.", play: 1...2, health: 2...4, text: "Fresh air and movement helped you reset.", category: .health, isStaticCore: false),
        action(.goRunning, .play, "Go running", "Trade effort for physical conditioning.", play: -1...1, health: 3...6, looks: 1...2, text: "You found a rhythm even when the effort got hard.", category: .health, isStaticCore: false),
        action(.liftWeights, .play, "Lift weights", "Build fitness through resistance exercise.", health: 3...5, looks: 1...3, text: "You worked steadily through another training session.", category: .health, isStaticCore: false),
        action(.practiceYoga, .play, "Practice yoga", "Make room for flexible, gentle movement.", play: 1...3, health: 2...4, text: "Slowing down helped you notice how tense you had become.", category: .health, isStaticCore: false),
        action(.meditate, .play, "Meditate", "Set aside quiet time to reset.", play: 1...2, health: 2...3, text: "You took a moment without demanding anything from it.", category: .health, isStaticCore: false),
        action(.drawAndPaint, .play, "Draw and paint", "Make something visual for yourself.", cash: -20 ... -5, play: 3...5, text: "A blank page became something only you could make.", category: .leisure, isStaticCore: false),
        action(.writeForFun, .play, "Write for fun", "Explore an idea through writing.", school: 1...3, play: 2...4, text: "Putting the idea into words made it feel real.", category: .leisure, isStaticCore: false),
        action(.takePhotos, .play, "Take photographs", "Look for something worth remembering.", love: 0...1, play: 3...5, text: "You paid closer attention to the ordinary world.", category: .leisure, isStaticCore: false),
        action(.playInstrument, .play, "Play an instrument", "Enjoy making music without a career commitment.", play: 3...5, health: 0...1, text: "You played for the pleasure of hearing something come together.", category: .leisure, isStaticCore: false),
        action(.learnLanguage, .play, "Study a language", "Practice vocabulary and conversation basics.", school: 2...4, play: -1...1, text: "A few unfamiliar words started to make sense.", category: .leisure, isStaticCore: false),
        action(.studyAtLibrary, .play, "Study at the library", "Use free resources to explore a topic.", school: 3...5, play: -1...0, text: "You left with a better question than the one you arrived with.", category: .leisure, isStaticCore: false),
        action(.takeOnlineWorkshop, .play, "Take an online workshop", "Spend money on a short, informal class.", school: 3...5, cash: -60 ... -30, play: 0...1, text: "You learned something practical, without earning a credential.", category: .leisure, isStaticCore: false),
        action(.watchDocumentary, .play, "Watch a documentary", "Learn about a subject through film.", school: 1...3, play: 2...3, text: "You came away seeing a familiar subject differently.", category: .leisure, isStaticCore: false),
        action(.goToCinema, .play, "Go to the cinema", "Pay for an evening at the movies.", cash: -30 ... -15, play: 5...7, text: "The big screen made the evening feel like an occasion.", category: .leisure, isStaticCore: false),
        action(.attendConcert, .play, "Attend a live concert", "Enjoy live music and a lively crowd.", cash: -120 ... -50, play: 6...8, health: -2...0, text: "The room came alive when the music started.", category: .leisure, isStaticCore: false),
        action(.visitMuseum, .play, "Visit a museum", "Spend a day exploring exhibits.", school: 2...3, cash: -30 ... -10, play: 3...5, text: "You wandered through stories from beyond your own life.", category: .leisure, isStaticCore: false),
        action(.takeDayTrip, .play, "Take a day trip", "Spend a little money exploring somewhere nearby.", cash: -120 ... -50, play: 5...8, health: -1...1, text: "A change of scenery made the usual routine feel less fixed.", category: .leisure, isStaticCore: false),
        action(.takeWeekendBreak, .play, "Take a weekend break", "Take a more expensive short escape.", cash: -550 ... -250, play: 7...10, health: 1...3, text: "A little distance helped you return with a clearer head.", requirements: Requirement(minimumAge: 18), category: .leisure, isStaticCore: false),
        action(.volunteerLocally, .play, "Volunteer locally", "Give time to a local cause.", love: 2...3, play: -1...1, rep: 1...2, text: "You put a few hours into something bigger than yourself.", category: .leisure, isStaticCore: false),
        action(.helpNeighborhood, .play, "Help with a cleanup", "Contribute effort to your neighborhood.", love: 1...2, health: -2 ... -1, rep: 2...3, text: "The space looked better because people showed up.", category: .leisure, isStaticCore: false),
        action(.donateToCause, .play, "Donate to a cause", "Set aside a modest gift for a cause you care about.", cash: -100 ... -50, love: 1...2, rep: 0...1, text: "You chose to let some of your money help elsewhere.", requirements: Requirement(minimumAge: 18), category: .leisure, isStaticCore: false),
        action(.getHaircut, .play, "Get a haircut", "Pay for a fresh haircut.", cash: -45 ... -20, play: 1...2, looks: 2...4, text: "A small change made getting ready feel different.", category: .leisure, isStaticCore: false),
        action(.personalCareRoutine, .play, "Personal care routine", "Spend time on ordinary grooming and care.", health: 1...2, looks: 1...2, text: "You made time for the little things you usually rush.", category: .leisure, isStaticCore: false),
        action(.refreshWardrobe, .play, "Refresh your wardrobe", "Spend money on a few everyday clothes.", cash: -180 ... -70, play: 2...3, looks: 2...4, text: "A few new pieces made your everyday routine feel fresh.", category: .leisure, isStaticCore: false)
    ]

    private static let byID: [ActionID: DomainAction] = {
        let indexed = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
        precondition(indexed.count == all.count, "DomainActionRegistry contains duplicate action IDs")
        precondition(Set(indexed.keys) == Set(ActionID.allCases), "DomainActionRegistry does not cover every ActionID")
        return indexed
    }()

    private static let byDomain: [Domain: [DomainAction]] =
        Dictionary(grouping: all, by: \.domain)

    static func action(for id: ActionID) -> DomainAction {
        guard let action = byID[id] else {
            preconditionFailure("Missing registered action: \(id.rawValue)")
        }
        return action
    }

    static func actions(in domain: Domain) -> [DomainAction] {
        byDomain[domain] ?? []
    }

    static func visibleActions(in domain: Domain, state: LifeState) -> [DomainAction] {
        actions(in: domain).filter {
            !$0.isContextualOnly && $0.id != .buyHome && $0.id != .sellOrDownsize
                && $0.requirements.isRelevant(in: state)
                && (state.lifeStage != .adolescence || isAdolescenceRelevant($0))
        }
    }

    static func isAdolescenceRelevant(_ action: DomainAction) -> Bool {
        if let entry = ActivityContentPack.entry(for: action.id) { return !entry.adultOnly }
        return [
            .focusGrades, .findYourPeople, .commitActivity, .helpAtHome,
            .chooseSchoolSport, .extraPractice, .filmStudy, .strengthWork,
            .playForCoach, .protectAthleteBody, .balanceSportsAndSchool,
            .reachOut, .seeFriends, .pursueHobby, .quietNight, .exercise, .rest
        ].contains(action.id)
    }

    static func staticCore(in domain: Domain) -> [DomainAction] {
        actions(in: domain).filter(\.isStaticCore)
    }

    private static func action(
        _ id: ActionID,
        _ domain: Domain,
        _ name: String,
        _ description: String,
        school: ClosedRange<Int> = 0...0,
        cash: ClosedRange<Int> = 0...0,
        love: ClosedRange<Int> = 0...0,
        play: ClosedRange<Int> = 0...0,
        health: ClosedRange<Int> = 0...0,
        looks: ClosedRange<Int> = 0...0,
        rep: ClosedRange<Int> = 0...0,
        influence: InfluenceVector = InfluenceVector(),
        partnerEffect: PartnerEffect = PartnerEffect(),
        text: String,
        requirements: Requirement = Requirement(),
        tags: [String] = [],
        beat: String = "",
        personalityBranches: [PersonalityBranch] = [],
        npcRole: NPCRole? = nil,
        npcBranches: [NPCPersonalityBranch] = [],
        category: ActionCategory? = nil,
        isStaticCore: Bool = true,
        contextualOnly: Bool = false,
        personalityImpulse: PersonalityImpulse? = nil,
        domainEffects: DomainActionEffects? = nil,
        cashSettlement: ActionCashSettlement? = nil
    ) -> DomainAction {
        DomainAction(
            id: id,
            domain: domain,
            category: category ?? defaultCategory(for: domain),
            name: name,
            shortDescription: description,
            requirements: requirements,
            effects: EffectRange(
                school: school,
                cash: cash,
                love: love,
                play: play,
                health: health,
                looks: looks,
                rep: rep,
                gainsPartner: id == .goOnDate,
                gainsJob: id == .applyForBetterWork
            ),
            influence: influence,
            partnerEffect: partnerEffect,
            narrative: text,
            isStaticCore: isStaticCore,
            isContextualOnly: contextualOnly,
            previewTags: tags,
            microBeat: beat.isEmpty ? text : beat,
            personalityBranches: personalityBranches,
            npcRole: npcRole,
            npcPersonalityBranches: npcBranches,
            personalityImpulse: personalityImpulse,
            domainEffects: domainEffects,
            cashSettlement: cashSettlement,
            decisionEffort: burnoutEffort(for: id, domain: domain, category: category ?? defaultCategory(for: domain))
        )
    }

    private static func burnoutEffort(for id: ActionID, domain: Domain, category: ActionCategory) -> BurnoutDecisionEffort? {
        let burnoutDomain: BurnoutDomain = switch category {
        case .career: .career
        case .education: .school
        case .relationship, .family: .relationships
        case .money: .finance
        case .housing: .assets
        case .health: .health
        case .leisure: .health
        }
        switch id {
        case .acceptOvertime, .skipSleepForWork, .pushThroughFaster, .trainHard, .workShift, .sideHustle, .extraPractice:
            return .stress(3, in: burnoutDomain)
        case .takeCareerLeave, .usePaidLeave, .takeSickDay, .mentalHealthDay, .rest, .quietNight,
             .planLowPressureNight, .delegateOneThing, .protectBoundaries, .protectSleepTonight:
            return .restore(3, in: burnoutDomain)
        default:
            return nil
        }
    }

    private static func defaultCategory(for domain: Domain) -> ActionCategory {
        switch domain {
        case .school: .career
        case .cash: .money
        case .love: .relationship
        case .play: .leisure
        case .health: .health
        }
    }

    private static func branch(_ id: String, _ flags: [PartnerFlag], bond: Int, resentment: Int, headline: String, narrative: String, hint: String) -> PersonalityBranch {
        PersonalityBranch(id: id, requiredFlags: flags, modifier: PartnerEffect(bond: bond, resentment: resentment), headline: headline, narrative: narrative, previewHint: hint, isLearned: false)
    }

    private static func learnedBranch(_ id: String, _ flag: PartnerFlag, bond: Int, resentment: Int, headline: String, narrative: String, hint: String) -> PersonalityBranch {
        PersonalityBranch(id: id, requiredFlags: [flag], modifier: PartnerEffect(bond: bond, resentment: resentment), headline: headline, narrative: narrative, previewHint: hint, isLearned: true)
    }

    private static func npcBranch(_ id: String, _ role: NPCRole, _ flags: [NPCFlag], school: Int = 0, cash: Int = 0, love: Int = 0, play: Int = 0, health: Int = 0, rep: Int = 0, rapport: Int, headline: String, narrative: String, hint: String) -> NPCPersonalityBranch {
        NPCPersonalityBranch(id: id, role: role, requiredFlags: flags, modifier: EffectRange(school: school...school, cash: cash...cash, love: love...love, play: play...play, health: health...health, rep: rep...rep), rapportDelta: rapport, headline: headline, narrative: narrative, previewHint: hint)
    }
}

// MARK: - Activities discovery (presentation only)

enum ActivityCategory: String, CaseIterable, Identifiable {
    case leisure, social, crime, wellness, creative, learning, income, outings, community, lifestyle, prison

    var id: String { rawValue }
    var title: String {
        switch self {
        case .leisure: "Leisure"
        case .social: "Social life"
        case .crime: "Crime & trouble"
        case .wellness: "Fitness & wellness"
        case .creative: "Creative pursuits"
        case .learning: "Learning & skills"
        case .income: "Side income"
        case .outings: "Travel & outings"
        case .community: "Community"
        case .lifestyle: "Lifestyle & care"
        case .prison: "Prison life"
        }
    }
    var symbol: String {
        switch self {
        case .leisure: "gamecontroller.fill"
        case .social: "person.2.fill"
        case .crime: "exclamationmark.shield.fill"
        case .wellness: "figure.run"
        case .creative: "paintpalette.fill"
        case .learning: "book.fill"
        case .income: "banknote.fill"
        case .outings: "map.fill"
        case .community: "hands.sparkles.fill"
        case .lifestyle: "sparkles"
        case .prison: "lock.fill"
        }
    }

    /// What the category contains. Cadence stays on each activity, not the tile.
    var blurb: String {
        switch self {
        case .leisure: "Games, reading and time off"
        case .social: "Friends and group plans"
        case .crime: "Independent crimes"
        case .wellness: "Exercise and sports"
        case .creative: "Music and art"
        case .learning: "Study and new skills"
        case .income: "Earn extra cash"
        case .outings: "Trips and nights out"
        case .community: "Help nearby"
        case .lifestyle: "Care and appearance"
        case .prison: "Life inside"
        }
    }
}

/// Authored content metadata; definitions remain in DomainActionRegistry.
enum ActivityContentPack {
    struct Entry {
        let id: ActionID
        let category: ActivityCategory
        let family: String
        var adultOnly = false
    }

    static let entries: [Entry] = [
        .init(id: .readForPleasure, category: .leisure, family: "recreation"),
        .init(id: .playVideoGames, category: .leisure, family: "recreation"),
        .init(id: .solvePuzzles, category: .leisure, family: "recreation"),
        .init(id: .watchMovieAtHome, category: .leisure, family: "recreation"),
        .init(id: .attendSocialMeetup, category: .social, family: "community"),
        .init(id: .playGroupGames, category: .social, family: "community"),
        .init(id: .goWalking, category: .wellness, family: "fitness"),
        .init(id: .goRunning, category: .wellness, family: "fitness"),
        .init(id: .liftWeights, category: .wellness, family: "fitness"),
        .init(id: .practiceYoga, category: .wellness, family: "fitness"),
        .init(id: .meditate, category: .wellness, family: "fitness"),
        .init(id: .drawAndPaint, category: .creative, family: "recreation"),
        .init(id: .writeForFun, category: .creative, family: "recreation"),
        .init(id: .takePhotos, category: .creative, family: "recreation"),
        .init(id: .playInstrument, category: .creative, family: "recreation"),
        .init(id: .learnLanguage, category: .learning, family: "learning"),
        .init(id: .studyAtLibrary, category: .learning, family: "learning"),
        .init(id: .takeOnlineWorkshop, category: .learning, family: "learning"),
        .init(id: .watchDocumentary, category: .learning, family: "learning"),
        .init(id: .goToCinema, category: .outings, family: "outing"),
        .init(id: .attendConcert, category: .outings, family: "outing"),
        .init(id: .visitMuseum, category: .outings, family: "outing"),
        .init(id: .takeDayTrip, category: .outings, family: "outing"),
        .init(id: .takeWeekendBreak, category: .outings, family: "outing", adultOnly: true),
        .init(id: .volunteerLocally, category: .community, family: "community"),
        .init(id: .helpNeighborhood, category: .community, family: "community"),
        .init(id: .donateToCause, category: .community, family: "community", adultOnly: true),
        .init(id: .getHaircut, category: .lifestyle, family: "care"),
        .init(id: .personalCareRoutine, category: .lifestyle, family: "care"),
        .init(id: .refreshWardrobe, category: .lifestyle, family: "care")
    ]
    private static let byID = Dictionary(uniqueKeysWithValues: entries.map { ($0.id, $0) })
    private static let byCategory = Dictionary(grouping: entries, by: \.category)
    private static let byFamily = Dictionary(grouping: entries, by: \.family).mapValues { $0.map(\.id) }
    static func entry(for id: ActionID) -> Entry? { byID[id] }
    static func ids(in category: ActivityCategory, state: LifeState) -> [ActionID] {
        (byCategory[category] ?? []).filter { !$0.adultOnly || state.character.age >= 18 }.map(\.id)
    }
    static func members(of family: String) -> [ActionID] { byFamily[family] ?? [] }
    static func priceLabel(for action: DomainAction) -> String? {
        guard entry(for: action.id) != nil, action.effects.cash.lowerBound < 0 else { return nil }
        let low = max(0, -action.effects.cash.upperBound)
        let high = -action.effects.cash.lowerBound
        return low == high ? MoneyText.exact(high) : "\(MoneyText.exact(low))–\(MoneyText.exact(high))"
    }
    static func requiresPreview(_ action: DomainAction) -> Bool {
        entry(for: action.id) != nil && action.effects.cash.lowerBound <= -250
    }
    static func lockReason(for action: DomainAction, in state: LifeState) -> String? {
        guard let entry = entry(for: action.id) else { return nil }
        guard !state.isGameOver, state.pendingEvent == nil else { return "Finish the current moment first" }
        guard !state.prison.isIncarcerated, state.recovery == nil else { return "Resolve your current restriction first" }
        if entry.adultOnly && state.character.age < 18 { return "Available at age 18" }
        if action.effects.cash.lowerBound < 0, state.cash < -action.effects.cash.lowerBound {
            return "Requires $\(-action.effects.cash.lowerBound)"
        }
        if [.goRunning, .liftWeights, .helpNeighborhood].contains(action.id), state.health.physicalWellbeing < 35 {
            return "Recover before strenuous activity"
        }
        return nil
    }
}

enum ActivityRoute: Hashable, Identifiable {
    case registered(ActionID)
    case criminalDetail, creativeDetail, prisonDetail, independentMusic, recreationalSport

    var id: String {
        switch self {
        case .registered(let action): action.rawValue
        case .criminalDetail: "criminal-detail"
        case .creativeDetail: "creative-detail"
        case .prisonDetail: "prison-detail"
        case .independentMusic: "independent-music"
        case .recreationalSport: "recreational-sport"
        }
    }

    var title: String {
        switch self {
        case .registered(let id): DomainActionRegistry.action(for: id).name
        case .criminalDetail: "Criminal activities & legal cases"
        case .creativeDetail: "Develop & release projects"
        case .prisonDetail: "Prison activities"
        case .independentMusic: "Make and share music"
        case .recreationalSport: "Play recreational sport"
        }
    }

    /// Only translates UI context; the simulator remains the authority on
    /// eligibility, state changes, and the action's existing repeat allowance.
    func request(focus: PersonReference? = nil) -> ActionRequest? {
        if self == .independentMusic { return .domain(.independentMusic) }
        if self == .recreationalSport { return .domain(.recreationalSport) }
        guard case .registered(let id) = self else { return nil }
        let target: PersonReference? = switch (id, focus) {
        case (.reachOut, .some(.partner)), (.goOnDate, .some(.partner)),
             (.seeFriends, .some(.partner)), (.familyDinner, .some(.partner)),
             (.party, .some(.partner)): .partner
        case (.reachOut, .some(.cast)), (.seeFriends, .some(.cast)): focus
        default: nil
        }
        return .registered(id, target: target)
    }
}

struct ActivityCategoryPage: Identifiable, Equatable {
    let category: ActivityCategory
    let routes: [ActivityRoute]
    var id: String { category.id }
}

/// Explicit cross-domain discovery catalog. Routes use canonical action IDs
/// and owner-defined costs, requirements, and settlement. Only chapter-relevant populated pages
/// are surfaced; unaffordable or spent actions retain their canonical locks.
enum ActivityCatalog {
    static func pages(in state: LifeState) -> [ActivityCategoryPage] {
        guard !state.isGameOver else { return [] }
        if state.prison.isIncarcerated {
            return [.init(category: .prison, routes: [.prisonDetail])]
        }
        if let recovery = state.recovery {
            guard recovery.kind == .health else { return [] }
            let routes = routes(in: .wellness, state: state).filter {
                guard case .registered(let id) = $0 else { return false }
                return [.exercise, .rest, .seekCare, .preventiveCare, .buildHealthyRoutine].contains(id)
            }
            return routes.isEmpty ? [] : [.init(category: .wellness, routes: routes)]
        }
        return ActivityCategory.allCases.compactMap { category in
            let routes = routes(in: category, state: state)
            return routes.isEmpty ? nil : ActivityCategoryPage(category: category, routes: routes)
        }
    }

    private static func routes(in category: ActivityCategory, state: LifeState) -> [ActivityRoute] {
        let ids: [ActionID]
        switch category {
        case .leisure: ids = [.pursueHobby, .quietNight]
        case .social: ids = [.seeFriends, .party, .familyDinner, .reachOut, .goOnDate, .findYourPeople, .joinClub]
        case .wellness: ids = [.exercise, .rest, .buildHealthyRoutine, .trainHard, .seekCare, .preventiveCare, .chooseSchoolSport, .extraPractice, .strengthWork, .protectAthleteBody]
        case .learning: ids = [.study, .attendClass, .focusGrades, .commitActivity, .skillCourse, .developSkill, .pursueCertification, .filmStudy, .applyToCollege, .returnToEducation, .networkContacts]
        case .income: ids = [.sideHustle] + (state.career.level.isEmployed ? [.workShift, .acceptOvertime] : [])
        case .creative:
            var routes: [ActivityRoute] = CreativeProjectKind.allCases.contains { CreativeProjectSystem.careerSupports($0, in: state) } ? [.creativeDetail] : []
            if state.character.age >= 18, state.career.specialCareerID != .performance { routes.append(.independentMusic) }
            return routes + ActivityContentPack.ids(in: .creative, state: state).map(ActivityRoute.registered)
        case .crime:
            return state.character.age >= 14 || !state.legal.cases.isEmpty ? [.criminalDetail] : []
        case .outings, .community, .lifestyle: ids = []
        case .prison: return []
        }
        var routes: [ActivityRoute] = (ids + ActivityContentPack.ids(in: category, state: state)).compactMap { id in
            let action = DomainActionRegistry.action(for: id)
            guard !action.isContextualOnly, action.requirements.isRelevant(in: state),
                  state.lifeStage != .adolescence || DomainActionRegistry.isAdolescenceRelevant(action) else { return nil }
            return .registered(id)
        }
        if category == .wellness, state.character.age >= 18 { routes.append(.recreationalSport) }
        return routes
    }
}
