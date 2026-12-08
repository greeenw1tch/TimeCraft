import SwiftUI

struct StatsView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "chart.bar.fill")
                .font(.system(size: 48))
                .foregroundColor(.gray)

            Text("Скоро появится!")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Статистика и аналитика скоро будут добавлены.")
                .font(.body)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .frame(maxWidth: CGFloat.infinity, maxHeight: CGFloat.infinity)
    }
}

#Preview {
    StatsView()
} 