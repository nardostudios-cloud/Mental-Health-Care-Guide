
//
//  TreatmentOptionsAppApp.swift
//  Treatment Options App
//
//  Complete standalone app for browsing mental health care options
//  Includes: All treatment options, detail views, provider search, and emergency resources
//
//  Created: December 2024
//  Theme: Soft Organic - Warm, spa-like, approachable
//

import SwiftUI
import UIKit
import Combine

// MARK: - App Configuration

/// Set to `false` when ready for production launch
/// When `true`, emergency calls will show an alert instead of making actual calls
let DEMO_MODE_ENABLED = false


// MARK: - App Entry Point

@main
struct TreatmentOptionsAppApp: App {
    var body: some Scene {
        WindowGroup {
            LaunchScreenCoordinator()
        }
    }
}

// MARK: - Launch Screen Coordinator

private enum AppLaunchPhase {
    case launch
    case onboarding
    case main
}

struct LaunchScreenCoordinator: View {
    @State private var phase: AppLaunchPhase = .launch
    
    var body: some View {
        Group {
            switch phase {
            case .launch:
                LaunchScreenView()
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
                            withAnimation(.easeOut(duration: 0.3)) {
                                phase = OnboardingStorage.hasCompletedOnboarding ? .main : .onboarding
                            }
                        }
                    }
            case .onboarding:
                OnboardingView(onPathSelected: { path in
                    OnboardingStorage.hasCompletedOnboarding = true
                    OnboardingStorage.preferredLaunchPath = path
                    OnboardingStorage.pendingLaunchPath = path
                    withAnimation(.easeOut(duration: 0.3)) {
                        phase = .main
                    }
                })
            case .main:
                HomeView()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .resetGuidedSetup)) { _ in
            withAnimation(.easeOut(duration: 0.25)) {
                phase = .onboarding
            }
        }
    }
}

// MARK: - Home View

struct HomeView: View {
    @State private var showAllTreatmentOptions = false
    @StateObject private var favoritesManager = FavoritesManager.shared
    @State private var showSavedTreatments = false
    @State private var showPrivacyPolicy = false
    @State private var showTreatmentCategories = false
    @State private var showSymptomDomains = false
    @State private var showFindProvider = false
    @State private var showCrisisResources = false
    @State private var showPersonalize = false
    @State private var showPathPickerSheet = false
    @State private var categoryButtonsVisible = false
    @State private var selectedCategory: TreatmentCategory?
    @State private var selectedDomain: SymptomDomain?
    @State private var selectedTreatmentTypesDomain: SymptomDomain?
    @State private var selectedDomainGoalContext: PrimaryGoal?
    @State private var selectedTreatmentTypesGoalContext: PrimaryGoal?
    @State private var hasHandledInitialRoute = false
    @AppStorage("personalizationCompleted") private var personalizationCompleted = false
    
    var body: some View {
        NavigationView {
            ZStack {
                // Soft organic gradient background
                AppColors.backgroundGradient
                    .ignoresSafeArea()
                
                // Subtle organic background shapes
                GeometryReader { geometry in
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [AppColors.sage.opacity(0.12), Color.clear],
                                center: .center,
                                startRadius: 0,
                                endRadius: 150
                            )
                        )
                        .frame(width: 300, height: 300)
                        .position(x: geometry.size.width + 50, y: 100)
                        .blur(radius: 40)
                    
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [AppColors.warmTaupe.opacity(0.1), Color.clear],
                                center: .center,
                                startRadius: 0,
                                endRadius: 100
                            )
                        )
                        .frame(width: 200, height: 200)
                        .position(x: -30, y: geometry.size.height * 0.6)
                        .blur(radius: 30)
                }
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Header
                        headerSection
                        
                        // Personalize: always show — "Want a more tailored experience?" or "Update what I'm looking for"
                        personalizeCard
                            .padding(.horizontal, AppSpacing.screenHorizontal)
                        
                        // Clinical Approach Disclaimer Card
                        clinicalApproachCard
                            .padding(.horizontal, AppSpacing.screenHorizontal)
                        
                        // Explore by Category Card
                        exploreByCategoryCard
                            .padding(.horizontal, AppSpacing.screenHorizontal)
                        
                        // Saved Treatments Section (if any favorites)
                        if favoritesManager.getFavoriteCount() > 0 {
                            savedTreatmentsSection
                                .padding(.horizontal, AppSpacing.screenHorizontal)
                        }
                        
                        // Find a Provider Card
                        findProviderCard
                            .padding(.horizontal, AppSpacing.screenHorizontal)
                        
                        // Privacy Disclaimer
                        privacyDisclaimerSection
                            .padding(.horizontal, AppSpacing.screenHorizontal)
                    }
                    .padding(.vertical, AppSpacing.lg)
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 12) {
                        Button(action: {
                            HapticManager.buttonTap()
                            showCrisisResources = true
                        }) {
                            Image(systemName: "heart.circle")
                                .foregroundColor(Color.red.opacity(0.8))
                        }
                        .buttonStyle(PressableButtonStyle(scaleAmount: 0.9))
                        
                        Button(action: {
                            HapticManager.buttonTap()
                            showPrivacyPolicy = true
                        }) {
                            Image(systemName: "info.circle")
                                .foregroundColor(AppColors.textSecondary)
                        }
                        .buttonStyle(PressableButtonStyle(scaleAmount: 0.9))
                    }
                }
            }
            .sheet(isPresented: $showCrisisResources) {
                CrisisResourcesView { destination in
                    routeFromPersonalization(destination)
                }
            }
            .sheet(isPresented: $showAllTreatmentOptions) {
                TreatmentsView(showTreatments: $showAllTreatmentOptions)
            }
            .sheet(isPresented: $showSavedTreatments) {
                SavedTreatmentsView(showSavedTreatments: $showSavedTreatments)
            }
            .sheet(isPresented: $showPrivacyPolicy) {
                PrivacyPolicyView(showPrivacyPolicy: $showPrivacyPolicy)
            }
            .sheet(isPresented: $showTreatmentCategories) {
                TreatmentCategoriesView(showCategories: $showTreatmentCategories) { destination in
                    routeFromPersonalization(destination)
                }
            }
            .sheet(item: $selectedCategory) { category in
                TreatmentCategoryDetailView(category: category)
            }
            .sheet(item: $selectedDomain) { domain in
                SymptomDomainDetailView(domain: domain, goalContext: selectedDomainGoalContext)
            }
            .sheet(item: $selectedTreatmentTypesDomain) { domain in
                SymptomDomainDetailView(
                    domain: domain,
                    presentationStyle: .groupedByCategory,
                    goalContext: selectedTreatmentTypesGoalContext
                )
            }
            .sheet(isPresented: $showSymptomDomains) {
                SymptomDomainsView(showDomains: $showSymptomDomains) { destination in
                    routeFromPersonalization(destination)
                }
            }
            .sheet(isPresented: $showFindProvider) {
                FindProviderView(showFindProvider: $showFindProvider) { destination in
                    routeFromPersonalization(destination)
                }
            }
            .sheet(isPresented: $showPersonalize) {
                PersonalizeView(isPresented: $showPersonalize) { selection in
                    showPersonalize = false
                    routeFromPersonalization(selection.destination)
                }
            }
            .sheet(isPresented: $showPathPickerSheet) {
                OnboardingView(onPathSelected: { path in
                    showPathPickerSheet = false
                    OnboardingStorage.preferredLaunchPath = path
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        openLaunchPath(path)
                    }
                })
            }
            .onAppear {
                handleInitialLaunchPath()
            }
        }
    }
    
    /// Route once on app launch using the pending selection or the user's preferred start.
    private func handleInitialLaunchPath() {
        guard !hasHandledInitialRoute else { return }
        hasHandledInitialRoute = true

        if let path = OnboardingStorage.pendingLaunchPath {
            OnboardingStorage.pendingLaunchPath = nil
            openLaunchPath(path)
            return
        }

        if let preferredPath = OnboardingStorage.preferredLaunchPath {
            openLaunchPath(preferredPath)
        }
    }

    private func openLaunchPath(_ path: LaunchPath) {
        switch path {
        case .bySymptom:
            showSymptomDomains = true
        case .byTreatmentType:
            showTreatmentCategories = true
        case .needHelpNow:
            showCrisisResources = true
        case .browse:
            break
        }
    }

    private func routeFromPersonalization(_ destination: PersonalizationDestination) {
        switch destination {
        case .stayCurrentScreen:
            break
        case .crisisResources:
            showCrisisResources = true
        case .symptomList:
            showSymptomDomains = true
        case .symptomDetail(let domain, let goal):
            selectedDomainGoalContext = goal
            selectedDomain = domain
        case .treatmentTypesForDomain(let domain, let goal):
            selectedTreatmentTypesGoalContext = goal
            selectedTreatmentTypesDomain = domain
        case .categoryList:
            showTreatmentCategories = true
        case .categoryDetail(let category):
            selectedCategory = category
        }
    }
    
    // MARK: - Personalize Card (always available — tailor or update preferences)
    private var personalizeCard: some View {
        Button(action: {
            HapticManager.primaryAction()
            showPersonalize = true
        }) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppColors.terracotta.opacity(0.2))
                        .frame(width: 48, height: 48)
                    Image(systemName: "sparkles")
                        .font(.system(size: 22, weight: .medium))
                        .foregroundColor(AppColors.terracotta)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(personalizationCompleted ? "Update your guidance" : "Get guided recommendations")
                        .font(AppTypography.title)
                        .foregroundColor(AppColors.textPrimary)
                    Text(personalizationCompleted ? "Refine your goals and how information is presented, and we'll guide you to the most relevant next screen." : "Answer a few quick questions and we'll guide you to the most relevant part of the app.")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(AppColors.textTertiary)
            }
            .padding(20)
            .organicCard()
        }
        .buttonStyle(PressableButtonStyle(scaleAmount: 0.98))
    }
    
    // MARK: - Clinical Approach Card (Soft Organic)
    private var clinicalApproachCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                ZStack {
                    
                    RoundedRectangle(cornerRadius: 12)
                        .fill(
                            LinearGradient(
                                colors: [AppColors.warmBrown, AppColors.warmBrownDark],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 40, height: 40)
                    
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white)
                }
                
                Text("Our Approach")
                    .font(AppTypography.headline)
                    .foregroundColor(AppColors.textPrimary)
            }
            
            Text("This app is designed to help you better understand mental health, not to diagnose or treat it. Built for clarity with content designed to be calm, simple, and easy to navigate — without overwhelm. We provide education and vocabulary to have better conversations with your healthcare providers.")
                .font(AppTypography.body)
                .foregroundColor(AppColors.textSecondary)
                .lineSpacing(5)
            
            // What we do / What we don't do - organic styling
            HStack(spacing: 24) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(AppColors.sage)
                            .frame(width: 18, height: 18)
                            .overlay(
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white)
                            )
                        Text("Education")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.textSecondary)
                    }
                    HStack(spacing: 6) {
                        Circle()
                            .fill(AppColors.sage)
                            .frame(width: 18, height: 18)
                            .overlay(
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white)
                            )
                        Text("Awareness")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.textSecondary)
                    }
                }
            }
            .padding(.top, 4)
        }
        .padding(20)
        .organicCard()
    }
    
    // MARK: - Explore by Category Card (Soft Organic)
    
    private var exploreByCategoryCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header with icon - tappable to show all categories
            Button(action: {
                HapticManager.primaryAction()
                showTreatmentCategories = true
            }) {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(
                                LinearGradient(
                                    colors: [AppColors.sage, AppColors.sageDark],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 48, height: 48)
                        
                        Image(systemName: "square.grid.2x2.fill")
                            .font(.system(size: 22, weight: .medium))
                            .foregroundColor(.white)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Treatment Categories")
                            .font(AppTypography.title)
                            .foregroundColor(AppColors.textPrimary)
                        
                        Text("Browse treatment approaches by type")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.textSecondary)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(AppColors.textTertiary)
                }
            }
            .buttonStyle(PressableButtonStyle(scaleAmount: 0.98))
            
            // Category preview pills - soft organic colors
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(TreatmentCategory.allCases.enumerated()), id: \.element.id) { index, category in
                        Button(action: {
                            HapticManager.buttonTap()
                            selectedCategory = category
                        }) {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(category.organicColor)
                                    .frame(width: 6, height: 6)
                                Text(categoryShortName(category))
                                    .font(AppTypography.captionSmall)
                                    .fontWeight(.medium)
                                    .lineLimit(1)
                            }
                            .foregroundColor(category.organicColor)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(category.organicColor.opacity(0.12))
                            .clipShape(Capsule())
                            .opacity(categoryButtonsVisible ? 1 : 0)
                            .offset(x: categoryButtonsVisible ? 0 : 20)
                            .animation(.spring(response: 0.5, dampingFraction: 0.7).delay(Double(index) * 0.08), value: categoryButtonsVisible)
                        }
                        .buttonStyle(PressableButtonStyle(scaleAmount: 0.95))
                    }
                }
                .padding(.horizontal, 4)
            }
        }
        .padding(20)
        .organicCard()
        .onAppear {
            categoryButtonsVisible = true
        }
    }
    
    private func categoryShortName(_ category: TreatmentCategory) -> String {
        switch category {
        case .talkTherapies:
            return "Talk"
        case .dailyMedications:
            return "Daily"
        case .rapidActingInterventions:
            return "Rapid"
        case .neuromodulation:
            return "Neuro"
        case .autonomicInterventions:
            return "Autonomic"
        case .lifestyleSkillsBased:
            return "Lifestyle"
        }
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Mental Health Care Guide")
                .font(AppTypography.displayLarge)
                .foregroundColor(AppColors.textPrimary)
            
            Text("Explore your options with clarity and calm")
                .font(AppTypography.body)
                .foregroundColor(AppColors.textSecondary)
                .padding(.top, 4)
            
            Button(action: {
                HapticManager.buttonTap()
                showPathPickerSheet = true
            }) {
                Text("Choose my default start screen")
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.terracotta)
                    .underline(true, color: AppColors.terracotta)
            }
            .padding(.top, 6)
        }
        .padding(.horizontal, AppSpacing.screenHorizontal)
        .padding(.top, AppSpacing.lg)
    }
    
    private var savedTreatmentsSection: some View {
        Button(action: {
            HapticManager.primaryAction()
            showSavedTreatments = true
        }) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(
                            LinearGradient(
                                colors: [AppColors.warmTaupe, AppColors.warmTaupe.opacity(0.8)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: "bookmark.fill")
                        .font(.system(size: 22, weight: .medium))
                        .foregroundColor(.white)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Saved Treatments")
                        .font(AppTypography.title)
                        .foregroundColor(AppColors.textPrimary)
                    
                    Text("\(favoritesManager.getFavoriteCount()) saved")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textSecondary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(AppColors.textTertiary)
            }
            .padding(20)
            .organicCard()
        }
        .buttonStyle(PressableButtonStyle(scaleAmount: 0.98))
    }
    
    private var findProviderCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppColors.terracotta.opacity(0.15))
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(AppColors.terracotta)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Find a Provider")
                        .font(AppTypography.title)
                        .foregroundColor(AppColors.textPrimary)
                    
                    Text("Search for care professionals in your area")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textSecondary)
                }
                
                Spacer()
            }
            
            Text("Search external web results for therapists, psychiatrists, and treatment centers in your area. Listings are not endorsed or verified by Mind Relief Studios.")
                .font(AppTypography.body)
                .foregroundColor(AppColors.textSecondary)
                .lineSpacing(4)
            
            Button(action: {
                HapticManager.primaryAction()
                showFindProvider = true
            }) {
                Text("Find a Provider")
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
                    .shadow(color: AppColors.warmBrown.opacity(0.2), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(PressableButtonStyle(scaleAmount: 0.98))
        }
        .padding(20)
        .organicCard()
    }
    
    private var privacyDisclaimerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.terracotta)
                
                Text("Important")
                    .font(AppTypography.titleSmall)
                    .foregroundColor(AppColors.textPrimary)
            }
            
            Text("This information is educational only. Treatment decisions should always be made with a qualified healthcare provider who understands your specific situation.")
                .font(AppTypography.caption)
                .foregroundColor(AppColors.textSecondary)
                .lineSpacing(3)
        }
        .padding(16)
        .background(AppColors.terracotta.opacity(0.08))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppColors.terracotta.opacity(0.15), lineWidth: 1)
        )
    }
}

