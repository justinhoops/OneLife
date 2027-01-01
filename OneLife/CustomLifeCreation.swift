import SwiftUI

/// Ephemeral setup choices. Nothing is persisted until the start screen commits
/// the exact preview it displays. One seed is retained for the entire draft.
struct CustomLifeDraft: Equatable {
    var name: String
    var origin: OriginPreset
    var context: StartingContext
    var definingTrait: PersonalityFlag
    var talent: SpecialTalent?
    var surname: String
    var gender: CharacterGender?
    var household: StartingHouseholdKind?
    var birthplace: CityID?
    var appearance: AppearanceSelection
    let seed: UInt64

    init(name: String = "", origin: OriginPreset = .balanced,
         context: StartingContext = .ordinary, definingTrait: PersonalityFlag = .adaptable,
         talent: SpecialTalent? = nil, surname: String = "", gender: CharacterGender? = nil,
         household: StartingHouseholdKind? = nil, birthplace: CityID? = nil, appearance: AppearanceSelection = .init(), seed: UInt64 = UInt64.random(in: 1...UInt64.max)) {
        self.name = name
        self.origin = origin
        self.context = context
        self.definingTrait = definingTrait
        self.talent = talent
        self.surname = surname
        self.gender = gender
        self.household = household
        self.birthplace = birthplace
        self.appearance = appearance
        self.seed = seed
    }

    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var canBegin: Bool { !trimmedName.isEmpty }

    var preview: LifeGenerationPreview {
        LifeGenerationSystem.customPreview(
            name: trimmedName, seed: seed, origin: origin, context: context,
            definingTrait: definingTrait, talent: talent, surname: surname, gender: gender, household: household, birthplace: birthplace, appearance: appearance
        )
    }
}

enum CustomLifeSection: String, CaseIterable, Identifiable {
    case identity, background, birthplace, household, personality, talent
    var id: String { rawValue }

    var title: String {
        switch self {
        case .identity: "Surname & gender"
        case .background: "Background"
        case .birthplace: "Birthplace"
        case .household: "Household"
        case .personality: "Personality"
        case .talent: "Natural talent"
        }
    }

    var symbol: String {
        switch self {
        case .identity: "person.crop.rectangle"
        case .background: "house"
        case .birthplace: "mappin.and.ellipse"
        case .household: "person.2"
        case .personality: "person.text.rectangle"
        case .talent: "sparkles"
        }
    }

    func summary(for draft: CustomLifeDraft) -> String {
        switch self {
        case .identity:
            let surname = draft.surname.trimmingCharacters(in: .whitespacesAndNewlines)
            return "\(surname.isEmpty ? CharacterIdentitySystem.surname(seed: draft.seed) : surname) · \((draft.gender ?? CharacterIdentitySystem.gender(seed: draft.seed)).title)"
        case .background:
            return "\(draft.context.title) · \(draft.origin.title)"
        case .birthplace:
            return (draft.birthplace ?? WorldSystem.generatedBirthplace(runSeed: draft.seed)).summary
        case .household:
            return draft.household?.title ?? "Automatic"
        case .personality: return draft.definingTrait.title
        case .talent: return draft.talent?.title ?? "None"
        }
    }
}

