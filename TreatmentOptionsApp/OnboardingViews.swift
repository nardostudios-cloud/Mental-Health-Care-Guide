//
//  OnboardingViews.swift
//  Treatment Options App
//
//  Interactive onboarding: path picker (Option 3) + optional personalize flow (Option 1).
//

import SwiftUI

extension Notification.Name {
    static let resetGuidedSetup = Notification.Name("resetGuidedSetup")
}

// MARK: - Launch Path (Option 3: How would you like to start?)

enum LaunchPath: String, CaseIterable, Identifiable {
    case bySymptom = "bySymptom"
    case byTreatmentType = "byTreatmentType"
    case needHelpNow = "needHelpNow"
    case browse = "browse"
    
    var id: String { rawValue }
    
    var title: String {
        switch self {
        case .bySymptom: return "By what I'm experiencing"
        case .byTreatmentType: return "By type of treatment"
        case .needHelpNow: return "I need help now"
        case .browse: return "Just look around"
        }
    }
    
    var subtitle: String {
        switch self {
        case .bySymptom: return "Explore options by symptom or concern"
        case .byTreatmentType: return "Therapy, medication, and more"
        case .needHelpNow: return "Crisis resources and support"
        case .browse: return "Browse everything at your own pace"
        }
    }
    
    var icon: String {
        switch self {
        case .bySymptom: return "heart.text.square.fill"
        case .byTreatmentType: return "square.grid.2x2.fill"
        case .needHelpNow: return "heart.circle.fill"
        case .browse: return "sparkles"
        }
    }
    
    var accentColor: Color {
        switch self {
        case .bySymptom: return AppColors.sage
        case .byTreatmentType: return AppColors.warmTaupe
        case .needHelpNow: return Color.red.opacity(0.85)
        case .browse: return AppColors.terracotta
        }
    }
}

// MARK: - Onboarding Storage (UserDefaults)

struct OnboardingStorage {
    private static let defaults = UserDefaults.standard
    
    private enum Keys {
        static let onboardingCompleted = "onboardingCompleted"
        static let launchPath = "launchPath"
        static let preferredLaunchPath = "preferredLaunchPath"
        static let personalizationCompleted = "personalizationCompleted"
        static let primaryGoal = "primaryGoal"
        static let symptomFocus = "symptomFocus"
        static let exploreStyle = "exploreStyle"
    }
    
    static var hasCompletedOnboarding: Bool {
        get { defaults.bool(forKey: Keys.onboardingCompleted) }
        set { defaults.set(newValue, forKey: Keys.onboardingCompleted) }
    }
    
    static var pendingLaunchPath: LaunchPath? {
        get {
            guard let raw = defaults.string(forKey: Keys.launchPath) else { return nil }
            return LaunchPath(rawValue: raw)
        }
        set {
            if let path = newValue {
                defaults.set(path.rawValue, forKey: Keys.launchPath)
            } else {
                defaults.removeObject(forKey: Keys.launchPath)
            }
        }
    }

    static var preferredLaunchPath: LaunchPath? {
        get {
            guard let raw = defaults.string(forKey: Keys.preferredLaunchPath) else { return nil }
            return LaunchPath(rawValue: raw)
        }
        set {
            if let path = newValue {
                defaults.set(path.rawValue, forKey: Keys.preferredLaunchPath)
            } else {
                defaults.removeObject(forKey: Keys.preferredLaunchPath)
            }
        }
    }
    
    static var hasCompletedPersonalization: Bool {
        get { defaults.bool(forKey: Keys.personalizationCompleted) }
        set { defaults.set(newValue, forKey: Keys.personalizationCompleted) }
    }
    
    static var primaryGoal: String? {
        get { defaults.string(forKey: Keys.primaryGoal) }
        set { defaults.set(newValue, forKey: Keys.primaryGoal) }
    }
    
    static var symptomFocus: String? {
        get { defaults.string(forKey: Keys.symptomFocus) }
        set { defaults.set(newValue, forKey: Keys.symptomFocus) }
    }
    
    static var exploreStyle: String? {
        get { defaults.string(forKey: Keys.exploreStyle) }
        set { defaults.set(newValue, forKey: Keys.exploreStyle) }
    }

    static func resetGuidedSetup() {
        hasCompletedOnboarding = false
        pendingLaunchPath = nil
        preferredLaunchPath = nil
        hasCompletedPersonalization = false
        primaryGoal = nil
        symptomFocus = nil
        exploreStyle = nil
    }
}

// MARK: - Onboarding View (Path Picker — Option 3)
// Use onPathSelected so the same view works at first launch and when changing choice from Home.

struct OnboardingView: View {
    /// Called when the user picks a path. Caller can update storage and/or dismiss and open the right screen.
    var onPathSelected: (LaunchPath) -> Void
    