// MARK: - Design System (Soft Organic Theme)

// MARK: - Color Tokens

struct AppColors {
    // Primary Organic Colors
    static let warmBrown = Color(red: 139/255, green: 115/255, blue: 85/255)      // #8B7355
    static let warmBrownDark = Color(red: 92/255, green: 81/255, blue: 71/255)    // #5C5147
    static let warmTaupe = Color(red: 180/255, green: 164/255, blue: 144/255)     // #B4A490
    
    // Accent Colors (Natural, Earthy)
    static let sage = Color(red: 139/255, green: 155/255, blue: 139/255)          // #8B9B8B
    static let sageDark = Color(red: 110/255, green: 125/255, blue: 110/255)      // #6E7D6E
    static let terracotta = Color(red: 196/255, green: 167/255, blue: 125/255)    // #C4A77D
    
    // Background Colors (Warm Cream)
    static let cream = Color(red: 247/255, green: 243/255, blue: 238/255)         // #F7F3EE
    static let creamDark = Color(red: 237/255, green: 231/255, blue: 223/255)     // #EDE7DF
    static let creamDeep = Color(red: 232/255, green: 223/255, blue: 212/255)     // #E8DFD4
    
    // Background Gradient (Warm, Spa-like)
    static let backgroundGradient = LinearGradient(
        stops: [
            .init(color: cream, location: 0.0),
            .init(color: creamDark, location: 0.5),
            .init(color: creamDeep, location: 1.0)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    // Card Background
    static let cardBackground = Color.white.opacity(0.7)
    static let cardBackgroundSolid = Color.white
    
    // Text Colors (Rich, Warm)
    static let textPrimary = Color(red: 61/255, green: 53/255, blue: 48/255)      // #3D3530
    static let textSecondary = Color(red: 107/255, green: 93/255, blue: 77/255)   // #6B5D4D
    static let textTertiary = Color(red: 139/255, green: 115/255, blue: 85/255)   // #8B7355
    
    // Border Colors (Subtle, Warm)
    static let border = Color(red: 139/255, green: 115/255, blue: 85/255).opacity(0.12)
    static let borderStrong = Color(red: 139/255, green: 115/255, blue: 85/255).opacity(0.2)
    
    // Legacy compatibility
    static let primary = sage
    static let primaryLight = sage.opacity(0.15)
    static let primaryDark = sageDark
    static let accent = terracotta
    static let accentDark = warmBrown
    static let darkBlue = textPrimary
    static let darkBlueLight = textSecondary
    static let background = cream
    static let surface = Color.white
    static let surfaceGlass = Color.white.opacity(0.7)
    static let borderGlass = border
}

// MARK: - Typography (Modern, Warm)

struct AppTypography {
    // Using system fonts with serif touches for warmth
    // In production, use custom fonts like "Fraunces" for display and "DM Sans" for body
    
    static let displayLarge = Font.system(size: 32, weight: .regular, design: .serif)
    static let displaySmall = Font.system(size: 28, weight: .regular, design: .serif)
    static let headline = Font.system(size: 20, weight: .medium, design: .serif)
    static let title = Font.system(size: 17, weight: .medium, design: .default)
    static let titleSmall = Font.system(size: 15, weight: .medium, design: .default)
    static let body = Font.system(size: 15, weight: .regular, design: .default)
    static let callout = Font.system(size: 14, weight: .medium, design: .default)
    static let caption = Font.system(size: 13, weight: .regular, design: .default)
    static let captionSmall = Font.system(size: 12, weight: .regular, design: .default)
    static let overline = Font.system(size: 11, weight: .semibold, design: .default)
    static let button = Font.system(size: 15, weight: .medium, design: .default)
    static let buttonSecondary = Font.system(size: 14, weight: .medium, design: .default)
}

// MARK: - Spacing

struct AppSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 20
    static let xxl: CGFloat = 24
    static let xxxl: CGFloat = 32
    static let section: CGFloat = 32
    static let screenHorizontal: CGFloat = 20
    static let cardPadding: CGFloat = 20
    static let listItem: CGFloat = 12
}

// MARK: - Corner Radii

struct AppRadius {
    static let card: CGFloat = 20
    static let button: CGFloat = 14
    static let pill: CGFloat = 8
    static let small: CGFloat = 6
    static let large: CGFloat = 24
}

// MARK: - Organic Card Modifier

struct OrganicCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 20
    
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(AppColors.cardBackground)
                    .background(
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .fill(.ultraThinMaterial)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(AppColors.border, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 4)
            .shadow(color: Color.black.opacity(0.02), radius: 2, x: 0, y: 1)
    }
}

extension View {
    func organicCard(cornerRadius: CGFloat = 20) -> some View {
        self.modifier(OrganicCardModifier(cornerRadius: cornerRadius))
    }
    
    // Legacy compatibility
    func glassEffect(cornerRadius: CGFloat = 20, opacity: Double = 0.25, intensity: GlassMorphism.GlassIntensity = .medium) -> some View {
        self.organicCard(cornerRadius: cornerRadius)
    }
}

// MARK: - Glass Morphism (Legacy Compatibility)

struct GlassMorphism: ViewModifier {
    var cornerRadius: CGFloat = 20
    var opacity: Double = 0.25
    var blur: CGFloat = 10
    var intensity: GlassIntensity = .medium
    
    enum GlassIntensity {
        case light
        case medium
        case strong
    }
    
    func body(content: Content) -> some View {
        content
            .organicCard(cornerRadius: cornerRadius)
    }
}

// MARK: - Treatment Category Organic Colors

extension TreatmentCategory {
    var organicColor: Color {
        switch self {
        case .talkTherapies:
            return AppColors.sage
        case .dailyMedications:
            return AppColors.warmTaupe
        case .rapidActingInterventions:
            return AppColors.terracotta
        case .neuromodulation:
            return AppColors.warmBrown
        case .autonomicInterventions:
            return AppColors.sageDark
        case .lifestyleSkillsBased:
            return Color(red: 160/255, green: 140/255, blue: 120/255)
        }
    }
}

// MARK: - Haptic Manager

class HapticManager {
    static let shared = HapticManager()
    
    private init() {}
    
    func light() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }
    
    func medium() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }
    
    func heavy() {
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.impactOccurred()
    }
    
    func soft() {
        if #available(iOS 13.0, *) {
            let generator = UIImpactFeedbackGenerator(style: .soft)
            generator.impactOccurred()
        } else {
            light()
        }
    }
    
    func rigid() {
        if #available(iOS 13.0, *) {
            let generator = UIImpactFeedbackGenerator(style: .rigid)
            generator.impactOccurred()
        } else {
            medium()
        }
    }
    
    func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
    
    func warning() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.warning)
    }
    
    func error() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)
    }
    
    func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
    }
    
    func buttonTap() {
        light()
    }
    
    func primaryAction() {
        medium()
    }
    
    func destructiveAction() {
        warning()
    }
    
    func navigation() {
        soft()
    }
    
    func toggle() {
        selection()
    }
    
    func treatmentSelected() {
        rigid()
    }
    
    func moodLogged() {
        success()
    }
    
    func crisisButton() {
        heavy()
    }
}

extension HapticManager {
    static func light() { shared.light() }
    static func medium() { shared.medium() }
    static func heavy() { shared.heavy() }
    static func soft() { shared.soft() }
    static func rigid() { shared.rigid() }
    static func success() { shared.success() }
    static func warning() { shared.warning() }
    static func error() { shared.error() }
    static func selection() { shared.selection() }
    static func buttonTap() { shared.buttonTap() }
    static func primaryAction() { shared.primaryAction() }
    static func destructiveAction() { shared.destructiveAction() }
    static func navigation() { shared.navigation() }
    static func toggle() { shared.toggle() }
    static func treatmentSelected() { shared.treatmentSelected() }
    static func moodLogged() { shared.moodLogged() }
    static func crisisButton() { shared.crisisButton() }
}

// MARK: - Button Styles (Soft Organic)

struct PressableButtonStyle: ButtonStyle {
    var scaleAmount: CGFloat = 0.97
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scaleAmount : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct OrganicButtonStyle: ButtonStyle {
    var cornerRadius: CGFloat = 14
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

extension View {
    func pressableStyle(scaleAmount: CGFloat = 0.97) -> some View {
        self.buttonStyle(PressableButtonStyle(scaleAmount: scaleAmount))
    }
    
    func organicButtonStyle(cornerRadius: CGFloat = 14) -> some View {
        self.buttonStyle(OrganicButtonStyle(cornerRadius: cornerRadius))
    }
}

// MARK: - Treatment Data Model

struct Treatment: Identifiable, Hashable {
    let id: String
    let name: String
    let category: TreatmentCategory
    let shortDescription: String
    let fullDescription: String
    let howItWorks: String
    let benefits: [String]
    let considerations: [String]
    let typicalDuration: String
    let evidenceLevel: EvidenceLevel
    let icon: String
    
    enum EvidenceLevel: String {
        case strong = "Strong Evidence"
        case moderate = "Moderate Evidence"
        case emerging = "Emerging Evidence"
        case limited = "Limited Evidence"
        
        var color: Color {
            switch self {
            case .strong: return AppColors.sage
            case .moderate: return AppColors.warmTaupe
            case .emerging: return AppColors.terracotta
            case .limited: return AppColors.warmBrown
            }
        }
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: Treatment, rhs: Treatment) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Treatment Category

enum TreatmentCategory: String, CaseIterable, Identifiable {
    case talkTherapies = "Talk Therapies"
    case dailyMedications = "Daily Medications"
    case rapidActingInterventions = "Rapid-Acting Interventions"
    case neuromodulation = "Neuromodulation"
    case autonomicInterventions = "Autonomic Interventions"
    case lifestyleSkillsBased = "Lifestyle & Skills-Based"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .talkTherapies: return "bubble.left.and.bubble.right.fill"
        case .dailyMedications: return "pills.fill"
        case .rapidActingInterventions: return "bolt.fill"
        case .neuromodulation: return "brain.head.profile"
        case .autonomicInterventions: return "waveform.path.ecg"
        case .lifestyleSkillsBased: return "figure.walk"
        }
    }
    
    var color: Color {
        organicColor
    }
    
    var description: String {
        switch self {
        case .talkTherapies:
            return "Therapeutic approaches that use conversation and behavioral techniques to address mental health concerns."
        case .dailyMedications:
            return "Prescription medications taken regularly to manage symptoms and support mental wellness."
        case .rapidActingInterventions:
            return "Treatments designed to provide faster relief, often used for acute symptoms or treatment-resistant conditions."
        case .neuromodulation:
            return "Technologies that directly influence brain activity through electrical or magnetic stimulation."
        case .autonomicInterventions:
            return "Approaches that work with the body's nervous system to regulate stress and emotional responses."
        case .lifestyleSkillsBased:
            return "Evidence-based lifestyle modifications and skills training that support mental health."
        }
    }
}

// MARK: - Treatment Database

struct TreatmentDatabase {
    static let shared = TreatmentDatabase()
    
