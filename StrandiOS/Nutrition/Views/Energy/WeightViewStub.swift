import NoopCore
import SwiftUI

/// Until the log views are ported, weight entry opens nutrition setup.
struct WeightView: View {
    var date: String = LocalDay.today

    var body: some View {
        SetupView()
    }
}
