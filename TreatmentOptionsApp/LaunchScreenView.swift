import SwiftUI

// MARK: - Launch Screen View (Animated Splash)

struct LaunchScreenView: View {
    @State private var showBgShapes = false
    @State private var showIcon = false
    @State private var showDocument = false
    @State private var showHeart = false
    @State private var showLines = false
    @State private var showGlow = false
    @State private var showAppName = false
    @State private var showTagline = false
    @State private var showByLine = false
    @State private var floatOffset: CGFloat = 0
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [
                    Color(red: 0.96, green: 0.95, blue: 0.92),
                    Color(red: 0.92, green: 0.91, blue: 0.87),
                    Color(red: 0.91, green: 0.89, blue: 0.86)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            // Background decorative shapes
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.48, green: 0.45, blue: 0.38).opacity(0.08),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: 100
                    )
                )
                .frame(width: 200, height: 200)
                .offset(x: 100, y: -250)
                .opacity(showBgShapes ? 1 : 0)
            
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.48, green: 0.45, blue: 0.38).opacity(0.06),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: 75
                    )
                )
                .frame(width: 150, height: 150)
                .offset(x: -120, y: 200)
                .opacity(showBgShapes ? 1 : 0)
            
            VStack(spacing: 0) {
                // Icon with glow
                ZStack {
                    // Glow
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(red: 0.48, green: 0.45, blue: 0.38).opacity(0.12),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 0,
                                endRadius: 60
                            )
                        )
                        .frame(width: 140, height: 140)
                        .opacity(showGlow ? 1 : 0)
                        .scaleEffect(showGlow ? 1.1 : 1.0)
                        .animation(
                            Animation.easeInOut(duration: 1.5)
                                .repeatForever(autoreverses: true),
                            value: showGlow
                        )
                    
                    // Main icon circle
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.48, green: 0.45, blue: 0.38),
                                    Color(red: 0.36, green: 0.33, blue: 0.27)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 100, height: 100)
                        .shadow(color: Color(red: 0.36, green: 0.33, blue: 0.27).opacity(0.2), radius: 15, y: 8)
                        .overlay(
                            // Document and heart icon
                            ZStack {
                                // Document
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color(red: 0.96, green: 0.95, blue: 0.92))
                                    .frame(width: 36, height: 44)
                                    .opacity(showDocument ? 1 : 0)
                                
                                // Heart
                                Image(systemName: "heart.fill")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(Color(red: 0.48, green: 0.45, blue: 0.38))
                                    .offset(y: -6)
                                    .scaleEffect(showHeart ? 1 : 0)
                                    .opacity(showHeart ? 1 : 0)
                                
                                // Lines
                                VStack(spacing: 4) {
                                    RoundedRectangle(cornerRadius: 1)
                                        .fill(Color(red: 0.63, green: 0.60, blue: 0.55))
                                        .frame(width: showLines ? 20 : 0, height: 2.5)
                                    
                                    RoundedRectangle(cornerRadius: 1)
                                        .fill(Color(red: 0.63, green: 0.60, blue: 0.55))
                                        .frame(width: showLines ? 14 : 0, height: 2.5)
                                }
                                .offset(y: 10)
                            }
                        )
                }
                .scaleEffect(showIcon ? 1 : 0.7)
                .opacity(showIcon ? 1 : 0)
                .offset(y: floatOffset)
                
                // App name
                Text("Mental Health Care Guide")
                    .font(.custom("PlayfairDisplay-Medium", size: 22))
                    .foregroundColor(Color(red: 0.36, green: 0.33, blue: 0.27))
                    .padding(.top, 36)
                    .opacity(showAppName ? 1 : 0)
                    .offset(y: showAppName ? 0 : 15)
                
                // Tagline
                Text("Understand Your Care Options")
                    .font(.system(size: 13, weight: .regular))
                    .foregroundColor(Color(red: 0.54, green: 0.52, blue: 0.47))
                    .padding(.top, 10)
                    .opacity(showTagline ? 1 : 0)
                    .offset(y: showTagline ? 0 : 10)
                
                // By line
                Text("Mind Relief Studios, LLC")
                    .font(.system(size: 12, weight: .regular))
                    .foregroundColor(Color(red: 0.63, green: 0.60, blue: 0.55))
                    .padding(.top, 8)
                    .opacity(showByLine ? 1 : 0)
            }
        }
        .onAppear {
            startAnimation()
        }
    }
    
    private func startAnimation() {
        // Stage 1: Background shapes
        withAnimation(.easeOut(duration: 1.0).delay(0.1)) {
            showBgShapes = true
        }
        
        // Stage 2: Icon appears
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.5)) {
            showIcon = true
        }
        
        // Stage 3: Document appears
        withAnimation(.easeOut(duration: 0.5).delay(0.7)) {
            showDocument = true
        }
        
        // Stage 4: Heart appears
        withAnimation(.spring(response: 0.6, dampingFraction: 0.6).delay(0.9)) {
            showHeart = true
        }
        
        // Stage 5: Lines draw in
        withAnimation(.easeOut(duration: 0.5).delay(1.1)) {
            showLines = true
        }
        
        // Stage 6: Glow appears
        withAnimation(.easeOut(duration: 0.8).delay(1.4)) {
            showGlow = true
        }
        
        // Stage 6b: Start floating animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            withAnimation(
                Animation.easeInOut(duration: 2.0)
                    .repeatForever(autoreverses: true)
            ) {
                floatOffset = -6
            }
        }
        
        // Stage 7: App name
        withAnimation(.easeOut(duration: 0.7).delay(1.6)) {
            showAppName = true
        }
        
        // Stage 8: Tagline
        withAnimation(.easeOut(duration: 0.6).delay(1.9)) {
            showTagline = true
        }
        
        // Stage 9: By line
        withAnimation(.easeOut(duration: 0.5).delay(2.2)) {
            showByLine = true
        }
    }
}

// Preview
struct LaunchScreenView_Previews: PreviewProvider {
    static var previews: some View {
        LaunchScreenView()
    }
}