    let treatments: [Treatment] = [
        // Talk Therapies
        Treatment(
            id: "cbt",
            name: "Cognitive Behavioral Therapy (CBT)",
            category: .talkTherapies,
            shortDescription: "Identifies and changes negative thought patterns",
            fullDescription: "CBT is a structured, goal-oriented therapy that helps you identify and change negative thought patterns and behaviors. It's one of the most researched and effective treatments for anxiety and depression.",
            howItWorks: "CBT works by helping you recognize distorted thinking patterns (cognitive distortions) and replace them with more balanced, realistic thoughts. Sessions typically involve learning skills, practicing techniques, and completing homework assignments.",
            benefits: ["Highly effective for anxiety and depression", "Skills can be used long-term", "Structured and time-limited", "Strong research support"],
            considerations: ["Requires active participation", "Homework between sessions", "May not address deeper emotional issues", "Typically 12-20 sessions"],
            typicalDuration: "12-20 weeks",
            evidenceLevel: .strong,
            icon: "brain.head.profile"
        ),
        Treatment(
            id: "dbt",
            name: "Dialectical Behavior Therapy (DBT)",
            category: .talkTherapies,
            shortDescription: "Combines acceptance with change strategies",
            fullDescription: "DBT was originally developed for borderline personality disorder but is now used for many conditions. It combines cognitive-behavioral techniques with mindfulness and acceptance strategies.",
            howItWorks: "DBT teaches four main skill sets: mindfulness, distress tolerance, emotion regulation, and interpersonal effectiveness. Treatment typically includes individual therapy, skills groups, and phone coaching.",
            benefits: ["Effective for emotional dysregulation", "Teaches practical skills", "Combines acceptance and change", "Strong evidence for BPD"],
            considerations: ["Time-intensive commitment", "Requires skills group participation", "May take 1+ years", "Structured program requirements"],
            typicalDuration: "1-2 years",
            evidenceLevel: .strong,
            icon: "heart.circle.fill"
        ),
        Treatment(
            id: "psychodynamic",
            name: "Psychodynamic Therapy",
            category: .talkTherapies,
            shortDescription: "Explores unconscious patterns and past experiences",
            fullDescription: "Psychodynamic therapy focuses on understanding how past experiences, especially from childhood, influence current thoughts, feelings, and behaviors. It emphasizes the therapeutic relationship as a tool for change.",
            howItWorks: "Through regular sessions, you explore patterns in your relationships, emotions, and behaviors. The therapist helps you gain insight into unconscious processes and work through unresolved conflicts.",
            benefits: ["Addresses root causes", "Improves self-understanding", "Long-lasting changes", "Flexible approach"],
            considerations: ["Longer-term commitment", "Less structured", "Requires introspection", "May take months to years"],
            typicalDuration: "Months to years",
            evidenceLevel: .moderate,
            icon: "person.fill.questionmark"
        ),
        Treatment(
            id: "emdr",
            name: "EMDR",
            category: .talkTherapies,
            shortDescription: "Processes traumatic memories through eye movements",
            fullDescription: "Eye Movement Desensitization and Reprocessing (EMDR) is a therapy designed to help people heal from trauma and other distressing life experiences. It uses bilateral stimulation while processing difficult memories.",
            howItWorks: "During EMDR, you focus on a traumatic memory while following the therapist's finger movements or other bilateral stimulation. This helps your brain process the memory and reduce its emotional charge.",
            benefits: ["Effective for PTSD", "Faster than traditional therapy", "Doesn't require detailed discussion", "Well-researched"],
            considerations: ["Can be emotionally intense", "Requires trained specialist", "Not for everyone", "May need multiple sessions"],
            typicalDuration: "6-12 sessions",
            evidenceLevel: .strong,
            icon: "eye.fill"
        ),
        Treatment(
            id: "act",
            name: "Acceptance and Commitment Therapy (ACT)",
            category: .talkTherapies,
            shortDescription: "Builds psychological flexibility through acceptance",
            fullDescription: "ACT helps you accept difficult thoughts and feelings rather than fighting them, while committing to actions aligned with your values. It emphasizes mindfulness and behavioral change.",
            howItWorks: "ACT uses mindfulness, acceptance techniques, and values clarification to help you develop psychological flexibility. You learn to observe thoughts without being controlled by them.",
            benefits: ["Values-focused approach", "Mindfulness-based", "Applicable to many conditions", "Builds resilience"],
            considerations: ["Requires mindfulness practice", "Acceptance can be challenging", "Less structured than CBT", "Ongoing practice needed"],
            typicalDuration: "8-16 sessions",
            evidenceLevel: .strong,
            icon: "leaf.fill"
        ),
        
        // Daily Medications
        Treatment(
            id: "ssri",
            name: "SSRIs",
            category: .dailyMedications,
            shortDescription: "First-line antidepressants that increase serotonin",
            fullDescription: "Selective Serotonin Reuptake Inhibitors (SSRIs) are the most commonly prescribed antidepressants. They work by increasing serotonin levels in the brain and are used for depression, anxiety, OCD, and other conditions.",
            howItWorks: "SSRIs block the reabsorption of serotonin in the brain, making more serotonin available. This can improve mood, reduce anxiety, and help regulate emotions over time.",
            benefits: ["Generally well-tolerated", "Effective for multiple conditions", "Once-daily dosing", "Decades of research"],
            considerations: ["Takes 2-6 weeks to work", "Side effects may occur", "Withdrawal if stopped suddenly", "May affect sexual function"],
            typicalDuration: "6+ months minimum",
            evidenceLevel: .strong,
            icon: "pills.fill"
        ),
        Treatment(
            id: "snri",
            name: "SNRIs",
            category: .dailyMedications,
            shortDescription: "Antidepressants affecting serotonin and norepinephrine",
            fullDescription: "Serotonin-Norepinephrine Reuptake Inhibitors (SNRIs) work on two neurotransmitter systems. They're used for depression, anxiety, chronic pain, and fibromyalgia.",
            howItWorks: "SNRIs increase levels of both serotonin and norepinephrine by blocking their reabsorption. This dual action can be helpful for both mood and pain symptoms.",
            benefits: ["Helpful for pain conditions", "Effective for anxiety", "May improve energy", "Alternative to SSRIs"],
            considerations: ["Blood pressure monitoring needed", "Withdrawal symptoms possible", "Similar side effects to SSRIs", "Takes weeks to work"],
            typicalDuration: "6+ months minimum",
            evidenceLevel: .strong,
            icon: "pills.circle.fill"
        ),
        Treatment(
            id: "buspirone",
            name: "Buspirone",
            category: .dailyMedications,
            shortDescription: "Non-addictive anti-anxiety medication",
            fullDescription: "Buspirone is an anti-anxiety medication that works differently from benzodiazepines. It's non-addictive and can be used long-term for generalized anxiety disorder.",
            howItWorks: "Buspirone affects serotonin and dopamine receptors in the brain. Unlike benzodiazepines, it doesn't cause sedation or dependence.",
            benefits: ["Non-addictive", "No sedation", "Safe long-term", "Can combine with antidepressants"],
            considerations: ["Takes 2-4 weeks to work", "Must take daily", "Less effective for acute anxiety", "Twice-daily dosing"],
            typicalDuration: "Ongoing as needed",
            evidenceLevel: .moderate,
            icon: "capsule.fill"
        ),
        Treatment(
            id: "mood-stabilizers",
            name: "Mood Stabilizers",
            category: .dailyMedications,
            shortDescription: "Medications that help balance mood swings",
            fullDescription: "Mood stabilizers like lithium, valproate, and lamotrigine help prevent extreme mood swings in bipolar disorder and can augment antidepressant treatment.",
            howItWorks: "These medications work through various mechanisms to stabilize brain activity and prevent both manic and depressive episodes. Regular blood monitoring may be required.",
            benefits: ["Prevents mood episodes", "Long track record", "Can prevent suicide", "Stabilizes symptoms"],
            considerations: ["Regular blood tests needed", "Various side effects", "Drug interactions", "Requires careful monitoring"],
            typicalDuration: "Long-term/lifetime",
            evidenceLevel: .strong,
            icon: "waveform.path"
        ),
        Treatment(
            id: "atypical-antipsychotics",
            name: "Atypical Antipsychotics",
            category: .dailyMedications,
            shortDescription: "Second-generation medications for various conditions",
            fullDescription: "Atypical antipsychotics are used for schizophrenia, bipolar disorder, and as add-on treatment for depression. They affect dopamine and serotonin systems.",
            howItWorks: "These medications block dopamine and serotonin receptors in the brain. At lower doses, they can augment antidepressants; at higher doses, they treat psychotic symptoms.",
            benefits: ["Effective for severe symptoms", "Can augment antidepressants", "Help with sleep", "Mood stabilizing effects"],
            considerations: ["Metabolic side effects", "Weight gain possible", "Regular monitoring needed", "Various side effects"],
            typicalDuration: "Varies by condition",
            evidenceLevel: .strong,
            icon: "circle.hexagongrid.fill"
        ),
        
        // Rapid-Acting Interventions
        Treatment(
            id: "ketamine",
            name: "Ketamine/Esketamine",
            category: .rapidActingInterventions,
            shortDescription: "Fast-acting treatment for resistant depression",
            fullDescription: "Ketamine and its derivative esketamine (Spravato) can provide rapid relief from depression, often within hours. They're used for treatment-resistant depression and acute suicidal ideation.",
            howItWorks: "Ketamine works on the glutamate system and promotes new neural connections. It's administered via IV infusion or nasal spray in a clinical setting with monitoring.",
            benefits: ["Rapid onset (hours to days)", "Helps treatment-resistant cases", "Can reduce suicidal thoughts", "FDA-approved (esketamine)"],
            considerations: ["Requires clinical supervision", "Temporary side effects", "Multiple sessions needed", "Expensive, insurance varies"],
            typicalDuration: "Series of treatments over weeks",
            evidenceLevel: .strong,
            icon: "bolt.fill"
        ),
        Treatment(
            id: "psilocybin",
            name: "Psilocybin-Assisted Therapy",
            category: .rapidActingInterventions,
            shortDescription: "Psychedelic-assisted treatment showing promise",
            fullDescription: "Psilocybin, combined with psychotherapy, is showing remarkable results in clinical trials for depression, anxiety, and addiction. It's currently available in some jurisdictions and clinical trials.",
            howItWorks: "Psilocybin promotes neuroplasticity and can create profound psychological experiences when combined with therapy. Sessions are carefully structured with preparation and integration.",
            benefits: ["Potentially long-lasting effects", "Addresses root issues", "Promising research results", "May work after few sessions"],
            considerations: ["Limited availability", "Requires specialized setting", "Not for everyone", "Legal restrictions vary"],
            typicalDuration: "2-3 sessions with therapy",
            evidenceLevel: .emerging,
            icon: "sparkles"
        ),
        Treatment(
            id: "ect",
            name: "Electroconvulsive Therapy (ECT)",
            category: .rapidActingInterventions,
            shortDescription: "Highly effective for severe depression",
            fullDescription: "ECT is one of the most effective treatments for severe depression, especially when other treatments haven't worked. Modern ECT is safe and performed under anesthesia.",
            howItWorks: "Brief electrical stimulation is applied to the brain under anesthesia, causing a controlled seizure. This appears to reset brain chemistry and relieve depression.",
            benefits: ["Highly effective (80-90%)", "Works quickly", "Life-saving for severe cases", "Decades of experience"],
            considerations: ["Requires anesthesia", "Temporary memory effects", "Multiple sessions needed", "Stigma persists despite safety"],
            typicalDuration: "6-12 sessions over weeks",
            evidenceLevel: .strong,
            icon: "bolt.heart.fill"
        ),
        
        // Neuromodulation
        Treatment(
            id: "tms",
            name: "Transcranial Magnetic Stimulation (TMS)",
            category: .neuromodulation,
            shortDescription: "Non-invasive brain stimulation for depression",
            fullDescription: "TMS uses magnetic pulses to stimulate specific brain regions involved in mood regulation. It's FDA-approved for depression and OCD when medications haven't helped.",
            howItWorks: "A magnetic coil placed against your scalp delivers focused pulses to the prefrontal cortex. Over multiple sessions, this can normalize brain activity patterns.",
            benefits: ["Non-invasive", "No systemic side effects", "FDA-approved", "Can work when meds don't"],
            considerations: ["Daily sessions for weeks", "Headache possible", "Insurance coverage varies", "Time commitment"],
            typicalDuration: "30-36 sessions over 6-9 weeks",
            evidenceLevel: .strong,
            icon: "antenna.radiowaves.left.and.right"
        ),
        Treatment(
            id: "vns",
            name: "Vagus Nerve Stimulation (VNS)",
            category: .neuromodulation,
            shortDescription: "External or transcutaneous stimulation—no surgery",
            fullDescription: "External or transcutaneous vagus nerve stimulation (tVNS) uses devices applied to the skin—on the ear or neck—to deliver mild electrical pulses to the vagus nerve. No surgery or implant is required. It is used for depression, anxiety, and related conditions, with growing evidence for safety and tolerability.",
            howItWorks: "A handheld or wearable device is placed on the ear (auricular tVNS) or neck (cervical tVNS). It delivers low-intensity electrical pulses through the skin to branches of the vagus nerve, which then signal brain regions involved in mood, stress, and inflammation. Sessions are typically a few minutes and can be done at home.",
            benefits: ["No surgery or implant", "Generally well-tolerated", "Can be used at home", "Growing evidence base"],
            considerations: ["May cause mild skin irritation or tingling at the site", "Effects may take weeks of regular use", "Not appropriate for everyone (e.g., certain heart or neck conditions—check with a provider)", "Device cost; insurance coverage varies", "Best used as part of a broader treatment plan"],
            typicalDuration: "Short daily sessions; ongoing use as needed",
            evidenceLevel: .moderate,
            icon: "waveform.path.ecg"
        ),
        Treatment(
            id: "dbs",
            name: "Deep Brain Stimulation (DBS)",
            category: .neuromodulation,
            shortDescription: "Targeted stimulation of deep brain structures",
            fullDescription: "DBS involves implanting electrodes in specific brain regions to modulate neural activity. It's being researched for severe, treatment-resistant depression and OCD.",
            howItWorks: "Electrodes are surgically implanted in targeted brain areas and connected to a pacemaker-like device. Continuous stimulation can interrupt abnormal brain circuits.",
            benefits: ["Targets specific circuits", "Adjustable and reversible", "Promising for severe cases", "Continuous treatment"],
            considerations: ["Major surgery required", "Experimental for depression", "Significant risks", "Very last resort"],
            typicalDuration: "Long-term/permanent implant",
            evidenceLevel: .emerging,
            icon: "brain"
        ),
        Treatment(
            id: "sgb",
            name: "Stellate Ganglion Block (SGB)",
            category: .neuromodulation,
            shortDescription: "Injection-based intervention being studied for PTSD symptoms",
            fullDescription: "Stellate Ganglion Block (SGB) is an injection near a bundle of sympathetic nerves in the neck that may help reduce hyperarousal and autonomic symptoms associated with PTSD. It is typically performed by a trained pain, anesthesia, or interventional specialist.",
            howItWorks: "A local anesthetic is injected near the stellate ganglion to temporarily interrupt sympathetic nervous system signaling. In some people with PTSD, this may reduce fight-or-flight symptoms such as hypervigilance, startle response, and physiologic overactivation.",
            benefits: ["May reduce hyperarousal quickly", "Procedure is relatively brief", "Can complement therapy and other treatments", "Growing interest for PTSD symptoms"],
            considerations: ["Not first-line treatment", "Requires specialist evaluation", "Benefits may vary and may not last", "Evidence is still developing", "Procedure risks should be discussed with a clinician"],
            typicalDuration: "Single procedure or repeat treatments depending on response",
            evidenceLevel: .emerging,
            icon: "syringe.fill"
        ),
        
        // Autonomic Interventions
        Treatment(
            id: "breathing",
            name: "Therapeutic Breathing Techniques",
            category: .autonomicInterventions,
            shortDescription: "Activating the parasympathetic nervous system",
            fullDescription: "Specific breathing techniques can directly influence your nervous system, shifting from fight-or-flight to rest-and-digest states. These are powerful tools for anxiety and stress.",
            howItWorks: "Slow, deep breathing stimulates the vagus nerve and activates the parasympathetic nervous system. Techniques like 4-7-8 breathing or coherent breathing can quickly reduce anxiety.",
            benefits: ["Free and always available", "Immediate effects", "No side effects", "Evidence-based"],
            considerations: ["Requires practice", "Must remember to use", "Not a complete solution", "Works best with other treatments"],
            typicalDuration: "Daily practice, lifelong skill",
            evidenceLevel: .strong,
            icon: "wind"
        ),
        Treatment(
            id: "hrv-biofeedback",
            name: "HRV Biofeedback",
            category: .autonomicInterventions,
            shortDescription: "Training heart rate variability for resilience",
            fullDescription: "Heart Rate Variability (HRV) biofeedback uses technology to help you learn to regulate your autonomic nervous system. Higher HRV is associated with better stress resilience.",
            howItWorks: "Using sensors and real-time feedback, you learn to increase your heart rate variability through breathing and relaxation techniques. This trains your nervous system to be more flexible.",
            benefits: ["Measurable progress", "Builds resilience", "Non-invasive", "Skill transfers to daily life"],
            considerations: ["Requires equipment", "Learning curve", "Time investment", "Best with practitioner guidance"],
            typicalDuration: "8-12 sessions plus practice",
            evidenceLevel: .moderate,
            icon: "heart.fill"
        ),
        Treatment(
            id: "cold-exposure",
            name: "Cold Exposure Therapy",
            category: .autonomicInterventions,
            shortDescription: "Using cold to build stress resilience",
            fullDescription: "Deliberate cold exposure through cold showers, ice baths, or cold water immersion can improve mood, increase stress resilience, and activate the parasympathetic nervous system.",
            howItWorks: "Cold exposure triggers the release of norepinephrine and activates the body's stress response in a controlled way. Regular practice can improve mood and build mental resilience.",
            benefits: ["Low cost", "Immediate mood boost", "Builds discipline", "Anti-inflammatory effects"],
            considerations: ["Uncomfortable initially", "Not for everyone", "Medical contraindications exist", "Gradual adaptation needed"],
            typicalDuration: "Daily or regular practice",
            evidenceLevel: .emerging,
            icon: "snowflake"
        ),
        
        // Lifestyle & Skills-Based
        Treatment(
            id: "exercise",
            name: "Exercise Therapy",
            category: .lifestyleSkillsBased,
            shortDescription: "Movement as medicine for mental health",
            fullDescription: "Regular physical exercise is one of the most effective interventions for depression and anxiety, with effects comparable to medication for mild to moderate symptoms.",
            howItWorks: "Exercise releases endorphins, increases BDNF (brain growth factor), reduces inflammation, and provides a sense of accomplishment. Both cardio and strength training are beneficial.",
            benefits: ["As effective as medication for mild-moderate depression", "Improves overall health", "Free or low cost", "Immediate mood benefits"],
            considerations: ["Motivation can be challenge", "Starting is hardest part", "Need to maintain consistency", "Physical limitations may apply"],
            typicalDuration: "150 min/week, ongoing",
            evidenceLevel: .strong,
            icon: "figure.run"
        ),
        Treatment(
            id: "sleep-hygiene",
            name: "Sleep Optimization",
            category: .lifestyleSkillsBased,
            shortDescription: "Improving sleep to support mental health",
            fullDescription: "Poor sleep both causes and worsens mental health conditions. Sleep optimization includes sleep hygiene practices and cognitive behavioral therapy for insomnia (CBT-I).",
            howItWorks: "By establishing consistent sleep schedules, optimizing your sleep environment, and addressing unhelpful sleep beliefs, you can significantly improve both sleep and mental health.",
            benefits: ["Foundational for mental health", "No medication needed", "Improves many symptoms", "Long-lasting benefits"],
            considerations: ["Requires lifestyle changes", "Takes time to see results", "May need professional help", "CBT-I most effective"],
            typicalDuration: "2-8 weeks to establish habits",
            evidenceLevel: .strong,
            icon: "moon.fill"
        ),
        Treatment(
            id: "mindfulness",
            name: "Mindfulness Meditation",
            category: .lifestyleSkillsBased,
            shortDescription: "Training attention and awareness",
            fullDescription: "Mindfulness meditation involves training your attention to be present-focused and non-judgmental. Regular practice can reduce anxiety, depression, and stress while improving well-being.",
            howItWorks: "Through regular practice, mindfulness changes brain structure and function, particularly in areas related to attention, emotion regulation, and self-awareness. Even brief daily practice can be beneficial.",
            benefits: ["Reduces anxiety and depression", "Changes brain structure", "Always available", "Improves focus and clarity"],
            considerations: ["Requires consistent practice", "Benefits take time", "May be challenging initially", "Not escapism - facing experiences"],
            typicalDuration: "Daily practice, lifelong skill",
            evidenceLevel: .strong,
            icon: "leaf.circle.fill"
        ),
        Treatment(
            id: "nutrition",
            name: "Nutritional Psychiatry",
            category: .lifestyleSkillsBased,
            shortDescription: "Diet and supplements for brain health",
            fullDescription: "The gut-brain connection means that diet significantly affects mental health. Nutritional psychiatry focuses on eating patterns and specific nutrients that support brain function.",
            howItWorks: "A Mediterranean-style diet, omega-3 fatty acids, and adequate nutrients support brain health and reduce inflammation. The gut microbiome also influences mood through the vagus nerve.",
            benefits: ["Supports overall health", "Anti-inflammatory effects", "Can enhance other treatments", "Sustainable approach"],
            considerations: ["Not a quick fix", "Supplements vary in evidence", "Individual needs differ", "Should complement other treatments"],
            typicalDuration: "Ongoing lifestyle change",
            evidenceLevel: .moderate,
            icon: "carrot.fill"
        ),
        Treatment(
            id: "social-connection",
            name: "Social Connection & Support",
            category: .lifestyleSkillsBased,
            shortDescription: "Building relationships that support mental health",
            fullDescription: "Social connection is a fundamental human need with profound effects on mental health. Loneliness is a significant risk factor for depression, while strong relationships are protective.",
            howItWorks: "Positive social interactions release oxytocin, reduce cortisol, and activate reward circuits in the brain. Support groups, therapy groups, and building community all contribute to mental wellness.",
            benefits: ["Free and natural", "Addresses loneliness", "Provides support system", "Improves overall wellbeing"],
            considerations: ["Social anxiety may be barrier", "Quality matters more than quantity", "Takes effort to maintain", "May need to address social skills"],
            typicalDuration: "Ongoing cultivation",
            evidenceLevel: .strong,
            icon: "person.3.fill"
        )
    ]
    