/// Quick editor: one inline identity field, one generated snapshot, six
/// contextual editors. The full dossier is a separate, optional review.
struct CustomLifeCreationView: View {
    @Binding var draft: CustomLifeDraft
    let preview: LifeGenerationPreview
    let edit: (CustomLifeSection) -> Void
    let review: () -> Void
    @FocusState private var nameFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 7) {
                Text("Identity").font(.headline).accessibilityAddTraits(.isHeader)
                TextField("First name", text: $draft.name)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.words)
                    .submitLabel(.done)
                    .focused($nameFocused)
                    .onSubmit { nameFocused = false }
                    .accessibilityIdentifier("Your name")
                if !draft.canBegin {
                    Text("Enter a name to begin.")
                        .font(.caption).foregroundStyle(DossierTheme.muted)
                }
            }

            LifeCreationQuickPreview(preview: preview)

            ForEach(CustomLifeSection.allCases) { section in
                sectionRow(section)
            }
            Button {
                nameFocused = false
                review()
            } label: {
                HStack {
                    Image(systemName: "doc.text").accessibilityHidden(true)
                    Text("Review full life")
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption.weight(.semibold)).accessibilityHidden(true)
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(DossierTheme.teal)
                .padding(.vertical, 10)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("Review Custom Life")
        }
        .padding(14)
        .gameSurface()
    }

    private func sectionSummary(_ section: CustomLifeSection) -> String {
        if section == .household, let kind = preview.state.family.startingHousehold { return kind.title }
        return section.summary(for: draft)
    }

    private func sectionRow(_ section: CustomLifeSection) -> some View {
        Button {
            nameFocused = false
            edit(section)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: section.symbol)
                    .frame(width: 25)
                    .foregroundStyle(DossierTheme.teal)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(section.title).font(.subheadline.weight(.semibold))
                    Text(sectionSummary(section))
                        .font(.caption).foregroundStyle(DossierTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(DossierTheme.muted)
                    .accessibilityHidden(true)
            }
            .padding(10)
            .frame(minHeight: 44)
            .background(DossierTheme.paper, in: RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(section.title)
        .accessibilityValue(sectionSummary(section))
        .accessibilityIdentifier("Custom Life Section \(section.title)")
    }
}

struct LifeCreationQuickPreview: View {
    let preview: LifeGenerationPreview
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                PortraitPlaceholder(diameter: 48, appearance: preview.state.character.appearance, age: preview.state.character.age)
                VStack(alignment: .leading, spacing: 3) {
                    Text(preview.state.character.displayName.isEmpty ? "Your character" : preview.state.character.displayName)
                        .font(.system(.title3, design: .serif).weight(.bold))
                        .accessibilityIdentifier("Life Preview Name")
                    Text("Age \(preview.state.character.age) · \(preview.state.character.gender?.title ?? "Unspecified")")
                        .font(.caption)
                    Text(preview.state.personality.identitySignature.title)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(DossierTheme.brandGold)
                }
                Spacer(minLength: 0)
            }
            Divider().overlay(DossierTheme.onDark.opacity(0.2))
            metricStrip
            if let place = preview.state.world.birthplace {
                Text("\(place.summary) · \(preview.state.education.schoolEnvironment.title) school")
                    .font(.caption)
                    .accessibilityIdentifier("Starting Geography Summary")
            }
            if let household = preview.state.family.startingHousehold {
                Text(household.title + " · " + preview.state.family.startingSiblingSummary)
                    .font(.caption)
                    .accessibilityIdentifier("Starting Household Summary")
            }
        }
        .foregroundStyle(DossierTheme.onDark)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DossierTheme.profile, in: RoundedRectangle(cornerRadius: DossierTheme.radius))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Custom Life Live Preview")
    }

    private var metricStrip: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        return layout {
            metric("Health", value: "\(preview.state.stats.health)%")
            metric("Smart", value: "\(preview.state.stats.school)%")
            metric("Cash", value: preview.state.cash.formatted(.currency(code: "USD").precision(.fractionLength(0))))
        }
    }

    private func metric(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption)
            Text(value).font(.headline).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(value)
        .accessibilityIdentifier("Custom Life Preview \(title)")
    }
}

/// Changes are staged until Apply; cancelling or swiping the sheet away leaves
/// the original draft untouched. The editor preview is generated from the staged choices.
struct CustomLifeSectionEditor: View {
    let section: CustomLifeSection
    @Binding var draft: CustomLifeDraft
    @State private var working: CustomLifeDraft
    @State private var citySearch = ""
    @FocusState private var searchingCities: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(section: CustomLifeSection, draft: Binding<CustomLifeDraft>) {
        self.section = section
        _draft = draft
        _working = State(initialValue: draft.wrappedValue)
    }

