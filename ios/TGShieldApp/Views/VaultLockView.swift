import SwiftUI

struct CameraHUDView: View {
    @State private var isBlinking = false
    @State private var timeString = ""
    
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                        .opacity(isBlinking ? 1.0 : 0.2)
                    Text("REC [4K 60FPS]")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(.red)
                }
                
                Spacer()
                
                HStack(spacing: 8) {
                    hudPill(text: "ISO 400")
                    hudPill(text: "1/125s")
                    hudPill(text: "f/1.8")
                    hudPill(text: timeString)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.black.opacity(0.85))
            .overlay(
                Rectangle()
                    .frame(height: 1)
                    .foregroundColor(Color.white.opacity(0.1)),
                alignment: .bottom
            )
        }
        .onReceive(timer) { _ in
            withAnimation(.easeInOut(duration: 0.6)) {
                isBlinking.toggle()
            }
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm:ss"
            timeString = formatter.string(from: Date())
        }
        .onAppear {
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm:ss"
            timeString = formatter.string(from: Date())
        }
    }
    
    private func hudPill(text: String) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold, design: .monospaced))
            .foregroundColor(Color.white.opacity(0.85))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color.white.opacity(0.08))
            .cornerRadius(4)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
    }
}

struct CornerReticles: View {
    var body: some View {
        GeometryReader { geo in
            let s: CGFloat = 20
            let t: CGFloat = 1.5
            let col = Color.white.opacity(0.28)
            
            // Top Left
            Path { path in
                path.move(to: CGPoint(x: 16, y: 70 + s))
                path.addLine(to: CGPoint(x: 16, y: 70))
                path.addLine(to: CGPoint(x: 16 + s, y: 70))
            }.stroke(col, lineWidth: t)
            
            // Top Right
            Path { path in
                path.move(to: CGPoint(x: geo.size.width - 16 - s, y: 70))
                path.addLine(to: CGPoint(x: geo.size.width - 16, y: 70))
                path.addLine(to: CGPoint(x: geo.size.width - 16, y: 70 + s))
            }.stroke(col, lineWidth: t)
            
            // Bottom Left
            Path { path in
                path.move(to: CGPoint(x: 16, y: geo.size.height - 24 - s))
                path.addLine(to: CGPoint(x: 16, y: geo.size.height - 24))
                path.addLine(to: CGPoint(x: 16 + s, y: geo.size.height - 24))
            }.stroke(col, lineWidth: t)
            
            // Bottom Right
            Path { path in
                path.move(to: CGPoint(x: geo.size.width - 16 - s, y: geo.size.height - 24))
                path.addLine(to: CGPoint(x: geo.size.width - 16, y: geo.size.height - 24))
                path.addLine(to: CGPoint(x: geo.size.width - 16, y: geo.size.height - 24 - s))
            }.stroke(col, lineWidth: t)
        }
        .allowsHitTesting(false)
    }
}