    func treatments(for category: TreatmentCategory) -> [Treatment] {
        treatments.filter { $0.category == category }
    }
    
    func treatment(withId id: String) -> Treatment? {
        treatments.first { $0.id == id }
    }
    
    func allTreatments() -> [Treatment] {
        treatments
    }
}

// MARK: - Symptom Domain

struct SymptomDomain: Identifiable {
    let id: String
    let name: String
    let description: String
    let icon: String
    let color: Color
    let relatedTreatmentIds: [String]
}

struct SymptomDomainDatabase {
    static let shared = SymptomDomainDatabase()
    
    let domains: [SymptomDomain] = [
        SymptomDomain(
            id: "depression",
            name: "Depression",
            description: "Persistent sadness, loss of interest, fatigue, and changes in sleep or appetite",
            icon: "cloud.rain.fill",
            color: AppColors.warmBrown,
            relatedTreatmentIds: ["cbt", "ssri", "snri", "ketamine", "tms", "ect", "exercise", "mindfulness"]
        ),
        SymptomDomain(
            id: "anxiety",
            name: "Anxiety",
            description: "Excessive worry, restlessness, tension, and physical symptoms of stress",
            icon: "exclamationmark.triangle.fill",
            color: AppColors.terracotta,
            relatedTreatmentIds: ["cbt", "act", "ssri", "buspirone", "breathing", "hrv-biofeedback", "exercise", "mindfulness"]
        ),
        SymptomDomain(
            id: "trauma",
            name: "Trauma & PTSD",
            description: "Flashbacks, nightmares, avoidance, and hypervigilance after traumatic events",
            icon: "bolt.shield.fill",
            color: AppColors.sage,
            relatedTreatmentIds: ["emdr", "cbt", "psychodynamic", "ketamine", "psilocybin", "vns", "sgb", "breathing", "exercise"]
        ),
        SymptomDomain(
            id: "mood-instability",
            name: "Mood Instability",
            description: "Rapid mood changes, emotional dysregulation, and difficulty managing emotions",
            icon: "waveform.path",
            color: AppColors.warmTaupe,
            relatedTreatmentIds: ["dbt", "mood-stabilizers", "atypical-antipsychotics", "hrv-biofeedback", "mindfulness"]
        ),
        SymptomDomain(
            id: "sleep",
            name: "Sleep Problems",
            description: "Difficulty falling asleep, staying asleep, or unrefreshing sleep",
            icon: "moon.zzz.fill",
            color: AppColors.sageDark,
            relatedTreatmentIds: ["sleep-hygiene", "cbt", "mindfulness", "exercise", "breathing"]
        ),
        SymptomDomain(
            id: "stress",
            name: "Chronic Stress",
            description: "Ongoing tension, overwhelm, burnout, and difficulty relaxing",
            icon: "flame.fill",
            color: Color(red: 180/255, green: 120/255, blue: 100/255),
            relatedTreatmentIds: ["breathing", "hrv-biofeedback", "cold-exposure", "mindfulness", "exercise", "act"]
        )
    ]
}

enum PersonalizationDestination {
    case stayCurrentScreen
    case crisisResources
    case symptomList
    case symptomDetail(SymptomDomain, PrimaryGoal?)
    case treatmentTypesForDomain(SymptomDomain, PrimaryGoal?)
    case categoryList
    case categoryDetail(TreatmentCategory)
}

extension SymptomDomainDatabase {
    func domain(for focus: SymptomFocusOption) -> SymptomDomain? {
        switch focus {
        case .depression:
            return domains.first { $0.id == "depression" }
        case .anxiety:
            return domains.first { $0.id == "anxiety" }
        case .trauma:
            return domains.first { $0.id == "trauma" }
        case .sleep:
            return domains.first { $0.id == "sleep" }
        case .mood:
            return domains.first { $0.id == "mood-instability" }
        case .stress:
            return domains.first { $0.id == "stress" }
        case .notSure:
            return nil
        }
    }
}

extension PersonalizationSelection {
    var destination: PersonalizationDestination {
        if goal == .crisis {
            return .crisisResources
        }

        if goal == .justLearning {
            switch style {
            case .bySymptom:
                return .symptomList
            case .byType:
                return .categoryList
            case .browse, nil:
                return .stayCurrentScreen
            }
        }

        switch style {
        case .bySymptom:
            if let focus, let domain = SymptomDomainDatabase.shared.domain(for: focus) {
                return .symptomDetail(domain, goal)
            }
            return .symptomList

        case .byType:
            if let focus, let domain = SymptomDomainDatabase.shared.domain(for: focus) {
                return .treatmentTypesForDomain(domain, goal)
            }
            return .categoryList

        case .browse, nil:
            return .stayCurrentScreen
        }
    }
}

// MARK: - Treatments View (All Treatments)

struct TreatmentsView: View {
    @Binding var showTreatments: Bool
    @State private var searchText = ""
    @State private var selectedTreatment: Treatment?
    @StateObject private var favoritesManager = FavoritesManager.shared
    