    var body: some View {
        let preview = working.preview
        NavigationStack {
            VStack(spacing: 0) {
                if !dynamicTypeSize.isAccessibilitySize {
                    editorPreview(preview)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        if dynamicTypeSize.isAccessibilitySize {
                            editorPreview(preview)
                        }
                        options(preview)
                    }
                    .padding(16)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                }
            }
            .background(DossierTheme.paper)
            .navigationTitle(section.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .accessibilityIdentifier("Cancel Custom Life Edit")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        draft = working
                        dismiss()
                    }
                    .accessibilityIdentifier("Apply Custom Life Edit")
                }
            }
        }
        .foregroundStyle(DossierTheme.ink)
        .environment(\.dossierStyle, true)
        .tint(DossierTheme.teal)
    }

    @ViewBuilder
    private func editorPreview(_ preview: LifeGenerationPreview) -> some View {
        if section == .birthplace, let city = preview.state.world.birthplace {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(city.summary).font(DossierTheme.chapter)
                    Text(city.tradeoffs).font(.subheadline).accessibilityIdentifier("Birthplace Impact")
                    if let market = city.jobMarket {
                        Text("In demand · \(market.lead.title) (\(market.lead.track.title))")
                            .font(.caption.weight(.semibold))
                            .accessibilityIdentifier("Birthplace Career Demand")
                    }
                    RegionalCostLine(world: preview.state.world)
                    Text(city.settlement.title + " · " + preview.state.education.schoolEnvironment.title + " high school")
                        .font(.caption).foregroundStyle(DossierTheme.brandGold)
                }
                .foregroundStyle(DossierTheme.onDark)
                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .background(DossierTheme.profile, in: RoundedRectangle(cornerRadius: DossierTheme.radius))

                HStack {
                    Image(systemName: "magnifyingglass").accessibilityHidden(true)
                    TextField("Search city or state", text: $citySearch)
                        .focused($searchingCities)
                        .autocorrectionDisabled()
                        .submitLabel(.search)
                        .onSubmit { searchingCities = false }
                        .accessibilityIdentifier("City Search")
                    if !citySearch.isEmpty {
                        Button { citySearch = "" } label: {
                            Image(systemName: "xmark.circle.fill").frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Clear city search")
                    }
                }
                .padding(.horizontal, 12).frame(minHeight: 46)
                .background(DossierTheme.surface, in: RoundedRectangle(cornerRadius: 10))
            }
            .frame(maxWidth: 560)
        } else {
            LifeCreationQuickPreview(preview: preview)
        }
    }

    @ViewBuilder
    private func options(_ preview: LifeGenerationPreview) -> some View {
        switch section {
        case .identity:
            Text("Surname").font(.headline).accessibilityAddTraits(.isHeader)
            TextField("Auto: " + CharacterIdentitySystem.surname(seed: working.seed), text: $working.surname)
                .textFieldStyle(.roundedBorder)
                .textInputAutocapitalization(.words)
                .accessibilityIdentifier("Custom Life Surname")
            Text("Leave blank for the generated surname.")
                .font(.caption).foregroundStyle(DossierTheme.muted)
            Text("Gender").font(.headline).accessibilityAddTraits(.isHeader)
            option("Automatic", detail: "Use the seed's generated identity.", identifier: "Gender Automatic", selected: working.gender == nil) {
                working.gender = nil
            }
            ForEach(CharacterGender.allCases) { gender in
                option(gender.title, detail: "Identity only; no stat changes.", identifier: "Gender \(gender.title)",
                       selected: working.gender == gender) { working.gender = gender }
            }
        case .birthplace:
            let matches = GeographyCatalog.matching(citySearch)
            if citySearch.isEmpty {
                option("Automatic", detail: "Use the generated birthplace.", identifier: "Birthplace Automatic",
                       selected: working.birthplace == nil) {
                    working.birthplace = nil
                    searchingCities = false
                }
            }
            if matches.isEmpty {
                Text("No matching cities. Try a state name or abbreviation.")
                    .font(.subheadline).foregroundStyle(DossierTheme.muted)
            }
            ForEach(matches) { city in
                option(city.summary, detail: city.definition.detail,
                       identifier: "Birthplace \(city.rawValue)", selected: working.birthplace == city) {
                    working.birthplace = city
                    searchingCities = false
                }
            }
        case .household:
            option("Automatic", detail: "Let the seed determine your household.", identifier: "Household Automatic",
                   selected: working.household == nil) { working.household = nil }
            ForEach(StartingHouseholdKind.allCases) { kind in
                option(kind.title, detail: kind.detail, identifier: "Household \(kind.rawValue)",
                       selected: working.household == kind) { working.household = kind }
            }
            StartingHouseholdPreview(family: preview.state.family)
        case .background:
            Text("Starting context").font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(StartingContext.allCases) { context in
                option(context.title, detail: contextDescription(context), identifier: "Context \(context.title)",
                       selected: working.context == context) { working.context = context }
            }
            Text("Starting point").font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(OriginPreset.allCases) { origin in
                option(origin.title, detail: origin.detail, identifier: "Origin \(origin.title)",
                       selected: working.origin == origin) { working.origin = origin }
            }
        case .personality:
            ForEach(PersonalityFlag.allCases) { trait in
                option(trait.title, detail: "\(trait.strategicHelp)\nTradeoff: \(trait.strategicStrain)",
                       identifier: "Trait \(trait.title)", selected: working.definingTrait == trait) {
                    working.definingTrait = trait
                }
            }
        case .talent:
            option("None", detail: "No special edge.", identifier: "Talent None", selected: working.talent == nil) {
                working.talent = nil
            }
            ForEach(SpecialTalent.allCases) { talent in
                option(talent.title, detail: talent.detail, identifier: "Talent \(talent.title)",
                       selected: working.talent == talent) { working.talent = talent }
            }
        }
    }

    private func option(_ title: String, detail: String, identifier: String, selected: Bool,
                        action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected ? DossierTheme.teal : DossierTheme.muted)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.subheadline.weight(.semibold))
                    Text(detail).font(.caption).foregroundStyle(DossierTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(minHeight: 44, alignment: .leading)
            .background(selected ? DossierTheme.tealWash : DossierTheme.surface,
                        in: RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func contextDescription(_ context: StartingContext) -> String {
        switch context {
        case .supported: "More savings · less earned reputation"
        case .ordinary: "No strong advantage · no special protection"
        case .precarious: "Less cash · sharper resourcefulness"
        }
    }
}

struct StartingHouseholdPreview: View {
    let family: FamilyState
    @State private var expanded = false

    var body: some View {
        if let kind = family.startingHousehold {
            DisclosureGroup(isExpanded: $expanded) {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(family.startingMembers) { contact in
                        if let member = contact.startingMember {
                            HStack(alignment: .top, spacing: 10) {
                                PortraitPlaceholder(diameter: 38, appearance: contact.appearance, age: member.ageAtStart)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(contact.name).font(.subheadline.weight(.semibold))
                                    Text("\(contact.relationshipTitle) · Age \(member.ageAtStart)")
                                        .font(.caption).foregroundStyle(DossierTheme.muted)
                                    Text(member.livedAtHome ? "Lives with you" : "Lives elsewhere")
                                        .font(.caption).foregroundStyle(DossierTheme.muted)
                                    if let appearance = contact.appearance {
                                        Text("\(appearance.dna.head.title) face · \(appearance.dna.irisColor.title) eyes")
                                            .font(.caption).foregroundStyle(DossierTheme.muted)
                                    }
                                }
                                Spacer(minLength: 0)
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("Starting Family Member " + contact.id)
                        }
                    }
                }
                .padding(.top, 8)
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Starting household").font(.subheadline.weight(.semibold))
                    Text("\(kind.title) · \(family.startingSiblingSummary) · \(family.startingMembers.filter { $0.startingMember?.livedAtHome == true }.count) at home")
                        .font(.caption).foregroundStyle(DossierTheme.muted)
                }
                .frame(minHeight: 44, alignment: .leading)
            }
            .accessibilityIdentifier("Starting Household Details")
        }
    }
}

#if DEBUG
#Preview("Custom life · Empty draft") {
    ScrollView {
        let draft = CustomLifeDraft(seed: 42_424)
        CustomLifeCreationView(draft: .constant(draft), preview: draft.preview,
                               edit: { _ in }, review: {})
            .padding()
    }
    .background(DossierTheme.paper)
    .environment(\.dossierStyle, true)
}

#Preview("Custom life · Background editor") {
    CustomLifeSectionEditor(section: .background, draft: .constant(CustomLifeDraft(name: "Jordan", origin: .academic, seed: 42_424)))
        .preferredColorScheme(.dark)
}
#endif
