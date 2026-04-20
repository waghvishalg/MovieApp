import SwiftUI

struct BankingView: View {
    var body: some View {
        NavigationStack {
            Text("Hello banking app.")
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .navigationTitle("Banking")
        }
    }
}

#Preview {
    BankingView()
}