    private var filteredTreatments: [Treatment] {
        if searchText.isEmpty {
            return TreatmentDatabase.shared.allTreatments()
        }
        return TreatmentDatabase.shared.allTreatments().filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.shortDescription.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                AppColors.backgroundGradient.ignoresSafeArea()
                
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredTreatments) { treatment in
                            TreatmentRowView(
                                treatment: treatment,
                                onTap: {
                                    HapticManager.buttonTap()
                                    selectedTreatment = treatment
                                }
                            )
                        }
                    }
                    .padding(.horizontal, AppSpacing.screenHorizontal)
                    .padding(.vertical, AppSpacing.lg)
                }
            }
            .navigationTitle("All Treatments")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search treatments...")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        showTreatments = false
                    }
                    .foregroundColor(AppColors.warmBrown)
                }
            }
            .sheet(item: $selectedTreatment) { treatment in
                TreatmentDetailView(treatment: treatment)
            }
        }
    }
}

// MARK: - Treatment Row View

struct TreatmentRowView: View {
    let treatment: Treatment
    let onTap: () -> Void
    @StateObject private var favoritesManager = FavoritesManager.shared
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(treatment.category.organicColor.opacity(0.15))
                        .frame(width: 44, height: 44)
                    
                    Image(systemName: treatment.icon)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(treatment.category.organicColor)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(treatment.name)
                        .font(AppTypography.title)
                        .foregroundColor(AppColors.textPrimary)
                        .lineLimit(1)
                    
                    Text(treatment.shortDescription)
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textSecondary)
                        .lineLimit(2)
                }
                
                Spacer()
                
                if favoritesManager.isFavorite(treatment.id) {
                    Image(systemName: "bookmark.fill")
                        .font(.system(size: 14))
                        .foregroundColor(AppColors.warmBrown)
                }
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(AppColors.textTertiary)
            }
            .padding(16)
            .organicCard()
        }
        .buttonStyle(PressableButtonStyle(scaleAmount: 0.98))
        .accessibilityLabel("\(treatment.name). \(treatment.shortDescription)")
        .accessibilityHint("Double tap to view detailed information about this treatment")
    }
}

// MARK: - Treatment Detail View

struct TreatmentDetailView: View {
    let treatment: Treatment
    @StateObject private var favoritesManager = FavoritesManager.shared
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ZStack {
                AppColors.backgroundGradient.ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // Header
                        headerSection
                        
                        // Full Description
                        descriptionSection
                        
                        // How It Works
                        howItWorksSection
                        
                        // Benefits
                        benefitsSection
                        
                        // Considerations
                        considerationsSection
                        
                        // Details
                        detailsSection
                    }
                    .padding(.horizontal, AppSpacing.screenHorizontal)
                    .padding(.vertical, AppSpacing.lg)
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                    .foregroundColor(AppColors.warmBrown)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        HapticManager.buttonTap()
                        favoritesManager.toggleFavorite(treatment.id)
                    }) {
                        Image(systemName: favoritesManager.isFavorite(treatment.id) ? "bookmark.fill" : "bookmark")
                            .foregroundColor(AppColors.warmBrown)
                    }
                    .buttonStyle(PressableButtonStyle(scaleAmount: 0.9))
                }
            }
        }
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(
                            LinearGradient(
                                colors: [treatment.category.organicColor, treatment.category.organicColor.opacity(0.7)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 64, height: 64)
                    
                    Image(systemName: treatment.icon)
                        .font(.system(size: 28, weight: .medium))
                        .foregroundColor(.white)
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    Text(treatment.name)
                        .font(AppTypography.headline)
                        .foregroundColor(AppColors.textPrimary)
                    
                    Text(treatment.category.rawValue)
                        .font(AppTypography.caption)
                        .foregroundColor(treatment.category.organicColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(treatment.category.organicColor.opacity(0.12))
                        .clipShape(Capsule())
                }
            }
            
            // Evidence Level Badge
            HStack(spacing: 8) {
                Circle()
                    .fill(treatment.evidenceLevel.color)
                    .frame(width: 8, height: 8)
                Text(treatment.evidenceLevel.rawValue)
                    .font(AppTypography.captionSmall)
                    .foregroundColor(treatment.evidenceLevel.color)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .organicCard()
    }
    
    private var descriptionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Overview")
                .font(AppTypography.title)
                .foregroundColor(AppColors.textPrimary)
            
            Text(treatment.fullDescription)
                .font(AppTypography.body)
                .foregroundColor(AppColors.textSecondary)
                .lineSpacing(5)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .organicCard()
    }
    
    private var howItWorksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "gearshape.fill")
                    .foregroundColor(AppColors.sage)
                Text("How It Works")
                    .font(AppTypography.title)
                    .foregroundColor(AppColors.textPrimary)
            }
            
            Text(treatment.howItWorks)
                .font(AppTypography.body)
                .foregroundColor(AppColors.textSecondary)
                .lineSpacing(5)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .organicCard()
    }
    
    private var benefitsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(AppColors.sage)
                Text("Benefits")
                    .font(AppTypography.title)
                    .foregroundColor(AppColors.textPrimary)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                ForEach(treatment.benefits, id: \.self) { benefit in
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(AppColors.sage)
                            .frame(width: 6, height: 6)
                            .padding(.top, 6)
                        
                        Text(benefit)
                            .font(AppTypography.body)
                            .foregroundColor(AppColors.textSecondary)
                    }
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .organicCard()
    }
    
    private var considerationsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(AppColors.terracotta)
                Text("Considerations")
                    .font(AppTypography.title)
                    .foregroundColor(AppColors.textPrimary)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                ForEach(treatment.considerations, id: \.self) { consideration in
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(AppColors.terracotta)
                            .frame(width: 6, height: 6)
                            .padding(.top, 6)
                        
                        Text(consideration)
                            .font(AppTypography.body)
                            .foregroundColor(AppColors.textSecondary)
                    }
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .organicCard()
    }
    
    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "clock.fill")
                    .foregroundColor(AppColors.warmBrown)
                Text("Typical Duration")
                    .font(AppTypography.title)
                    .foregroundColor(AppColors.textPrimary)
            }
            
            Text(treatment.typicalDuration)
                .font(AppTypography.body)
                .foregroundColor(AppColors.textSecondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .organicCard()
    }
}

// MARK: - Saved Treatments View

struct SavedTreatmentsView: View {
    @Binding var showSavedTreatments: Bool
    @StateObject private var favoritesManager = FavoritesManager.shared
    @State private var selectedTreatment: Treatment?
    
    private var savedTreatments: [Treatment] {
        TreatmentDatabase.shared.allTreatments().filter {
            favoritesManager.isFavorite($0.id)
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                AppColors.backgroundGradient.ignoresSafeArea()
                
                if savedTreatments.isEmpty {
                    emptyStateView
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(savedTreatments) { treatment in
                                TreatmentRowView(
                                    treatment: treatment,
                                    onTap: {
                                        HapticManager.buttonTap()
                                        selectedTreatment = treatment
                                    }
                                )
                            }
                        }
                        .padding(.horizontal, AppSpacing.screenHorizontal)
                        .padding(.vertical, AppSpacing.lg)
                    }
                }
            }
            .navigationTitle("Saved Treatments")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        showSavedTreatments = false
                    }
                    .foregroundColor(AppColors.warmBrown)
                }
            }
            .sheet(item: $selectedTreatment) { treatment in
                TreatmentDetailView(treatment: treatment)
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "bookmark")
                .font(.system(size: 48, weight: .light))
                .foregroundColor(AppColors.warmTaupe)
            
            Text("No Saved Treatments")
                .font(AppTypography.headline)
                .foregroundColor(AppColors.textPrimary)
            
            Text("Tap the bookmark icon on any treatment to save it for later.")
                .font(AppTypography.body)
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }
}

// MARK: - Treatment Categories View

struct TreatmentCategoriesView: View {
    @Binding var showCategories: Bool
    var onPersonalizationComplete: (PersonalizationDestination) -> Void
    @State private var selectedCategory: TreatmentCategory?
    @State private var selectedTreatmentTypesDomain: SymptomDomain?
    @State private var selectedTreatmentTypesGoalContext: PrimaryGoal?
    @State private var showPersonalize = false
    
    var body: some View {
        NavigationView {
            ZStack {
                AppColors.backgroundGradient.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Intro Section
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Explore by Category")
                                .font(AppTypography.headline)
                                .foregroundColor(AppColors.textPrimary)
                            
                            Text("Browse treatment options organized by type. Each category contains evidence-based treatments with detailed information to help you make informed decisions.")
                                .font(AppTypography.body)
                                .foregroundColor(AppColors.textSecondary)
                                .lineSpacing(4)
                        }
                        .padding(.horizontal, AppSpacing.screenHorizontal)
                        .padding(.top, AppSpacing.lg)
                        
                        // Categories List
                        VStack(spacing: 16) {
                            ForEach(TreatmentCategory.allCases) { category in
                                CategoryCardView(
                                    category: category,
                                    onTap: {
                                        HapticManager.buttonTap()
                                        selectedCategory = category
                                    }
                                )
                            }
                        }
                        .padding(.horizontal, AppSpacing.screenHorizontal)
                        .padding(.bottom, AppSpacing.lg)
                    }
                }
            }
            .navigationTitle("Treatment Categories")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        showCategories = false
                    }
                    .foregroundColor(AppColors.warmBrown)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showPersonalize = true }) {
                        Text("Personalize")
                            .foregroundColor(AppColors.terracotta)
                    }
                }
            }
            .sheet(item: $selectedCategory) { category in
                TreatmentCategoryDetailView(category: category)
            }
            .sheet(item: $selectedTreatmentTypesDomain) { domain in
                SymptomDomainDetailView(
                    domain: domain,
                    presentationStyle: .groupedByCategory,
                    goalContext: selectedTreatmentTypesGoalContext
                )
            }
            .sheet(isPresented: $showPersonalize) {
                PersonalizeView(isPresented: $showPersonalize) { selection in
                    showPersonalize = false
                    handlePersonalization(selection.destination)
                }
            }
        }
    }

    private func handlePersonalization(_ destination: PersonalizationDestination) {
        switch destination {
        case .stayCurrentScreen, .categoryList:
            break
        case .categoryDetail(let category):
            selectedCategory = category
        case .treatmentTypesForDomain(let domain, let goal):
            selectedTreatmentTypesGoalContext = goal
            selectedTreatmentTypesDomain = domain
        case .crisisResources, .symptomList, .symptomDetail(_, _):
            showCategories = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                onPersonalizationComplete(destination)
            }
        }
    }
}

// MARK: - Category Card View

struct CategoryCardView: View {
    let category: TreatmentCategory
    let onTap: () -> Void
    
    // Cache treatment count to avoid recomputing on every render
    private var treatmentCount: Int {
        TreatmentCategoryCache.shared.count(for: category)
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(
                            LinearGradient(
                                colors: [category.organicColor, category.organicColor.opacity(0.7)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 56, height: 56)
                    
                    Image(systemName: category.icon)
                        .font(.system(size: 24, weight: .medium))
                        .foregroundColor(.white)
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    Text(category.rawValue)
                        .font(AppTypography.title)
                        .foregroundColor(AppColors.textPrimary)
                    
                    Text("\(treatmentCount) treatment\(treatmentCount == 1 ? "" : "s")")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textSecondary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(AppColors.textTertiary)
            }
            .padding(20)
            .organicCard()
        }
        .buttonStyle(PressableButtonStyle(scaleAmount: 0.98))
        .accessibilityLabel("\(category.rawValue), \(treatmentCount) treatment\(treatmentCount == 1 ? "" : "s") available")
        .accessibilityHint("Double tap to view treatments in this category")
    }
}

// MARK: - Treatment Category Cache (Performance Optimization)

struct TreatmentCategoryCache {
    static let shared = TreatmentCategoryCache()
    
    // Pre-computed counts for all categories (computed once at initialization)
    private let cachedCounts: [TreatmentCategory: Int]
    
    private init() {
        var counts: [TreatmentCategory: Int] = [:]
        // Pre-compute all counts on initialization to avoid filtering on every render
        for category in TreatmentCategory.allCases {
            counts[category] = TreatmentDatabase.shared.treatments(for: category).count
        }
        self.cachedCounts = counts
    }
    
    func count(for category: TreatmentCategory) -> Int {
        return cachedCounts[category] ?? 0
    }
}

// MARK: - Treatment Category Detail View

struct TreatmentCategoryDetailView: View {
    let category: TreatmentCategory
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTreatment: Treatment?
    