    @State private var selectedPath: LaunchPath?
    @State private var animateCards = false
    
    var body: some View {
        ZStack {
            AppColors.backgroundGradient
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 28) {
                    // Header
                    VStack(spacing: 12) {
                        Text("How would you like to start?")
                            .font(AppTypography.displaySmall)
                            .foregroundColor(AppColors.textPrimary)
                            .multilineTextAlignment(.center)
                        
                        Text("Choose where to begin and we'll remember it as your default start screen. You can change it anytime from the home screen.")
                            .font(AppTypography.body)
                            .foregroundColor(AppColors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .padding(.top, 40)
                    .padding(.bottom, 8)
                    
                    // Path options
                    VStack(spacing: 14) {
                        ForEach(LaunchPath.allCases) { path in
                            pathButton(path)
                        }
                    }
                    .padding(.horizontal, AppSpacing.screenHorizontal)
                    .opacity(animateCards ? 1 : 0)
                    .offset(y: animateCards ? 0 : 20)
                    
                    Spacer(minLength: 40)
                }
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                animateCards = true
            }
        }
    }
    
    private func pathButton(_ path: LaunchPath) -> some View {
        Button(action: {
            HapticManager.primaryAction()
            selectedPath = path
            onPathSelected(path)
        }) {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(path.accentColor.opacity(0.2))
                        .frame(width: 48, height: 48)
                    Image(systemName: path.icon)
                        .font(.system(size: 22, weight: .medium))
                        .foregroundColor(path.accentColor)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(path.title)
                        .font(AppTypography.title)
                        .foregroundColor(AppColors.textPrimary)
                    Text(path.subtitle)
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textSecondary)
                }
                
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(AppColors.textTertiary)
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.card)
                    .fill(AppColors.cardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.card)
                            .stroke(path.accentColor.opacity(0.3), lineWidth: 1)
                    )
            )
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(PressableButtonStyle(scaleAmount: 0.98))
    }
}

// MARK: - Personalize Options (Option 1 data)

enum PrimaryGoal: String, CaseIterable, Identifiable {
    case forMyself = "forMyself"
    case forSomeoneElse = "forSomeoneElse"
    case preparingForVisit = "preparingForVisit"
    case justLearning = "justLearning"
    case crisis = "crisis"
    
    var id: String { rawValue }
    var label: String {
        switch self {
        case .forMyself: return "Guidance for myself"
        case .forSomeoneElse: return "Supporting a family member or friend"
        case .preparingForVisit: return "Preparing for a care visit"
        case .justLearning: return "Learning the basics"
        case .crisis: return "I need support now"
        }
    }
}

enum SymptomFocusOption: String, CaseIterable, Identifiable {
    case depression = "depression"
    case anxiety = "anxiety"
    case trauma = "trauma"
    case sleep = "sleep"
    case mood = "mood"
    case stress = "stress"
    case notSure = "notSure"
    
    var id: String { rawValue }
    var label: String {
        switch self {
        case .depression: return "Depression"
        case .anxiety: return "Anxiety"
        case .trauma: return "Trauma & PTSD"
        case .sleep: return "Sleep"
        case .mood: return "Mood"
        case .stress: return "Stress"
        case .notSure: return "Not sure yet"
        }
    }
}

enum ExploreStyleOption: String, CaseIterable, Identifiable {
    case byType = "byType"
    case bySymptom = "bySymptom"
    case browse = "browse"
    
    var id: String { rawValue }
    var label: String {
        switch self {
        case .byType: return "View treatment types"
        case .bySymptom: return "View symptom guidance"
        case .browse: return "Stay on this screen"
        }
    }
}

struct PersonalizationSelection {
    let goal: PrimaryGoal?
    let focus: SymptomFocusOption?
    let style: ExploreStyleOption?
}

// MARK: - Personalize View (Optional 2–3 questions — Option 1)

struct PersonalizeView: View {
    @Binding var isPresented: Bool
    /// When provided, called with the user's saved personalization choices when they tap Done.
    var onDone: ((PersonalizationSelection) -> Void)? = nil
    
    @State private var step = 1
    @State private var selectedGoal: PrimaryGoal?
    @State private var selectedFocus: SymptomFocusOption?
    @State private var selectedStyle: ExploreStyleOption?
    
    private let totalSteps = 3
    