    private var treatments: [Treatment] {
        TreatmentDatabase.shared.treatments(for: category)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                AppColors.backgroundGradient.ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Category Header
                        categoryHeader
                        
                        // Treatments List
                        VStack(spacing: 12) {
                            ForEach(treatments) { treatment in
                                TreatmentRowView(
                                    treatment: treatment,
                                    onTap: {
                                        HapticManager.buttonTap()
                                        selectedTreatment = treatment
                                    }
                                )
                            }
                        }
                    }
                    .padding(.horizontal, AppSpacing.screenHorizontal)
                    .padding(.vertical, AppSpacing.lg)
                }
            }
            .navigationTitle(category.rawValue)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                    .foregroundColor(AppColors.warmBrown)
                }
            }
            .sheet(item: $selectedTreatment) { treatment in
                TreatmentDetailView(treatment: treatment)
            }
        }
    }
    
    private var categoryHeader: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(
                            LinearGradient(
                                colors: [category.organicColor, category.organicColor.opacity(0.7)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 56, height: 56)
                    
                    Image(systemName: category.icon)
                        .font(.system(size: 24, weight: .medium))
                        .foregroundColor(.white)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(category.rawValue)
                        .font(AppTypography.headline)
                        .foregroundColor(AppColors.textPrimary)
                    
                    Text("\(treatments.count) treatment options")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textSecondary)
                }
            }
            
            Text(category.description)
                .font(AppTypography.body)
                .foregroundColor(AppColors.textSecondary)
                .lineSpacing(5)
        }
        .padding(20)
        .organicCard()
    }
}

// MARK: - Crisis Resources View

struct CrisisResourcesView: View {
    @Environment(\.dismiss) private var dismiss
    var onPersonalizationComplete: (PersonalizationDestination) -> Void
    @State private var showPersonalize = false
    
    // Test mode: false = dial real 988/911. Set true only for local testing.
    @AppStorage("emergencyTestMode") private var emergencyTestMode = false
    
    var body: some View {
        NavigationView {
            ZStack {
                // Soft warm background
                AppColors.backgroundGradient
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Header Section
                        VStack(spacing: 16) {
                            // Heart Icon
                            ZStack {
                                Circle()
                                    .fill(Color.red.opacity(0.15))
                                    .frame(width: 100, height: 100)
                                
                                Image(systemName: "heart.fill")
                                    .font(.system(size: 48, weight: .medium))
                                    .foregroundColor(.red)
                            }
                            .padding(.top, 20)
                            
                            Text("Immediate Support")
                                .font(AppTypography.displaySmall)
                                .foregroundColor(AppColors.textPrimary)
                            
                            Text("If you or someone else may be in immediate danger or significant distress, use the resources below for immediate support.")
                                .font(AppTypography.body)
                                .foregroundColor(AppColors.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 20)
                        }
                        .padding(.bottom, 8)
                        
                        // Immediate Crisis Support Section
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Immediate Crisis Support")
                                .font(AppTypography.headline)
                                .foregroundColor(Color(red: 0/255, green: 100/255, blue: 0/255))
                                .padding(.horizontal, AppSpacing.screenHorizontal)
                            
                            // 988 Suicide & Crisis Lifeline Card
                            crisisHotlineCard(
                                icon: "phone.fill",
                                iconColor: .red,
                                iconBackground: Color.red.opacity(0.12),
                                title: "Call 988 Suicide & Crisis Lifeline (U.S.)",
                                subtitle: emergencyTestMode ? "TEST MODE: Will dial test number" : "24/7 confidential support",
                                phoneNumber: emergencyTestMode ? "5555555555" : "988"
                            )
                            .padding(.horizontal, AppSpacing.screenHorizontal)
                        }
                        
                        // Emergency Medical Help Section
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Emergency Medical Help")
                                .font(AppTypography.headline)
                                .foregroundColor(Color(red: 0/255, green: 100/255, blue: 0/255))
                                .padding(.horizontal, AppSpacing.screenHorizontal)
                            
                            // Call 911 Card
                            emergency911Card
                                .padding(.horizontal, AppSpacing.screenHorizontal)
                        }
                        
                        // Test Mode Notice
                        if emergencyTestMode {
                            VStack(spacing: 8) {
                                HStack(spacing: 6) {
                                    Image(systemName: "testtube.2")
                                        .font(.system(size: 14))
                                    Text("TEST MODE ACTIVE")
                                        .font(.system(size: 13, weight: .semibold))
                                }
                                .foregroundColor(.orange)
                                
                                Text("Emergency buttons will dial test numbers instead of real emergency services. Disable test mode in Settings before release.")
                                    .font(AppTypography.caption)
                                    .foregroundColor(AppColors.textSecondary)
                                    .multilineTextAlignment(.center)
                            }
                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.orange.opacity(0.1))
                            )
                            .padding(.horizontal, AppSpacing.screenHorizontal)
                        }
                        
                        // Disclaimer
                        VStack(spacing: 8) {
                            Text("This app provides educational information about mental health treatment options.\n\nIt does not provide medical advice, diagnosis, or treatment, and it is not a substitute for professional care. Always consult a qualified healthcare professional about care decisions.")
                                .font(AppTypography.caption)
                                .foregroundColor(AppColors.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.horizontal, AppSpacing.screenHorizontal)
                        .padding(.bottom, 30)
                    }
                }
            }
            .navigationTitle("Crisis Resources")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { showPersonalize = true }) {
                        Text("Personalize")
                            .foregroundColor(AppColors.terracotta)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        HapticManager.buttonTap()
                        dismiss()
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    .buttonStyle(PressableButtonStyle(scaleAmount: 0.9))
                }
            }
            .sheet(isPresented: $showPersonalize) {
                PersonalizeView(isPresented: $showPersonalize) { selection in
                    showPersonalize = false
                    handlePersonalization(selection.destination)
                }
            }
        }
    }

    private func handlePersonalization(_ destination: PersonalizationDestination) {
        switch destination {
        case .stayCurrentScreen, .crisisResources:
            break
        case .categoryList, .categoryDetail, .symptomList, .symptomDetail(_, _), .treatmentTypesForDomain(_, _):
            dismiss()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                onPersonalizationComplete(destination)
            }
        }
    }
    
    // Crisis Hotline Card Component
    private func crisisHotlineCard(
        icon: String,
        iconColor: Color,
        iconBackground: Color,
        title: String,
        subtitle: String,
        phoneNumber: String
    ) -> some View {
        Button(action: {
            HapticManager.primaryAction()
            if let url = URL(string: "tel:\(phoneNumber)") {
                UIApplication.shared.open(url)
            }
        }) {
            HStack(spacing: 14) {
                // Icon
                ZStack {
                    Circle()
                        .fill(iconBackground)
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: icon)
                        .font(.system(size: 22, weight: .medium))
                        .foregroundColor(iconColor)
                }
                
                // Text Content
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(AppTypography.title)
                        .foregroundColor(AppColors.textPrimary)
                        .multilineTextAlignment(.leading)
                    
                    Text(subtitle)
                        .font(AppTypography.caption)
                        .foregroundColor(emergencyTestMode ? .orange : AppColors.textSecondary)
                }
                
                Spacer()
                
                // Call Action
                Image(systemName: "phone.fill")
                    .font(.system(size: 20))
                    .foregroundColor(iconColor)
            }
            .padding(16)
            .background(AppColors.cardBackground)
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(AppColors.border, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(PressableButtonStyle(scaleAmount: 0.98))
    }
    
    // 911 Emergency Card
    private var emergency911Card: some View {
        Button(action: {
            HapticManager.primaryAction()
            let phoneNumber = emergencyTestMode ? "5555555555" : "911"
            if let url = URL(string: "tel:\(phoneNumber)") {
                UIApplication.shared.open(url)
            }
        }) {
            HStack(spacing: 14) {
                // Icon
                ZStack {
                    Circle()
                        .fill(Color.red.opacity(0.12))
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 22, weight: .medium))
                        .foregroundColor(.red)
                }
                
                // Text Content
                VStack(alignment: .leading, spacing: 4) {
                    Text("Call Emergency Services (911) for immediate danger")
                        .font(AppTypography.title)
                        .foregroundColor(AppColors.textPrimary)
                        .multilineTextAlignment(.leading)
                    
                    Text(emergencyTestMode ? "TEST MODE: Will dial test number" : "Emergency Services")
                        .font(AppTypography.caption)
                        .foregroundColor(emergencyTestMode ? .orange : AppColors.textSecondary)
                }
                
                Spacer()
                
                // Call Action with arrow
                Image(systemName: "phone.arrow.up.right.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.red)
            }
            .padding(16)
            .background(Color.red.opacity(0.08))
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.red.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(PressableButtonStyle(scaleAmount: 0.98))
    }
}

// MARK: - Find Provider View

struct FindProviderView: View {
    @Binding var showFindProvider: Bool
    @Environment(\.dismiss) private var dismiss
    var onPersonalizationComplete: (PersonalizationDestination) -> Void
    @State private var showPersonalize = false
    @State private var selectedTreatmentTypesDomain: SymptomDomain?
    @State private var selectedTreatmentTypesGoalContext: PrimaryGoal?
    
    let conditions: [(name: String, icon: String, searchQuery: String)] = [
        ("Depression", "cloud.rain.fill", "depression+therapist+psychiatrist+near+me"),
        ("Anxiety", "waveform.path.ecg", "anxiety+therapist+psychiatrist+near+me"),
        ("PTSD", "bolt.heart.fill", "PTSD+trauma+therapist+near+me"),
        ("Chronic Pain", "bandage.fill", "chronic+pain+specialist+mental+health+near+me"),
        ("ADHD", "brain.head.profile", "ADHD+psychiatrist+therapist+near+me"),
        ("Sleep Disorders", "moon.zzz.fill", "sleep+disorder+specialist+therapist+near+me"),
        ("Bipolar Disorder", "arrow.up.arrow.down.circle.fill", "bipolar+disorder+psychiatrist+near+me"),
        ("OCD", "arrow.triangle.2.circlepath", "OCD+therapist+specialist+near+me"),
        ("Eating Disorders", "leaf.fill", "eating+disorder+therapist+specialist+near+me"),
        ("Substance Use", "pills.fill", "addiction+substance+abuse+counselor+near+me")
    ]
    
    var body: some View {
        NavigationView {
            ZStack {
                AppColors.backgroundGradient
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Header
                        VStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(AppColors.terracotta.opacity(0.15))
                                    .frame(width: 80, height: 80)
                                
                                Image(systemName: "person.2.fill")
                                    .font(.system(size: 36, weight: .medium))
                                    .foregroundColor(AppColors.terracotta)
                            }
                            
                            Text("Find a Provider")
                                .font(AppTypography.displaySmall)
                                .foregroundColor(AppColors.textPrimary)
                            
                            Text("Select a condition to find specialized providers in your area")
                                .font(AppTypography.body)
                                .foregroundColor(AppColors.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 20)
                        }
                        .padding(.top, 20)
                        
                        // Conditions List
                        VStack(spacing: 12) {
                            ForEach(conditions, id: \.name) { condition in
                                ConditionProviderCard(
                                    name: condition.name,
                                    icon: condition.icon,
                                    searchQuery: condition.searchQuery
                                )
                            }
                        }
                        .padding(.horizontal, AppSpacing.screenHorizontal)
                        
                        // General Search Option
                        VStack(spacing: 12) {
                            Text("Or search for any provider")
                                .font(AppTypography.caption)
                                .foregroundColor(AppColors.textTertiary)
                            
                            Button(action: {
                                HapticManager.primaryAction()
                                if let url = URL(string: "https://www.google.com/search?q=mental+health+providers+near+me") {
                                    UIApplication.shared.open(url)
                                }
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "magnifyingglass")
                                        .font(.system(size: 14, weight: .medium))
                                    Text("Search All Providers")
                                        .font(AppTypography.button)
                                }
                                .foregroundColor(AppColors.warmBrown)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(AppColors.warmBrown.opacity(0.12))
                                .cornerRadius(12)
                            }
                            .buttonStyle(PressableButtonStyle(scaleAmount: 0.98))
                            .padding(.horizontal, AppSpacing.screenHorizontal)
                        }
                        .padding(.top, 8)
                        .padding(.bottom, 30)
                    }
                }
            }
            .navigationTitle("Find a Provider")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { showPersonalize = true }) {
                        Text("Personalize")
                            .foregroundColor(AppColors.terracotta)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        HapticManager.buttonTap()
                        dismiss()
                    }
                    .foregroundColor(AppColors.warmBrown)
                }
            }
            .sheet(isPresented: $showPersonalize) {
                PersonalizeView(isPresented: $showPersonalize) { selection in
                    showPersonalize = false
                    handlePersonalization(selection.destination)
                }
            }
            .sheet(item: $selectedTreatmentTypesDomain) { domain in
                SymptomDomainDetailView(
                    domain: domain,
                    presentationStyle: .groupedByCategory,
                    goalContext: selectedTreatmentTypesGoalContext
                )
            }
        }
    }

    private func handlePersonalization(_ destination: PersonalizationDestination) {
        switch destination {
        case .stayCurrentScreen:
            break
        case .treatmentTypesForDomain(let domain, let goal):
            selectedTreatmentTypesGoalContext = goal
            selectedTreatmentTypesDomain = domain
        case .crisisResources, .categoryList, .categoryDetail, .symptomList, .symptomDetail(_, _):
            showFindProvider = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                onPersonalizationComplete(destination)
            }
        }
    }
}

// MARK: - Condition Provider Card

struct ConditionProviderCard: View {
    let name: String
    let icon: String
    let searchQuery: String
    
    var body: some View {
        Button(action: {
            HapticManager.primaryAction()
            if let url = URL(string: "https://www.google.com/search?q=\(searchQuery)") {
                UIApplication.shared.open(url)
            }
        }) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(AppColors.sage.opacity(0.15))
                        .frame(width: 44, height: 44)
                    
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(AppColors.sage)
                }
                
                Text(name)
                    .font(AppTypography.title)
                    .foregroundColor(AppColors.textPrimary)
                
                Spacer()
                
                HStack(spacing: 6) {
                    Text("Find Provider")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.warmBrown)
                    
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(AppColors.warmBrown)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(AppColors.warmBrown.opacity(0.1))
                .cornerRadius(8)
            }
            .padding(16)
            .background(AppColors.cardBackground)
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(AppColors.border, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 3)
        }
        .buttonStyle(PressableButtonStyle(scaleAmount: 0.98))
        .accessibilityLabel("Find provider for \(name)")
        .accessibilityHint("Double tap to search for providers specializing in \(name)")
    }
}

// MARK: - Symptom Domains View

struct SymptomDomainsView: View {
    @Binding var showDomains: Bool
    var onPersonalizationComplete: (PersonalizationDestination) -> Void
    @State private var selectedDomain: SymptomDomain?
    @State private var selectedTreatmentTypesDomain: SymptomDomain?
    @State private var selectedDomainGoalContext: PrimaryGoal?
    @State private var selectedTreatmentTypesGoalContext: PrimaryGoal?
    @State private var showPersonalize = false
    
    var body: some View {
        NavigationView {
            ZStack {
                AppColors.backgroundGradient.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 16) {
                        Text("What are you experiencing?")
                            .font(AppTypography.headline)
                            .foregroundColor(AppColors.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 4)
                        
                        ForEach(SymptomDomainDatabase.shared.domains) { domain in
                            SymptomDomainCardView(
                                domain: domain,
                                onTap: {
                                    HapticManager.buttonTap()
                                    selectedDomainGoalContext = nil
                                    selectedDomain = domain
                                }
                            )
                        }
                    }
                    .padding(.horizontal, AppSpacing.screenHorizontal)
                    .padding(.vertical, AppSpacing.lg)
                }
            }
            .navigationTitle("Symptom Areas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        showDomains = false
                    }
                    .foregroundColor(AppColors.warmBrown)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showPersonalize = true }) {
                        Text("Personalize")
                            .foregroundColor(AppColors.terracotta)
                    }
                }
            }
            .sheet(item: $selectedDomain) { domain in
                SymptomDomainDetailView(domain: domain, goalContext: selectedDomainGoalContext)
            }
            .sheet(item: $selectedTreatmentTypesDomain) { domain in
                SymptomDomainDetailView(
                    domain: domain,
                    presentationStyle: .groupedByCategory,
                    goalContext: selectedTreatmentTypesGoalContext
                )
            }
            .sheet(isPresented: $showPersonalize) {
                PersonalizeView(isPresented: $showPersonalize) { selection in
                    showPersonalize = false
                    handlePersonalization(selection.destination)
                }
            }
        }
    }

    private func handlePersonalization(_ destination: PersonalizationDestination) {
        switch destination {
        case .stayCurrentScreen, .symptomList:
            break
        case .symptomDetail(let domain, let goal):
            selectedDomainGoalContext = goal
            selectedDomain = domain
        case .treatmentTypesForDomain(let domain, let goal):
            selectedTreatmentTypesGoalContext = goal
            selectedTreatmentTypesDomain = domain
        case .crisisResources, .categoryList, .categoryDetail:
            showDomains = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                onPersonalizationComplete(destination)
            }
        }
    }
}

// MARK: - Symptom Domain Card View

struct SymptomDomainCardView: View {
    let domain: SymptomDomain
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(domain.color.opacity(0.15))
                        .frame(width: 56, height: 56)
                    
                    Image(systemName: domain.icon)
                        .font(.system(size: 24, weight: .medium))
                        .foregroundColor(domain.color)
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    Text(domain.name)
                        .font(AppTypography.title)
                        .foregroundColor(AppColors.textPrimary)
                    
                    Text(domain.description)
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textSecondary)
                        .lineLimit(2)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(AppColors.textTertiary)
            }
            .padding(20)
            .organicCard()
        }
        .buttonStyle(PressableButtonStyle(scaleAmount: 0.98))
        .accessibilityLabel("\(domain.name). \(domain.description)")
        .accessibilityHint("Double tap to view treatments for this symptom area")
    }
}

// MARK: - Symptom Domain Detail View

enum SymptomDomainPresentationStyle {
    case recommendedList
    case groupedByCategory
}

struct SymptomDomainDetailView: View {
    let domain: SymptomDomain
    var presentationStyle: SymptomDomainPresentationStyle = .recommendedList
    var goalContext: PrimaryGoal? = nil
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTreatment: Treatment?
    
    private var relatedTreatments: [Treatment] {
        domain.relatedTreatmentIds.compactMap { id in
            TreatmentDatabase.shared.treatment(withId: id)
        }
    }

    private var groupedTreatments: [(category: TreatmentCategory, treatments: [Treatment])] {
        let grouped = Dictionary(grouping: relatedTreatments, by: \.category)

        return TreatmentCategory.allCases.compactMap { category in
            guard let treatments = grouped[category], !treatments.isEmpty else { return nil }
            return (category, treatments)
        }
    }

    private var guidanceText: String? {
        switch goalContext {
        case .forMyself:
            return "These options are organized to help you explore care choices that may be relevant to what you're experiencing."
        case .forSomeoneElse:
            return "Use this overview to learn about options and support conversations with someone you care about."
        case .preparingForVisit:
            return "Use this summary to prepare questions, compare options, and plan what you want to discuss with your provider."
        case .justLearning, .crisis, nil:
            return nil
        }
    }

    private var groupedHeaderTitle: String {
        switch goalContext {
        case .preparingForVisit:
            return "Treatments to Review Before Your Visit"
        case .forSomeoneElse:
            return "Treatment Types to Explore Together"
        default:
            return "Recommended by Treatment Type"
        }
    }

    private var listHeaderTitle: String {
        switch goalContext {
        case .preparingForVisit:
            return "Treatments to Review"
        case .forSomeoneElse:
            return "Helpful Treatments to Explore"
        default:
            return "Helpful Treatments"
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                AppColors.backgroundGradient.ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Domain Header
                        domainHeader
                        
                        if presentationStyle == .groupedByCategory {
                            groupedTreatmentSections
                        } else {
                            recommendedTreatmentList
                        }
                    }
                    .padding(.horizontal, AppSpacing.screenHorizontal)
                    .padding(.vertical, AppSpacing.lg)
                }
            }
            .navigationTitle(domain.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                    .foregroundColor(AppColors.warmBrown)
                }
            }
            .sheet(item: $selectedTreatment) { treatment in
                TreatmentDetailView(treatment: treatment)
            }
        }
    }
    
    private var domainHeader: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(domain.color.opacity(0.15))
                        .frame(width: 56, height: 56)
                    
                    Image(systemName: domain.icon)
                        .font(.system(size: 24, weight: .medium))
                        .foregroundColor(domain.color)
                }
                
                Text(domain.name)
                    .font(AppTypography.headline)
                    .foregroundColor(AppColors.textPrimary)
            }
            
            Text(domain.description)
                .font(AppTypography.body)
                .foregroundColor(AppColors.textSecondary)
                .lineSpacing(5)

            if let guidanceText {
                Text(guidanceText)
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.textTertiary)
                    .lineSpacing(4)
            }

            if presentationStyle == .groupedByCategory {
                Text("Recommended treatment types for this focus area")
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.textTertiary)
            }
        }
        .padding(20)
        .organicCard()
    }

    private var recommendedTreatmentList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(listHeaderTitle)
                .font(AppTypography.title)
                .foregroundColor(AppColors.textPrimary)
                .padding(.horizontal, 4)

            ForEach(relatedTreatments) { treatment in
                TreatmentRowView(
                    treatment: treatment,
                    onTap: {
                        HapticManager.buttonTap()
                        selectedTreatment = treatment
                    }
                )
            }
        }
    }

    private var groupedTreatmentSections: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(groupedHeaderTitle)
                .font(AppTypography.title)
                .foregroundColor(AppColors.textPrimary)
                .padding(.horizontal, 4)

            ForEach(groupedTreatments, id: \.category) { section in
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: section.category.icon)
                            .foregroundColor(section.category.organicColor)
                        Text(section.category.rawValue)
                            .font(AppTypography.title)
                            .foregroundColor(AppColors.textPrimary)
                    }
                    .padding(.horizontal, 4)

                    ForEach(section.treatments) { treatment in
                        TreatmentRowView(
                            treatment: treatment,
                            onTap: {
                                HapticManager.buttonTap()
                                selectedTreatment = treatment
                            }
                        )
                    }
                }
            }
        }
    }
}

// MARK: - Privacy Policy View

// MARK: - Legal Section (dropdown state)
private enum LegalSection: String, CaseIterable {
    case medical = "Medical Disclaimer"
    case privacy = "Privacy"
    case terms = "Terms of Service"
}

struct PrivacyPolicyView: View {
    @Binding var showPrivacyPolicy: Bool
    @State private var expandedSection: LegalSection?
    @State private var showResetGuidedSetupAlert = false

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.backgroundGradient.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // App Info Section
                        VStack(alignment: .leading, spacing: 16) {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(
                                            LinearGradient(
                                                colors: [AppColors.warmBrown, AppColors.warmBrownDark],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 56, height: 56)

                                    Image(systemName: "heart.text.square.fill")
                                        .font(.system(size: 24, weight: .medium))
                                        .foregroundColor(.white)
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Mental Health Care Guide")
                                        .font(AppTypography.headline)
                                        .foregroundColor(AppColors.textPrimary)

                                    Text("Mind Relief Studios, LLC")
                                        .font(AppTypography.caption)
                                        .foregroundColor(AppColors.textSecondary)
                                }
                            }

                            Text("Version 1.5")
                                .font(AppTypography.caption)
                                .foregroundColor(AppColors.textTertiary)