    var body: some View {
        NavigationView {
            ZStack {
                AppColors.backgroundGradient
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Progress
                    HStack(spacing: 6) {
                        ForEach(1...totalSteps, id: \.self) { i in
                            Capsule()
                                .fill(i <= step ? AppColors.sage : AppColors.border)
                                .frame(height: 4)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    .padding(.bottom, 24)
                    
                    switch step {
                    case 1:
                        stepOneContent
                    case 2:
                        stepTwoContent
                    case 3:
                        stepThreeContent
                    default:
                        stepOneContent
                    }
                    
                    Spacer(minLength: 24)
                    
                    // Next / Done
                    Button(action: advanceOrDone) {
                        Text(step == totalSteps ? "Done" : "Continue")
                            .font(AppTypography.button)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                LinearGradient(
                                    colors: [AppColors.warmBrown, AppColors.warmBrownDark],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(14)
                    }
                    .buttonStyle(PressableButtonStyle(scaleAmount: 0.98))
                    .padding(.horizontal, AppSpacing.screenHorizontal)
                    .padding(.bottom, 32)
                    .disabled(!canAdvance)
                    .opacity(canAdvance ? 1 : 0.5)
                }
            }
            .navigationTitle("Guided Recommendations")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Skip") {
                        HapticManager.buttonTap()
                        isPresented = false
                    }
                    .foregroundColor(AppColors.textSecondary)
                }
            }
        }
        .onAppear {
            selectedGoal = PrimaryGoal(rawValue: OnboardingStorage.primaryGoal ?? "")
            selectedFocus = SymptomFocusOption(rawValue: OnboardingStorage.symptomFocus ?? "")
            selectedStyle = ExploreStyleOption(rawValue: OnboardingStorage.exploreStyle ?? "")
        }
    }
    
    private var canAdvance: Bool {
        switch step {
        case 1: return selectedGoal != nil
        case 2: return selectedFocus != nil
        case 3: return selectedStyle != nil
        default: return false
        }
    }
    
    private func advanceOrDone() {
        HapticManager.primaryAction()
        if step < totalSteps {
            withAnimation(.easeInOut(duration: 0.25)) { step += 1 }
        } else {
            saveAndDismiss()
        }
    }
    
    private func saveAndDismiss() {
        OnboardingStorage.primaryGoal = selectedGoal?.rawValue
        OnboardingStorage.symptomFocus = selectedFocus?.rawValue
        OnboardingStorage.exploreStyle = selectedStyle?.rawValue
        OnboardingStorage.hasCompletedPersonalization = true
        onDone?(
            PersonalizationSelection(
                goal: selectedGoal,
                focus: selectedFocus,
                style: selectedStyle
            )
        )
        isPresented = false
    }
    
    private var stepOneContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("What would be most helpful today?")
                .font(AppTypography.headline)
                .foregroundColor(AppColors.textPrimary)

            Text("We'll use this to guide your next screen and tailor the framing of the information.")
                .font(AppTypography.body)
                .foregroundColor(AppColors.textSecondary)
            
            VStack(spacing: 10) {
                ForEach(PrimaryGoal.allCases) { goal in
                    optionButton(
                        title: goal.label,
                        isSelected: selectedGoal == goal,
                        accent: AppColors.sage
                    ) {
                        selectedGoal = goal
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, AppSpacing.screenHorizontal)
    }
    
    private var stepTwoContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("What would you like to focus on?")
                .font(AppTypography.headline)
                .foregroundColor(AppColors.textPrimary)

            Text("Choose the area you want to explore so we can open the most relevant guidance.")
                .font(AppTypography.body)
                .foregroundColor(AppColors.textSecondary)
            
            VStack(spacing: 10) {
                ForEach(SymptomFocusOption.allCases) { focus in
                    optionButton(
                        title: focus.label,
                        isSelected: selectedFocus == focus,
                        accent: AppColors.warmTaupe
                    ) {
                        selectedFocus = focus
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, AppSpacing.screenHorizontal)
    }
    
    private var stepThreeContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("How would you like this presented?")
                .font(AppTypography.headline)
                .foregroundColor(AppColors.textPrimary)

            Text("Choose whether to view symptom guidance, treatment types, or remain on your current screen.")
                .font(AppTypography.body)
                .foregroundColor(AppColors.textSecondary)
            
            VStack(spacing: 10) {
                ForEach(ExploreStyleOption.allCases) { style in
                    optionButton(
                        title: style.label,
                        isSelected: selectedStyle == style,
                        accent: AppColors.terracotta
                    ) {
                        selectedStyle = style
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, AppSpacing.screenHorizontal)
    }
    
    private func optionButton(title: String, isSelected: Bool, accent: Color, action: @escaping () -> Void) -> some View {
        Button(action: {
            HapticManager.buttonTap()
            action()
        }) {
            HStack {
                Text(title)
                    .font(AppTypography.body)
                    .foregroundColor(AppColors.textPrimary)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(accent)
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? accent.opacity(0.12) : AppColors.cardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? accent : AppColors.border, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(PressableButtonStyle(scaleAmount: 0.99))
    }
}