                            Button(action: {
                                showResetGuidedSetupAlert = true
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "arrow.counterclockwise")
                                        .font(.system(size: 13, weight: .semibold))
                                    Text("Reset Guided Setup")
                                        .font(AppTypography.buttonSecondary)
                                }
                                .foregroundColor(AppColors.warmBrown)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(AppColors.warmBrown.opacity(0.1))
                                .cornerRadius(10)
                            }
                            .buttonStyle(PressableButtonStyle(scaleAmount: 0.98))

                            Text("This clears your saved start screen and guidance preferences and returns you to the setup flow.")
                                .font(AppTypography.caption)
                                .foregroundColor(AppColors.textSecondary)
                                .lineSpacing(4)
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .organicCard()

                        // Dropdown: Medical Disclaimer
                        legalDropdownCard(
                            section: .medical,
                            icon: "exclamationmark.triangle.fill",
                            iconColor: AppColors.terracotta,
                            content: Self.medicalDisclaimerText
                        )

                        // Dropdown: Privacy
                        legalDropdownCard(
                            section: .privacy,
                            icon: "lock.shield.fill",
                            iconColor: AppColors.sage,
                            content: Self.privacyStatementText
                        )

                        // Dropdown: Terms of Service
                        legalDropdownCard(
                            section: .terms,
                            icon: "doc.text.fill",
                            iconColor: AppColors.warmBrown,
                            content: Self.termsOfServiceText
                        )
                    }
                    .padding(.horizontal, AppSpacing.screenHorizontal)
                    .padding(.vertical, AppSpacing.lg)
                }
            }
            .navigationTitle("About & Privacy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        showPrivacyPolicy = false
                    }
                    .foregroundColor(AppColors.warmBrown)
                }
            }
            .alert("Reset Guided Setup?", isPresented: $showResetGuidedSetupAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Reset", role: .destructive) {
                    OnboardingStorage.resetGuidedSetup()
                    showPrivacyPolicy = false
                    NotificationCenter.default.post(name: .resetGuidedSetup, object: nil)
                }
            } message: {
                Text("This will clear your saved onboarding choices, guided recommendations, and default start screen.")
            }
        }
    }

    private func legalDropdownCard(section: LegalSection, icon: String, iconColor: Color, content: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: {
                withAnimation(.easeInOut(duration: 0.25)) {
                    expandedSection = expandedSection == section ? nil : section
                }
            }) {
                HStack {
                    Image(systemName: icon)
                        .foregroundColor(iconColor)
                    Text(section.rawValue)
                        .font(AppTypography.title)
                        .foregroundColor(AppColors.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(AppColors.textTertiary)
                        .rotationEffect(.degrees(expandedSection == section ? 90 : 0))
                }
                .padding(20)
                .organicCard()
            }
            .buttonStyle(PressableButtonStyle(scaleAmount: 0.98))

            if expandedSection == section {
                ScrollView {
                    Text(content)
                        .font(AppTypography.body)
                        .foregroundColor(AppColors.textSecondary)
                        .lineSpacing(5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(20)
                }
                .frame(maxHeight: 320)
                .background(AppColors.cardBackground)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(AppColors.border, lineWidth: 1)
                )
                .padding(.top, 8)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private static let medicalDisclaimerText = """
    Mind Relief Studios, LLC Legal Terms

    Medical Disclaimer
    Last Modified Date: March 13, 2026

    The information and tools provided by the Mind Relief Studios, LLC ("Mind Relief Studios") suite of applications (the "Apps") are for general educational and informational purposes only. The Apps do not provide medical advice, diagnosis, or treatment and do not constitute medical, psychological, psychiatric, or therapeutic advice.

    The Apps do not interpret user data, assign diagnoses, or make treatment recommendations.
    Use of the Apps does not create a physician–patient or clinician–patient relationship between you and Mind Relief or any of its affiliates or subsidiaries.

    Do not rely on the Apps as a substitute for professional medical advice, diagnosis, or treatment. Always seek the advice of a qualified healthcare provider with any questions you may have regarding a medical or mental health condition. Do not disregard, delay, or avoid seeking professional mental health advice because of information or guidance provided through the Apps.

    If you are experiencing distress, worsening symptoms, or thoughts of harming yourself or others, seek immediate assistance by contacting emergency services, a crisis hotline, or a qualified healthcare professional.

    While reasonable efforts are made to provide accurate and up-to-date information, no guarantees are made regarding completeness, reliability, or applicability to your individual situation.

    By using the Apps, you acknowledge and agree that all use is at your own discretion and risk.
    """

    private static let privacyStatementText = """
    Mind Relief Studios, LLC Legal Terms

    Privacy Statement
    Last Modified Date: March 13, 2026

    Mind Relief Studios, LLC ("Mind Relief Studios") believes information about your mental health journey is yours and should remain that way. This Privacy Statement governs our collection and use of personal and non-personal data with respect to the Apps. We have a privacy-first approach that prioritizes data minimization and enables you to research your mental health status and treatment options while protecting your privacy. Our suite of mental health apps (the "Apps"), including but not limited to Treatment Finder, Mental Health Care Guide, Threshold, and SignalWell, do not collect or share your personal data with any third parties. Any personal information you enter into the Apps is stored locally on your device and is not transmitted to Mind Relief Studios.

    What this means for you:
    • No personal information (name, email, phone number, etc.) is required to use the Apps;
    • No user accounts are created within the Apps; and
    • No data from the Apps is transmitted to third-party servers.

    You may have the option to enter your name into the Apps if you choose. This data remains on your device and is not transmitted to Mind Relief Studios. Data you create in the Apps (such as check-in history, voice baseline values, and reminder preferences) is stored only on your device. Mind Relief Studios does not receive, access, or store this data. Some of the Apps, such as SignalWell and Threshold, may utilize voice or audio input as part of their core functionality. Any voice or audio data collected within these Apps is processed and stored exclusively on your device. No audio recordings, voice data, or derived summaries are ever transmitted to or stored on any external server. We never receive, access, or store voice or audio input.

    The Apps do not use analytics, tracking tools, or third-party advertising services. We do not collect usage data, crash reports tied to personal identifiers, or behavioral data of any kind.

    This privacy-first approach is intentional and reflects Mind Relief Studios' mission to provide neutral, educational resources to support you.

    Non-Personal Data Collected by the Apps
    The Apps may collect non-personal data, such as onboarding data, when you install one of the Apps (an operating system signal that the App has been installed). The Apps may also collect numerical summaries from your voice or mood check-ins, which are not tied to any personal information. This information is used solely to provide services within the Apps and maintain functionality, and remains on your device. This information is not sent to any third-party servers or to Mind Relief Studios.

    User-Initiated Data Export
    Some Mind Relief Studios Apps may allow you to print or export a PDF version of data you have personally entered into the Apps. This export feature is available solely at your request and is initiated only by you. Mind Relief Studios does not initiate, access, receive, or retain any data generated through this export feature, and we are not able to collect the data you have personally entered into the Apps.

    Children's Privacy
    Our Apps are not directed to children under the age of 13. We do not knowingly collect any information from children under 13. If you believe a child has provided information through one of our Apps, please contact us, and we will take commercially reasonable actions to delete that data.

    Changes to This Statement
    We reserve the right to update this Privacy Statement at any time. Any changes will be reflected by an updated Effective Date above. Continued use of any Mind Relief Studios Apps following a policy update constitutes acceptance of the revised policy.

    Contact
    For questions or concerns regarding this Privacy Statement, please contact:
    Mind Relief Studios, LLC
    info@mindrelief.app
    """

    private static let termsOfServiceText = """
    Mind Relief Studios, LLC Legal Terms

    Terms of Service
    Last Modified Date: March 13, 2026

    These Terms of Service ("Terms") are entered into by and between you and Mind Relief Studios, LLC ("Mind Relief Studios"). The following terms and conditions govern your use of our suite of applications, including but not limited to Treatment Finder, Mental Health Care Guide, Threshold, and SignalWell (the "Apps"). By downloading, installing, accessing, or using the Apps, you agree to these Terms. If you do not agree, do not download or install the Apps. By using the Apps, or by clicking to accept or agree to the Terms when this option is made available to you, you accept and agree to be bound and abide by these Terms, and acknowledge that you have read and understood our Privacy Statement. If you do not want to agree to these Terms, you must not download, install, access, or use the Apps.

    1. Nature of the Apps
    The Apps are designed for educational and informational purposes only. The Apps provide a suite of options to obtain general, non-personalized information about mental health treatment approaches, information about your mood, and publicly available resources.

    The Apps do not provide medical advice, diagnosis, treatment, or clinical evaluation.

    2. No Medical Relationship
    Use of the Apps does not establish a physician–patient, therapist–client, or any other clinical relationship.
    The Apps:
    • Do not provide medical advice
    • Do not diagnose any condition
    • Do not replace licensed medical or mental health care
    The Apps are not a substitute for professional medical care. You are solely responsible for seeking appropriate care from licensed professionals.

    3. User Responsibility
    The information presented on or through the Apps is made available solely for general information and education purposes. Mind Relief Studios does not warrant the accuracy, completeness, or usefulness of this information. Any reliance you place on such information is strictly at your own risk. Mind Relief Studios disclaims all liability and responsibility arising from any reliance placed on such materials by you and any other user of the Apps, or by anyone who may be informed of any of its contents.

    You agree to use the Apps responsibly and acknowledge that:
    • Any entries or inputs are self-reported and not verified
    • Outputs are informational or visual only and do not constitute interpretation
    • You are responsible for how you use any information provided
    You should not make medical decisions based solely on information from the Apps.

    4. Emergency Situations
    The Apps are not designed for crisis or emergency use.
    If you are experiencing a medical or mental health emergency, including thoughts of self-harm or harm to others, you must immediately contact:
    • Emergency services (e.g., 911 in the United States)
    • The 988 Suicide & Crisis Lifeline (U.S.)
    • A qualified crisis hotline or healthcare provider

    5. Free Trial and Purchase

    In-App Purchases
    While many of the Apps are available without charge, certain of the Apps may offer premium features available for a fee. The Apps may offer a 7-day free trial, which provides partial access to premium features.

    After the trial ends, continued access requires a one-time purchase.
    The price will be clearly displayed before purchase.

    Billing
    Payment is processed through your Apple ID account.
    The purchase is a one-time, non-recurring payment.
    There are no subscriptions or automatic renewals.

    Refunds
    All purchases are handled by Apple.
    Refund requests must be made through Apple and are subject to Apple's policies.

    6. Intellectual Property
    The Apps and their entire contents, features, and functionality (including but not limited to all information, software, text, displays, images, video, and audio, and the design, selection, and arrangement thereof) are owned by Mind Relief Studios, LLC., its licensors, or other providers of such material and are protected by the United States and international copyright, trademark, patent, trade secret, and other intellectual property or proprietary rights laws.

    7. Disclaimer of Warranties
    You understand that we cannot and do not guarantee or warrant that files available for downloading from the internet or the Apps will be free of viruses or other destructive code.
    You are responsible for implementing sufficient procedures and checkpoints to satisfy your particular requirements for anti-virus protection and accuracy of data input and output, and for maintaining a means external to our site for any reconstruction of any lost data.

    TO THE FULLEST EXTENT PROVIDED BY LAW, WE WILL NOT BE LIABLE FOR ANY LOSS OR DAMAGE CAUSED BY A DISTRIBUTED DENIAL-OF-SERVICE ATTACK, VIRUSES, OR OTHER TECHNOLOGICALLY HARMFUL MATERIAL THAT MAY INFECT YOUR COMPUTER EQUIPMENT, COMPUTER PROGRAMS, DATA, OR OTHER PROPRIETARY MATERIAL DUE TO YOUR USE OF THE APPS OR ANY SERVICES OR ITEMS OBTAINED THROUGH THE APPS, OR YOUR DOWNLOADING OF ANY MATERIAL POSTED ON IT, OR ON ANY WEBSITES LINKED TO IT.

    YOUR USE OF THE APPS, ITS CONTENT, AND ANY SERVICES OR ITEMS OBTAINED THROUGH THE APPS IS AT YOUR OWN RISK. THE APPS, THEIR CONTENT, AND ANY SERVICES OR ITEMS OBTAINED THROUGH THE APPS ARE PROVIDED ON AN "AS IS" AND "AS AVAILABLE" BASIS, WITHOUT ANY WARRANTIES OF ANY KIND, EITHER EXPRESS OR IMPLIED. NEITHER MIND RELIEF STUDIOS NOR ANY PERSON ASSOCIATED WITH MIND RELIEF STUDIOS MAKES ANY WARRANTY OR REPRESENTATION WITH RESPECT TO THE COMPLETENESS, SECURITY, RELIABILITY, QUALITY, ACCURACY, OR AVAILABILITY OF THE APPS. WITHOUT LIMITING THE FOREGOING, NEITHER MIND RELIEF STUDIOS NOR ANYONE ASSOCIATED WITH MIND RELIEF STUDIOS REPRESENTS OR WARRANTS THAT THE APPS, THEIR CONTENT, OR ANY SERVICES OR ITEMS OBTAINED THROUGH THE APPS WILL BE ACCURATE, RELIABLE, ERROR-FREE, OR UNINTERRUPTED, THAT DEFECTS WILL BE CORRECTED, THAT OUR SITE OR THE SERVER THAT MAKES THEM AVAILABLE ARE FREE OF VIRUSES OR OTHER HARMFUL COMPONENTS, OR THAT THE APPS, ANY SERVICES, OR ITEMS OBTAINED THROUGH THE APPS WILL OTHERWISE MEET YOUR NEEDS OR EXPECTATIONS.

    TO THE FULLEST EXTENT PROVIDED BY LAW, MIND RELIEF STUDIOS HEREBY DISCLAIMS ALL WARRANTIES OF ANY KIND, WHETHER EXPRESS OR IMPLIED, STATUTORY, OR OTHERWISE, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF MERCHANTABILITY, NON-INFRINGEMENT, AND FITNESS FOR PARTICULAR PURPOSE.

    THE FOREGOING DOES NOT AFFECT ANY WARRANTIES THAT CANNOT BE EXCLUDED OR LIMITED UNDER APPLICABLE LAW.

    7. Limitation of Liability
    TO THE FULLEST EXTENT PROVIDED BY LAW, IN NO EVENT WILL MIND RELIEF STUDIOS, ITS AFFILIATES, OR THEIR LICENSORS, SERVICE PROVIDERS, EMPLOYEES, AGENTS, OFFICERS, OR DIRECTORS BE LIABLE FOR DAMAGES OF ANY KIND, UNDER ANY LEGAL THEORY, ARISING OUT OF OR IN CONNECTION WITH YOUR USE, OR INABILITY TO USE, THE APPS, ANY WEBSITES OR OTHER CONTENT LINKED TO THEM, ANY RELIANCE ON ANY INFORMATION PROVIDED THROUGH OR BY THE APPS, ANY DECISIONS MADE BASED ON THE APPS, ANY CONTENT ON THE APPS OR SUCH OTHER WEBSITES, INCLUDING ANY DIRECT, INDIRECT, SPECIAL, INCIDENTAL, CONSEQUENTIAL, OR PUNITIVE DAMAGES, INCLUDING BUT NOT LIMITED TO, PERSONAL INJURY, PAIN AND SUFFERING, EMOTIONAL DISTRESS, LOSS OF REVENUE, LOSS OF PROFITS, LOSS OF BUSINESS OR ANTICIPATED SAVINGS, LOSS OF USE, LOSS OF GOODWILL, LOSS OF DATA, AND WHETHER CAUSED BY TORT (INCLUDING NEGLIGENCE), BREACH OF CONTRACT, OR OTHERWISE, EVEN IF FORESEEABLE.

    THE FOREGOING DOES NOT AFFECT ANY LIABILITY THAT CANNOT BE EXCLUDED OR LIMITED UNDER APPLICABLE LAW.

    8. Modifications
    We reserve the right to update or modify the Apps or Terms at any time. Continued use of the Apps after changes are posted constitutes acceptance of the updated Terms. Mind Relief Studios may update the content of the Apps from time to time, but their content is not necessarily complete or up-to-date. Any of the material in the Apps may be out of date at any given time, and Mind Relief Studios is under no obligation to update such material.

    9. Governing Law
    These Terms shall be governed by and construed in accordance with the laws of Illinois, without regard to conflict of law principles.

    10. Contact
    For questions regarding these Terms, please contact:
    info@mindrelief.app
    """
}


// MARK: - Managers

class FavoritesManager: ObservableObject {
    static let shared = FavoritesManager()
    
    @Published var favoriteTreatmentIds: Set<String> = [] {
        didSet {
            saveFavorites()
        }
    }
    
    private let favoritesKey = "savedTreatmentIds"
    
    init() {
        loadFavorites()
    }
    
    func getFavoriteCount() -> Int {
        return favoriteTreatmentIds.count
    }
    
    func isFavorite(_ treatmentId: String) -> Bool {
        favoriteTreatmentIds.contains(treatmentId)
    }
    
    func toggleFavorite(_ treatmentId: String) {
        if favoriteTreatmentIds.contains(treatmentId) {
            favoriteTreatmentIds.remove(treatmentId)
        } else {
            favoriteTreatmentIds.insert(treatmentId)
        }
    }
    
    private func saveFavorites() {
        UserDefaults.standard.set(Array(favoriteTreatmentIds), forKey: favoritesKey)
    }
    
    private func loadFavorites() {
        if let saved = UserDefaults.standard.stringArray(forKey: favoritesKey) {
            favoriteTreatmentIds = Set(saved)
        }
    }
}

